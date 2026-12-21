import { useEffect, useState } from "react";
import type { SupabaseClient } from "@supabase/supabase-js";
import { authClient } from "./platform/client";
import "./feedback.css";

const categories = {
  connexion: "Connexion et compte",
  cours: "Cours et vidéos",
  progression: "Exercices et progression",
  classe: "Classes",
  majliss: "Majliss",
  navigation: "Navigation et design",
  autre: "Autre",
} as const;
type Entry = {
  id: string;
  category: keyof typeof categories;
  rating: number;
  message: string;
  created_at: string;
  state: "new" | "reviewed" | "resolved";
};
const states = {
  new: "Nouveau",
  reviewed: "À traiter",
  resolved: "Résolu",
} as const;
type Report = { pending: number; accepted: number; feedback: Entry[] };
async function call<T>(op: string, p: Record<string, unknown> = {}) {
  const { data, error } = await (authClient as unknown as SupabaseClient).rpc(
    "qa29_feedback",
    { op, p },
  );
  if (error)
    throw Error(
      error.code === "42501"
        ? "Accès indisponible pour ce compte."
        : error.message.includes("Limite de cinq")
          ? "Cinq retours maximum par jour."
          : "Service indisponible. Réessayez.",
    );
  return data as T;
}
export function Feedback() {
  const [active, setActive] = useState(false),
    [busy, lock] = useState(false),
    [message, say] = useState(""),
    [failed, fail] = useState(false);
  useEffect(() => {
    let live = true;
    authClient.auth.getSession().then(({ data }) => {
      if (live) setActive(!!data.session);
    });
    const {
      data: { subscription },
    } = authClient.auth.onAuthStateChange((_event, session) => {
      if (live) {
        setActive(!!session);
        if (!session) {
          say("");
          fail(false);
        }
      }
    });
    return () => {
      live = false;
      subscription.unsubscribe();
    };
  }, []);
  if (!active) return null;
  return (
    <details className="betaFeedback">
      <summary>Donner mon avis sur Karanta</summary>
      <p>
        Un problème, une idée ou une difficulté ? Votre retour est transmis à
        l’équipe Karanta.
      </p>
      <form
        onSubmit={async (e) => {
          e.preventDefault();
          if (busy) return;
          const f = e.currentTarget;
          const d = new FormData(f);
          lock(true);
          say("");
          fail(false);
          try {
            await call("submit", {
              category: d.get("category"),
              rating: Number(d.get("rating")),
              message: d.get("message"),
            });
            f.reset();
            say("Merci ! Votre retour a été transmis.");
          } catch (e) {
            fail(true);
            say((e as Error).message);
          } finally {
            lock(false);
          }
        }}
      >
        <fieldset disabled={busy}>
          <label>
            Partie concernée
            <select name="category" required defaultValue="cours">
              {Object.entries(categories).map(([v, n]) => (
                <option key={v} value={v}>
                  {n}
                </option>
              ))}
            </select>
          </label>
          <label>
            Facilité d’utilisation
            <select name="rating" required defaultValue="">
              <option value="" disabled>
                Choisir une note
              </option>
              {[1, 2, 3, 4, 5].map((n) => (
                <option key={n} value={n}>
                  {n}/5{" "}
                  {n === 1
                    ? "– Très difficile"
                    : n === 5
                      ? "– Très facile"
                      : ""}
                </option>
              ))}
            </select>
          </label>
          <label>
            Votre retour
            <textarea
              name="message"
              rows={4}
              minLength={10}
              maxLength={1200}
              required
              placeholder="Décrivez ce qui s’est passé et ce que vous attendiez."
            />
          </label>
          <small>
            Ne saisissez ni mot de passe, ni informations personnelles sur un
            enfant.
          </small>
          <button className="btn full" type="submit">
            {busy ? "Envoi…" : "Envoyer mon retour"}
          </button>
        </fieldset>
      </form>
      {message && <p role={failed ? "alert" : "status"}>{message}</p>}
    </details>
  );
}
export function FeedbackAdmin() {
  const [data, set] = useState<Report>(),
    [message, say] = useState(""),
    [busy, lock] = useState(false),
    [filter, choose] = useState<"all" | Entry["state"]>("new");
  async function refresh(id?: string, state?: Entry["state"]) {
    lock(true);
    say("");
    try {
      if (id && state) await call("state", { id, state });
      set(await call<Report>("list"));
    } catch (e) {
      say((e as Error).message);
    } finally {
      lock(false);
    }
  }
  useEffect(() => {
    void refresh();
  }, []);
  return (
    <section className="desk betaFeedbackAdmin">
      <h2>Suivi des retours</h2>
      {data && (
        <>
          <p>
            <strong>{data.accepted}</strong> invitations acceptées sur un
            objectif de 10 à 20 testeurs · {data.pending} en attente
          </p>
          <p>
            {data.feedback.filter((x) => x.state === "new").length} nouveaux
            retours parmi les 200 derniers.
          </p>
        </>
      )}
      <div className="tools">
        <button
          onClick={() => void refresh()}
          className="btn soft"
          disabled={busy}
        >
          Actualiser
        </button>
        <label>
          Filtrer
          <select
            value={filter}
            onChange={(e) => choose(e.target.value as typeof filter)}
          >
            <option value="all">Tous</option>
            {Object.entries(states).map(([v, n]) => (
              <option value={v} key={v}>
                {n}
              </option>
            ))}
          </select>
        </label>
      </div>
      {busy && <p role="status">Chargement…</p>}
      {message && <p role="alert">{message}</p>}
      {data &&
        data.feedback.filter((x) => filter === "all" || x.state === filter)
          .length === 0 && <p>Aucun retour dans cette catégorie.</p>}
      {data?.feedback
        .filter((x) => filter === "all" || x.state === filter)
        .map((x) => (
          <article key={x.id} className="adLine">
            <strong>
              {categories[x.category]} · {x.rating}/5
            </strong>
            <small>{new Date(x.created_at).toLocaleString("fr-FR")}</small>
            <p className="feedbackMessage">{x.message}</p>
            <label>
              État du retour
              <select
                disabled={busy}
                value={x.state}
                onChange={(e) =>
                  void refresh(x.id, e.target.value as Entry["state"])
                }
              >
                {Object.entries(states).map(([v, n]) => (
                  <option value={v} key={v}>
                    {n}
                  </option>
                ))}
              </select>
            </label>
          </article>
        ))}
    </section>
  );
}
