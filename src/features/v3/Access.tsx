import { Link, useNavigate } from "@tanstack/react-router";
import { useEffect, useState } from "react";
import { familyAccess } from "./platform/access";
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
      <p>Compte QA · Consultation uniquement</p>
      {role === "parent" &&
        access.profiles
          .filter((p) => p.id !== access.own.id)
          .map((p) => <p key={p.id}>{p.preferred_name || p.full_name}</p>)}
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
