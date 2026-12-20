import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";
import {
  ArrowLeft,
  ChevronRight,
  Headphones,
  Heart,
  History,
  Pause,
  Play,
  SkipBack,
  SkipForward,
  RefreshCw,
  WifiOff,
  UserRound,
} from "lucide-react";
import { useMajliss, time } from "./MajlissPlayer";
import type { Recording } from "./platform/majliss";
export type MajlissSearch = {
  village?: string;
  teacher?: string;
  recording?: string;
};
const art = "/v3/media/I05.webp";
export function Majliss({ search }: { search: MajlissSearch }) {
  const p = useMajliss(),
    [tab, setTab] = useState<"villages" | "favorites" | "history">("villages");
  useEffect(() => {
    void p.load();
  }, []);
  const c = p.catalog;
  const recording = search.recording
    ? c?.recordings.find((r) => r.id === search.recording)
    : undefined;
  const village = c?.villages.find(
    (v) => v.id === (recording?.village_id || search.village),
  );
  const teacher = c?.teachers.find(
    (t) => t.id === (recording?.teacher_id || search.teacher),
  );
  const villageTeachers =
    c?.links
      .filter((l) => l.village_id === village?.id)
      .map((l) => c.teachers.find((t) => t.id === l.teacher_id))
      .filter((t) => t != null) || [];
  const teachers = villageTeachers.filter(
    (t, i, arr) => arr.findIndex((x) => x.id === t.id) === i,
  );
  const collection =
    c?.recordings.filter(
      (r) =>
        r.village_id === village?.id &&
        (!teacher || r.teacher_id === teacher.id),
    ) || [];
  const missing =
    !!c &&
    ((search.recording && !recording) ||
      (search.village && !village) ||
      (search.teacher &&
        (!teacher || !teachers.some((t) => t.id === teacher.id))));
  const back = recording
    ? { village: recording.village_id, teacher: recording.teacher_id }
    : teacher
      ? { village: village?.id }
      : {};
  const title = missing
    ? "Contenu retiré"
    : recording?.title || teacher?.display_name || village?.name || "Majliss";
  const last = p.library.history.find(
    (x) =>
      !x.completed_at && c?.recordings.some((r) => r.id === x.recording_id),
  );
  const resume = c?.recordings.find((r) => r.id === last?.recording_id);
  function RecordRow({ r }: { r: Recording }) {
    const pos = p.library.history.find((x) => x.recording_id === r.id),
      t = c?.teachers.find((x) => x.id === r.teacher_id);
    return (
      <div className="mj-row">
        <Link
          className="mj-row-main"
          to="/v3/majliss"
          search={{ recording: r.id }}
        >
          <span className="mj-icon">
            <Headphones />
          </span>
          <span className="mj-text">
            <b>{r.title}</b>
            <small>
              {t?.display_name} ·{" "}
              {r.duration_seconds != null ? time(r.duration_seconds) : "Audio"}
              {pos?.completed_at
                ? " · Écouté"
                : pos?.position_seconds
                  ? " · Reprendre à " + time(pos.position_seconds)
                  : ""}
            </small>
          </span>
          <ChevronRight />
        </Link>
        <button
          className="mj-fav"
          aria-label={
            p.library.favorites.includes(r.id)
              ? "Retirer des favoris"
              : "Ajouter aux favoris"
          }
          aria-pressed={p.library.favorites.includes(r.id)}
          disabled={!p.identity}
          onClick={() => void p.toggleFavorite(r.id)}
        >
          <Heart
            fill={p.library.favorites.includes(r.id) ? "currentColor" : "none"}
          />
        </button>
      </div>
    );
  }
  return (
    <div className="mj-page">
      <header
        className="mj-hero"
        style={{
          backgroundImage:
            "linear-gradient(90deg, #0a3026ec, #0a30265c), url(" + art + ")",
        }}
      >
        <div className="mj-wrap">
          {search.village || search.teacher || search.recording ? (
            <Link
              className="mj-back"
              to="/v3/majliss"
              search={missing ? {} : back}
            >
              <ArrowLeft size={18} /> Retour
            </Link>
          ) : (
            <small className="mj-eyebrow">Les cercles de savoir</small>
          )}
          <h1>{title}</h1>
          {!recording && !teacher && !village && !missing && (
            <p>
              Du village au professeur, la transmission orale à votre rythme.
            </p>
          )}
          {recording && (
            <p>
              {village?.name} · {teacher?.display_name}
            </p>
          )}
        </div>
      </header>
      <div className="mj-wrap mj-content">
        {!p.online && (
          <div className="mj-notice" role="status">
            <WifiOff /> Connexion interrompue. La position reste disponible
            pendant cette ouverture.
          </div>
        )}
        {p.catalogError && (
          <div className="mj-notice" role="alert">
            {p.catalogError}
            <button className="btn soft" onClick={() => void p.refresh()}>
              <RefreshCw size={17} /> Réessayer
            </button>
          </div>
        )}
        {!c && !p.catalogError && <p role="status">Chargement des assises…</p>}
        {p.libraryError && (
          <p className="mj-notice" role="status">
            {p.libraryError}
          </p>
        )}
        {c && missing && (
          <section className="mj-empty">
            <img src={art} alt="" loading="lazy" />
            <h2>Écoute indisponible</h2>
            <p>
              Cette assise ou collection a été retirée, ou n’est pas encore
              accessible.
            </p>
            <Link className="btn" to="/v3/majliss" search={{}}>
              Explorer les villages
            </Link>
          </section>
        )}
        {c && !missing && recording && (
          <>
            <section className="mj-listen">
              <img
                className="mj-cover"
                src={art}
                alt="Illustration d’un cercle de transmission"
                loading="eager"
              />
              <div className="mj-console">
                <div className="mj-console-top">
                  <h2>{teacher?.display_name}</h2>
                  <button
                    className="mj-fav mj-gold"
                    aria-label={
                      p.library.favorites.includes(recording.id)
                        ? "Retirer des favoris"
                        : "Ajouter aux favoris"
                    }
                    aria-pressed={p.library.favorites.includes(recording.id)}
                    onClick={() => void p.toggleFavorite(recording.id)}
                  >
                    <Heart
                      fill={
                        p.library.favorites.includes(recording.id)
                          ? "currentColor"
                          : "none"
                      }
                    />
                  </button>
                </div>
                {recording.description && <p>{recording.description}</p>}
                <div className="mj-wave" aria-hidden="true">
                  {Array.from({ length: 38 }, (_, i) => (
                    <span
                      key={i}
                      style={{
                        height: 8 + ((i * 19) % 33),
                        opacity:
                          i / 38 <=
                          (p.active?.id === recording.id ? p.current : 0) /
                            (p.duration || 1)
                            ? 1
                            : 0.4,
                      }}
                    />
                  ))}
                </div>
                <label className="mj-range">
                  <span className="sr-only">Position de lecture</span>
                  <input
                    aria-label="Position de lecture"
                    type="range"
                    min={0}
                    step={1}
                    max={Math.max(
                      1,
                      p.active?.id === recording.id
                        ? p.duration
                        : recording.duration_seconds || 1,
                    )}
                    value={
                      p.active?.id === recording.id
                        ? p.current
                        : Math.min(
                            recording.duration_seconds || 1,
                            p.library.history.find(
                              (x) =>
                                x.recording_id === recording.id &&
                                !x.completed_at,
                            )?.position_seconds || 0,
                          )
                    }
                    disabled={p.active?.id !== recording.id || p.loading}
                    onChange={(e) => p.seek(Number(e.target.value))}
                  />
                </label>
                <div className="mj-times">
                  <span>
                    {time(
                      p.active?.id === recording.id
                        ? p.current
                        : p.library.history.find(
                            (x) =>
                              x.recording_id === recording.id &&
                              !x.completed_at,
                          )?.position_seconds,
                    )}
                  </span>
                  <span>
                    {time(
                      p.active?.id === recording.id
                        ? p.duration
                        : recording.duration_seconds,
                    )}
                  </span>
                </div>
                <div className="mj-controls">
                  <button
                    aria-label="Piste précédente"
                    disabled={p.active?.id !== recording.id}
                    onClick={() => p.skip(-1)}
                  >
                    <SkipBack />
                  </button>
                  <button
                    className="mj-main-play"
                    onClick={() =>
                      p.active?.id === recording.id
                        ? p.toggle()
                        : void p.play(recording)
                    }
                    disabled={
                      p.active?.id === recording.id &&
                      p.loading &&
                      !p.playing &&
                      p.online
                    }
                  >
                    {p.active?.id === recording.id && p.playing ? (
                      <>
                        <Pause /> Pause
                      </>
                    ) : (
                      <>
                        <Play />{" "}
                        {p.active?.id === recording.id && p.loading
                          ? "Chargement…"
                          : p.library.history.some(
                                (x) =>
                                  x.recording_id === recording.id &&
                                  !x.completed_at &&
                                  x.position_seconds > 0,
                              )
                            ? "Reprendre"
                            : "Écouter"}
                      </>
                    )}
                  </button>
                  <button
                    aria-label="Piste suivante"
                    disabled={p.active?.id !== recording.id}
                    onClick={() => p.skip(1)}
                  >
                    <SkipForward />
                  </button>
                </div>
                {p.active?.id === recording.id && p.error && (
                  <div className="mj-interrupted" role="alert">
                    {p.error}
                    <button className="btn soft" onClick={p.retry}>
                      Réessayer
                    </button>
                  </div>
                )}
                <label className="mj-check">
                  <input
                    type="checkbox"
                    checked={p.continuous}
                    onChange={(e) => p.setContinuous(e.target.checked)}
                  />{" "}
                  Écoute continue de ce professeur
                </label>
              </div>
            </section>
            <section>
              <h2>Dans cette assise</h2>
              {collection
                .filter((r) => r.id !== recording.id)
                .map((r) => (
                  <RecordRow key={r.id} r={r} />
                ))}
              {collection.length <= 1 && (
                <p>Cette collection contient une assise.</p>
              )}
            </section>
            <p className="mj-muted">
              Lecture audio uniquement, sans téléchargement automatique. La
              reprise se fait au dernier point enregistré.
            </p>
          </>
        )}
        {c && !missing && !recording && teacher && (
          <>
            {teacher.biography && <p>{teacher.biography}</p>}
            <h2>Les enseignements audio</h2>
            {collection.length ? (
              collection.map((r) => <RecordRow key={r.id} r={r} />)
            ) : (
              <div className="mj-empty">
                <h2>Collection en préparation</h2>
                <p>Les assises seront proposées après publication.</p>
              </div>
            )}
          </>
        )}
        {c && !missing && !recording && !teacher && village && (
          <>
            <img
              className="mj-village-image"
              src={art}
              alt="Illustration de la transmission orale"
              loading="lazy"
            />
            {village.description && <p>{village.description}</p>}
            <h2>Les professeurs</h2>
            {teachers.length ? (
              teachers.map((t) => (
                <Link
                  className="mj-row mj-row-main"
                  key={t.id}
                  to="/v3/majliss"
                  search={{ village: village.id, teacher: t.id }}
                >
                  <span className="mj-icon">
                    <UserRound />
                  </span>
                  <span className="mj-text">
                    <b>{t.display_name}</b>
                    <small>
                      {collection.filter((r) => r.teacher_id === t.id).length}{" "}
                      assise(s) audio
                    </small>
                  </span>
                  <ChevronRight />
                </Link>
              ))
            ) : (
              <div className="mj-empty">
                <h2>Collection en préparation</h2>
                <p>Aucun professeur publié pour le moment.</p>
              </div>
            )}
          </>
        )}
        {c && !missing && !recording && !teacher && !village && (
          <>
            {resume && last && (
              <section className="mj-resume">
                <div>
                  <small>Reprendre à {time(last.position_seconds)}</small>
                  <b>{resume.title}</b>
                  <small>
                    {
                      c.teachers.find((t) => t.id === resume.teacher_id)
                        ?.display_name
                    }
                  </small>
                </div>
                <Link
                  aria-label="Reprendre l’écoute"
                  to="/v3/majliss"
                  search={{ recording: resume.id }}
                  className="mj-play-link"
                >
                  <Play />
                </Link>
              </section>
            )}
            <div className="mj-tabs" aria-label="Bibliothèque Majliss">
              <button
                aria-pressed={tab === "villages"}
                onClick={() => setTab("villages")}
              >
                Villages
              </button>
              <button
                aria-pressed={tab === "favorites"}
                onClick={() => setTab("favorites")}
              >
                <Heart size={16} /> Favoris
              </button>
              <button
                aria-pressed={tab === "history"}
                onClick={() => setTab("history")}
              >
                <History size={16} /> Historique
              </button>
            </div>
            {tab === "villages" && (
              <section>
                <h2>Choisir un village</h2>
                {[...c.villages]
                  .sort(
                    (a, b) =>
                      Number(a.slug === "qa-majliss-l25") -
                      Number(b.slug === "qa-majliss-l25"),
                  )
                  .map((v) => (
                    <Link
                      key={v.id}
                      to="/v3/majliss"
                      search={{ village: v.id }}
                      className="mj-row mj-row-main"
                    >
                      <img src={art} alt="" loading="lazy" />
                      <span className="mj-text">
                        <b>{v.name}</b>
                        <small>
                          {c.links.filter((l) => l.village_id === v.id).length}{" "}
                          professeur(s) ·{" "}
                          {
                            c.recordings.filter((r) => r.village_id === v.id)
                              .length
                          }{" "}
                          audio(s)
                        </small>
                      </span>
                      <ChevronRight />
                    </Link>
                  ))}
                {!c.villages.length && (
                  <p>Les collections sont en préparation.</p>
                )}
              </section>
            )}
            {tab === "favorites" && (
              <section>
                <h2>Mes favoris</h2>
                {p.library.favorites
                  .map((id) => c.recordings.find((r) => r.id === id))
                  .filter((r): r is Recording => !!r)
                  .map((r) => (
                    <RecordRow key={r.id} r={r} />
                  ))}
                {!p.library.favorites.some((id) =>
                  c.recordings.some((r) => r.id === id),
                ) && <p>Ajoutez vos assises préférées avec le cœur.</p>}
              </section>
            )}
            {tab === "history" && (
              <section>
                <h2>Dernières écoutes</h2>
                {p.library.history
                  .map((x) => c.recordings.find((r) => r.id === x.recording_id))
                  .filter((r): r is Recording => !!r)
                  .map((r) => (
                    <RecordRow key={r.id} r={r} />
                  ))}
                {!p.library.history.some((x) =>
                  c.recordings.some((r) => r.id === x.recording_id),
                ) && <p>Vos écoutes apparaîtront ici.</p>}
              </section>
            )}
            <div className="mj-notice mj-scope">
              {p.identity?.kind === "profile" ? (
                <>Historique et favoris · {p.identity.name}</>
              ) : p.identity?.kind === "guest" ? (
                <>
                  Historique et favoris conservés sur cet appareil en mode
                  visiteur.{" "}
                  <button className="mj-textbutton" onClick={p.forgetGuest}>
                    Effacer
                  </button>
                </>
              ) : (
                <>Historique conservé pendant cette session.</>
              )}
            </div>
            <details className="mj-help">
              <summary>Écouter avec une connexion faible</summary>
              <p>
                Seul l’audio sélectionné est demandé au serveur. Vous pouvez
                mettre en pause et reprendre. Le mode hors connexion complet
                nécessite encore une autorisation de téléchargement des assises.
              </p>
              <button className="btn soft" onClick={() => void p.refresh()}>
                Actualiser le catalogue
              </button>
            </details>
          </>
        )}
      </div>
    </div>
  );
}
