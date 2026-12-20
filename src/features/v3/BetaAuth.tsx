import { useEffect, useRef, useState } from "react";
import { Link, useNavigate } from "@tanstack/react-router";
import { authClient, recoveryClient } from "./platform/client";
import { betaCall } from "./Beta";
import { adminCall } from "./platform/admin";
import { familyAccess } from "./platform/access";
import { teamCall } from "./platform/team";
import { journal } from "./platform/study";
import { Simple } from "./ui/Elements";

const modes = {
  login: "Se connecter",
  signup: "J’ai une invitation",
  resend: "Renvoyer la confirmation",
  forgot: "Mot de passe oublié",
  reset: "Choisir un nouveau mot de passe",
};
type Mode = keyof typeof modes;
export function Login() {
  const navigate = useNavigate();
  const [mode, choose] = useState<Mode>("login"),
    [error, fail] = useState(""),
    [status, say] = useState(""),
    [busy, lock] = useState(false),
    [email, change] = useState("");
  const initialized = useRef(false);
  function switchMode(next: Mode) {
    choose(next);
    fail("");
    say("");
  }
  useEffect(() => {
    if (initialized.current) return;
    initialized.current = true;
    const h = new URLSearchParams(location.hash.slice(1)),
      type = h.get("type");
    if (new URLSearchParams(location.search).has("invitation"))
      choose("signup");
    if (!type && !h.has("error")) return;
    history.replaceState(history.state, "", location.pathname);
    choose("login");
    if (h.has("error")) {
      fail("Lien expiré ou invalide. Demandez un nouveau message.");
      return;
    }
    if (type === "signup") {
      say(
        "Confirmation reçue. Connectez-vous avec votre adresse et votre mot de passe.",
      );
      return;
    }
    if (type !== "recovery") return;
    const access_token = h.get("access_token"),
      refresh_token = h.get("refresh_token");
    if (!access_token || !refresh_token) {
      fail("Lien de récupération incomplet.");
      return;
    }
    lock(true);
    recoveryClient.auth
      .setSession({ access_token, refresh_token })
      .then(({ data, error }) => {
        if (error || !data.user) throw Error();
        change(data.user.email || "");
        choose("reset");
      })
      .catch(() =>
        fail("Lien de récupération expiré. Demandez un nouveau message."),
      )
      .finally(() => lock(false));
  }, []);
  async function login(password: string) {
    const { error } = await authClient.auth.signInWithPassword({
      email: email.trim(),
      password,
    });
    if (error) {
      if (error.code === "email_not_confirmed") {
        choose("resend");
        fail("Confirmez votre adresse avant de vous connecter.");
        return;
      }
      fail(
        "Connexion impossible. Vérifiez votre adresse et votre mot de passe.",
      );
      return;
    }
    const back = sessionStorage.getItem("qa-return");
    sessionStorage.removeItem("qa-return");
    if (
      (
        await adminCall<{ admin: boolean }>("access").catch(() => ({
          admin: false,
        }))
      ).admin
    ) {
      await navigate({ to: "/v3/equipe", replace: true });
      return;
    }
    let access = await familyAccess().catch(() => null);
    if (!access) {
      if (await teamCall().catch(() => null)) {
        await navigate({ to: "/v3/equipe", replace: true });
        return;
      }
      if (await betaCall<boolean>("accept")) access = await familyAccess();
    }
    if (!access) {
      await authClient.auth.signOut({ scope: "local" });
      fail(
        "Aucun accès actif. Vérifiez votre invitation avec l’équipe Karanta.",
      );
      return;
    }
    if (back === "classe") {
      await navigate({ to: "/v3/classe", replace: true });
      return;
    }
    if (!access.roles.includes("parent")) {
      const sessionId =
        back && /^[a-f0-9-]{36}$/.test(back)
          ? back
          : (await journal(access.own.id).catch(() => []))[0]?.session_id;
      if (sessionId) {
        await navigate({
          to: "/v3/lecture/$sessionId",
          params: { sessionId },
          replace: true,
        });
        return;
      }
    }
    await navigate({
      to: access.roles.includes("parent") ? "/v3/parent" : "/v3/eleve",
      replace: true,
    });
  }
  async function submit(f: HTMLFormElement) {
    if (busy) return;
    lock(true);
    fail("");
    say("");
    const form = new FormData(f),
      password = String(form.get("password") || ""),
      addr = email.trim(),
      url = location.origin + "/v3/connexion";
    try {
      if (mode === "login") {
        await login(password);
        return;
      }
      if (mode === "reset") {
        if (password !== form.get("confirm")) {
          fail("Les mots de passe diffèrent.");
          return;
        }
        const { error } = await recoveryClient.auth.updateUser({ password });
        if (error) throw error;
        await recoveryClient.auth.signOut({ scope: "local" });
        await authClient.auth.signOut({ scope: "local" });
        choose("login");
        say("Mot de passe modifié. Reconnectez-vous.");
        return;
      }
      const result =
        mode === "signup"
          ? await authClient.auth.signUp({
              email: addr,
              password,
              options: { emailRedirectTo: url },
            })
          : mode === "forgot"
            ? await authClient.auth.resetPasswordForEmail(addr, {
                redirectTo: url,
              })
            : await authClient.auth.resend({
                type: "signup",
                email: addr,
                options: { emailRedirectTo: url },
              });
      if (result.error) throw result.error;
      choose("login");
      say(
        mode === "forgot"
          ? "Si un compte existe, ouvrez le lien reçu par e-mail pour choisir votre mot de passe."
          : "Vérifiez votre boîte de réception et vos spams. Après confirmation, revenez ici pour vous connecter.",
      );
    } catch (e) {
      if (mode === "login")
        await authClient.auth.signOut({ scope: "local" }).catch(() => {});
      fail(
        (e as { status?: number }).status === 429
          ? "Trop de demandes. Patientez avant de réessayer."
          : "Action non confirmée. Vérifiez votre connexion ou réessayez plus tard.",
      );
    } finally {
      lock(false);
    }
  }
  return (
    <Simple title={mode === "login" ? "Connexion" : modes[mode]} img="I08">
      <small className="label">Bêta gratuite · Karanta</small>
      {mode !== "reset" && (
        <div className="betaModes">
          {(["login", "signup"] as const).map((m) => (
            <button
              key={m}
              disabled={busy}
              aria-pressed={mode === m}
              onClick={() => switchMode(m)}
            >
              {m === "login" ? "Connexion" : modes[m]}
            </button>
          ))}
        </div>
      )}
      <form
        className="signin"
        key={mode}
        onSubmit={(e) => {
          e.preventDefault();
          void submit(e.currentTarget);
        }}
      >
        {mode === "signup" && (
          <p>
            Utilisez l’adresse invitée par l’équipe. Un compte existant peut se
            connecter directement.
          </p>
        )}
        <label>
          Adresse e-mail
          <input
            name="email"
            type="email"
            value={email}
            onChange={(e) => change(e.target.value)}
            readOnly={mode === "reset"}
            autoComplete="username"
            required
          />
        </label>
        {mode !== "forgot" && mode !== "resend" && (
          <label>
            {mode === "login"
              ? "Mot de passe"
              : "Nouveau mot de passe (12 caractères minimum)"}
            <input
              name="password"
              type="password"
              minLength={mode === "login" ? 1 : 12}
              required
              autoComplete={
                mode === "login" ? "current-password" : "new-password"
              }
            />
          </label>
        )}
        {mode === "reset" && (
          <label>
            Confirmer le mot de passe
            <input
              name="confirm"
              type="password"
              autoComplete="new-password"
              required
            />
          </label>
        )}
        {mode === "signup" && (
          <label className="betaAdult">
            <input type="checkbox" required /> Je suis majeur et j’ai reçu une
            invitation.
          </label>
        )}
        {status && <p role="status">{status}</p>}
        {error && <p role="alert">{error}</p>}
        <button type="submit" className="btn full" disabled={busy}>
          {busy
            ? "Vérification…"
            : mode === "signup"
              ? "Créer mon compte"
              : mode === "forgot"
                ? "Recevoir le lien"
                : modes[mode]}
        </button>
      </form>
      {mode !== "reset" && (
        <div className="betaModes">
          {(["forgot", "resend"] as const)
            .filter((m) => m !== mode)
            .map((m) => (
              <button key={m} disabled={busy} onClick={() => switchMode(m)}>
                {modes[m]}
              </button>
            ))}
        </div>
      )}
      <Link className="row" to="/v3/apprendre">
        Découvrir les cours gratuits
      </Link>
    </Simple>
  );
}
