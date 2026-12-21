import { live } from "./platform/releaseGuard";
import { Outlet, useLocation } from "@tanstack/react-router";
import type { CSSProperties } from "react";
import { useEffect } from "react";
import tokens from "./domain/tokens.json";
import "./theme.css";
import "./catalogue.css";
import { Feedback } from "./Feedback";
import { Nav } from "./ui/Elements";
import { NotificationBell } from "./Notifications";
import { MajlissProvider, MajlissMini } from "./MajlissPlayer";
const theme = Object.fromEntries(
  [
    ...Object.entries(tokens.color),
    ["target", tokens.target + "px"],
    ["radius", tokens.radius + "px"],
  ].map(([key, v]) => ["--" + key, v]),
) as CSSProperties;
export function Shell() {
  const pathname = useLocation({ select: (l) => l.pathname });
  const search = useLocation({ select: (l) => l.searchStr });
  const detailId = new URLSearchParams(search).get("recording");
  const page = pathname.replace(/^\/v3\/?/, "").replace(/\/$/, "") || "accueil";
  useEffect(() => {
    document
      .querySelector<HTMLElement>("#karanta-main")
      ?.focus({ preventScroll: true });
  }, [pathname]);
  useEffect(() => {
    if (
      "serviceWorker" in navigator &&
      window.isSecureContext &&
      import.meta.env.PROD
    ) {
      navigator.serviceWorker
        .register("/v3/sw.js", { scope: "/v3/" })
        .catch(() => console.warn("Mode hors ligne indisponible"));
    }
  }, []);
  return (
    <MajlissProvider>
      <div className="kv3" style={theme} lang="fr">
        <Nav page={page} notifications={<NotificationBell page={page} />} />
        <main tabIndex={-1} id="karanta-main" key={page}>
          <Outlet />
        </main>
        <MajlissMini detailId={page === "majliss" ? detailId : null} />
        <div className="wrap"><Feedback /></div>
        <footer>
          {live ? "Karanta · Bêta gratuite" : "Karanta V3 · Catalogue QA · Suivi connecté"}
          {page === "seance" ? " · Voix de synthèse" : ""}
        </footer>
      </div>
    </MajlissProvider>
  );
}
