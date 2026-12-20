import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/espace")({
  head: () => ({ meta: [{ title: "Mon espace · Karanta V3" }] }),
  component: () => <Other page="espace" />,
});
