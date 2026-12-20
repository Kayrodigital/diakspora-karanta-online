import React, { useEffect, useState } from "react";
import {
  ArrowLeft,
  ChevronRight,
  Play,
  BookOpen,
  Globe,
  RefreshCw,
  LockKeyhole,
  Clock,
  CheckCircle2,
} from "lucide-react";
import "./catalogue.css";

// Only the QA Data API and its public key. No credentials, profiles or media URLs are fetched.
const qaURL =
  "https://wtwrxxuqdvtfkkeimird.supabase.co/rest/v1/subjects?select=id,name,order_index,books!subject_id(id,title,description,level,chapters!book_id(id,title,order_index,lessons!chapter_id(id,title,order_index,sessions!lesson_id(id,title,order_index,duration_minutes,access_tier,summary,lesson_resources!session_id(id,title,order_index,resource_type)))))&organization_id=eq.889bf42c-6b84-480b-9cda-8a5b47046eee&status=eq.published&books.status=eq.published&books.chapters.status=eq.published&books.chapters.lessons.status=eq.published&books.chapters.lessons.sessions.status=eq.published&books.chapters.lessons.sessions.access_tier=eq.free&books.chapters.lessons.sessions.lesson_resources.status=eq.active&books.chapters.lessons.sessions.lesson_resources.access_tier=eq.free&books.chapters.lessons.sessions.lesson_resources.distribution_authorized=is.true&order=order_index.asc,id.asc";
const publishable = "sb_publishable_NuOnwzzJgfRknyw_k0xexQ_IZTjGfXQ";
type Node = { id: string; title: string; order_index: number };
type Session = Node & {
  summary: string | null;
  duration_minutes: number | null;
  access_tier: string;
  lesson_resources: (Node & { resource_type: string })[];
};
type Lesson = Node & { sessions: Session[] };
type Chapter = Node & { lessons: Lesson[] };
type Book = {
  id: string;
  title: string;
  description: string | null;
  level: string | null;
  chapters: Chapter[];
};
type Subject = { id: string; name: string; books: Book[] };
function order<T extends Node>(list: T[]) {
  return [...list].sort(
    (a, b) => a.order_index - b.order_index || a.id.localeCompare(b.id),
  );
}
let recent: Subject[] | undefined;
function useQA(active: boolean) {
  const [rows, set] = useState(recent),
    [state, status] = useState(recent ? "ready" : "loading"),
    [attempt, retry] = useState(0);
  useEffect(() => {
    if (!active || (!attempt && recent)) return;
    const controller = new AbortController();
    let alive = true;
    const timeout = setTimeout(() => controller.abort(), 20000);
    status("loading");
    async function read() {
      const response = await fetch(qaURL, {
        headers: { apikey: publishable },
        credentials: "omit",
        cache: "no-store",
        redirect: "error",
        referrerPolicy: "no-referrer",
        signal: controller.signal,
      });
      if (!response.ok) throw Error("catalogue");
      const subjects: Subject[] = await response.json();
      if (!Array.isArray(subjects)) throw Error("format");
      for (const d of subjects) {
        d.books.sort((a, b) => a.title.localeCompare(b.title, "fr"));
        for (const b of d.books) {
          b.chapters = order(b.chapters);
          for (const c of b.chapters) {
            c.lessons = order(c.lessons);
            for (const l of c.lessons) {
              l.sessions = order(
                l.sessions.filter((s) => s.access_tier === "free"),
              );
              for (const s of l.sessions)
                s.lesson_resources = order(s.lesson_resources);
            }
          }
        }
      }
      if (alive) {
        recent = subjects;
        set(subjects);
        status("ready");
      }
    }
    read()
      .catch(() => {
        if (alive) {
          recent = undefined;
          set(undefined);
          status("error");
        }
      })
      .finally(() => clearTimeout(timeout));
    return () => {
      alive = false;
      clearTimeout(timeout);
      controller.abort();
    };
  }, [attempt, active]);
  return { rows, state, refresh: () => retry((n) => n + 1) };
}
const filters = ["Tous", "En solo", "En classe"];
let filter = 0,
  scroll = 0;
