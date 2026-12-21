import { Link } from "@tanstack/react-router";
import { live } from "./platform/releaseGuard";
import { LearningSession, sequence } from "./LearningSession";
import { nahou, akhdari, tajwid } from "./platform/books";
import {
  ArrowLeft,
  BookOpen,
  CheckCircle2,
  ChevronRight,
  Clock,
  Globe,
  LockKeyhole,
  Play,
  RefreshCw,
} from "lucide-react";
import { useEffect, useState } from "react";
import type { Book, Chapter, Lesson, Session } from "./platform/catalogue";
import { useQA } from "./platform/catalogue";
import { person, profiles, save, saved } from "./platform/demo";
import { V3Link } from "./ui/Link";
const filters = ["Tous", "En solo", "En classe"];
let filter = 0,
  scroll = 0;
export function clearCatalogue() {
  filter = 0;
  scroll = 0;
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
    <V3Link
      className="courseCard"
      screen={to}
      onClick={() => (scroll = window.scrollY)}
    >
      <img src={"/v3/media/" + img + ".webp"} alt="" />
      <span className="script" dir="rtl" lang="ar">
        {glyph}
      </span>
      <div>
        <small className="label">{tag}</small>
        <b>{title}</b>
        <small>{detail}</small>
      </div>
      <ChevronRight />
    </V3Link>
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
        <V3Link screen={back}>
          <ArrowLeft />
          {back === "accueil"
            ? "Accueil"
            : back === "apprendre"
              ? "Catalogue"
              : "Retour au livre"}
        </V3Link>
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
        <V3Link className="row" screen="seance">
          <Play />
          <div>
            Comprendre une phrase<small>Audio · Lecture · Exercice</small>
          </div>
          <ChevronRight />
        </V3Link>
        <V3Link screen="seance" className="btn gold">
          <Play />
          Essayer une leçon
        </V3Link>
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
        <small className="label">{live ? "Accès visiteur" : "Supabase QA · Accès visiteur"}</small>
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
        <V3Link className="btn soft" screen="apprendre">
          Retour au catalogue
        </V3Link>
      </section>
    </>
  );
}
export function Catalogue({
  page,
  read,
  write,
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
          ? (live ? "Catalogue indisponible. Réessayez." : "QA indisponible. Les essais restent utilisables.")
          : state === "loading"
            ? (live ? "Chargement du catalogue…" : "Chargement du catalogue QA…")
            : live ? "Catalogue à jour" : "Catalogue QA"}
      </span>
      <button
        aria-label="Actualiser le catalogue"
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
                  {live ? "" : "Supabase QA · "}{b.level || "Découverte"}
                </small>
                <p>{b.description}</p>
                {b.chapters.length === 0 && (
                  <p>Les chapitres ne sont pas encore disponibles.</p>
                )}
                {live && !sequence(b).length && (
                  <>
                    <p>Ce cours, ses textes et ses quiz se suivent dans l’espace élève de la classe.</p>
                    <Link className="btn full" to="/auth" search={{ portal: "family" }}>
                      Ouvrir l’espace élève
                    </Link>
                  </>
                )}
                {(live && !sequence(b).length ? [] : b.chapters).map((c, i) => (
                  <details
                    key={c.id}
                    open={i === 0}
                    style={{ paddingBlock: 12 }}
                  >
                    <summary style={{ cursor: "pointer" }}>
                      <small className="label">Chapitre {i + 1}</small>
                      <strong style={{ display: "block" }}>
                        {c.title} · {c.lessons.length} leçon
                        {c.lessons.length === 1 ? "" : "s"}
                      </strong>
                    </summary>
                    {!c.lessons.length && <p>Aucune leçon publiée.</p>}
                    {c.lessons.map((l) => (
                      <div key={l.id}>
                        {l.title !== l.sessions[0]?.title && <h3>{l.title}</h3>}
                        {!l.sessions.length && (
                          <p>Aucune séance en accès libre.</p>
                        )}
                        {l.sessions.map((s) => (
                          <V3Link
                            key={s.id}
                            className="row"
                            screen={"lecture/" + s.id}
                          >
                            <BookOpen />
                            <div>
                              {sequence(b).findIndex((x) => x.id === s.id) + 1}.{" "}
                              {s.title}
                              <small>
                                {read("qa:" + s.id + ":seen")
                                  ? "Présentation lue"
                                  : "Ouvrir la séance"}
                                {s.duration_minutes
                                  ? " · " + s.duration_minutes + " min"
                                  : ""}
                              </small>
                            </div>
                            <ChevronRight />
                          </V3Link>
                        ))}
                      </div>
                    ))}
                  </details>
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
                    {s.lesson_resources.length ||
                    [akhdari, nahou, tajwid].includes(b.id) ? (
                      <>
                        <Top
                          title={s.title}
                          back={"cours/" + b.id}
                          tag={b.title}
                        />
                        <LearningSession
                          key={s.id}
                          book={b}
                          lesson={l}
                          chapter={c}
                          session={s}
                        />
                      </>
                    ) : (
                      <QASession
                        read={read}
                        write={write}
                        book={b}
                        chapter={c}
                        lesson={l}
                        session={s}
                      />
                    )}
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
          <V3Link className="btn" screen="apprendre">
            Retour au catalogue
          </V3Link>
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
          <V3Link
            screen="alphabet"
            className="start"
            onClick={() => (scroll = window.scrollY)}
          >
            <BookOpen />
            Commencer par les lettres
          </V3Link>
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
              {info}
              {rows?.flatMap((d) =>
                d.books.map((b) => {
                  const n = sequence(b).length;
                  return (
                    <Card
                      key={b.id}
                      to={"cours/" + b.id}
                      title={b.title}
                      tag={d.name}
                      detail={live && !n ? "Réservé aux élèves de la classe" :
                        n +
                        " séance" +
                        (n === 1 ? "" : "s") +
                        (b.id === akhdari ? " · En diakanké" : "") +
                        (sequence(b).some((x) => x.lesson_resources.length)
                          ? " · Gratuit"
                          : live ? " · À venir" : " · Recette")
                      }
                      img={
                        b.id === akhdari
                          ? "I15"
                          : b.id === tajwid
                            ? "I10"
                            : "I03"
                      }
                      glyph={
                        b.id === akhdari ? "فِقْه" : b.id === nahou ? "نَحْو" : "ت"
                      }
                    />
                  );
                }),
              )}
              <h2>Essais et découvertes</h2>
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
                    to="livre2"
                    title="Tafsir du Coran"
                    tag="Tafsir"
                    detail="Lecture commentée · À venir"
                    img="I03"
                    glyph="تَفْسِير"
                  />
                </>
              )}
            </>
          ) : (
            <>
              <Card
                to="classe"
                tag="Avec un professeur"
                title="Mes classes"
                detail="Planning, inscription et devoirs"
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
          <V3Link className="spaceLink" screen="espace">
            Mon espace
            <ChevronRight />
          </V3Link>
        </section>
        <section className="maj">
          <img src="/v3/media/I05.webp" alt="" />
          <div>
            <small className="label">En accès libre</small>
            <h2>Les assises</h2>
            <p>
              Découvrez les enseignements en diakanké, classés par village et
              par professeur.
            </p>
            <V3Link screen="majliss" className="btn gold">
              <Play />
              Ouvrir Majliss
            </V3Link>
          </div>
        </section>
      </div>
    </div>
  );
}
export function CataloguePage({ page }: { page: string }) {
  return (
    <Catalogue
      page={page}
      profile={profiles[person]}
      read={saved}
      write={save}
    />
  );
}

