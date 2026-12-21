import { live } from "../platform/releaseGuard";
import {
  ArrowLeft,
  BookOpen,
  ChevronRight,
  Headphones,
  House,
  ShoppingBag,
  UserRound,
} from "lucide-react";
import React from "react";
import { useSaved } from "../platform/demo";
import { V3Link } from "./Link";
export function isCatalogue(page: string) {
  return /^(apprendre|decouverte|cours\/[a-f0-9-]+|lecture\/[a-f0-9-]+)$/.test(
    page,
  );
}
const tabs = [
  ["accueil", "Accueil", House],
  ["apprendre", "Apprendre", BookOpen],
  ["majliss", "Majliss", Headphones],
  ["boutique", "Boutique", ShoppingBag],
  ["espace", "Mon espace", UserRound],
] as const;
// La boutique V3 reste une page d’attente : elle n’est pas proposée pendant la bêta.
const visible = tabs.filter(([k]) => !live || k !== "boutique");
export function Nav({
  page,
  notifications,
}: {
  page: string;
  notifications?: React.ReactNode;
}) {
  return (
    <header
      className={page === "seance" || isCatalogue(page) ? "lessonHeader" : ""}
    >
      <div className="wrap bar">
        <V3Link screen="accueil">
          <img
            className="logo"
            src="/v3/media/logo.webp"
            alt="Diakspora Karanta"
          />
        </V3Link>
        <V3Link className="profile" aria-label="Mon espace" screen="espace">
          <UserRound />
        </V3Link>
        <nav aria-label="Navigation principale">
          {visible.map(([k, t, I]) => (
            <V3Link
              key={k}
              screen={k}
              aria-current={
                (isCatalogue(page) ||
                page === "classe" ||
                page.startsWith("livre") ||
                page === "tajwid" ||
                page === "seance" ||
                page === "alphabet"
                  ? "apprendre"
                  : page) === k
                  ? "page"
                  : undefined
              }
            >
              <I />
              {t}
            </V3Link>
          ))}
        </nav>
        {notifications}
      </div>
    </header>
  );
}
export function Row({
  title,
  sub,
  to,
  glyph,
}: {
  title: string;
  sub?: string;
  to: string;
  glyph?: string;
}) {
  return (
    <V3Link className="row" screen={to}>
      {glyph && (
        <span lang="ar" dir="rtl">
          {glyph}
        </span>
      )}
      <div>
        <b>{title}</b>
        <small>{sub}</small>
      </div>
      <ChevronRight />
    </V3Link>
  );
}
export function Simple({
  title,
  img,
  children,
}: {
  title: string;
  img: string;
  children: React.ReactNode;
}) {
  return (
    <div className="simple">
      <div
        className="cover"
        style={{
          backgroundImage:
            "linear-gradient(90deg,#0a3026 5%,#0a30268c 80%),url(/v3/media/" +
            img +
            ".webp)",
        }}
      >
        <V3Link screen="accueil">
          <ArrowLeft />
          Accueil
        </V3Link>
        <h1>{title}</h1>
      </div>
      <div className="inside">{children}</div>
    </div>
  );
}
export function Notes() {
  const [note, set] = useSaved("notes");
  return (
    <label>
      Mon repère
      <textarea
        value={note}
        onChange={(e) => set(e.target.value)}
        placeholder="Je cherche le mot qui précise la position du livre."
      />
    </label>
  );
}
