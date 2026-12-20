import { createFileRoute } from "@tanstack/react-router";
import { Login } from "@/features/v3/Access";

export const Route = createFileRoute("/v3/connexion")({
  head: () => ({ meta: [{ title: "Connexion QA · Karanta V3" }] }),
  component: Login,
});
