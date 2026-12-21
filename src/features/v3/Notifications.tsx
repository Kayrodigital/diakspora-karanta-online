import { live } from "./platform/releaseGuard";
import { useCallback, useEffect, useRef, useState } from "react";
import {
  Bell,
  BookOpen,
  CalendarDays,
  CheckCheck,
  CircleCheck,
  Clock,
  Headphones,
  RefreshCw,
  Settings2,
  X,
} from "lucide-react";
import { authClient } from "./platform/client";
import {
  InboxError,
  notificationCall,
  notificationDestination,
  type Inbox,
  type Notice,
  type Preferences,
} from "./platform/notifications";
import "./notifications.css";

const kinds = {
  review: BookOpen,
  live: CalendarDays,
  correction: Headphones,
  homework: Headphones,
  attendance: Clock,
  validation: CircleCheck,
};
const day = (date: string) =>
  new Date(date).toLocaleString("fr-FR", {
    dateStyle: "medium",
    timeStyle: "short",
  });
const actionLabels = {
  review: "Réviser",
  class: "Voir le planning",
  progress: "Voir le bilan",
};

export function NotificationBell({ page }: { page: string }) {
  const [account, setAccount] = useState<string | null>(null);
  const accountRef = useRef<string | null>(null);
  const generation = useRef(0);
  const loadingRef = useRef(false);
  const writingRef = useRef(false);
  const dialog = useRef<HTMLDialogElement>(null);
  const [inbox, setInbox] = useState<Inbox>();
  const [denied, setDenied] = useState(false);
  const [loadError, setLoadError] = useState(false);
  const [actionError, setActionError] = useState(false);
  const [busy, setBusy] = useState(false);
  const [loading, setLoading] = useState(false);
  const [onlyUnread, setOnlyUnread] = useState(false);
  const [draft, setDraft] = useState<Preferences>();
  const [saved, setSaved] = useState(false);

  useEffect(() => {
    let live = true;
    const { data } = authClient.auth.onAuthStateChange((_event, session) => {
      if (!live) return;
      const next = session?.user.id ?? null;
      if (accountRef.current === next) return;
      accountRef.current = next;
      generation.current++;
      loadingRef.current = false;
      writingRef.current = false;
      if (dialog.current?.open) dialog.current.close();
      setInbox(undefined);
      setDenied(false);
      setLoadError(false);
      setActionError(false);
      setDraft(undefined);
      setBusy(false);
      setLoading(false);
      setSaved(false);
      setAccount(next);
    });
    return () => {
      live = false;
      generation.current++;
      accountRef.current = null;
      data.subscription.unsubscribe();
    };
  }, []);

  const refresh = useCallback(async () => {
    if (
      !account ||
      accountRef.current !== account ||
      loadingRef.current ||
      writingRef.current
    )
      return;
    const seq = ++generation.current;
    loadingRef.current = true;
    setLoading(true);
    try {
      const result = await notificationCall();
      if (generation.current !== seq || accountRef.current !== account) return;
      setInbox(result);
      setDenied(false);
      setLoadError(false);
    } catch (error) {
      if (generation.current !== seq || accountRef.current !== account) return;
      setInbox(undefined);
      if (error instanceof InboxError && error.denied) {
        dialog.current?.close();
        setDenied(true);
      } else setLoadError(true);
    } finally {
      if (generation.current === seq) {
        loadingRef.current = false;
        setLoading(false);
      }
    }
  }, [account]);

  useEffect(() => {
    void refresh();
  }, [refresh, page]);
  useEffect(() => {
    if (!account) return;
    const visible = () => {
      if (!document.hidden) void refresh();
    };
    const timer = window.setInterval(visible, 60_000);
    window.addEventListener("focus", visible);
    document.addEventListener("visibilitychange", visible);
    return () => {
      window.clearInterval(timer);
      window.removeEventListener("focus", visible);
      document.removeEventListener("visibilitychange", visible);
    };
  }, [account, refresh]);

  async function mutate(
    action: "read" | "unread" | "read_all" | "settings",
    payload: { id: string } | Preferences | Record<string, never> = {},
  ) {
    if (!account || accountRef.current !== account || writingRef.current)
      return;
    // Ignore any list response started before this mutation.
    const seq = ++generation.current;
    loadingRef.current = false;
    setLoading(false);
    writingRef.current = true;
    setBusy(true);
    setActionError(false);
    setSaved(false);
    try {
      const result = await notificationCall(action, payload);
      if (generation.current !== seq || accountRef.current !== account) return;
      setInbox(result);
      setLoadError(false);
      if (action === "settings") {
        setDraft(undefined);
        setSaved(true);
      }
      return result;
    } catch (error) {
      if (generation.current !== seq || accountRef.current !== account) return;
      if (error instanceof InboxError && error.denied) {
        // The event may have disappeared (class withdrawal, resolved revision, etc.).
        setInbox(undefined);
        setDraft(undefined);
        setLoadError(true);
      }
      setActionError(true);
    } finally {
      if (generation.current === seq) {
        writingRef.current = false;
        setBusy(false);
      }
    }
  }
  async function openNotice(notice: Notice) {
    if (!inbox) return;
    // Revalidate access and mark read before navigation, even if it was already read.
    const result = await mutate("read", { id: notice.id });
    if (!result || accountRef.current !== account) return;
    if (result.parent && notice.profile) {
      try {
        sessionStorage.setItem(
          "qa-profile:" + result.owner_profile,
          notice.profile,
        );
      } catch {
        /* selection remains explicit in the destination */
      }
    }
    dialog.current?.close();
    window.location.assign(notificationDestination(notice, result));
  }

  if (!account || denied) return null;
  const items = (inbox?.items ?? []).filter((n) => !onlyUnread || !n.read_at);
  function open() {
    setOnlyUnread(false);
    setDraft(undefined);
    setSaved(false);
    setActionError(false);
    if (!dialog.current?.open) dialog.current?.showModal();
    void refresh();
  }
  return (
    <div className="notificationEntry">
      <button
        className="notificationBell"
        type="button"
        aria-haspopup="dialog"
        aria-label={
          inbox?.unread
            ? "Notifications, " + inbox.unread + " non lues"
            : "Notifications"
        }
        onClick={open}
      >
        <Bell aria-hidden="true" size={22} />
        {!!inbox?.unread && (
          <span className="notificationBadge" aria-hidden="true">
            {inbox.unread > 99 ? "99+" : inbox.unread}
          </span>
        )}
      </button>
      <dialog
        ref={dialog}
        className="notificationDialog"
        aria-labelledby="notificationTitle"
      >
        <div className="notificationHead">
          <div>
            <h2 id="notificationTitle">Notifications</h2>
            {inbox && (
              <p aria-live="polite">
                {inbox.unread === 0
                  ? "Tout est à jour"
                  : inbox.unread + " non lue" + (inbox.unread > 1 ? "s" : "")}
              </p>
            )}
          </div>
          <button
            type="button"
            className="notificationIcon"
            aria-label="Fermer les notifications"
            onClick={() => dialog.current?.close()}
          >
            <X size={21} />
          </button>
        </div>
        <div className="notificationToolbar">
          <button
            type="button"
            className="notificationControl"
            disabled={busy || loading || !inbox}
            aria-expanded={!!draft}
            onClick={() => {
              setDraft(draft ? undefined : inbox?.preferences);
              setSaved(false);
              setActionError(false);
            }}
          >
            <Settings2 size={17} /> Préférences
          </button>
          <button
            type="button"
            className="notificationIcon"
            disabled={busy || loading}
            aria-label="Actualiser les notifications"
            onClick={() => void refresh()}
          >
            <RefreshCw size={19} />
          </button>
        </div>
        {actionError && (
          <p className="notificationMessage" role="alert">
            Action non confirmée. Actualisez le centre puis réessayez.
          </p>
        )}
        {saved && (
          <p role="status" className="notificationMessage notificationSuccess">
            Préférences enregistrées.
          </p>
        )}
        {loadError ? (
          <div className="notificationEmpty" role="alert">
            <p>Notifications momentanément indisponibles.</p>
            <button
              className="btn soft"
              type="button"
              disabled={loading || busy}
              onClick={() => {
                setActionError(false);
                void refresh();
              }}
            >
              Réessayer
            </button>
          </div>
        ) : !inbox ? (
          <p className="notificationEmpty" role="status">
            Chargement des notifications…
          </p>
        ) : draft ? (
          <form
            className="notificationSettings"
            onSubmit={(e) => {
              e.preventDefault();
              void mutate("settings", draft);
            }}
          >
            <h3>Vos rappels</h3>
            <p>Les préférences sont personnelles à votre compte.</p>
            <fieldset disabled={busy}>
              <legend className="notificationSr">Types de notifications</legend>
              {inbox.family && !live && (
                <label>
                  <span>Révisions à échéance</span>
                  <input
                    type="checkbox"
                    checked={draft.revision}
                    onChange={(e) =>
                      setDraft({ ...draft, revision: e.target.checked })
                    }
                  />
                </label>
              )}
              <label>
                <span>Cours en direct et annulations</span>
                <input
                  type="checkbox"
                  checked={draft.live}
                  onChange={(e) =>
                    setDraft({ ...draft, live: e.target.checked })
                  }
                />
              </label>
              <label className="notificationSelect">
                <span>Rappel avant le cours</span>
                <select
                  disabled={!draft.live}
                  value={draft.lead_minutes}
                  onChange={(e) =>
                    setDraft({
                      ...draft,
                      lead_minutes: Number(
                        e.target.value,
                      ) as Preferences["lead_minutes"],
                    })
                  }
                >
                  <option value={15}>15 minutes</option>
                  <option value={60}>1 heure</option>
                  <option value={1440}>24 heures</option>
                </select>
              </label>
              <label>
                <span>Devoirs audio et corrections</span>
                <input
                  type="checkbox"
                  checked={draft.homework}
                  onChange={(e) =>
                    setDraft({ ...draft, homework: e.target.checked })
                  }
                />
              </label>
              {inbox.parent && (
                <label>
                  <span>Suivi parental (retards, absences, validations)</span>
                  <input
                    type="checkbox"
                    checked={draft.parent}
                    onChange={(e) =>
                      setDraft({ ...draft, parent: e.target.checked })
                    }
                  />
                </label>
              )}
            </fieldset>
            <section className="notificationPush">
              <strong>Notifications push PWA</strong>
              <p>
                En préparation. Aucun envoi en arrière-plan ni demande
                d’autorisation pour le moment.
              </p>
            </section>
            <div className="notificationActions">
              <button
                type="button"
                className="btn soft"
                disabled={busy}
                onClick={() => setDraft(undefined)}
              >
                Annuler
              </button>
              <button type="submit" className="btn gold" disabled={busy}>
                {busy ? "Enregistrement…" : "Enregistrer"}
              </button>
            </div>
          </form>
        ) : (
          <>
            <div className="notificationFilters">
              <button
                type="button"
                className="notificationControl"
                aria-pressed={!onlyUnread}
                onClick={() => setOnlyUnread(false)}
              >
                Toutes
              </button>
              <button
                type="button"
                className="notificationControl"
                aria-pressed={onlyUnread}
                onClick={() => setOnlyUnread(true)}
              >
                Non lues
              </button>
              <button
                type="button"
                className="notificationControl notificationAll"
                disabled={busy || inbox.unread === 0}
                onClick={() => void mutate("read_all")}
              >
                <CheckCheck size={17} /> Tout marquer lu
              </button>
            </div>
            {items.length === 0 ? (
              <div className="notificationEmpty">
                <Bell size={32} aria-hidden="true" />
                <h3>
                  {onlyUnread
                    ? "Aucune notification non lue"
                    : "Aucune notification"}
                </h3>
                <p>
                  Les rappels apparaîtront ici lorsqu’ils seront disponibles.
                </p>
              </div>
            ) : (
              <ul className="notificationList" aria-label="Rappels">
                {items.map((n) => {
                  const Icon = kinds[n.kind] ?? Bell;
                  return (
                    <li key={n.id} data-unread={!n.read_at}>
                      <span className="notificationGlyph">
                        <Icon size={20} aria-hidden="true" />
                      </span>
                      <div className="notificationCopy">
                        <div className="notificationName">
                          <strong>{n.title}</strong>
                          {!n.read_at && (
                            <span
                              className="notificationDot"
                              aria-label="Non lue"
                            />
                          )}
                        </div>
                        {n.subject && (
                          <span className="notificationSubject">
                            {n.subject}
                          </span>
                        )}
                        <p>{n.body}</p>
                        <time dateTime={n.when_at}>{day(n.when_at)}</time>
                        <div className="notificationItemActions">
                          <button
                            type="button"
                            disabled={busy}
                            className="notificationLink"
                            onClick={() => void openNotice(n)}
                          >
                            {actionLabels[n.target]}
                          </button>
                          <button
                            type="button"
                            disabled={busy}
                            className="notificationRead"
                            onClick={() =>
                              void mutate(n.read_at ? "unread" : "read", {
                                id: n.id,
                              })
                            }
                          >
                            {n.read_at ? "Marquer non lue" : "Marquer lue"}
                          </button>
                        </div>
                      </div>
                    </li>
                  );
                })}
              </ul>
            )}
            {inbox.total > inbox.items.length && (
              <p className="notificationLimit">
                100 notifications récentes affichées.
              </p>
            )}
          </>
        )}
        <p className="notificationFooter">
          Rappels dans Karanta · Actualisation à l’ouverture et pendant la
          consultation.
        </p>
      </dialog>
    </div>
  );
}
