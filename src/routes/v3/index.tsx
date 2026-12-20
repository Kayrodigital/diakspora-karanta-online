import { createFileRoute } from "@tanstack/react-router";
import { Home } from "@/features/v3/Home";

export const Route = createFileRoute("/v3/")({
  head: () => ({ meta: [{ title: "Accueil · Karanta V3" }] }),
  component: Home,
});
