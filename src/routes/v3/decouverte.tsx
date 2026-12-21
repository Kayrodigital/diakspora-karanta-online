import { createFileRoute } from "@tanstack/react-router";
import { CataloguePage } from "@/features/v3/catalogue";

export const Route = createFileRoute("/v3/decouverte")({
  head: () => ({ meta: [{ title: "Comprendre une phrase · Karanta" }] }),
  component: () => <CataloguePage page="decouverte" />,
});
