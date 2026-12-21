import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";
import {
  CalendarDays,
  Users,
  ChartNoAxesColumn,
  RefreshCw,
} from "lucide-react";
import { authClient } from "./platform/client";
import { familyAccess, profileFor } from "./platform/access";
import {
  classCall,
  calendar,
  type Board,
  type Group,
  type Meeting,
  type Act,
  type Params,
  type Roll,
} from "./platform/classes";
import { CourseChoice } from "./CourseChoice";
import { ShareLive } from "./ShareLive";
import { directId, directTarget } from "./platform/liveLinks";
import { LiveScheduleForm } from "./LiveScheduleForm";
import { Listen, Voice } from "./Voice";
import "./team.css";
import "./classes.css";

const labels: Record<string, string> = {
  present: "Présent",
  late: "Retard",
  excused_absence: "Absence excusée",
  unexcused_absence: "Absent",
  excused: "Excusé",
  not_required: "Facultatif",
};
const when = (date: string) =>
  new Date(date).toLocaleString("fr-FR", {
    weekday: "long",
    day: "numeric",
    month: "long",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
const fields = (form: HTMLFormElement) =>
  Object.fromEntries(new FormData(form));

function People({ board, g, act }: { board: Board; g: Group; act: Act }) {
  const options = board.pool.filter(
    (p) => !g.members.some((m) => m.id === p.id),
  );
  const edit = board.teacher && !g.pilot && g.active;
  return (
    <>
      {edit && (
        <section className="desk">
          <small className="label">Code d’inscription privé</small>
          <h2>{g.code}</h2>
          <p>
            Transmettez ce code à la famille. Vous confirmez ensuite la demande.
          </p>
          <details>
            <summary>Renouveler le code</summary>
            <button className="btn soft" onClick={() => act("rotate")}>
              Invalider le code actuel
            </button>
          </details>
          {g.requests.map((m) => (
            <div key={m.id}>
              <h3>{m.name}</h3>
              <div className="moves">
                <button
                  className="btn"
                  onClick={() => act("admit", { learner: m.id })}
                >
                  Accepter
                </button>
                <button
                  className="btn soft"
                  onClick={() => act("reject", { learner: m.id })}
                >
                  Refuser
                </button>
              </div>
            </div>
          ))}
          {!!options.length && (
            <form
              onSubmit={(e) => {
                e.preventDefault();
                void act("admit", fields(e.currentTarget));
              }}
            >
              <label>
                Élève déjà suivi
                <select name="learner" required defaultValue="">
                  <option value="" disabled>
                    Choisir un élève
                  </option>
                  {options.map((x) => (
                    <option key={x.id} value={x.id}>
                      {x.name}
                    </option>
                  ))}
                </select>
              </label>
              <button className="btn full">Ajouter à la classe</button>
            </form>
          )}
        </section>
      )}
      <section className="desk">
        <h3>
          {g.members.length} élève{g.members.length !== 1 ? "s" : ""}
        </h3>
        {g.members.map((m) => (
          <div key={m.id}>
            {edit ? (
              <details>
                <summary>{m.name}</summary>
                <button onClick={() => act("remove", { learner: m.id })}>
                  Suspendre son accès à cette classe
                </button>
              </details>
            ) : (
              <p>{m.name}</p>
            )}
          </div>
        ))}
        {g.pilot && <p>La liste de la classe pilote est protégée.</p>}
      </section>
      {board.teacher && !g.pilot && (
        <details className="desk">
          <summary>Gérer la classe</summary>
          {g.active && (
            <form
              onSubmit={(e) => {
                e.preventDefault();
                void act("rename", fields(e.currentTarget));
              }}
            >
              <label>
                Nom
                <input
                  name="title"
                  defaultValue={g.name}
                  minLength={2}
                  required
                  maxLength={100}
                />
              </label>
              <button className="btn soft">Renommer</button>
            </form>
          )}
          <button
            className="row"
            onClick={() => act(g.active ? "archive" : "restore")}
          >
            {g.active ? "Archiver cette classe" : "Réactiver la classe"}
          </button>
        </details>
      )}
    </>
  );
}

function Stats({ g, teacher }: { g: Group; teacher: boolean }) {
  const past = g.lessons.filter((s) => s.status === "completed");
  function stats(rows: Roll[]) {
    const marked = rows.filter((r) => r.status && r.status !== "not_required");
    const present = marked.filter((r) =>
      ["late", "present"].includes(r.status!),
    ).length;
    const tasks = rows.flatMap((r) => r.work);
    return (
      <>
        <p>
          {present} présence{present !== 1 ? "s" : ""} sur {marked.length}{" "}
          appels renseignés
        </p>
        {marked.length > 0 && <progress value={present} max={marked.length} />}
        <p>
          {tasks.length} envoi{tasks.length !== 1 ? "s" : ""} audio ·{" "}
          {tasks.filter((t) => t.reply).length} corrigé
          {tasks.filter((t) => t.reply).length !== 1 ? "s" : ""}
        </p>
      </>
    );
  }
  const rows = g.lessons
    .filter((s) => s.status !== "cancelled")
    .flatMap((s) => s.roll);
  return (
    <>
      {teacher && (
        <section className="desk">
          <h3>Bilan de classe</h3>
          <small>
            {past.length} séances clôturées · {g.members.length} élèves actifs
          </small>
          {stats(rows)}
        </section>
      )}
      {g.members.map((m) => (
        <section className="desk" key={m.id}>
          <h3>{m.name}</h3>
          {stats(rows.filter((r) => r.learner === m.id))}
          {past.map((s) => {
            const r = s.roll.find((x) => x.learner === m.id);
            return (
              <p key={s.id}>
                {s.title} · {labels[r?.status || ""] || "Appel non renseigné"}
              </p>
            );
          })}
        </section>
      ))}
    </>
  );
}

function Session({
  s,
  g,
  act,
  teacher,
  now,
}: {
  s: Meeting;
  g: Group;
  act: Act;
  teacher: boolean;
  now: number;
}) {
  const upcoming = ["scheduled", "rescheduled", "live"].includes(s.status),
    start = Date.parse(s.start),
    end = Date.parse(s.end);
  const open = upcoming && now >= start - 900000 && now < end,
    editable = teacher && g.active;
  const run: Act = (op, p) => act(op, { lesson: s.id, ...p });
  return (
    <article className="desk">
      <small className="label">
        {s.status === "cancelled"
          ? "Annulée"
          : s.status === "completed"
            ? "Terminée"
            : open
              ? "Salle ouverte"
              : end < now
                ? "Cours passé"
                : s.status === "rescheduled"
                  ? "Horaire modifié"
                  : "À venir"}
      </small>
      <h3>{s.title}</h3>
      <p>
        {when(s.start)} –{" "}
        {new Date(s.end).toLocaleTimeString("fr-FR", {
          hour: "2-digit",
          minute: "2-digit",
        })}
      </p>
      {s.status !== "cancelled" && (
        <>
          {upcoming && end > now && (
            <>
              {!s.directAllowed && s.hasLink ? (
                <p>
                  Pour les mineurs ou en l’absence d’âge vérifié, le direct
                  externe reste fermé. Contactez votre professeur.
                </p>
              ) : open && s.hasLink ? (
                <>
                  <p>Entrez avec le micro coupé.</p>
                  <button className="btn gold full" onClick={() => run("join")}>
                    {teacher ? "Ouvrir la salle du direct" : "Rejoindre la classe"}
                  </button>
                </>
              ) : (
                <p>
                  {s.hasLink
                    ? "Accès à la salle 15 minutes avant le cours."
                    : "Lien de salle à venir."}
                </p>
              )}
              <ShareLive s={s} g={g} teacher={teacher} now={now}/>
              {start > now && (
                <>
                  <button className="btn soft" onClick={() => calendar(s)}>
                    Ajouter au calendrier
                  </button>
                  <small>
                    Import ponctuel avec rappel 15 minutes avant. En cas de report,
                    remplacez l’ancien événement.
                  </small>
                </>
              )}
              {!teacher && (
                <button
                  className="row"
                  onClick={() => run(s.roll[0]?.absence ? "undo" : "absent")}
                >
                  {s.roll[0]?.absence
                    ? "Annuler mon signalement"
                    : "Signaler une absence"}
                </button>
              )}
            </>
          )}
          {editable && upcoming && (
            <>
              <LiveScheduleForm key={s.start} session={s} act={act} />
              {s.series && start>now && <details>
                <summary>Arrêter la série à partir de cette date</summary>
                <p>Cette séance et toutes les suivantes seront annulées. Les séances passées sont conservées.</p>
                <button className="btn soft" onClick={()=>run("stop_series")}>Confirmer l’arrêt de la série</button>
              </details>}
              {now >= start && (
                <button className="btn full" onClick={() => run("finish")}>
                  Clôturer le cours
                </button>
              )}
              <details>
                <summary>Annuler cette séance</summary>
                <button className="btn soft" onClick={() => run("cancel")}>
                  Confirmer l’annulation
                </button>
              </details>
            </>
          )}
          {s.replay && (
            <a
              className="btn full"
              target="_blank"
              rel="noopener noreferrer"
              href={s.replay}
            >
              Voir le replay
            </a>
          )}
          {!editable && s.status === "completed" && !s.directAllowed && (
            <small>
              Les replays externes sont réservés aux profils majeurs dont l’âge
              est renseigné.
            </small>
          )}
          {editable && s.status === "completed" && (
            <details>
              <summary>Gérer le replay</summary>
              <form
                onSubmit={async (e) => {
                  e.preventDefault();
                  const f = e.currentTarget;
                  if (
                    await run("replay", { link: fields(f).link, rights: true })
                  )
                    f.reset();
                }}
              >
                <label>
                  Lien YouTube, Vimeo, Drive ou Zoom
                  <input name="link" type="url" required />
                </label>
                <label className="check">
                  <input type="checkbox" required />
                  La diffusion et les droits des participants ont été vérifiés.
                </label>
                <button className="btn full">Partager avec la classe</button>
              </form>
              {s.replay && (
                <button
                  className="row"
                  onClick={() => run("replay", { link: "" })}
                >
                  Retirer le replay
                </button>
              )}
            </details>
          )}
          {s.task && (
            <p className="task24">
              <b>Devoir audio</b>
              <br />
              {s.task}
            </p>
          )}
          {s.roll.map((r) => (
            <details key={r.learner} className="unit" open={!teacher}>
              <summary>
                {g.members.find((m) => m.id === r.learner)?.name} ·{" "}
                {r.absence ? "Absence signalée · " : ""}
                {labels[r.status || ""] || "Appel en attente"}
                {r.work.some((w) => !w.reply) ? " · À corriger" : ""}
              </summary>
              {editable && now >= start - 900000 && (
                <label>
                  Présence
                  <select
                    value={r.status || ""}
                    onChange={(e) =>
                      run("attendance", {
                        learner: r.learner,
                        status: e.target.value,
                      })
                    }
                  >
                    <option disabled value="">
                      Faire l’appel
                    </option>
                    {Object.entries(labels)
                      .slice(0, 4)
                      .map(([v, label]) => (
                        <option key={v} value={v}>
                          {label}
                        </option>
                      ))}
                  </select>
                </label>
              )}
              {r.work.map((w) => (
                <div key={w.id} className="attempt24">
                  <small>{when(w.date)}</small>
                  <Listen path={w.path} label="Écouter le devoir" />
                  {w.reply ? (
                    <Listen path={w.reply} label="Écouter la correction" />
                  ) : editable ? (
                    <Voice
                      lesson={s.id}
                      learner={r.learner}
                      attempt={w.id}
                      act={act}
                    />
                  ) : (
                    <p>Devoir reçu · En attente de correction</p>
                  )}
                </div>
              ))}
              {s.task && !teacher && g.active && (
                <Voice learner={r.learner} lesson={s.id} act={act} />
              )}
            </details>
          ))}
        </>
      )}
    </article>
  );
}

export function Classes() {
  const [board, set] = useState<Board>(),
    [id, select] = useState(""),
    [tab, show] = useState(0),
    [busy, lock] = useState(false),
    [error, fail] = useState(""),
    [msg, notify] = useState(""),
    [now, tick] = useState(Date.now),
    [profile, choose] = useState<string>(),
    [guest, visit] = useState(false);
  const [planner,plan]=useState(false);
  const [focus,focusSeries]=useState("");
  const groups=board?.groups.filter(x=>x.active)??[];
  const g = board?.groups.find((x) => x.id === id);
  useEffect(() => {
    let alive = true;
    const timer = setInterval(() => tick(Date.now()), 30000);
    const { data } = authClient.auth.onAuthStateChange((e) => {
      if (e === "SIGNED_OUT") {
        alive = false;
        set(undefined);
        visit(true);
      }
    });
    async function load() {
      const requested=directTarget(location.hash);
      const session = await authClient.auth.getSession();
      if (!alive) return;
      if (!session.data.session) {
        visit(true);
        return;
      }
      const a = await familyAccess();
      const selected = a ? profileFor(a) : undefined;
      const profile =
        selected && (!a?.roles.includes("parent") || selected.id !== a.own.id)
          ? selected.id
          : undefined;
      if (a?.roles.includes("parent") && !profile && a.profiles.length > 2) {
        if (alive)
          fail(
            "Sélectionnez un enfant dans Mon espace avant de consulter ses classes.",
          );
        return;
      }
      const next = await classCall("list", { profile });
      if (alive) {
        const saved=sessionStorage.getItem("karanta:pending-direct");
        const direct=requested || (saved ? directTarget(saved) : undefined);
        sessionStorage.removeItem("karanta:pending-direct");
        if(direct){
          const group=next.groups.find(x=>x.active&&x.lessons.some(s=>directId(s)===direct));
          if(group){select(group.id);focusSeries(direct)}
          else fail("Ce lien ne correspond à aucune classe active de ce profil. Vérifiez votre inscription ou changez de profil.");
        } else if(location.hash==="#planifier"&&next.teacher)plan(true);
        choose(profile);
        set(next);
      }
    }
    load().catch(() => {
      if (alive)
        fail(
          "Classe indisponible. Vérifiez le profil élève ou professeur sélectionné dans Mon espace.",
        );
    });
    return () => {
      alive = false;
      clearInterval(timer);
      data.subscription.unsubscribe();
    };
  }, []);
  async function act(op: string, p: Params = {}) {
    if (busy) return false;
    lock(true);
    fail("");
    notify("");
    let saved = false;
    try {
      if (op !== "list") {
        const result = await classCall<{ id?: string; link?: string }>(op, {
          ...(id ? {group:id}:{}),
          profile,
          ...p,
        });
        if (op === "join") {
          if (
            !result.link ||
            !/^https:\/\/(meet\.google\.com|(?:[a-z0-9-]+\.)?zoom\.us|teams\.microsoft\.com)\//.test(
              result.link,
            )
          ) {
            throw Error("Salle indisponible");
          }
          window.location.assign(result.link);
          return true;
        }
        saved = true;
        if(op==="plan" && result.id){
          select(String(p.group || id));
          focusSeries((result as {series?:string}).series || result.id);
          show(0);plan(false);window.scrollTo(0,0);
        }
        if (op === "create" && result.id) {
          plan(false);
          select(result.id);
          show(0);
        }
      }
      set(await classCall("list", { profile }));
      tick(Date.now());
      notify(
        op === "list"
          ? "Planning actualisé"
          : op==="plan" ? "Cours programmé. Copiez le lien ci-dessous pour votre classe."
          : op==="stop_series" ? "La série est arrêtée à partir de cette date."
          : op==="edit_series" ? "Les prochaines séances ont été modifiées."
          : op === "request"
            ? "Demande envoyée au professeur"
            : op === "reply"
              ? "Correction enregistrée"
              : op === "send"
                ? "Devoir reçu"
                : "Modification enregistrée",
      );
      return true;
    } catch (e) {
      const message = e instanceof Error ? e.message : "";
      fail(
        saved
          ? "Enregistrement confirmé. Actualisez le planning."
          : op === "request"
            ? "Vérifiez le code et vos inscriptions."
            : /^(Ce professeur|Ce créneau|Nom de classe|Cette classe|Clôturez|Créneau|Lien |Audio |Correction |Action |Inscription |Classe |Élève |Report |Cours |Salle |Accès direct )/.test(
                  message,
                )
              ? message
              : op==="create"?"Classe non créée. Vérifiez son nom et choisissez un cours qui vous est attribué."
              : ["plan","edit_series","stop_series","schedule","reschedule"].includes(op)
                ? "Planning non modifié. Vérifiez la classe, le lien et la disponibilité du créneau pour chaque date."
                : "Action indisponible. Actualisez le planning ou vérifiez votre inscription.",
      );
      return saved;
    } finally {
      lock(false);
    }
  }
  const near = board?.groups
    .flatMap((c) =>
      c.lessons
        .filter(
          (s) =>
            ["scheduled", "rescheduled", "live"].includes(s.status) &&
            Date.parse(s.end) > now &&
            Date.parse(s.start) - now <= 86400000,
        )
        .map((s) => ({ c, s })),
    )
    .sort((a, b) => Date.parse(a.s.start) - Date.parse(b.s.start))[0];
  const enter = (key: string) => {
    focusSeries("");plan(false);
    if(location.hash)history.replaceState(history.state,"",location.pathname+location.search);
    select(key);
    show(0);
    fail("");
    notify("");
    window.scrollTo(0, 0);
  };
  return (
    <div className="team classes24">
      <div className="teamHead">
        <div>
          <small className="label">En classe · QA</small>
          <h1>{g?.name || "Mes classes"}</h1>
          {g ? (
            <button onClick={() => enter("")}>← Mes classes</button>
          ) : (
            <Link to={board?.teacher ? "/v3/equipe" : "/v3/espace"}>
              ← Mon espace
            </Link>
          )}
        </div>
      </div>
      <div className="teamBody">
        {guest ? (
          <section className="desk">
            <h2>Retrouver ma classe</h2>
            <p>
              Connectez-vous pour consulter le planning ou saisir le code de
              votre professeur.
            </p>
            <Link
              className="btn full"
              to="/v3/connexion"
              onClick={() => {
                if(directTarget(location.hash)) sessionStorage.setItem("karanta:pending-direct",location.hash);
                sessionStorage.setItem("qa-return", "classe")
              }}
            >
              Se connecter
            </Link>
          </section>
        ) : (
          <>
            <div className="feedback24" role="status">
              {busy ? "Synchronisation…" : error || msg}
            </div>
            {error && (
              <button className="btn soft" onClick={() => location.reload()}>
                Recharger
              </button>
            )}
            {!board ? (
              !error && <p>Chargement des classes…</p>
            ) : (
              <fieldset disabled={busy}>
                <div className="tools">
                  <small>
                    Heure locale ·{" "}
                    {Intl.DateTimeFormat().resolvedOptions().timeZone}
                  </small>
                  <button
                    aria-label="Actualiser le planning"
                    onClick={() => act("list")}
                  >
                    <RefreshCw />
                  </button>
                </div>
                {!g ? (
                  <>
                    {board.teacher&&<>
                      <CourseChoice mode="live" open={()=>plan(true)}/>
                      {planner&&(groups.length?<LiveScheduleForm groups={groups} act={act}/>:<p>Créez d’abord votre classe ci-dessous. Vous pourrez ensuite y programmer le direct.</p>)}
                    </>}
                    {near && !planner && (
                      <button
                        className="desk bookBtn reminder24"
                        onClick={() => enter(near.c.id)}
                      >
                        <small>Prochain cours · {near.c.name}</small>
                        <h3>{near.s.title}</h3>
                        {when(near.s.start)} →
                      </button>
                    )}
                    {board.teacher ? (
                      <details className="desk" open={planner&&!groups.length||undefined}>
                        <summary>Créer une classe privée</summary>
                        <form
                          onSubmit={(e) => {
                            e.preventDefault();
                            void act("create", fields(e.currentTarget));
                          }}
                        >
                          <label>
                            Nom de la classe
                            <input
                              name="title"
                              placeholder="Ex. Lecture du samedi"
                              maxLength={100}
                              minLength={2}
                              required
                            />
                          </label>
                          <label>
                            Cours enseigné
                            <select name="course" required defaultValue="">
                              <option value="" disabled>
                                Choisir le cours
                              </option>
                              {board.courses.map((course) => (
                                <option key={course.id} value={course.id}>
                                  {course.name}
                                </option>
                              ))}
                            </select>
                          </label>
                          {!board.courses.length && (
                            <p>
                              Demandez au responsable pédagogique de vous
                              attribuer un cours.
                            </p>
                          )}
                          <button
                            className="btn full"
                            disabled={!board.courses.length}
                          >
                            Créer la classe
                          </button>
                        </form>
                      </details>
                    ) : (
                      <section className="desk">
                        <form
                          onSubmit={async (e) => {
                            e.preventDefault();
                            const f = e.currentTarget;
                            if (await act("request", fields(f))) f.reset();
                          }}
                        >
                          <label>
                            Code du professeur
                            <input
                              name="code"
                              autoCapitalize="characters"
                              maxLength={12}
                              minLength={12}
                              required
                            />
                          </label>
                          <button className="btn full">
                            Demander mon inscription
                          </button>
                        </form>
                        {board.pending.map((n, i) => (
                          <p key={i}>{n} · En attente de confirmation</p>
                        ))}
                      </section>
                    )}
                    {board.groups.map((c) => (
                      <button
                        key={c.id}
                        className="desk bookBtn"
                        onClick={() => enter(c.id)}
                      >
                        <small className="label">
                          {c.active ? "Classe privée" : "Archivée"} ·{" "}
                          {board.teacher
                            ? c.members.length +
                              (c.members.length > 1 ? " élèves" : " élève")
                            : c.members[0]?.name}
                        </small>
                        <h3>{c.name}</h3>
                        <span>
                          {c.requests.length
                            ? c.requests.length +
                              (c.requests.length > 1
                                ? " demandes · "
                                : " demande · ")
                            : ""}
                          {c.lessons.length} séance
                          {c.lessons.length > 1 ? "s" : ""} · Ouvrir →
                        </span>
                      </button>
                    ))}
                  </>
                ) : (
                  <>
                    {focus&&tab===0&&<>
                      <button className="btn soft" onClick={()=>enter(g.id)}>Voir tout le planning de la classe</button>
                      {!g.lessons.some(x=>directId(x)===focus&&Date.parse(x.end)>now&&["scheduled","rescheduled","live"].includes(x.status))&&<p role="status">Il n’y a plus de séance prévue pour ce lien.</p>}
                    </>}
                    {!focus&&<section className="desk">
                      <small className="label">Cours associés</small>
                      <p>
                        {g.courses.map((course) => course.name).join(" · ") ||
                          "Aucun cours associé"}
                      </p>
                      {board.teacher &&
                        g.active &&
                        board.courses.some(
                          (course) =>
                            !g.courses.some((c) => c.id === course.id),
                        ) && (
                          <form
                            onSubmit={async (e) => {
                              e.preventDefault();
                              const f = e.currentTarget;
                              if (await act("attach_course", fields(f)))
                                f.reset();
                            }}
                          >
                            <label>
                              Associer un cours
                              <select name="course" required defaultValue="">
                                <option value="" disabled>
                                  Choisir le cours
                                </option>
                                {board.courses
                                  .filter(
                                    (course) =>
                                      !g.courses.some(
                                        (c) => c.id === course.id,
                                      ),
                                  )
                                  .map((course) => (
                                    <option key={course.id} value={course.id}>
                                      {course.name}
                                    </option>
                                  ))}
                              </select>
                            </label>
                            <button className="btn soft">Associer</button>
                          </form>
                        )}
                    </section>}
                    <div className="teamTabs">
                      {(board.teacher
                        ? ["Planning", "Élèves", "Suivi"]
                        : ["Planning", "Mon suivi"]
                      ).map((label, i) => (
                        <button
                          key={label}
                          aria-pressed={tab === i}
                          onClick={() => show(i)}
                        >
                          {!i ? (
                            <CalendarDays />
                          ) : label === "Élèves" ? (
                            <Users />
                          ) : (
                            <ChartNoAxesColumn />
                          )}
                          {label}
                        </button>
                      ))}
                    </div>
                    {tab === 0 ? (
                      <>
                        {board.teacher && g.active && !focus && <LiveScheduleForm act={act} />}
                        {!g.lessons.length && (
                          <p className="desk">
                            Aucun cours programmé dans cette classe.
                          </p>
                        )}
                        {g.lessons.filter(s=>!focus||directId(s)===focus)
                          .sort((a, b) => {
                            const future = (s: Meeting) =>
                              Date.parse(s.end) > now &&
                              !["cancelled", "completed"].includes(s.status);
                            return future(a) !== future(b)
                              ? future(a)
                                ? -1
                                : 1
                              : (Date.parse(a.start) - Date.parse(b.start)) *
                                  (future(a) ? 1 : -1);
                          })
                          .map((s) => (
                            <Session
                              key={s.id + s.start}
                              s={s}
                              act={act}
                              teacher={board.teacher}
                              g={g}
                              now={now}
                            />
                          ))}
                      </>
                    ) : tab === 1 && board.teacher ? (
                      <People board={board} g={g} act={act} />
                    ) : (
                      <Stats teacher={board.teacher} g={g} />
                    )}
                  </>
                )}
              </fieldset>
            )}
          </>
        )}
      </div>
    </div>
  );
}
