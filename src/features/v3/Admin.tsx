import { live } from "./platform/releaseGuard";
import { FeedbackAdmin } from "./Feedback";
import {Invitations} from "./Beta"
import { useEffect, useRef, useState } from "react";
import {
  ArrowUp,
  ArrowDown,
  GripVertical,
  RefreshCw,
  BookOpen,
  Users,
  History,
  ClipboardCheck,
} from "lucide-react";
import { useQueryClient } from "@tanstack/react-query";
import {
  adminCall,
  type Board,
  type Entry,
  type Proposal,
} from "./platform/admin";
import { authClient } from "./platform/client";
import "./admin.css";
const names: Record<string, string> = {
  book: "Livre",
  chapter: "Chapitre",
  session: "Séance",
  resource: "Ressource",
  learner: "Élève",
  teacher: "Professeur",
  parent: "Parent",
  assistant: "Assistant",
  admin: "Administrateur",
  owner: "Propriétaire",
  active: "Actif",
  suspended: "Suspendu",
  published: "Publié",
  draft: "Brouillon",
  review: "À relire",
  changes: "À corriger",
  approved: "Approuvé",
  role: "Rôle",
  staff: "Équipe",
  subject: "Discipline",
  enroll: "Inscription",
  propose: "Proposition",
  approve: "Validation",
  reject: "Refus",
  withdraw: "Retrait",
  grant: "Accès accordé",
  revoke: "Accès révoqué",
  premium: "Premium",
  free: "Gratuit",
  completed: "Terminé",
  invited: "Invité",
};
const name = (v: string) => names[v] || v;
type Action = (op: string, p: Record<string, unknown>) => Promise<boolean>;
function Changes({ q }: { q: Proposal }) {
  return (
    <>
      <h3>{q.title}</h3>
      <p>
        {name(q.old.kind)} · {q.old.title}
      </p>
      {q.old.title !== q.next.title && (
        <p>
          Nouveau titre — <b>{q.next.title}</b>
        </p>
      )}
      {q.next.summary !== q.old.summary && (
        <>
          <p>Ancien texte — {q.old.summary}</p>
          <p>Nouveau texte — {q.next.summary}</p>
        </>
      )}
      {q.next.swap && <p>Échanger la position avec « {q.next.swap.title} »</p>}
      {q.old.tier !== q.next.tier && (
        <p>
          Accès — {name(q.old.tier!)} → <strong>{name(q.next.tier!)}</strong>
        </p>
      )}
      {q.stale && (
        <p className="notice">
          Version modifiée. Retirez ou refusez la proposition.
        </p>
      )}
    </>
  );
}
export function TeacherQueue() {
  const [items, set] = useState<Proposal[]>([]),
    [message, say] = useState(""),
    [busy, lock] = useState(false);
  const cache = useQueryClient();
  const load = () =>
    adminCall<Proposal[]>("queue")
      .then(set)
      .catch(() => say("Relecture indisponible."));
  useEffect(() => {
    void load();
  }, []);
  async function decide(q: Proposal, approve: boolean) {
    const reason = approve
      ? undefined
      : window.prompt("Motif du retour à l’administration");
    if (
      approve
        ? !window.confirm("Valider et appliquer cette modification" + (live ? " ?" : " en QA ?"))
        : !reason?.trim()
    )
      return;
    lock(true);
    try {
      await adminCall(approve ? "approve" : "reject", { id: q.id, reason });
      say(approve ? (live ? "Modification appliquée." : "Modification appliquée en QA.") : "Proposition retournée.");
      await load();
      void cache.invalidateQueries({ queryKey: ["v3", "public"] });
    } catch (e) {
      say((e as Error).message);
    } finally {
      lock(false);
    }
  }
  return (
    <details className="desk">
      <summary>Modifications du catalogue · {items.length}</summary>
      <button className="btn soft" onClick={() => void load()}>
        Actualiser les propositions
      </button>
      <p role="status">{message}</p>
      {items.map((q) => (
        <section className="adLine" key={q.id}>
          <Changes q={q} />
          <div className="tools">
            <button
              className="btn gold"
              disabled={busy || q.stale}
              onClick={() => void decide(q, true)}
            >
              Valider et appliquer
            </button>
            <button
              className="btn soft"
              disabled={busy}
              onClick={() => void decide(q, false)}
            >
              Demander une correction
            </button>
          </div>
        </section>
      ))}
    </details>
  );
}
function Editor({
  node,
  peers,
  send,
  canEdit,
  children,
}: {
  node: Entry;
  peers: Entry[];
  send: (n: Entry, p: Record<string, unknown>) => Promise<boolean>;
  canEdit: boolean;
  children?: React.ReactNode;
}) {
  const i = peers.indexOf(node),
    movable =
      canEdit && peers.length > 1 && ["chapter", "session"].includes(node.kind);
  const swap = (from: Entry, to: Entry) => {
    if (
      from.id !== to.id &&
      window.confirm(
        "Proposer un échange de position entre « " +
          from.title +
          " » et « " +
          to.title +
          " » ?",
      )
    )
      void send(from, { swap: to.id });
  };
  return (
    <details
      className="adNode"
      onDragOver={(e) => {
        if (movable) {
          e.stopPropagation();
          e.preventDefault();
        }
      }}
      onDrop={(e) => {
        e.preventDefault();
        e.stopPropagation();
        const from = peers.find(
          (x) => x.id === e.dataTransfer.getData("text/plain"),
        );
        if (from && movable) swap(from, node);
      }}
    >
      <summary>
        <span
          draggable={movable}
          onDragStart={(e) => {
            e.stopPropagation();
            e.dataTransfer.setData("text/plain", node.id);
          }}
        >
          {movable && <GripVertical size={17} />}
          <small>
            {name(node.kind)} {node.tier && " · " + name(node.tier)}
          </small>{" "}
          <b dir="auto">{node.title}</b>
        </span>
      </summary>
      {movable && (
        <div className="moves">
          <button disabled={!i} onClick={() => swap(node, peers[i - 1])}>
            <ArrowUp size={16} /> Monter
          </button>
          <button
            disabled={i === peers.length - 1}
            onClick={() => swap(node, peers[i + 1])}
          >
            <ArrowDown size={16} /> Descendre
          </button>
        </div>
      )}
      {canEdit && node.allowed ? (
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            const p = Object.fromEntries(new FormData(e.currentTarget));
            if (
              p.tier &&
              p.tier !== node.tier &&
              !window.confirm(
                "Droits vérifiés pour ce changement ? Les anciens accès individuels seront révoqués.",
              )
            )
              return;
            await send(node, { ...p, confirmed: true });
          }}
        >
          <label>
            Titre
            <input
              required
              minLength={2}
              maxLength={145}
              name="title"
              defaultValue={node.title}
              dir="auto"
            />
          </label>
          {node.kind === "session" && (
            <label>
              Résumé
              <textarea
                name="summary"
                defaultValue={node.summary || ""}
                maxLength={3000}
                dir="auto"
              />
            </label>
          )}
          {node.kind === "resource" && (
            <label>
              Accès
              <select name="tier" defaultValue={node.tier}>
                <option value="free">Gratuit</option>
                <option value="premium">Premium</option>
              </select>
            </label>
          )}
          <button className="btn soft">Soumettre au professeur</button>
        </form>
      ) : (
        !node.allowed && (
          <small>Diffusion non autorisée ou ressource réservée.</small>
        )
      )}
      {children}
    </details>
  );
}
function Catalog({
  data,
  act,
  book,
  select,
  nodes,
}: {
  data: Board;
  act: Action;
  book: string;
  select: (s: string) => void;
  nodes: Entry[];
}) {
  const b = data.books.find((x) => x.id === book),
    pending = data.queue.some((x) => x.book === book);
  const send = (n: Entry, p: Record<string, unknown>) =>
    act("propose", {
      book,
      rev: b?.rev,
      id: n.id,
      kind: n.kind,
      title: n.title,
      tier: n.tier,
      ...p,
    });
  function tree(parent: string, kind: Entry["kind"]): React.ReactNode {
    const peers = nodes.filter((n) => n.parent === parent && n.kind === kind);
    return peers.map((n) => (
      <Editor
        key={n.id + kind}
        node={n}
        peers={peers}
        send={send}
        canEdit={!pending && b?.stage === "published"}
      >
        {kind !== "resource" &&
          tree(
            n.id,
            kind === "book"
              ? "chapter"
              : kind === "chapter"
                ? "session"
                : "resource",
          )}
      </Editor>
    ));
  }
  return (
    <>
      <details className="desk">
        <summary>Disciplines et nouveaux livres</summary>
        <form
          onSubmit={async (e) => {
            e.preventDefault();
            const f = e.currentTarget,
              p = Object.fromEntries(new FormData(f));
            if (await act("subject", { ...p, id: p.id || null })) f.reset();
          }}
        >
          <label>
            Discipline
            <select name="id">
              <option value="">Créer une discipline</option>
              {data.subjects.map((s) => (
                <option key={s.id} value={s.id}>
                  Renommer · {s.name}
                </option>
              ))}
            </select>
          </label>
          <label>
            Nom
            <input name="title" required minLength={2} maxLength={120} />
          </label>
          <button className="btn soft">Enregistrer{live ? "" : " en QA"}</button>
        </form>
        <form
          className="adLine"
          onSubmit={async (e) => {
            e.preventDefault();
            const f = e.currentTarget;
            if (await act("draft", Object.fromEntries(new FormData(f))))
              f.reset();
          }}
        >
          <label>
            Discipline
            <select name="id" required>
              {data.subjects.map((s) => (
                <option key={s.id} value={s.id}>
                  {s.name}
                </option>
              ))}
            </select>
          </label>
          <label>
            Livre ou méthode
            <input name="title" required minLength={2} maxLength={120} />
          </label>
          <label>
            Professeur responsable
            <select name="user" required>
              {data.people
                .filter(
                  (u) =>
                    u.roles.teacher === "active" &&
                    u.staff === "teacher" &&
                    u.enabled,
                )
                .map((u) => (
                  <option key={u.id} value={u.id}>
                    {u.name}
                  </option>
                ))}
            </select>
          </label>
          <button className="btn gold">Créer le brouillon</button>
        </form>
      </details>
      <section className="desk">
        <h2>Catalogue</h2>
        <label>
          Livre
          <select value={book} onChange={(e) => select(e.target.value)}>
            <option value="">Choisir un livre</option>
            {data.books.map((x) => (
              <option value={x.id} key={x.id}>
                {x.title} · {name(x.stage)}
              </option>
            ))}
          </select>
        </label>
        {b && (
          <>
            <p>
              {data.subjects.find((x) => x.id === b.subject)?.name} · {b.count}{" "}
              séances · Version {b.rev}
            </p>
            {pending ? (
              <p className="notice">
                Une modification attend la décision du professeur.
              </p>
            ) : b.stage !== "published" ? (
              <p>
                Le professeur affecté ajoute les chapitres, les séances et les
                fichiers dans son espace équipe.
              </p>
            ) : (
              <small>
                Faites glisser un titre sur un autre du même niveau pour
                échanger leurs places, ou utilisez les flèches. Une proposition
                à la fois par livre.
              </small>
            )}
            {tree(b.subject, "book")}
          </>
        )}
      </section>
    </>
  );
}
function UsersPanel({ data, act }: { data: Board; act: Action }) {
  const [query, filter] = useState("");
  return (
    <section className="desk">
      <h2>Utilisateurs</h2>
      <label>
        Rechercher
        <input
          type="search"
          value={query}
          onChange={(e) => filter(e.target.value)}
        />
      </label>
      {data.people
        .filter((u) => u.name.toLowerCase().includes(query.toLowerCase()))
        .map((u) => (
          <details key={u.id} className="adNode">
            <summary>
              {u.name} ·{" "}
              {Object.keys(u.roles).map(name).join(", ") ||
                name(u.staff || "Sans rôle")}
            </summary>
            {u.id === data.actor || u.roles.owner || u.roles.admin ? (
              <p>Compte protégé</p>
            ) : (
              <>
                {Object.entries(u.roles)
                  .filter(([role]) =>
                    ["teacher", "parent", "learner"].includes(role),
                  )
                  .map(([role, status]) => (
                    <div key={role} className="tools">
                      <span>
                        {name(role)} · {name(status)}
                      </span>
                      <button
                        className="btn soft"
                        onClick={() =>
                          void act("role", {
                            role,
                            user: u.id,
                            status:
                              status === "active" ? "suspended" : "active",
                          })
                        }
                      >
                        {status === "active" ? "Suspendre" : "Activer"}
                      </button>
                    </div>
                  ))}
                {u.staff === "assistant" && (
                  <button
                    className="btn soft"
                    onClick={() =>
                      void act("staff", {
                        user: u.id,
                        status: u.enabled ? "suspended" : "active",
                      })
                    }
                  >
                    {u.enabled ? "Suspendre" : "Réactiver"} l’accès assistant
                  </button>
                )}
                {!u.staff && !u.roles.learner && (
                  <button
                    className="btn soft"
                    onClick={() =>
                      void act("role", {
                        role: "learner",
                        user: u.id,
                        status: "active",
                      })
                    }
                  >
                    Attribuer le rôle élève
                  </button>
                )}
                {!u.staff && !u.roles.parent && (
                  <button
                    className="btn soft"
                    onClick={() =>
                      void act("role", {
                        role: "parent",
                        user: u.id,
                        status: "active",
                      })
                    }
                  >
                    Activer le rôle parent si lien familial
                  </button>
                )}
              </>
            )}
          </details>
        ))}
    </section>
  );
}
function AccessPanel({
  data,
  act,
  book,
  select,
  nodes,
}: {
  data: Board;
  act: Action;
  book: string;
  select: (s: string) => void;
  nodes: Entry[];
}) {
  const [user, choose] = useState(""),
    [days, duration] = useState("7");
  const b = data.books.find((x) => x.id === book),
    ins = data.enrollments.find(
      (x) => x.user === user && x.course === b?.course,
    );
  return (
    <section className="desk">
      <h2>Inscriptions et accès</h2>
      <label>
        Élève
        <select value={user} onChange={(e) => choose(e.target.value)}>
          <option value="">Choisir un élève</option>
          {data.people
            .filter((x) => x.roles.learner === "active")
            .map((x) => (
              <option key={x.id} value={x.id}>
                {x.name}
              </option>
            ))}
        </select>
      </label>
      <label>
        Cours
        <select value={book} onChange={(e) => select(e.target.value)}>
          <option value="">Choisir un cours</option>
          {data.books
            .filter((x) => x.course)
            .map((x) => (
              <option key={x.id} value={x.id}>
                {x.title}
              </option>
            ))}
        </select>
      </label>
      {b?.course && user && (
        <>
          <p>Inscription · {ins ? name(ins.status) : "Aucune"}</p>
          <button
            disabled={ins?.status === "completed"}
            className="btn soft"
            onClick={() =>
              void act("enroll", {
                user,
                id: b.course,
                status: ins?.status === "active" ? "suspended" : "active",
              })
            }
          >
            {ins?.status === "active"
              ? "Suspendre l’inscription"
              : "Inscrire au cours"}
          </button>
          <h3>Autorisations Premium</h3>
          <small>
            L’inscription au cours et les accès individuels aux ressources sont
            indépendants.
          </small>
          {nodes.some((x) => x.tier === "premium") ? (
            <label>
              Durée
              <select value={days} onChange={(e) => duration(e.target.value)}>
                {[1, 7, 30].map((d) => (
                  <option key={d} value={d}>
                    {d} j
                  </option>
                ))}
              </select>
            </label>
          ) : (
            <p>Aucune ressource Premium dans ce livre.</p>
          )}
          {nodes
            .filter((n) => n.tier === "premium")
            .map((n) => {
              const g = data.grants.find(
                (x) => x.resource === n.id && x.user === user,
              );
              return (
                <div className="adLine" key={n.id}>
                  <b>{n.title}</b>
                  {g && (
                    <p>Jusqu’au {new Date(g.until).toLocaleString("fr-FR")}</p>
                  )}
                  <button
                    disabled={!g && !n.allowed}
                    className="btn soft"
                    onClick={() =>
                      void act(g ? "revoke" : "grant", { user, id: n.id, days })
                    }
                  >
                    {g ? "Révoquer" : "Accorder l’accès"}
                  </button>
                </div>
              );
            })}
        </>
      )}
    </section>
  );
}
export function Admin() {
  const cache = useQueryClient();
  const [data, set] = useState<Board>(),
    [tab, show] = useState(0),
    [busy, lock] = useState(false),
    [error, fail] = useState(""),
    [msg, say] = useState(""),
    [book, select] = useState(""),
    [nodes, list] = useState<Entry[]>([]);
  const live = useRef(true);
  async function act(op: string, p: Record<string, unknown> = {}) {
    if (busy) return false;
    if (
      op !== "list" &&
      !window.confirm(op === "role" && p.role === "learner" && p.status === "suspended" ? "Suspendre le rôle élève et révoquer ses accès Premium individuels ?" : "Confirmer cette action dans Karanta ?")
    )
      return false;
    lock(true);
    fail("");
    say("");
    let done = false;
    try {
      if (op !== "list") {
        await adminCall(op, p);
        done = true;
        void cache.invalidateQueries({ queryKey: ["v3", "public"] });
      }
      const next = await adminCall<Board>("list");
      if (live.current) {
        set(next);
        say(
          op === "propose"
            ? "Proposition transmise au professeur."
            : done
              ? "Enregistrement confirmé."
              : "Tableau actualisé.",
        );
      }
      return true;
    } catch (e) {
      if (live.current) {
        if (op === "list" || done || (e as Error).message === "Accès refusé.")
          set(undefined);
        fail(
          done
            ? "Action enregistrée. Actualisez le tableau."
            : (e as Error).message,
        );
      }
      return done;
    } finally {
      if (live.current) lock(false);
    }
  }
  useEffect(() => {
    live.current = true;
    void act("list");
    return () => {
      live.current = false;
    };
  }, []);
  useEffect(() => {
    let ok = true;
    list([]);
    if (book && data)
      adminCall<Entry[]>("nodes", { book })
        .then((x) => {
          if (ok) list(x);
        })
        .catch(() => {
          if (ok) fail("Livre indisponible. Actualisez le tableau.");
        });
    return () => {
      ok = false;
    };
  }, [book, data]);
  const props = {
    act,
    book,
    select: (s: string) => {
      list([]);
      select(s);
    },
    nodes,
  };
  return (
    <div className="team ad">
      <div className="teamHead">
        <div>
          <small className="label">Karanta{live ? "" : " · QA"}</small>
          <h1>Administration</h1>
          <button
            onClick={() => void authClient.auth.signOut({ scope: "local" })}
          >
            Se déconnecter
          </button>
        </div>
      </div>
      <div className="teamBody">
        <div className="tools">
          <span role="status">{busy ? "Chargement…" : msg}</span>
          <button
            aria-label="Actualiser"
            onClick={() => void act("list")}
            disabled={busy}
          >
            <RefreshCw size={18} />
          </button>
        </div>
        {error && (
          <p role="alert" className="notice">
            {error}
          </p>
        )}
        {data && (
          <fieldset disabled={busy}>
            <div className="adStats">
              {[
                ["Livres", data.books.length],
                ["Comptes", data.people.length],
                ["À relire", data.queue.length],
              ].map(([label, n], i) => (
                <button key={i} onClick={() => show([0, 1, 3][i])}>
                  <strong>{n}</strong>
                  {label}
                </button>
              ))}
            </div>
            <div className="adTabs">
              {[
                "Catalogue",
                "Utilisateurs",
                "Inscriptions",
                "Validation",
                "Journal",
                "Bêta",
              ].map((label, i) => {
                const Icon = [
                  BookOpen,
                  Users,
                  ClipboardCheck,
                  ClipboardCheck,
                  History,
                  ClipboardCheck,
                ][i];
                return (
                  <button
                    key={label}
                    aria-pressed={tab === i}
                    onClick={() => {
                      show(i);
                      fail("");
                      say("");
                    }}
                  >
                    <Icon size={16} />
                    {label}
                  </button>
                );
              })}
            </div>
            {tab === 0 && <Catalog data={data} {...props} />}
            {tab === 1 && <><Invitations/><UsersPanel data={data} act={act} /></>}
            {tab === 2 && <AccessPanel data={data} {...props} />}
            {tab === 3 && (
              <section className="desk">
                <h2>Validation pédagogique</h2>
                {!data.queue.length && <p>Aucune modification en attente.</p>}
                {data.queue.map((q) => (
                  <div className="adLine" key={q.id}>
                    <Changes q={q} />
                    <button
                      className="btn soft"
                      onClick={() => void act("withdraw", { id: q.id })}
                    >
                      Retirer la proposition
                    </button>
                  </div>
                ))}
              </section>
            )}
            {tab === 5 && <FeedbackAdmin />}
            {tab === 4 && (
              <section className="desk">
                <h2>Journal d’activité</h2>
                <small>100 dernières opérations</small>
                {data.history.map((h, i) => (
                  <details key={i} className="adNode">
                    <summary>
                      {name(h.action)} · {h.label}
                      <br />
                      <small>
                        {h.name} · {new Date(h.at).toLocaleString("fr-FR")}
                      </small>
                    </summary>
                    {[h.old, h.next].map((v, j) =>
                      v != null ? (
                        <p key={j}>
                          <b>{j ? "Après" : "Avant"}</b>{" "}
                          {typeof v === "string"
                            ? name(v)
                            : Object.entries(v as Record<string, unknown>)
                                .filter(
                                  ([k, v]) =>
                                    ![
                                      "id",
                                      "parent",
                                      "allowed",
                                      "kind",
                                      "teacher",
                                    ].includes(k) && v != null,
                                )
                                .map(
                                  ([k, v]) =>
                                    (({
                                      title: "Titre",
                                      summary: "Résumé",
                                      tier: "Accès",
                                      status: "État",
                                      role: "Rôle",
                                      reason: "Motif",
                                      pos: "Position",
                                      swap: "Échange",
                                      until: "Échéance",
                                      revoked: "Révocation",
                                      active: "Actif",
                                      staff: "Équipe",
                                    })[k] || k) +
                                    " — " +
                                    (typeof v === "object"
                                      ? (v as Entry).title
                                      : name(String(v))),
                                )
                                .join(" · ")}
                        </p>
                      ) : null,
                    )}
                  </details>
                ))}
              </section>
            )}
          </fieldset>
        )}
      </div>
    </div>
  );
}
