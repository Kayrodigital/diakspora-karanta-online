import {adminCall} from "./platform/admin"
import {teamCall} from "./platform/team"
import { journal, clock, type Study } from "./platform/study";
import {
  loadProfileProgress,
  type SessionProgress,
} from "@/features/learning/progress-data";
import { useQA } from "./platform/catalogue";
import { sequence, statusLabel } from "./LearningSession";
import { Link, useNavigate } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { familyAccess, profileFor, type Family } from "./platform/access";
import { authClient } from "./platform/client";
import { Simple } from "./ui/Elements";
import { ReviewHub } from "./Exercise";
export function Login() {
  const navigate = useNavigate();
  const [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  return (
    <Simple title="Connexion QA" img="I08">
      <form
        className="signin"
        onSubmit={async (e) => {
          e.preventDefault();
          if (busy) return;
          const form = new FormData(e.currentTarget);
          setBusy(true);
          setError("");
          try {
            const { error } = await authClient.auth.signInWithPassword({
              email: String(form.get("email")).trim(),
              password: String(form.get("password")),
            });
            if (error) throw error;
            const admin = await adminCall<{admin:boolean}>("access").catch(()=>null)
            if(admin?.admin){
              sessionStorage.removeItem("qa-return")
              await navigate({to:"/v3/equipe",replace:true});return
            }
            const access = await familyAccess();
            if (!access) {
              const staff=await teamCall().catch(()=>null)
              if(staff){
                sessionStorage.removeItem("qa-return")
                await navigate({to:"/v3/equipe",replace:true});return
              }
              await authClient.auth.signOut({ scope: "local" });
              throw Error();
            }
            const back = sessionStorage.getItem("qa-return");
            sessionStorage.removeItem("qa-return");
            if (back === "classe") {
              await navigate({ to: "/v3/classe", replace: true });
              return;
            }
            if (
              back &&
              /^[a-f0-9-]{36}$/.test(back) &&
              !access.roles.includes("parent")
            ) {
              await navigate({
                to: "/v3/lecture/$sessionId",
                params: { sessionId: back },
                replace: true,
              });
              return;
            }
            if (!access.roles.includes("parent")) {
              const recent = await journal(access.own.id).catch(() => []);
              if (recent.length) {
                await navigate({
                  to: "/v3/lecture/$sessionId",
                  params: { sessionId: recent[0].session_id },
                  replace: true,
                });
                return;
              }
            }
            await navigate({
              to: access.roles.includes("parent") ? "/v3/parent" : "/v3/eleve",
              replace: true,
            });
          } catch {
            setError(
              "Connexion impossible. Vérifiez le compte QA, son rôle et votre connexion.",
            );
          } finally {
            setBusy(false);
          }
        }}
      >
        <p>
          Utilisez uniquement un compte QA élève, parent, professeur, assistant ou administrateur. Les profils de
          démonstration restent disponibles sans connexion.
        </p>
        <label>
          Adresse e-mail
          <input name="email" type="email" required autoComplete="username" />
        </label>
        <label>
          Mot de passe
          <input
            name="password"
            type="password"
            required
            autoComplete="current-password"
          />
        </label>
        {error && <p role="alert">{error}</p>}
        <button className="btn full" disabled={busy}>
          {busy ? "Vérification…" : "Se connecter"}
        </button>
        <Link className="row" to="/v3/espace">
          Revenir aux profils de démonstration
        </Link>
      </form>
    </Simple>
  );
}
export function PrivateSpace({ role }: { role: "learner" | "parent" }) {
  const navigate = useNavigate();
  const [access, set] =
    useState<Awaited<ReturnType<typeof familyAccess>>>(null);
  useEffect(() => {
    let active = true;
    const exit = () => {
      if (active) {
        set(null);
        void navigate({ to: "/v3/connexion", replace: true });
      }
    };
    const check = () => {
      set(null);
      familyAccess()
        .then((a) => {
          if (active && a?.roles.includes(role)) set(a);
          else exit();
        })
        .catch(exit);
    };
    check();
    const { data } = authClient.auth.onAuthStateChange((event) => {
      if (event === "SIGNED_OUT") exit();
    });
    window.addEventListener("focus", check);
    return () => {
      active = false;
      data.subscription.unsubscribe();
      window.removeEventListener("focus", check);
    };
  }, [role, navigate]);
  if (!access)
    return (
      <p className="wrap" role="status">
        Vérification de vos accès…
      </p>
    );
  return (
    <Simple
      title={role === "parent" ? "Ma famille" : "Mon apprentissage"}
      img="I08"
    >
      <h2>{access.own.preferred_name || access.own.full_name}</h2>
      <Link to="/v3/classe" className="btn full">Mes classes et mon planning</Link>
      <Dashboard a={access} />
      <Link to="/v3/apprendre" className="row">
        Explorer les cours publics
      </Link>
      <button
        className="btn full"
        onClick={() => void authClient.auth.signOut({ scope: "local" })}
      >
        Se déconnecter
      </button>
    </Simple>
  );
}
function Dashboard({ a }: { a: Family }) {
  const [id, choose] = useState(() => profileFor(a).id);
  const [rows, set] = useState<SessionProgress[] | null>();
  const { rows: subjects, state } = useQA(true);
  const [history, save] = useState<Study[]>([]);
  const books =
    subjects
      ?.flatMap((d) => d.books)
      .filter((b) => sequence(b).some((s) => s.lesson_resources.length)) || [];
  const active = a.profiles.find((p) => p.id === id)!;
  useEffect(() => {
    let live = true;
    Promise.all([loadProfileProgress(id, authClient), journal(id)])
      .then(([r, h]) => {
        if (live) {
          set(r);
          save(h);
        }
      })
      .catch(() => {
        if (live) set(null);
      });
    return () => {
      live = false;
    };
  }, [id]);
  const last = history[0];
  books.sort(
    (a, b) =>
      Number(sequence(b).some((s) => s.id === last?.session_id)) -
      Number(sequence(a).some((s) => s.id === last?.session_id)),
  );
  const session = books
    .flatMap(sequence)
    .find((s) => s.id === last?.session_id);
  return (
    <>
      {a.roles.includes("parent") && (
        <div className="familySwitch">
          <h2>Choisir un profil</h2>
          {a.profiles.map((p) => (
            <button
              key={p.id}
              className="row"
              aria-pressed={id === p.id}
              onClick={() => {
                if (id === p.id) return;
                set(undefined);
                save([]);
                sessionStorage.setItem("qa-profile:" + a.own.id, p.id);
                window.dispatchEvent(new Event("karanta-qa-profile"));
                choose(p.id);
              }}
            >
              {id === p.id ? "✓ " : ""}
              {p.preferred_name || p.full_name}
            </button>
          ))}
        </div>
      )}
      <h2>
        {id === a.own.id
          ? "Mon bilan"
          : "Bilan de " + (active.preferred_name || active.full_name)}
      </h2>
      <ReviewHub key={id} profile={id} />
      {rows === null || state === "error" ? (
        <p role="alert">Suivi indisponible. Rechargez la page.</p>
      ) : !rows || !subjects ? (
        <p>Chargement du bilan…</p>
      ) : (
        <>
          {session && last && (
            <section className="studyBox">
              <small className="label">
                Dernière séance ·{" "}
                {new Date(last.viewed).toLocaleDateString("fr-FR")}
              </small>
              <h3>{session.title}</h3>
              <Link
                className="btn gold full"
                to="/v3/lecture/$sessionId"
                params={{ sessionId: session.id }}
              >
                Reprendre{last.seconds ? " à " + clock(last.seconds) : ""}
              </Link>
            </section>
          )}
          {books.map((b) => {
            const all = sequence(b),
              ids = new Set(all.map((s) => s.id)),
              progress = rows.filter((p) => ids.has(p.session_id)),
              records = history.filter((h) => ids.has(h.session_id));
            const valid = progress.filter(
              (p) => p.status === "validated",
            ).length;
            const done =
              progress.filter((p) => p.status === "completed").length + valid;
            const tried = records.filter((r) => r.attempts > 0);
            const next = all.find(
              (s) =>
                !progress.some(
                  (p) => p.session_id === s.id && p.status !== "in_progress",
                ),
            );
            const recent = all.filter(
              (s) =>
                records.some((r) => r.session_id === s.id) ||
                progress.some((p) => p.session_id === s.id),
            );
            return (
              <section className="studyBox" key={b.id}>
                <small className="label">
                  {Math.round((100 * done) / all.length)} % du livre terminé
                </small>
                <h3>{b.title}</h3>
                <progress aria-label={b.title} value={done} max={all.length} />
                <p>
                  Séances terminées · {done} / {all.length}
                  <br />
                  Validations du professeur · {valid}
                  <br />
                  {progress.length - done} en cours
                </p>
                {tried.length > 0 && (
                  <p>
                    Anciens entraînements réussis (avant L2.6) ·{" "}
                    {tried.filter((r) => r.correct).length} sur {tried.length}
                  </p>
                )}
                {next && (
                  <Link
                    className="row"
                    to="/v3/lecture/$sessionId"
                    params={{ sessionId: next.id }}
                  >
                    {recent.length ? "Prochaine étape" : "Commencer"} ·{" "}
                    {next.title}
                  </Link>
                )}
                {recent.length > 0 && (
                  <details>
                    <summary>Détail des séances ({recent.length})</summary>
                    {recent.map((s) => {
                      const p = progress.find((x) => x.session_id === s.id),
                        r = records.find((x) => x.session_id === s.id);
                      return (
                        <Link
                          key={s.id}
                          className="row"
                          to="/v3/lecture/$sessionId"
                          params={{ sessionId: s.id }}
                        >
                          <div>
                            {s.title}
                            <small>
                              {p ? statusLabel[p.status] : "Consultée"}
                              {r
                                ? " · " +
                                  new Date(r.viewed).toLocaleDateString("fr-FR")
                                : ""}
                              {r?.seconds ? " · " + clock(r.seconds) : ""}
                            </small>
                            {!!r?.attempts && (
                              <small>
                                {r.correct ? "Ancien exercice réussi" : "Ancien exercice à revoir"} ·{" "}
                                {r.attempts} essai{r.attempts > 1 ? "s" : ""}
                              </small>
                            )}
                          </div>
                        </Link>
                      );
                    })}
                  </details>
                )}
              </section>
            );
          })}
        </>
      )}
    </>
  );
}


