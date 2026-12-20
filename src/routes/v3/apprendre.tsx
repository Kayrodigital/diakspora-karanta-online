import { createFileRoute } from "@tanstack/react-router";
import { CataloguePage } from "@/features/v3/catalogue";

export const Route = createFileRoute("/v3/apprendre")({
  head: () => ({ meta: [{ title: "Explorer les cours · Karanta V3" }] }),
  component: () => <CataloguePage page="apprendre" />,
});
