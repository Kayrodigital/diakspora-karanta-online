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
            const access = await familyAccess();
            if (!access) {
              await authClient.auth.signOut({ scope: "local" });
              throw Error();
            }
            const back = sessionStorage.getItem("qa-return");
            sessionStorage.removeItem("qa-return");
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
          Utilisez uniquement un compte de test élève ou parent. Les profils de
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
      <Dashboard a={access} />{" "}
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
  const { rows: subjects } = useQA(true);
  const list = subjects?.flatMap((d) => d.books.flatMap(sequence)) || [];
  useEffect(() => {
    let live = true;
    loadProfileProgress(id, authClient)
      .then((r) => {
        if (live) set(r);
      })
      .catch(() => {
        if (live) set(null);
      });
    return () => {
      live = false;
    };
  }, [id]);
  return (
    <>
      {a.roles.includes("parent") && (
        <>
          <h2>Choisir un profil</h2>
          {a.profiles.map((p) => (
            <button
              key={p.id}
              className="row"
              aria-pressed={id === p.id}
              onClick={() => {
                if (id === p.id) return;
                set(undefined);
                sessionStorage.setItem("qa-profile:" + a.own.id, p.id);
                choose(p.id);
              }}
            >
              {id === p.id ? "✓ " : ""}
              {p.preferred_name || p.full_name}
            </button>
          ))}
        </>
      )}
      <h2>Mes séances</h2>
      {rows === null ? (
        <p>Suivi indisponible</p>
      ) : !rows ? (
        <p>Chargement…</p>
      ) : !rows.length ? (
        <p>Commencez une séance pour la retrouver ici.</p>
      ) : (
        rows.map((r) => {
          const s = list.find((x) => x.id === r.session_id);
          return (
            s && (
              <Link
                key={r.id}
                className="row"
                to="/v3/lecture/$sessionId"
                params={{ sessionId: s.id }}
              >
                <div>
                  {s.title}
                  <small>{statusLabel[r.status]}</small>
                </div>
              </Link>
            )
          );
        })
      )}
    </>
  );
}
