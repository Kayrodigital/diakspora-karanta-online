import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/livre2")({
  head: () => ({ meta: [{ title: "Tafsir du Coran · Karanta V3" }] }),
  component: () => <Other page="livre2" />,
});
