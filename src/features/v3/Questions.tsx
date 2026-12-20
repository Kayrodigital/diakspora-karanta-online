import { useEffect, useState } from "react";
import { study, type Thread } from "./platform/study";
export function Questions({ profile, id }: { profile: string; id: string }) {
  const [thread, set] = useState<Thread>(),
    [body, write] = useState(""),
    [busy, lock] = useState(false),
    [error, fail] = useState(false);
  useEffect(() => {
    let live = true;
    study<Thread>(profile, "messages", id)
      .then((t) => {
        if (live) set(t);
      })
      .catch(() => {
        if (live) fail(true);
      });
    return () => {
      live = false;
    };
  }, [profile, id]);
  async function send() {
    if (!body.trim() || busy) return;
    lock(true);
    fail(false);
    try {
      set(await study<Thread>(profile, "ask", id, { p_body: body.trim() }));
      write("");
    } catch {
      fail(true);
    } finally {
      lock(false);
    }
  }
  return (
    <details className="studyBox">
      <summary>Poser une question au professeur</summary>
      {error && (
        <p role="alert">
          Échange indisponible. Vérifiez le fil avant de réessayer.
        </p>
      )}
      {thread?.available ? (
        <>
          <p>
            Le professeur, la famille liée au profil et l’équipe pédagogique
            habilitée peuvent lire cet échange.
          </p>
          <div aria-live="polite">
            {thread.items.map((m) => (
              <p key={m.id}>
                <strong>{m.author}</strong>
                <br />
                {m.body}
              </p>
            ))}
          </div>
          <label>
            Ma question
            <textarea
              value={body}
              disabled={busy}
              maxLength={4000}
              onChange={(e) => write(e.target.value)}
            />
          </label>
          <button
            className="btn full"
            disabled={busy || !body.trim()}
            onClick={send}
          >
            {busy ? "Envoi…" : "Envoyer au professeur"}
          </button>
        </>
      ) : thread ? (
        <p>
          Aucun professeur affecté à ce profil. Pour un enfant, sélectionnez son
          profil dans Mon espace.
        </p>
      ) : (
        !error && <p>Chargement…</p>
      )}
    </details>
  );
}
