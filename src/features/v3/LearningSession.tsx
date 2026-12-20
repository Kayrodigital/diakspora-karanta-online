import {CourseFile} from "./CourseFile"
import {akhdari} from "./platform/books"
import { Video } from "./Player";
import { Questions } from "./Questions";
import { Exercise } from "./Exercise";
import { journal, study, type Study } from "./platform/study";
import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";
import {
  loadProfileProgress,
  startSessionProgress,
  completeSessionProgress,
} from "@/features/learning/progress-data";
import { familyAccess, profileFor, type Family } from "./platform/access";
import { authClient, catalogClient, organizationId } from "./platform/client";
import type { Book, Chapter, Lesson, Session } from "./platform/catalogue";
import { V3Link } from "./ui/Link";

export const sequence = (b: Book) =>
  b.chapters.flatMap((c) => c.lessons.flatMap((l) => l.sessions));
export const statusLabel = {
  in_progress: "En cours",
  completed: "Terminée",
  validated: "Validée par le professeur",
};

async function personal(a: Family, lessonId: string, sessionId: string) {
  const profile = profileFor(a);
  const [progress, n] = await Promise.all([
    loadProfileProgress(profile.id, authClient),
    authClient
      .from("lesson_notes")
      .select("id,body,updated_at")
      .eq("organization_id", organizationId)
      .eq("lesson_id", lessonId)
      .eq("user_id", a.own.auth_user_id!)
      .maybeSingle(),
  ]);
  if (n.error) throw n.error;
  return {
    profile,
    progress: progress.find((p) => p.session_id === sessionId),
    note: n.data,
  };
}

function Tracker({
  a,
  lessonId,
  sessionId,
}: {
  a: Family;
  lessonId: string;
  sessionId: string;
}) {
  const [data, set] = useState<Awaited<ReturnType<typeof personal>>>(),
    [body, edit] = useState(""),
    [busy, lock] = useState(false),
    [message, notify] = useState("");
  useEffect(() => {
    let live = true;
    personal(a, lessonId, sessionId)
      .then((d) => {
        if (live) {
          set(d);
          edit(d.note?.body ?? "");
        }
      })
      .catch(() => {
        if (live)
          notify("Suivi indisponible. Rechargez la page pour réessayer.");
      });
    return () => {
      live = false;
    };
  }, [a, lessonId, sessionId]);
  if (!data) return <p role="status">{message || "Chargement du suivi…"}</p>;
  const { profile, progress, note } = data;
  async function save(kind: "note" | "progress") {
    if (!data || busy) return;
    lock(true);
    notify("");
    try {
      if (kind === "note") {
        const fields = { body, updated_at: new Date().toISOString() };
        const change = note
          ? authClient
              .from("lesson_notes")
              .update(fields)
              .eq("id", note.id)
              .eq("updated_at", note.updated_at)
          : authClient.from("lesson_notes").insert({
              ...fields,
              organization_id: organizationId,
              lesson_id: lessonId,
              user_id: a.own.auth_user_id!,
            });
        const r = await change.select("id,body,updated_at").single();
        if (r.error) throw r.error;
        set({ ...data, note: r.data });
        notify("Note enregistrée");
      } else {
        if (!progress)
          await startSessionProgress(
            { organizationId, profileId: profile.id, sessionId },
            authClient,
          );
        else if (progress.status === "in_progress")
          await completeSessionProgress(progress.id, authClient);
        const next = (await loadProfileProgress(profile.id, authClient)).find(
          (p) => p.session_id === sessionId,
        );
        if (!next) throw Error();
        set({ ...data, progress: next });
        notify("Progression enregistrée");
      }
    } catch {
      notify(
        "Enregistrement impossible. Copiez votre texte avant de recharger pour vérifier la dernière version.",
      );
    } finally {
      lock(false);
    }
  }
  return (
    <>
      <h2>Progression de {profile.preferred_name || profile.full_name}</h2>
      <p>{progress ? statusLabel[progress.status] : "Non commencée"}</p>
      {progress?.status === "completed" && (
        <p>
          Vous avez terminé cette séance. Seul un professeur habilité peut la
          valider.
        </p>
      )}
      {(!progress || progress.status === "in_progress") && (
        <button
          disabled={busy}
          className="btn full"
          onClick={() => save("progress")}
        >
          {progress ? "Terminer la séance" : "Commencer la séance"}
        </button>
      )}
      <label>
        Note privée de mon compte {profile.id !== a.own.id ? "parent" : ""}
        <textarea
          maxLength={10000}
          disabled={busy}
          value={body}
          onChange={(e) => {
            edit(e.target.value);
            notify("");
          }}
        />
      </label>
      <button
        className="btn soft"
        disabled={busy || body === (note?.body ?? "")}
        onClick={() => save("note")}
      >
        Enregistrer la note
      </button>
      <p role="status">
        {busy
          ? "Enregistrement…"
          : message ||
            (body !== (note?.body ?? "") ? "Note non enregistrée" : "")}
      </p>
      <Link
        className="row"
        to={a.roles.includes("parent") ? "/v3/parent" : "/v3/eleve"}
      >
        Mon suivi
      </Link>
    </>
  );
}

