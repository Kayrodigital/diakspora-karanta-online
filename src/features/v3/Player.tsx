import { useEffect, useRef, useState } from "react";
import { clock, study } from "./platform/study";
type Player = {
  getCurrentTime: () => number;
  getDuration: () => number;
  destroy: () => void;
};
type API = {
  Player: new (
    element: HTMLElement,
    options: Record<string, unknown>,
  ) => Player;
};
let pending: Promise<API> | undefined;
function youtube() {
  const w = window as Window & {
    YT?: API;
    onYouTubeIframeAPIReady?: () => void;
  };
  if (w.YT?.Player) return Promise.resolve(w.YT);
  if (!pending)
    pending = new Promise<API>((resolve, reject) => {
      const prev = w.onYouTubeIframeAPIReady;
      w.onYouTubeIframeAPIReady = () => {
        prev?.();
        if (w.YT) resolve(w.YT);
      };
      const s = document.createElement("script");
      s.src = "https://www.youtube.com/iframe_api";
      s.onerror = () => {
        pending = undefined;
        reject(Error());
      };
      document.head.appendChild(s);
    });
  return pending;
}
export function Video({
  id,
  title,
  profile,
  session,
  resource,
  start,
}: {
  id: string;
  title: string;
  profile?: string;
  session: string;
  resource: string;
  start: number;
}) {
  const host = useRef<HTMLDivElement>(null);
  const [play, set] = useState<number | null>(null),
    [msg, notify] = useState("");
  useEffect(() => {
    if (play === null || !host.current) return;
    let player: Player | undefined,
      active = true,
      playing = false,
      ended = false,
      last = -1,
      ready = false;
    let queue = Promise.resolve();
    function save(force = false) {
      if (!profile || !player || !ready || !active) return;
      const seconds = ended ? 0 : Math.floor(player.getCurrentTime());
      if (
        !Number.isFinite(seconds) ||
        seconds < 0 ||
        (!ended && !playing && last < 0) ||
        (!force && Math.abs(seconds - last) < 5 && last >= 0) ||
        seconds === last
      )
        return;
      last = seconds;
      const owner = profile;
      queue = queue
        .then(async () => {
          await study(owner, "position", session, {
            p_resource: resource,
            p_seconds: seconds,
          });
          if (active)
            notify(
              seconds
                ? "Position enregistrée à " + clock(seconds)
                : "Reprise au début",
            );
        })
        .catch(() => {
          last = -1;
          if (active)
            notify("Position non enregistrée. Vérifiez la connexion.");
        });
    }
    const timer = window.setInterval(() => {
      if (playing) save();
    }, 1000);
    const hidden = () => {
      if (document.hidden) save(true);
    };
    const flush = () => save(true);
    window.addEventListener("pagehide", flush);
    document.addEventListener("visibilitychange", hidden);
    const slow = window.setTimeout(() => {
      if (!ready) notify("Lecteur indisponible. Utilisez le lien YouTube.");
    }, 15000);
    youtube()
      .then((api) => {
        if (!active || !host.current) return;
        const mount = document.createElement("div");
        host.current.replaceChildren(mount);
        player = new api.Player(mount, {
          host: "https://www.youtube-nocookie.com",
          width: "100%",
          height: "100%",
          videoId: id,
          playerVars: {
            origin: location.origin,
            start: play,
            autoplay: 1,
            playsinline: 1,
          },
          events: {
            onReady: () => {
              ready = true;
              if (active) {
                notify("");
                host.current
                  ?.querySelector("iframe")
                  ?.setAttribute("title", title);
              }
            },
            onError: () => {
              if (active)
                notify("Lecture indisponible. Essayez le lien YouTube.");
            },
            onStateChange: ({ data }: { data: number }) => {
              if (!active) return;
              if (data === 1) {
                playing = true;
                ended = false;
              }
              if (data === 2 || data === 0) {
                ended = data === 0;
                save(true);
                playing = false;
              }
            },
          },
        });
      })
      .catch(() => {
        if (active) notify("Lecteur indisponible. Utilisez le lien YouTube.");
      });
    return () => {
      save(true);
      active = false;
      clearInterval(timer);
      clearTimeout(slow);
      window.removeEventListener("pagehide", flush);
      document.removeEventListener("visibilitychange", hidden);
      player?.destroy();
    };
  }, [play, id, profile, session, resource, title]);
  return (
    <div style={{ marginBlock: 20 }}>
      {play === null ? (
        <>
          <button
            type="button"
            style={{
              display: "block",
              width: "100%",
              padding: 0,
              border: 0,
              borderRadius: 16,
              overflow: "hidden",
              cursor: "pointer",
              background: "var(--paper)",
            }}
            onClick={() => set(start)}
          >
            <img
              src={"https://i.ytimg.com/vi/" + id + "/hqdefault.jpg"}
              alt=""
              width={480}
              height={360}
              loading="lazy"
              referrerPolicy="no-referrer"
              onError={(e) => {
                e.currentTarget.style.display = "none";
              }}
              style={{
                display: "block",
                width: "100%",
                height: "auto",
                aspectRatio: "16 / 9",
                objectFit: "cover",
              }}
            />
            <span className="btn gold full">
              {start ? "Reprendre à " + clock(start) : "Lire la vidéo"}
            </span>
          </button>
          {start > 0 && (
            <button className="row" onClick={() => set(0)}>
              Revoir depuis le début
            </button>
          )}
        </>
      ) : (
        <div
          ref={host}
          style={{
            width: "100%",
            aspectRatio: "16 / 9",
            minHeight: 200,
            overflow: "hidden",
            borderRadius: 16,
          }}
        />
      )}
      <small role="status">{msg}</small>
      <a
        className="row"
        href={"https://www.youtube.com/watch?v=" + id + "&t=" + start + "s"}
        target="_blank"
        rel="noopener noreferrer"
      >
        Ouvrir sur YouTube ↗
      </a>
    </div>
  );
}
