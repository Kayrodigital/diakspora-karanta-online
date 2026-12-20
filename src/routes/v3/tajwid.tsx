import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/tajwid")({
  head: () => ({ meta: [{ title: "Tajwid · Karanta V3" }] }),
  component: () => <Other page="tajwid" />,
});
