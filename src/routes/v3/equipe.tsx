import { createFileRoute } from "@tanstack/react-router";
import { Team } from "@/features/v3/Team";
export const Route = createFileRoute("/v3/equipe")({
  head: () => ({ meta: [{ title: "Espace équipe · Karanta" }] }),
  component: Team,
});
