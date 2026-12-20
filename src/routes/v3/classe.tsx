import { createFileRoute } from "@tanstack/react-router";
import { Classes } from "@/features/v3/Classes";

export const Route = createFileRoute("/v3/classe")({
  head: () => ({ meta: [{ title: "Mes classes · Karanta V3" }] }),
  component: Classes,
});
