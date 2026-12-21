import { createFileRoute } from "@tanstack/react-router";
import { Other } from "@/features/v3/Other";

export const Route = createFileRoute("/v3/alphabet")({
  head: () => ({ meta: [{ title: "Alphabet · Karanta" }] }),
  component: () => <Other page="alphabet" />,
});
