import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/livre1")({
  head: () => ({ meta: [{ title: "Mukhtasar Al-Akhdari · Karanta V3" }] }),
  component: () => <Other page="livre1" />,
});
