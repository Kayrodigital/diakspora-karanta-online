import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/boutique")({
  head: () => ({ meta: [{ title: "La librairie · Karanta" }] }),
  component: () => <Other page="boutique" />,
});
