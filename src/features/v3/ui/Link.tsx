import { Link } from "@tanstack/react-router";
import type { ComponentProps } from "react";
const paths = {
  accueil: "/v3",
  apprendre: "/v3/apprendre",
  decouverte: "/v3/decouverte",
  seance: "/v3/seance",
  connexion: "/v3/connexion",
  espace: "/v3/espace",
  alphabet: "/v3/alphabet",
  majliss: "/v3/majliss",
  boutique: "/v3/boutique",
  classe: "/v3/classe",
  tajwid: "/v3/tajwid",
  livre0: "/v3/livre0",
  livre1: "/v3/livre1",
  livre2: "/v3/livre2",
} as const;
export function V3Link({
  screen,
  ...props
}: Omit<ComponentProps<"a">, "href" | "ref"> & { screen: string }) {
  const [type, id] = screen.split("/");
  if (type === "cours" && id)
    return <Link {...props} to="/v3/cours/$bookId" params={{ bookId: id }} />;
  if (type === "lecture" && id)
    return (
      <Link {...props} to="/v3/lecture/$sessionId" params={{ sessionId: id }} />
    );
  const to = paths[screen as keyof typeof paths];
  if (!to) throw Error("Écran Karanta inconnu");
  return <Link {...props} to={to} activeOptions={{ exact: true }} />;
}
