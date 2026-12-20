import { createFileRoute } from "@tanstack/react-router";
import { Session } from "@/features/v3/Lesson";

export const Route = createFileRoute("/v3/seance")({
  head: () => ({ meta: [{ title: "Séance · Karanta V3" }] }),
  component: Session,
});
