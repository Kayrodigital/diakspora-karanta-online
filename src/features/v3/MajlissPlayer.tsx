import {
  createContext,
  useContext,
  useEffect,
  useRef,
  useState,
  type ReactNode,
} from "react";
import { Headphones, Pause, Play, SkipForward, X } from "lucide-react";
import { Link } from "@tanstack/react-router";
import { authClient } from "./platform/client";
import {
  loadCatalog,
  resolveIdentity,
  loadLibrary,
  emptyLibrary,
  keyFor,
  saveGuest,
  clearGuest,
  savePosition,
  saveFavorite,
  resolveSource,
  type Catalog,
  type Recording,
  type Identity,
  type Library,
  type Position,
} from "./platform/majliss";
import "./majliss.css";

type Track = {
  r: Recording;
  source: string;
  identity: Identity;
  resume: number;
  autoplay: boolean;
  loaded: boolean;
};
type Player = {
  catalog?: Catalog;
  catalogError: string;
  load: () => Promise<void>;
  refresh: () => Promise<void>;
  identity?: Identity;
  library: Library;
  libraryError: string;
  toggleFavorite: (id: string) => Promise<void>;
  forgetGuest: () => void;
  active?: Recording;
  current: number;
  duration: number;
  playing: boolean;
  loading: boolean;
  error: string;
  online: boolean;
  continuous: boolean;
  setContinuous: (value: boolean) => void;
  play: (r: Recording, restart?: boolean) => Promise<void>;
  toggle: () => void;
  seek: (seconds: number) => void;
  skip: (direction: number) => void;
  retry: () => void;
  close: () => void;
};
const Context = createContext<Player | null>(null);
export function useMajliss() {
  const v = useContext(Context);
  if (!v) throw Error("Lecteur Majliss absent");
  return v;
}
export function time(n: number | null | undefined) {
  const t = Math.max(0, Math.floor(n || 0));
  return Math.floor(t / 60) + ":" + String(t % 60).padStart(2, "0");
}

