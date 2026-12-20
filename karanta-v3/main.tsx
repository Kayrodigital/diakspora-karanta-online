import React, { useEffect, useRef, useState } from "react";
import { createRoot } from "react-dom/client";
import {
  House,
  BookOpen,
  Headphones,
  ShoppingBag,
  UserRound,
  Play,
  Pause,
  ArrowRight,
  ArrowLeft,
  ChevronRight,
  Bookmark,
  RotateCcw,
  Lightbulb,
  CheckCircle2,
  NotebookPen,
  ChevronDown,
  Volume2,
  Circle,
} from "lucide-react";
import "./theme.css";
import { Catalogue, clearCatalogue } from "./catalogue";
const profiles = ["Visiteur", "Aminata", "Moussa"];
let person = 0;
try {
  person = Math.max(
    0,
    profiles.indexOf(sessionStorage.getItem("karanta:qa:person") || ""),
  );
} catch {}
const scoped = (k: string) =>
  person ? "local-profile-" + person + ":" + k : k;
function changePerson(i: number) {
  person = i;
  clearCatalogue();
  try {
    sessionStorage.setItem("karanta:qa:person", profiles[i]);
  } catch {}
}
function isCatalogue(page: string) {
  return /^(apprendre|decouverte|cours\/[a-f0-9-]+|lecture\/[a-f0-9-]+)$/.test(
    page,
  );
}
const tabs = [
  ["accueil", "Accueil", House],
  ["apprendre", "Apprendre", BookOpen],
  ["majliss", "Majliss", Headphones],
  ["boutique", "Boutique", ShoppingBag],
  ["espace", "Mon espace", UserRound],
] as const;
const course = {
  discipline: "Arabe littéraire",
  method: "Comprendre une phrase",
  chapter: "La phrase simple",
  lesson: "Où est le livre ?",
  session: "Séance 01",
  resources: ["الْكِتَابُ فِي الْحَقِيبَةِ", "الْكِتَابُ عَلَى الْحَقِيبَةِ"],
};
const books = ["An-Nahw Al-Wadih", "Mukhtasar Al-Akhdari", "Tafsir du Coran"];
const labels = [
  "Grammaire arabe · Imam Ba",
  "Fiqh malikite · En diakanké",
  "Lecture commentée",
];
const memory: Record<string, string> = {};
function saved(k: string) {
  k = scoped(k);
  try {
    return localStorage.getItem("karanta:demo:v3:" + k) ?? memory[k] ?? "";
  } catch {
    return memory[k] ?? "";
  }
}
function save(k: string, v: string) {
  k = scoped(k);
  memory[k] = v;
  try {
    localStorage.setItem("karanta:demo:v3:" + k, v);
  } catch {
    /* session temporaire */
  }
}
function useSaved(k: string) {
  let [s, set] = useState(() => saved(k));
  useEffect(() => {
    const refresh = () => set(saved(k));
    window.addEventListener("karanta-" + k, refresh);
    return () => window.removeEventListener("karanta-" + k, refresh);
  }, [k]);
  return [
    s,
    (v: string) => {
      save(k, v);
      set(v);
      window.dispatchEvent(new Event("karanta-" + k));
    },
  ] as const;
}
function Nav({ page }: { page: string }) {
  return (
    <header
      className={page === "seance" || isCatalogue(page) ? "lessonHeader" : ""}
    >
      <div className="wrap bar">
        <a href="#accueil">
          <img className="logo" src="media/logo.webp" alt="Diakspora Karanta" />
        </a>
        <a className="profile" aria-label="Mon espace" href="#espace">
          <UserRound />
        </a>
        <nav aria-label="Navigation principale">
          {tabs.map(([k, t, I]) => (
            <a
              key={k}
              href={"#" + k}
              aria-current={
                (isCatalogue(page) ||
                page === "classe" ||
                page.startsWith("livre") ||
                page === "tajwid" ||
                page === "seance" ||
                page === "alphabet"
                  ? "apprendre"
                  : page) === k
                  ? "page"
                  : undefined
              }
            >
              <I />
              {t}
            </a>
          ))}
        </nav>
      </div>
    </header>
  );
}
function Row({
  title,
  sub,
  to,
  glyph,
}: {
  title: string;
  sub?: string;
  to: string;
  glyph?: string;
}) {
  return (
    <a className="row" href={"#" + to}>
      {glyph && (
        <span lang="ar" dir="rtl">
          {glyph}
        </span>
      )}
      <div>
        <b>{title}</b>
        <small>{sub}</small>
      </div>
      <ChevronRight />
    </a>
  );
}
function Home() {
  return (
    <>
      <section className="hero">
        <picture>
          <source media="(max-width:767px)" srcSet="media/I02.webp" />
          <source media="(max-width:1199px)" srcSet="media/R01.webp" />
          <img src="media/I01.webp" alt="" />
        </picture>
        <div className="wrap">
          <small className="label">
            Diakspora Karanta　 /　 Apprendre ensemble
          </small>
          <h1>
            Le savoir
            <br />
            <em>qui nous relie.</em>
          </h1>
          <p>
            Étudiez l’arabe, le Coran et les sciences islamiques à votre rythme
            ou avec un professeur.
          </p>
          <div className="actions">
            <a className="btn gold" href="#seance">
              <Play />
              Essayer une leçon
            </a>
            <a className="btn explore" href="#apprendre">
              <BookOpen />
              Explorer les cours
              <ArrowRight />
            </a>
          </div>
        </div>
      </section>
      <section className="wrap intro">
        <h2>Par où commencer ?</h2>
        <div className="cards">
          {[
            ["I08", "Alphabet arabe", "Je découvre les lettres", "alphabet"],
            ["I09", "Compréhension", "Je lis déjà en arabe", "decouverte"],
            ["I05", "Majliss", "J’écoute les assises", "majliss"],
          ].map(([img, t, d, k]) => (
            <a href={"#" + k} key={k}>
              <img src={"media/" + img + ".webp"} alt="" />
              <div>
                <h3>{t}</h3>
                {d}
                <ChevronRight />
              </div>
            </a>
          ))}
        </div>
        <div className="mobile">
          <Row
            glyph="ا ب"
            title="Je découvre les lettres"
            sub="Alphabet arabe"
            to="alphabet"
          />
          <Row
            glyph="ع"
            title="Je lis déjà, je veux comprendre"
            sub="Compréhension"
            to="decouverte"
          />
          <Row
            glyph="ت"
            title="Je veux améliorer ma récitation"
            sub="Tajwid"
            to="tajwid"
          />
        </div>
        <div className="more">
          <div>
            <small className="label">Apprendre</small>
            <h2>Les cours à découvrir</h2>
            {books.map((t, i) => (
              <Row
                key={t}
                title={t}
                sub={labels[i] + " · À venir"}
                to={"livre" + i}
              />
            ))}
          </div>
          <div>
            <h2>Solo ou en classe ?</h2>
            <p>
              Avancez seul avec les cours enregistrés ou rejoignez un groupe et
              retrouvez votre professeur en direct.
            </p>
            <Row
              title="Les voix de nos villages"
              sub="Découvrir le Majliss"
              to="majliss"
            />
            <Row title="Mon apprentissage" to="espace" />
          </div>
        </div>
      </section>
    </>
  );
}
const clock = (s: number) => "0:" + String(Math.floor(s || 0)).padStart(2, "0");
function Player({ idx }: { idx: number }) {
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
          src={"media/" + idx + ".mp3"}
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
function Notes() {
  const [note, set] = useSaved("notes");
  return (
    <label>
      Mon repère
      <textarea
        value={note}
        onChange={(e) => set(e.target.value)}
        placeholder="Je cherche le mot qui précise la position du livre."
      />
    </label>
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
function Session() {
  const [idx, next] = useState(
      saved("status") === "in_progress" ? Number(saved("step") === "1") : 0,
    ),
    [ans, answer] = useState(-1),
    [hint, show] = useState(false),
    [size, resize] = useState(0),
    [marked, mark] = useSaved("bookmark"),
    [done, finish] = useState(false);
  useEffect(() => {
    if (saved("status") !== "completed") save("status", "in_progress");
  }, []);
  const good = ans === idx;
  function advance() {
    document.querySelector("audio")?.pause();
    if (idx === 1) {
      save("status", "completed");
      save("step", "0");
      finish(true);
    } else {
      save("step", "1");
      next(1);
    }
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
        <a className="btn soft" href="#accueil">
          <ArrowLeft />
          Retour à l’accueil
        </a>
      </aside>
      <section className="lesson">
        <div className={"cover " + (idx ? "books" : "")}>
          <div className="mobile top">
            <a
              href="#plan"
              onClick={(e) => {
                e.preventDefault();
                document.getElementById("plan")?.scrollIntoView();
              }}
            >
              <ArrowLeft />
              Sommaire
            </a>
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
            <a className="btn soft" href="#accueil">
              Retour à l’accueil
            </a>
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
        <img src="media/I03.webp" alt="" />
      </aside>
    </div>
  );
}
function Simple({
  title,
  img,
  children,
}: {
  title: string;
  img: string;
  children: React.ReactNode;
}) {
  return (
    <div className="simple">
      <div
        className="cover"
        style={{
          backgroundImage:
            "linear-gradient(90deg,#0a3026 5%,#0a30268c 80%),url(media/" +
            img +
            ".webp)",
        }}
      >
        <a href="#accueil">
          <ArrowLeft />
          Accueil
        </a>
        <h1>{title}</h1>
      </div>
      <div className="inside">{children}</div>
    </div>
  );
}
function Other({ page }: { page: string }) {
  const [letter, set] = useState(""),
    [selected, selectProfile] = useState(person);
  if (page === "alphabet")
    return (
      <Simple title="Repérer le bâ’" img="I08">
        <div className="arabic" lang="ar">
          ب
        </div>
        <h2>Où est la même lettre ?</h2>
        <div className="choices">
          {["ت", "ب"].map((c) => (
            <button key={c} onClick={() => set(c)}>
              <span lang="ar">{c}</span>
            </button>
          ))}
        </div>
        <p role="status">
          {letter === "ب"
            ? "Bravo ! Un point en dessous."
            : letter
              ? "Cherchez un point sous la lettre."
              : "Observez la place des points."}
        </p>
        <Row title="Comprendre une phrase" to="decouverte" />
        <Row title="Retour au catalogue" to="apprendre" />
      </Simple>
    );
  if (page === "espace")
    return (
      <Simple title="Mon apprentissage" img="I08">
        <div key={selected}>
          <small className="label">Profils de démonstration</small>
          <div className="switch">
            {profiles.map((name, i) => (
              <button
                key={i}
                aria-pressed={i === selected}
                onClick={() => {
                  changePerson(i);
                  selectProfile(i);
                }}
              >
                {name}
              </button>
            ))}
          </div>
          <p className="localProfile">
            Les notes et les essais de {profiles[selected]} restent sur cet
            appareil. Ces profils fictifs sont accessibles à toute personne
            utilisant ce navigateur.
          </p>
          <Row title="Explorer les cours" to="apprendre" />
          {saved("lastQA") && (
            <Row
              title="Revoir la présentation QA"
              sub="Lecture repérée sur cet appareil"
              to={"lecture/" + saved("lastQA")}
            />
          )}
          <Row
            title={course.method}
            sub={
              saved("status") === "completed"
                ? "Terminée · En autonomie"
                : saved("status")
                  ? "Reprendre la séance"
                  : "Commencer"
            }
            to="seance"
          />
          {saved("bookmark") && <p>★ Séance ajoutée à vos favoris</p>}
          <Notes />
        </div>
      </Simple>
    );
  const book = Number(page.slice(-1));
  const [title, img, desc] =
    page === "classe"
      ? ["Lecture arabe", "I07", "Cours en groupe avec un professeur."]
      : page === "majliss"
        ? [
            "Majliss",
            "I05",
            "Retrouvez les assises de Kandialon et les enseignements des professeurs du village.",
          ]
        : page === "boutique"
          ? ["La librairie", "I13", books.join(" · ")]
          : page === "tajwid"
            ? ["Tajwid", "I10", "Améliorer ma récitation"]
            : [books[book], "I03", labels[book]];
  return (
    <Simple title={title} img={img}>
      <p>{desc}</p>
      <p>Ce parcours sera proposé dans une prochaine version de la maquette.</p>
      <Row title="Retour au catalogue" to="apprendre" />
      <Row title="Essayer la séance disponible" to="seance" />
    </Simple>
  );
}
const route = () => location.hash.slice(1) || "accueil";
function App() {
  const [page, set] = useState(route);
  useEffect(() => {
    const on = () => {
      set(route());
      window.scrollTo(0, 0);
    };
    window.addEventListener("hashchange", on);
    return () => window.removeEventListener("hashchange", on);
  }, []);
  useEffect(() => {
    document.querySelector("main")?.focus({ preventScroll: true });
    document.title =
      (document.querySelector("h1")?.innerText.replaceAll("\n", " ") ||
        "Accueil") + " · Karanta";
  }, [page]);
  return (
    <>
      <Nav page={page} />
      <main tabIndex={-1} key={page}>
        {isCatalogue(page) ? (
          <Catalogue
            page={page}
            profile={profiles[person]}
            read={saved}
            write={save}
          />
        ) : page === "seance" ? (
          <Session />
        ) : /^(classe|alphabet|majliss|boutique|livre[012]|tajwid|espace)$/.test(
            page,
          ) ? (
          <Other page={page} />
        ) : (
          <Home />
        )}
      </main>
      <footer>
        Karanta V3 · Catalogue QA · Progression locale
        {page === "seance" ? " · Voix de synthèse" : ""}
      </footer>
    </>
  );
}
createRoot(document.getElementById("root")!).render(<App />);
