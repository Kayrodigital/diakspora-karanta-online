import {
  ArrowLeft,
  ArrowRight,
  Bookmark,
  CheckCircle2,
  ChevronDown,
  ChevronRight,
  Circle,
  Lightbulb,
  NotebookPen,
  Pause,
  Play,
  RotateCcw,
  Volume2,
} from "lucide-react";
import { useEffect, useRef, useState } from "react";
import { course } from "./domain/lesson";
import { save, saved, useSaved } from "./platform/demo";
import { Notes, Row, Simple } from "./ui/Elements";
import { V3Link } from "./ui/Link";
export function Player({ idx }: { idx: number }) {
  const ref = useRef<HTMLAudioElement>(null),
    [play, setPlay] = useState(false),
    [time, setTime] = useState(0),
    [duration, len] = useState(0),
    [speed, rate] = useState(1),
    [error, fail] = useState(false);
  function toggle(reset = false) {
    const a = ref.current!;
    if (reset) a.currentTime = 0;
    if (!reset && !a.paused) a.pause();
    else a.play().catch(() => fail(true));
  }
  return (
    <>
      <div className="player" id="ecouter">
        <audio
          ref={ref}
          src={"/v3/media/" + idx + ".mp3"}
          onTimeUpdate={(e) => setTime(e.currentTarget.currentTime)}
          onLoadedMetadata={(e) => len(e.currentTarget.duration)}
          onPlay={() => setPlay(true)}
          onPause={() => setPlay(false)}
          onError={() => fail(true)}
        />
        <button
          id="listen"
          title="Voix de synthèse · Démonstration"
          aria-label={play ? "Pause" : "Écouter"}
          className="play"
          onClick={() => toggle()}
        >
          {play ? <Pause /> : <Play />}
        </button>
        <div className="sound">
          <div className="wave" aria-hidden>
            {Array.from({ length: 54 }, (_, i) => (
              <i
                key={i}
                style={{
                  height:
                    20 +
                    Math.abs(Math.sin(i * 12) * Math.cos(i * 0.32)) * 80 +
                    "%",
                  background: i / 54 < time / duration ? "#a16a17" : undefined,
                }}
              />
            ))}
          </div>
          <small>
            {clock(time)}　/　{clock(Math.ceil(duration))}
          </small>
          <button onClick={() => toggle(true)} aria-label="Réécouter">
            <RotateCcw />
            <span>Réécouter</span>
          </button>
        </div>
        <button
          aria-label={"Vitesse " + speed + " fois"}
          onClick={() => {
            const s = speed === 1 ? 0.75 : speed === 0.75 ? 1.25 : 1;
            ref.current!.playbackRate = s;
            rate(s);
          }}
        >
          {speed}×
        </button>
      </div>
      {error && (
        <p role="alert">
          Audio indisponible. La transcription reste accessible.
        </p>
      )}
    </>
  );
}
function Tools() {
  const [q, set] = useSaved("question");
  return (
    <div id="outils">
      {[
        "Mes notes",
        "Questions",
        "Sources et références",
        "Supports PDF",
        "Transcription",
      ].map((t, i) => (
        <details key={t}>
          <summary>
            <NotebookPen />
            {t}
            <ChevronDown />
          </summary>
          {
            [
              <Notes />,
              <label>
                Question personnelle, sans envoi
                <textarea value={q} onChange={(e) => set(e.target.value)} />
              </label>,
              <p>
                Exercice de démonstration de Karanta · Arabe littéraire. Voix de
                synthèse à titre d’essai.
              </p>,
              <button className="btn" onClick={() => window.print()}>
                Imprimer ou enregistrer en PDF
              </button>,
              <div>
                {course.resources.map((s, i) => (
                  <p key={i}>
                    <span lang="ar" dir="rtl">
                      {s}
                    </span>{" "}
                    — Le livre est {i ? "sur" : "dans"} le sac.
                  </p>
                ))}
              </div>,
            ][i]
          }
        </details>
      ))}
    </div>
  );
}
import { advanceAttempt, assess } from "./domain/progress";
export function Session() {
  const [idx, next] = useState<0 | 1>(
      saved("status") === "in_progress" && saved("step") === "1" ? 1 : 0,
    ),
    [ans, answer] = useState(-1),
    [hint, show] = useState(false),
    [size, resize] = useState(0),
    [marked, mark] = useSaved("bookmark"),
    [done, finish] = useState(false);
  useEffect(() => {
    if (saved("status") !== "completed") save("status", "in_progress");
  }, []);
  const good = assess(idx, ans);
  function advance() {
    document.querySelector("audio")?.pause();
    if (!good) return;
    const result = advanceAttempt({
      step: idx,
      status: saved("status") === "completed" ? "completed" : "in_progress",
    });
    save("status", result.status);
    save("step", String(result.step));
    if (idx === 1) finish(true);
    else next(result.step);
    answer(-1);
    show(false);
    window.scrollTo(0, 0);
  }
  if (done)
    return (
      <Simple title="Séance terminée" img="I03">
        <h2>Bravo, les deux phrases sont comprises !</h2>
        <p>
          Vous savez distinguer « dans » et « sur ». Cet entraînement est
          terminé. La validation pédagogique reste réservée au professeur.
        </p>
        <button
          className="btn"
          onClick={() => {
            next(0);
            finish(false);
          }}
        >
          Recommencer
        </button>
        <Row title="Retrouver ma progression" to="espace" />
      </Simple>
    );
  return (
    <div className="wrap layout">
      <aside>
        <small className="label">Mon parcours</small>
        <h3>{course.discipline}</h3>Chapitre 1　/　3 séances
        <progress max={2} value={idx + (good ? 1 : 0)} />
        {[course.chapter, "Le groupe nominal", "Les prépositions"].map(
          (t, i) => (
            <div key={i} className={"part " + (!i ? "selected" : "")}>
              <small className="label">Séance 0{i + 1}</small>
              {t}
              {i > 0 && <small>À venir</small>}
            </div>
          ),
        )}
        <V3Link className="btn soft" screen="accueil">
          <ArrowLeft />
          Retour à l’accueil
        </V3Link>
      </aside>
      <section className="lesson">
        <div className={"cover " + (idx ? "books" : "")}>
          <div className="mobile top">
            <button
              type="button"
              onClick={(e) => {
                e.preventDefault();
                document.getElementById("plan")?.scrollIntoView();
              }}
            >
              <ArrowLeft />
              Sommaire
            </button>
            <button
              aria-pressed={!!marked}
              aria-label="Enregistrer la séance"
              onClick={() => mark(marked ? "" : "oui")}
            >
              <Bookmark fill={marked ? "currentColor" : "none"} />
            </button>
          </div>
          <small className="label">Séance 01　 /　 Arabe</small>
          <h1>
            {idx ? "Une autre" : "Comprendre"}
            <br />
            <em>{idx ? "phrase" : "une phrase"}</em>
          </h1>
        </div>
        <div className="pad">
          <Player key={idx} idx={idx} />
          <div className="paper">
            <div className="line">
              <small className="label">Texte arabe</small>
              <button
                aria-label="Réduire le texte"
                disabled={size <= -1}
                onClick={() => resize(size - 1)}
              >
                A−
              </button>
              <button
                aria-label="Agrandir le texte"
                disabled={size >= 3}
                onClick={() => resize(size + 1)}
              >
                A+
              </button>
            </div>
            <div
              className="arabic"
              dir="rtl"
              lang="ar"
              style={{ fontSize: "calc(var(--arabic) + " + size * 6 + "px)" }}
            >
              {course.resources[idx]}
            </div>
            <span className="desktop">Lisez la phrase de droite à gauche.</span>
            <button className="mobile hint" onClick={() => show(!hint)}>
              <Lightbulb />
              {hint ? "Masquer" : "Voir"} un indice
              <ChevronDown />
            </button>
          </div>
          <div id="sens">
            <small className="label">À vous de jouer</small>
            <h2>{course.lesson}</h2>
            <div className="choices">
              {["Dans le sac", "Sur le sac"].map((t, i) => (
                <button
                  key={i}
                  className={ans === i ? (good ? "right" : "wrong") : ""}
                  aria-pressed={ans === i}
                  onClick={() => {
                    answer(i);
                    if (idx === i && idx === 1)
                      document.querySelector("audio")?.pause();
                  }}
                >
                  {ans === i ? <CheckCircle2 /> : <Circle />}
                  {t}
                </button>
              ))}
            </div>
            <div role="status">
              {hint && (
                <p>
                  Regardez le mot du milieu.{" "}
                  <span lang="ar" dir="rtl">
                    {idx ? "عَلَى" : "فِي"}
                  </span>{" "}
                  signifie « {idx ? "sur" : "dans"} ».
                </p>
              )}
              {ans !== -1 ? (
                <p className={good ? "right" : "wrong"}>
                  {good
                    ? "Exact ! Le livre est " +
                      (idx ? "sur" : "dans") +
                      " le sac."
                    : "Essayez encore. Repérez le mot entre le livre et le sac."}
                </p>
              ) : (
                <p className="desktop">
                  Choisissez une réponse pour voir la correction.
                </p>
              )}
            </div>
            {good ? (
              <button className="btn full" onClick={advance}>
                {idx ? "Terminer la séance" : "Essayer une autre phrase"}
                <ArrowRight />
              </button>
            ) : (
              <>
                <button
                  className="btn full desktop"
                  onClick={() => show(!hint)}
                >
                  <Lightbulb />
                  {hint ? "Masquer" : "Voir"} un indice
                </button>
                <button
                  className="mobile btn full"
                  onClick={() => document.getElementById("listen")?.click()}
                >
                  Écouter la phrase
                  <Volume2 />
                </button>
              </>
            )}
          </div>
          <Tools />
          <div id="plan">
            <Row title="Retour au catalogue" to="apprendre" />
            <small className="label">Sommaire de la séance</small>
            {["Écouter la phrase", "Comprendre le sens", "Mes outils"].map(
              (t, i) => (
                <button
                  key={t}
                  className="row"
                  onClick={() =>
                    document
                      .getElementById(["ecouter", "sens", "outils"][i])
                      ?.scrollIntoView()
                  }
                >
                  0{i + 1}　{t}
                  <ChevronRight />
                </button>
              ),
            )}
            <V3Link className="btn soft" screen="accueil">
              Retour à l’accueil
            </V3Link>
          </div>
        </div>
      </section>
      <aside>
        <small className="label">Carnet personnel</small>
        <h3>Mes notes</h3>
        <Notes />
        <small className="label">À retenir</small>
        <p>
          En arabe, cette phrase se construit sans le verbe « être » au présent.
        </p>
        <img src="/v3/media/I03.webp" alt="" />
      </aside>
    </div>
  );
}
const clock = (s: number) => "0:" + String(Math.floor(s || 0)).padStart(2, "0");