export function MajlissProvider({ children }: { children: ReactNode }) {
  const audio = useRef<HTMLAudioElement>(null),
    track = useRef<Track | undefined>(undefined),
    epoch = useRef(0),
    catalogRef = useRef<Catalog | undefined>(undefined),
    identityRef = useRef<Identity | undefined>(undefined),
    lib = useRef<Library>(emptyLibrary()),
    started = useRef(false),
    initializing = useRef<Promise<void> | undefined>(undefined),
    identityEpoch = useRef(0),
    lastSaved = useRef(0),
    queue = useRef(Promise.resolve()),
    pending = useRef(new Map<string, Position>()),
    favBusy = useRef(new Set<string>());
  const [catalog, setCatalog] = useState<Catalog>(),
    [catalogError, catFail] = useState(""),
    [identity, setIdentity] = useState<Identity>(),
    [library, setLibrary] = useState<Library>(emptyLibrary()),
    [libraryError, libFail] = useState("");
  const [active, setActive] = useState<Recording>(),
    [current, setCurrent] = useState(0),
    [duration, setDuration] = useState(0),
    [playing, setPlaying] = useState(false),
    [loading, setLoading] = useState(false),
    [error, fail] = useState(""),
    [continuous, setContinuous] = useState(true),
    [online, setOnline] = useState(
      () => typeof navigator === "undefined" || navigator.onLine,
    );
  const continuousRef = useRef(true);
  function updateLibrary(value: Library) {
    lib.current = value;
    setLibrary(value);
    if (identityRef.current?.kind === "guest") saveGuest(value);
  }
  function flush() {
    const i = identityRef.current;
    if (i?.kind !== "profile") return;
    const key = keyFor(i);
    // Une file séquentielle empêche une ancienne position de recouvrir la plus récente.
    queue.current = queue.current
      .catch(() => {})
      .then(async () => {
        if (!identityRef.current || keyFor(identityRef.current) !== key) return;
        for (const [id, p] of [...pending.current]) {
          try {
            if (!identityRef.current || keyFor(identityRef.current) !== key)
              return;
            await savePosition(i, p);
            if (pending.current.get(id) === p) pending.current.delete(id);
            if (identityRef.current && keyFor(identityRef.current) === key)
              libFail("");
          } catch {
            if (identityRef.current && keyFor(identityRef.current) === key)
              libFail(
                "Position gardée pendant cette ouverture. Synchronisation à réessayer.",
              );
            break;
          }
        }
      });
  }
  function persist(completed = false) {
    const t = track.current,
      a = audio.current,
      i = identityRef.current;
    if (!t?.loaded || !a || !i || keyFor(t.identity) !== keyFor(i)) return;
    const d = Number.isFinite(a.duration)
      ? Math.floor(a.duration)
      : t.r.duration_seconds;
    const p: Position = {
      recording_id: t.r.id,
      position_seconds: Math.max(0, Math.floor(a.currentTime || 0)),
      duration_seconds: d ?? null,
      last_played_at: new Date().toISOString(),
      completed_at: completed ? new Date().toISOString() : null,
    };
    if (completed && d != null) p.position_seconds = d;
    const previous = lib.current.history.find(
      (x) => x.recording_id === p.recording_id,
    );
    if (
      previous?.position_seconds === p.position_seconds &&
      Boolean(previous.completed_at) === Boolean(p.completed_at) &&
      Date.now() - lastSaved.current < 1000
    )
      return;
    updateLibrary({
      ...lib.current,
      history: [
        p,
        ...lib.current.history.filter((x) => x.recording_id !== t.r.id),
      ].slice(0, 40),
    });
    lastSaved.current = Date.now();
    if (i.kind === "profile") {
      pending.current.set(t.r.id, p);
      flush();
    }
  }
  function unload(save: boolean) {
    if (save) persist(audio.current?.ended === true);
    epoch.current++;
    track.current = undefined;
    const a = audio.current;
    if (a) {
      a.pause();
      a.removeAttribute("src");
      a.load();
    }
    setActive(undefined);
    setPlaying(false);
    setLoading(false);
    setCurrent(0);
    setDuration(0);
    fail("");
    if ("mediaSession" in navigator) {
      navigator.mediaSession.metadata = null;
      navigator.mediaSession.playbackState = "none";
    }
  }
  async function refreshIdentity(force = false) {
    if (force) {
      const previous = identityRef.current;
      unload(true);
      const unsent = [...pending.current.values()];
      identityRef.current = undefined;
      setIdentity(undefined);
      setLibrary(emptyLibrary());
      lib.current = emptyLibrary();
      pending.current.clear();
      // The linked parent is still signed in. Save the previous profile before
      // switching, but never replay these writes under a different account.
      if (previous?.kind === "profile" && unsent.length) {
        queue.current = queue.current
          .catch(() => {})
          .then(async () => {
            const session = await authClient.auth.getSession();
            if (session.data.session?.user.id !== previous.actor) return;
            for (const point of unsent) {
              try {
                await savePosition(previous, point);
              } catch {
                break;
              }
            }
          });
      }
    }
    const n = ++identityEpoch.current;
    try {
      const i = await resolveIdentity();
      if (n !== identityEpoch.current) return;
      if (identityRef.current && keyFor(identityRef.current) === keyFor(i))
        return;
      unload(false);
      pending.current.clear();
      identityRef.current = i;
      setIdentity(i);
      lib.current = emptyLibrary();
      setLibrary(lib.current);
      const l = await loadLibrary(i);
      if (
        n === identityEpoch.current &&
        identityRef.current &&
        keyFor(identityRef.current) === keyFor(i)
      ) {
        updateLibrary(l);
        libFail("");
      }
    } catch {
      if (n === identityEpoch.current) {
        libFail("Historique indisponible. Réessayez après connexion.");
        if (!identityRef.current) {
          identityRef.current = { kind: "session" };
          setIdentity(identityRef.current);
        }
      }
    }
  }
  async function refresh() {
    catFail("");
    try {
      const c = await loadCatalog();
      catalogRef.current = c;
      setCatalog(c);
      if (
        track.current &&
        !c.recordings.some((r) => r.id === track.current?.r.id)
      ) {
        unload(false);
        fail("Cette assise n’est plus disponible.");
      }
    } catch {
      catFail(
        "Catalogue indisponible. Vérifiez votre connexion puis réessayez.",
      );
    }
  }
  async function load() {
    if (!started.current) {
      started.current = true;
      initializing.current = Promise.all([refresh(), refreshIdentity()]).then(
        () => {},
      );
    }
    await initializing.current;
  }
  useEffect(() => {
    let timer: number | undefined;
    const { data } = authClient.auth.onAuthStateChange((event, session) => {
      if (!started.current) return;
      if (event === "SIGNED_OUT") {
        ++identityEpoch.current;
        unload(false);
        identityRef.current = undefined;
        lib.current = emptyLibrary();
        setIdentity(undefined);
        setLibrary(lib.current);
        pending.current.clear();
      }
      if (
        event === "SIGNED_OUT" ||
        (event === "SIGNED_IN" &&
          identityRef.current?.kind === "profile" &&
          identityRef.current.actor !== session?.user.id) ||
        (event === "SIGNED_IN" && identityRef.current?.kind !== "profile")
      ) {
        if (event === "SIGNED_IN") {
          unload(false);
          identityRef.current = undefined;
          lib.current = emptyLibrary();
          setIdentity(undefined);
          setLibrary(lib.current);
          pending.current.clear();
        }
        clearTimeout(timer);
        timer = window.setTimeout(() => void refreshIdentity(), 0);
      }
    });
    const switchProfile = () => {
      if (started.current) void refreshIdentity(true);
    };
    const onOnline = () => {
        setOnline(true);
        flush();
      },
      onOffline = () => setOnline(false);
    const onHide = () => {
      if (document.visibilityState === "hidden")
        persist(audio.current?.ended === true);
    };
    const onPageHide = () => persist(audio.current?.ended === true);
    window.addEventListener("karanta-qa-profile", switchProfile);
    window.addEventListener("online", onOnline);
    window.addEventListener("offline", onOffline);
    window.addEventListener("pagehide", onPageHide);
    document.addEventListener("visibilitychange", onHide);
    return () => {
      clearTimeout(timer);
      data.subscription.unsubscribe();
      window.removeEventListener("karanta-qa-profile", switchProfile);
      window.removeEventListener("online", onOnline);
      window.removeEventListener("offline", onOffline);
      window.removeEventListener("pagehide", onPageHide);
      document.removeEventListener("visibilitychange", onHide);
      unload(false);
    };
  }, []);
  async function play(r: Recording, restart = false, override?: number) {
    await load();
    const i = identityRef.current;
    if (!i) return;
    persist(audio.current?.ended === true);
    const a = audio.current;
    if (!a) return;
    const n = ++epoch.current;
    track.current = undefined;
    a.pause();
    a.removeAttribute("src");
    a.load();
    const stored = lib.current.history.find((p) => p.recording_id === r.id);
    const resume =
      override ??
      (restart || stored?.completed_at ? 0 : (stored?.position_seconds ?? 0));
    setActive(r);
    setCurrent(resume);
    setDuration(r.duration_seconds || 0);
    setPlaying(false);
    setLoading(true);
    fail("");
    try {
      const source = await resolveSource(r.id);
      if (
        n !== epoch.current ||
        !identityRef.current ||
        keyFor(identityRef.current) !== keyFor(i)
      )
        return;
      const abs = new URL(source, location.origin).href;
      track.current = {
        r,
        source: abs,
        identity: i,
        resume,
        autoplay: true,
        loaded: false,
      };
      a.src = abs;
      a.preload = "metadata";
      a.load();
    } catch (e) {
      if (n === epoch.current) {
        setLoading(false);
        fail(
          navigator.onLine
            ? e instanceof Error &&
              /^(Contenu retiré|Format audio)/.test(e.message)
              ? e.message
              : "Audio indisponible. Réessayez."
            : "Connexion interrompue. Réessayez lorsque le réseau revient.",
        );
      }
    }
  }
  function currentTrack() {
    const a = audio.current,
      t = track.current;
    return a && t && a.currentSrc === t.source ? t : undefined;
  }
  function attemptPlay() {
    const a = audio.current;
    if (!a) return;
    const n = epoch.current;
    a.play().catch(() => {
      if (n === epoch.current) {
        setLoading(false);
        setPlaying(false);
        fail(
          navigator.onLine
            ? "Appuyez sur Lecture pour reprendre."
            : "Connexion interrompue. Réessayez.",
        );
      }
    });
  }
  function seek(seconds: number) {
    const a = audio.current;
    if (!a || !currentTrack()?.loaded || !Number.isFinite(a.duration)) return;
    a.currentTime = Math.max(0, Math.min(seconds, a.duration));
    setCurrent(a.currentTime);
    persist();
  }
  function skip(direction: number) {
    const r = track.current?.r || active;
    if (!r) return;
    const list =
      catalogRef.current?.recordings.filter(
        (x) => x.teacher_id === r.teacher_id && x.village_id === r.village_id,
      ) || [];
    const next = list[list.findIndex((x) => x.id === r.id) + direction];
    if (next) void play(next);
  }
  function retry() {
    const r = track.current?.r || active;
    if (r)
      void play(
        r,
        false,
        audio.current && track.current?.loaded
          ? audio.current.currentTime
          : current,
      );
  }
  function toggle() {
    const a = audio.current;
    if (!a || !active) return;
    if (!track.current || a.error) {
      retry();
      return;
    }
    if (a.paused) {
      fail("");
      attemptPlay();
    } else a.pause();
  }
  async function toggleFavorite(id: string) {
    const i = identityRef.current;
    if (!i || favBusy.current.has(id)) return;
    const on = !lib.current.favorites.includes(id);
    favBusy.current.add(id);
    const k = keyFor(i);
    try {
      await saveFavorite(i, id, on);
      if (identityRef.current && keyFor(identityRef.current) === k) {
        updateLibrary({
          ...lib.current,
          favorites: on
            ? [id, ...lib.current.favorites.filter((x) => x !== id)]
            : lib.current.favorites.filter((x) => x !== id),
        });
        libFail("");
      }
    } catch {
      if (identityRef.current && keyFor(identityRef.current) === k)
        libFail("Favori non enregistré. Réessayez.");
    } finally {
      favBusy.current.delete(id);
    }
  }
  function forgetGuest() {
    if (identityRef.current?.kind === "guest") {
      unload(false);
      clearGuest();
      lib.current = emptyLibrary();
      setLibrary(lib.current);
    }
  }
  useEffect(() => {
    if (
      !active ||
      !("mediaSession" in navigator) ||
      typeof MediaMetadata === "undefined"
    )
      return;
    const media = navigator.mediaSession;
    media.metadata = new MediaMetadata({
      title: active.title,
      artist:
        catalogRef.current?.teachers.find((t) => t.id === active.teacher_id)
          ?.display_name || "Majliss",
      album: "Karanta",
    });
    const handlers: Partial<
      Record<MediaSessionAction, MediaSessionActionHandler>
    > = {
      play: () => attemptPlay(),
      pause: () => audio.current?.pause(),
      seekbackward: (d) =>
        seek((audio.current?.currentTime || 0) - (d.seekOffset || 15)),
      seekforward: (d) =>
        seek((audio.current?.currentTime || 0) + (d.seekOffset || 15)),
      seekto: (d) => {
        if (d.seekTime != null) seek(d.seekTime);
      },
      nexttrack: () => skip(1),
      previoustrack: () => skip(-1),
      stop: () => unload(true),
    };
    Object.entries(handlers).forEach(([name, fn]) => {
      try {
        media.setActionHandler(name as MediaSessionAction, fn!);
      } catch {
        /* not supported */
      }
    });
    return () => {
      Object.keys(handlers).forEach((name) => {
        try {
          media.setActionHandler(name as MediaSessionAction, null);
        } catch {
          /* unsupported */
        }
      });
    };
  }, [active]);
  return (
    <Context.Provider
      value={{
        catalog,
        catalogError,
        load,
        refresh,
        identity,
        library,
        libraryError,
        toggleFavorite,
        forgetGuest,
        active,
        current,
        duration,
        playing,
        loading,
        error,
        online,
        continuous,
        setContinuous: (v) => {
          continuousRef.current = v;
          setContinuous(v);
        },
        play,
        toggle,
        seek,
        skip,
        retry,
        close: () => unload(true),
      }}
    >
      {children}
      <audio
        ref={audio}
        preload="none"
        onLoadedMetadata={() => {
          const a = audio.current,
            t = currentTrack();
          if (!a || !t) return;
          t.loaded = true;
          const d = Number.isFinite(a.duration)
            ? a.duration
            : t.r.duration_seconds || 0;
          setDuration(d);
          if (t.resume > 0 && d > 0)
            a.currentTime = Math.min(t.resume, Math.max(0, d - 0.1));
          setCurrent(a.currentTime);
          setLoading(false);
          if (t.autoplay) {
            t.autoplay = false;
            attemptPlay();
          }
        }}
        onTimeUpdate={() => {
          const a = audio.current;
          if (!a || !currentTrack()?.loaded) return;
          setCurrent(a.currentTime);
          if (!a.paused && Date.now() - lastSaved.current >= 15000) persist();
        }}
        onPlaying={() => {
          if (!currentTrack()) return;
          setPlaying(true);
          setLoading(false);
          fail("");
          if ("mediaSession" in navigator)
            navigator.mediaSession.playbackState = "playing";
          persist();
        }}
        onPause={() => {
          if (!currentTrack()) return;
          setPlaying(false);
          if ("mediaSession" in navigator)
            navigator.mediaSession.playbackState = "paused";
          persist(audio.current?.ended === true);
        }}
        onWaiting={() => {
          if (currentTrack()) setLoading(true);
        }}
        onCanPlay={() => {
          if (currentTrack()) setLoading(false);
        }}
        onError={() => {
          if (!currentTrack()) return;
          setLoading(false);
          setPlaying(false);
          fail(
            navigator.onLine
              ? "Audio interrompu ou format non pris en charge. Réessayez."
              : "Connexion interrompue. Réessayez après retour du réseau.",
          );
          persist();
        }}
        onEnded={() => {
          if (!currentTrack()) return;
          persist(true);
          setPlaying(false);
          if (continuousRef.current) skip(1);
        }}
      />
    </Context.Provider>
  );
}
export function MajlissMini({ detailId = null }: { detailId?: string | null }) {
  const p = useMajliss();
  if (!p.active || p.active.id === detailId) return null;
  return (
    <aside className="mj-mini" aria-label="Lecteur audio persistant">
      <Headphones aria-hidden="true" />
      <Link
        to="/v3/majliss"
        search={{ recording: p.active.id }}
        className="mj-mini-title"
      >
        <b>{p.active.title}</b>
        <small>
          {time(p.current)} / {time(p.duration)}
        </small>
      </Link>
      <button aria-label={p.playing ? "Pause" : "Lecture"} onClick={p.toggle}>
        {p.playing ? <Pause /> : <Play />}
      </button>
      <button aria-label="Piste suivante" onClick={() => p.skip(1)}>
        <SkipForward />
      </button>
      <button aria-label="Fermer le lecteur" onClick={p.close}>
        <X />
      </button>
    </aside>
  );
}
