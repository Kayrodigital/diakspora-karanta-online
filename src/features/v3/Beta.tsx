import { useEffect, useState } from "react";
import { Link } from "@tanstack/react-router";
import type { SupabaseClient } from "@supabase/supabase-js";
import { authClient } from "./platform/client";
import { classCall, type Board } from "./platform/classes";
import "./beta.css";

export async function betaCall<T>(op: string, p: Record<string, unknown> = {}) {
  const { data, error } = await (authClient as unknown as SupabaseClient).rpc(
    "qa282_beta",
    { op, p },
  );
  if (error)
    throw new Error(
      error.code === "23505"
        ? "Invitation déjà ouverte."
        : error.code === "P0001"
          ? error.message
          : "Service indisponible. Réessayez.",
    );
  return data as T;
}
type Invite = { id: string; email: string; name: string; expires: string };
export function Invitations() {
  const [items, set] = useState<Invite[]>([]),
    [busy, lock] = useState(false),
    [msg, say] = useState("");
  async function act(op: string, p: Record<string, unknown> = {}) {
    lock(true);
    say("");
    try {
      if (op !== "list") await betaCall(op, p);
      set(await betaCall<Invite[]>("list"));
      if (op === "create")
        say("Invitation prête. Copiez le message à transmettre à l’élève.");
      if (op === "cancel") say("Invitation annulée.");
      return true;
    } catch (e) {
      say((e as Error).message);
      return false;
    } finally {
      lock(false);
    }
  }
  useEffect(() => {
    void act("list");
  }, []);
  return (
    <details className="desk">
      <summary>Inviter un élève adulte · {items.length} en attente</summary>
      <p>
        Accès gratuit individuel. L’adresse doit être confirmée sous sept jours.
        Aucun envoi automatique.
      </p>
      <fieldset disabled={busy}>
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            const f = e.currentTarget;
            if (
              await act("create", {
                ...Object.fromEntries(new FormData(f)),
                adult: true,
              })
            )
              f.reset();
          }}
        >
          <label>
            Prénom et nom
            <input name="name" required minLength={2} maxLength={120} />
          </label>
          <label>
            Adresse e-mail
            <input name="email" type="email" required />
          </label>
          <label className="check">
            <input type="checkbox" required />
            Je confirme que cette personne est majeure.
          </label>
          <button className="btn gold">Préparer l’invitation</button>
        </form>
        {items.map((i) => (
          <div key={i.id} className="adLine">
            <strong>{i.name}</strong>
            <p>
              {i.email} · avant le {new Date(i.expires).toLocaleString("fr-FR")}
            </p>
            <div className="tools">
              <button
                className="btn soft"
                onClick={async () => {
                  const text =
                    "Bienvenue dans la bêta gratuite de Karanta ! Ouvre " +
                    location.origin +
                    "/v3/connexion?invitation=1 et crée ton compte avec l’adresse invitée. Confirme l’e-mail, puis reconnecte-toi sur ce lien avant le " +
                    new Date(i.expires).toLocaleDateString("fr-FR") +
                    ". Si tu as déjà un compte, connecte-toi directement.";
                  try {
                    await navigator.clipboard.writeText(text);
                    say("Message copié.");
                  } catch {
                    window.prompt("Copier le message", text);
                  }
                }}
              >
                Copier le message
              </button>
              <button
                onClick={() => {
                  if (confirm("Annuler cette invitation ?"))
                    void act("cancel", { id: i.id });
                }}
              >
                Annuler
              </button>
            </div>
          </div>
        ))}
      </fieldset>
      <p role="status">{msg}</p>
    </details>
  );
}

export function Overview({
  profile,
  teacher = false,
  reviews = 0,
}: {
  profile?: string;
  teacher?: boolean;
  reviews?: number;
}) {
  const [ar, toggle] = useState(false),
    [data, set] = useState<Board | null>(),
    [retry, refresh] = useState(0);
  useEffect(() => {
    let ok = true;
    set(undefined);
    classCall<Board>("list", profile ? { profile } : {})
      .then((b) => {
        if (ok) set(b);
      })
      .catch(() => {
        if (ok) set(null);
      });
    return () => {
      ok = false;
    };
  }, [profile, retry]);
  const tr = (fr: string, arabic: string) => (ar ? arabic : fr);
  const lessons = (data?.groups || [])
    .filter((g) => g.active)
    .flatMap((g) => g.lessons)
    .filter((s) => s.status !== "cancelled")
    .sort((a, b) => Date.parse(a.start) - Date.parse(b.start));
  const next = lessons.find(
    (s) =>
      Date.parse(s.end) > Date.now() &&
      ["scheduled", "live", "rescheduled"].includes(s.status),
  );
  const tasks = lessons.flatMap((s) =>
    s.roll.flatMap((r) =>
      teacher
        ? r.work.filter((w) => !w.reply).map(() => s.title)
        : s.task && !r.work.length
          ? [s.title]
          : [],
    ),
  );
  const feedback = lessons.flatMap((s) =>
    s.roll.flatMap((r) => r.work.filter((w) => w.reply).map(() => s.title)),
  );
  return (
    <section
      className="betaOverview"
      lang={ar ? "ar" : "fr"}
      dir={ar ? "rtl" : "ltr"}
    >
      {teacher && (
        <button
          type="button"
          className="betaSwitch"
          onClick={() => toggle(!ar)}
        >
          {ar
            ? "Français · العودة إلى الفرنسية"
            : "ملخّص بالعربية · Résumé en arabe"}
        </button>
      )}
      {teacher && (
        <p>
          {tr("Séances et contenus à relire", "الدروس والمحتويات للمراجعة")} ·{" "}
          {reviews}
        </p>
      )}
      {data === null ? (
        <p>
          {tr(
            "Planning indisponible pour ce profil.",
            "الجدول غير متاح لهذا الحساب.",
          )}{" "}
          <button type="button" onClick={() => refresh((x) => x + 1)}>
            {tr("Réessayer", "حاول مرة أخرى")}
          </button>
        </p>
      ) : !data ? (
        <p role="status">{tr("Chargement…", "جار التحميل…")}</p>
      ) : (
        <>
          <h3>{tr("Prochain cours", "الدرس القادم")}</h3>
          {next ? (
            <p>
              <bdi>{next.title}</bdi> ·{" "}
              {new Date(next.start).toLocaleString(ar ? "ar" : "fr-FR", {
                dateStyle: "medium",
                timeStyle: "short",
              })}
            </p>
          ) : (
            <p>{tr("Aucun cours programmé.", "لا يوجد درس مبرمج.")}</p>
          )}
          <h3>
            {teacher
              ? tr("Devoirs à corriger", "واجبات للتصحيح")
              : "Devoirs à faire"}{" "}
            · {tasks.length}
          </h3>
          {tasks.slice(0, 3).map((title, i) => (
            <p key={i} dir="auto">
              {title}
            </p>
          ))}
          {!teacher && (
            <>
              <h3>Retours du professeur · {feedback.length}</h3>
              {feedback.slice(-2).map((v, i) => (
                <p key={i}>{v}</p>
              ))}
            </>
          )}
        </>
      )}
      <Link className="btn full" to="/v3/classe">
        {tr("Mes classes et mon planning", "فصولي وجدولي")}
      </Link>
    </section>
  );
}
