import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/livre0")({
  head: () => ({ meta: [{ title: "An-Nahw Al-Wadih · Karanta V3" }] }),
  component: () => <Other page="livre0" />,
});
