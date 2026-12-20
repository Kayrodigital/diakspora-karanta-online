import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/classe")({
  head: () => ({ meta: [{ title: "Lecture arabe · Karanta V3" }] }),
  component: () => <Other page="classe" />,
});