export function LearningSession({
  book,
  chapter,
  lesson,
  session,
}: {
  book: Book;
  chapter: Chapter;
  lesson: Lesson;
  session: Session;
}) {
  const list = sequence(book),
    i = list.findIndex((s) => s.id === session.id);
  const [a, set] = useState<Family | null>(),
    [files,setFiles]=useState<{path:string,title:string}[]>([]),
    [videos, show] = useState<{ id: string; resource: string }[]>(),
    [record, update] = useState<Study>(),
    [sync, warn] = useState(false),
    [failed, fail] = useState(false);
  useEffect(() => {
    let live = true;
    async function load() {
      const access = await familyAccess();
      if (!live) return;
      set(access);
      if (access) {
        const profile = profileFor(access).id;
        try {
          const recent = await journal(profile);
          if (!live) return;
          update(recent.find((x) => x.session_id === session.id));
          await study(profile, "open", session.id);
        } catch {
          if (live) warn(true);
        }
      }
      if (!live) return;
      const { data, error } = await (access ? authClient : catalogClient)
        .from("lesson_resources")
        .select("id,external_url,storage_path,title")
        .eq("organization_id", organizationId)
        .eq("session_id", session.id)
        .in("resource_type", ["youtube","video","audio","document"])
        .eq("status", "active")
        .eq("distribution_authorized", true)
        .is("correction_activity_id", null)
        .order("order_index");
      if (error) throw error;
      if(live)setFiles(data.flatMap(r=>r.storage_path?.startsWith("qa23/")?[{path:r.storage_path,title:r.title}]:[]))
      if (live)
        show(
          data.flatMap((r) => {
            const m = r.external_url?.match(
              /^https:\/\/(?:www\.youtube\.com\/watch\?v=|youtu\.be\/)([\w-]{11})(?:[?&].*)?$/,
            );
            return m ? [{ id: m[1], resource: r.id }] : [];
          }),
        );
    }
    load().catch(() => {
      if (live) fail(true);
    });
    const { data } = authClient.auth.onAuthStateChange((e) => {
      if (e === "SIGNED_OUT") {
        live = false;
        set(null);
        show([]);setFiles([]);
      }
    });
    return () => {
      live = false;
      data.subscription.unsubscribe();
    };
  }, [session.id]);
  return (
    <section className="sheet">
      <small className="label">
        Séance {i + 1} sur {list.length} · {chapter.title}
      </small>
      {lesson.title !== session.title && <h2>{lesson.title}</h2>}
      {session.summary && <p>{session.summary}</p>}
      {failed ? (
        <p role="alert">Ressources indisponibles. Rechargez la page.</p>
      ) : !videos ? (
        <p>Chargement…</p>
      ) : videos.length ? (
        videos.map(({ id, resource }) => (
          <Video
            key={resource}
            id={id}
            resource={resource}
            profile={a ? profileFor(a).id : undefined}
            start={record?.resource_id === resource ? record.seconds : 0}
            session={session.id}
            title={session.title}
          />
        ))
      ) : (
        null
      )}
      {files.map(f=><CourseFile key={f.path} {...f}/>)}
      {sync && <p role="alert">Reprise indisponible. Vérifiez la connexion.</p>}
      {a !== undefined && (book.id===akhdari?/^(0[1-9]|[1-4]\d|5[0-7]) —/.test(session.title):["29ef7720-b920-4e7e-a3ad-61bee1112768","31fe5d43-a524-4281-8b05-8ed232034c51"].includes(session.id)) && (
        <Exercise
          book={book.id}
          n={book.id===akhdari?Number(session.title.slice(0,2)):1}
          profile={a ? profileFor(a).id : undefined}
          id={session.id}
        />
      )}
      {a && <Questions profile={profileFor(a).id} id={session.id} />}
      {a ? (
        <Tracker a={a} sessionId={session.id} lessonId={lesson.id} />
      ) : (
        a === null && (
          <V3Link
            className="row"
            screen="connexion"
            onClick={() => sessionStorage.setItem("qa-return", session.id)}
          >
            Se connecter pour enregistrer mes notes et ma progression
          </V3Link>
        )
      )}
      {list[i + 1] && (
        <V3Link className="btn full" screen={"lecture/" + list[i + 1].id}>
          Séance suivante
        </V3Link>
      )}
      {i > 0 && (
        <V3Link className="row" screen={"lecture/" + list[i - 1].id}>
          Séance précédente
        </V3Link>
      )}
      <V3Link className="row" screen={"cours/" + book.id}>
        Toutes les séances
      </V3Link>
    </section>
  );
}