export function clearCatalogue() {
  filter = 0;
  scroll = 0;
  recent = undefined;
}
function Card({
  to,
  title,
  detail,
  tag,
  img,
  glyph,
}: {
  to: string;
  title: string;
  detail: string;
  tag: string;
  img: string;
  glyph: string;
}) {
  return (
    <a
      className="courseCard"
      href={"#" + to}
      onClick={() => (scroll = window.scrollY)}
    >
      <img src={"media/" + img + ".webp"} alt="" />
      <span className="script" dir="rtl" lang="ar">
        {glyph}
      </span>
      <div>
        <small className="label">{tag}</small>
        <b>{title}</b>
        <small>{detail}</small>
      </div>
      <ChevronRight />
    </a>
  );
}
function Top({
  title,
  back = "apprendre",
  image = "I03",
  tag = "Apprendre  /  Catalogue",
  sub,
}: {
  title: string;
  back?: string;
  image?: string;
  tag?: string;
  sub?: string;
}) {
  return (
    <div className={"banner art" + image}>
      <div className="wrap">
        <a href={"#" + back}>
          <ArrowLeft />
          {back === "accueil"
            ? "Accueil"
            : back === "apprendre"
              ? "Catalogue"
              : "Retour au livre"}
        </a>
        <small className="label">{tag}</small>
        <h1>
          {back === "accueil" ? (
            <>
              <span className="mobile">Apprendre</span>
              <span className="desktop">{title}</span>
            </>
          ) : (
            title
          )}
        </h1>
        {sub && (
          <p>
            <span className="mobile">
              À votre rythme ou avec un professeur.
            </span>
            <span className="desktop">{sub}</span>
          </p>
        )}
      </div>
    </div>
  );
}
function FreeLesson() {
  return (
    <>
      <Top
        title="Comprendre une phrase"
        tag="Arabe  /  Découverte"
        image="I09"
      />
      <section className="sheet">
        <div className="badges">En solo　 |　 Débutant　 |　 Essai gratuit</div>
        <h2>Ce que vous allez apprendre</h2>
        <p>
          Repérez où se trouve un objet dans une phrase en arabe. Écoutez, lisez
          puis choisissez le bon sens.
        </p>
        <p className="fact">
          <BookOpen />
          Je sais déjà lire les lettres arabes.
        </p>
        <p className="fact">
          <Globe />
          Arabe vocalisé et explication en français.
        </p>
        <h2>Votre première séance</h2>
        <a className="row" href="#seance">
          <Play />
          <div>
            Comprendre une phrase<small>Audio · Lecture · Exercice</small>
          </div>
          <ChevronRight />
        </a>
        <a href="#seance" className="btn gold">
          <Play />
          Essayer une leçon
        </a>
      </section>
    </>
  );
}
function QASession({
  book,
  chapter,
  lesson,
  session,
  read,
  write,
}: {
  book: Book;
  chapter: Chapter;
  lesson: Lesson;
  session: Session;
  read: (k: string) => string;
  write: (k: string, v: string) => void;
}) {
  const key = "qa:" + session.id + ":";
  const [note, set] = useState(() => read(key + "note")),
    [seen, mark] = useState(() => read(key + "seen"));
  return (
    <>
      <Top title={session.title} back={"cours/" + book.id} tag={book.title} />
      <section className="sheet">
        <small className="label">Supabase QA · Accès visiteur</small>
        <p>
          {chapter.title} › {lesson.title}
        </p>
        {session.duration_minutes && (
          <p className="fact">
            <Clock />
            {session.duration_minutes} min
          </p>
        )}
        <h2>Présentation</h2>
        <p>{session.summary || "Le résumé sera disponible prochainement."}</p>
        <h2>Ressources</h2>
        {session.lesson_resources.length ? (
          session.lesson_resources.map((r) => (
            <p key={r.id}>
              {r.title} · {r.resource_type}
            </p>
          ))
        ) : (
          <p className="fact">
            <LockKeyhole />
            Aucune ressource accessible en visiteur pour cette séance.
          </p>
        )}
        <label>
          Mes notes sur cet appareil
          <textarea
            value={note}
            onChange={(e) => {
              set(e.target.value);
              write(key + "note", e.target.value);
            }}
          />
        </label>
        <button
          className="btn full"
          aria-pressed={!!seen}
          onClick={() => {
            const val = seen ? "" : "oui";
            write(key + "seen", val);
            mark(val);
            write("lastQA", val ? session.id : "");
          }}
        >
          <CheckCircle2 />
          {seen
            ? "Présentation lue · Annuler"
            : "Marquer la présentation comme lue"}
        </button>
        <p>Repère local uniquement. La séance reste à valider.</p>
        <a className="btn soft" href="#apprendre">
          Retour au catalogue
        </a>
      </section>
    </>
  );
}
export function Catalogue({
  page,
  read,
  write,
  profile,
}: {
  page: string;
  read: (k: string) => string;
  write: (k: string, v: string) => void;
  profile: string;
}) {
  const [mode, choose] = useState(filter),
    { rows, state, refresh } = useQA(page !== "decouverte");
  useEffect(() => {
    if (page === "apprendre" && scroll) {
      const id = requestAnimationFrame(() => window.scrollTo(0, scroll));
      return () => cancelAnimationFrame(id);
    }
  }, [page, rows]);
  const info = (
    <div className="qaInfo">
      <span role="status">
        {state === "error"
          ? "QA indisponible. Les essais restent utilisables."
          : state === "loading"
            ? "Chargement du catalogue QA…"
            : "Supabase QA · Lecture seule"}
      </span>
      <button
        aria-label="Actualiser le catalogue QA"
        disabled={state === "loading"}
        onClick={refresh}
      >
        <RefreshCw />
        {state === "error" ? "Réessayer" : ""}
      </button>
    </div>
  );
  if (page === "decouverte")
    return (
      <div className="catalog">
        <FreeLesson />
      </div>
    );
  if (page !== "apprendre") {
    for (const d of rows || [])
      for (const b of d.books) {
        if (page === "cours/" + b.id)
          return (
            <div className="catalog">
              <Top title={b.title} tag={d.name} />
              <section className="sheet">
                <small className="label">
                  Supabase QA · {b.level || "Découverte"}
                </small>
                <p>{b.description}</p>
                {b.chapters.length === 0 && (
                  <p>Les chapitres ne sont pas encore disponibles.</p>
                )}
                {b.chapters.map((c, i) => (
                  <section key={c.id}>
                    <small className="label">Chapitre {i + 1}</small>
                    <h2>{c.title}</h2>
                    {!c.lessons.length && <p>Aucune leçon publiée.</p>}
                    {c.lessons.map((l) => (
                      <div key={l.id}>
                        <h3>{l.title}</h3>
                        {!l.sessions.length && (
                          <p>Aucune séance en accès libre.</p>
                        )}
                        {l.sessions.map((s) => (
                          <a
                            key={s.id}
                            className="row"
                            href={"#lecture/" + s.id}
                          >
                            <BookOpen />
                            <div>
                              {s.title}
                              <small>
                                {read("qa:" + s.id + ":seen")
                                  ? "Présentation lue"
                                  : "Découvrir la séance"}
                                {s.duration_minutes
                                  ? " · " + s.duration_minutes + " min"
                                  : ""}
                              </small>
                            </div>
                            <ChevronRight />
                          </a>
                        ))}
                      </div>
                    ))}
                  </section>
                ))}
              </section>
            </div>
          );
        for (const c of b.chapters)
          for (const l of c.lessons)
            for (const s of l.sessions)
              if (page === "lecture/" + s.id)
                return (
                  <div className="catalog">
                    <QASession
                      read={read}
                      write={write}
                      book={b}
                      chapter={c}
                      lesson={l}
                      session={s}
                    />
                  </div>
                );
      }
    return (
      <div className="catalog">
        <Top title="Mon parcours" />
        <section className="sheet">
          {info}
          {state === "ready" && (
            <p>Ce contenu n’est pas accessible en visiteur.</p>
          )}
          <a className="btn" href="#apprendre">
            Retour au catalogue
          </a>
        </section>
      </div>
    );
  }
  return (
    <div className="catalog">
      <Top
        title="Explorer les cours"
        back="accueil"
        sub="Choisissez une discipline pour commencer."
      />
      <div className="wrap catalogGrid">
        <section className="list">
          <a
            href="#alphabet"
            className="start"
            onClick={() => (scroll = window.scrollY)}
          >
            <BookOpen />
            Commencer par les lettres
          </a>
          <div className="filters">
            {filters.map((t, i) => (
              <button
                key={t}
                aria-pressed={mode === i}
                onClick={() => {
                  filter = i;
                  scroll = 0;
                  choose(i);
                }}
              >
                {t}
              </button>
            ))}
          </div>
          <h2>
            {["Choisir un cours", "À votre rythme", "Avec un professeur"][mode]}
          </h2>
          {mode !== 2 ? (
            <>
              <Card
                to="decouverte"
                title="Comprendre une phrase"
                tag="Arabe / Découverte"
                detail={
                  read("status") === "completed"
                    ? "Terminée · Revoir"
                    : read("status")
                      ? "Reprendre · En solo"
                      : "Essai gratuit · En solo"
                }
                img="I09"
                glyph="فِي"
              />
              <div className="letters">
                <Card
                  to="alphabet"
                  title="Alphabet arabe"
                  detail="Initiation · Essai"
                  tag="Lecture"
                  img="I08"
                  glyph="ب"
                />
              </div>
              {mode === 0 && (
                <>
                  <Card
                    to="livre0"
                    title="An-Nahw Al-Wadih"
                    tag="Grammaire arabe"
                    detail="Imam Ba · À venir"
                    img="I03"
                    glyph="نَحْو"
                  />
                  <Card
                    to="livre1"
                    title="Mukhtasar Al-Akhdari"
                    tag="Fiqh malikite"
                    detail="En diakanké · À venir"
                    img="I15"
                    glyph="فِقْه"
                  />
                  <Card
                    to="livre2"
                    title="Tafsir du Coran"
                    tag="Tafsir"
                    detail="Lecture commentée · À venir"
                    img="I03"
                    glyph="تَفْسِير"
                  />
                </>
              )}
              {mode === 0 && (
                <div className="qaList">
                  <h3>Parcours de recette</h3>
                  {info}
                  {state === "ready" &&
                    rows?.flatMap((d) =>
                      d.books.map((b) => (
                        <Card
                          key={b.id}
                          to={"cours/" + b.id}
                          title={b.title}
                          tag={d.name}
                          detail={
                            b.chapters.length +
                            " chapitre" +
                            (b.chapters.length === 1 ? "" : "s") +
                            " · " +
                            (b.level || "Découverte")
                          }
                          img="I03"
                          glyph="ق"
                        />
                      )),
                    )}
                  {state === "ready" && !rows?.some((d) => d.books.length) && (
                    <p>Aucun livre publié pour le moment.</p>
                  )}
                </div>
              )}
            </>
          ) : (
            <>
              <Card
                to="classe"
                tag="Avec un professeur"
                title="Lecture arabe"
                detail="Sur inscription · À venir"
                img="I07"
                glyph="ق"
              />
              <Card
                to="tajwid"
                title="Tajwid"
                tag="Récitation"
                detail="Inscriptions à venir"
                img="I10"
                glyph="ت"
              />
              <p>Aucune classe privée n’est accessible en mode visiteur.</p>
            </>
          )}
          <a className="spaceLink" href="#espace">
            Mon espace · {profile}
            <ChevronRight />
          </a>
        </section>
        <section className="maj">
          <img src="media/I05.webp" alt="" />
          <div>
            <small className="label">En accès libre</small>
            <h2>Les assises</h2>
            <p>
              Découvrez les enseignements en diakanké, classés par village et
              par professeur.
            </p>
            <a href="#majliss" className="btn gold">
              <Play />
              Ouvrir Majliss
            </a>
          </div>
        </section>
      </div>
    </div>
  );
}
