import { useQuery } from "@tanstack/react-query";
import { loadLearningCatalog } from "@/features/learning/learning-data";
import { catalogClient, organizationId } from "./client";
export type Node = { id: string; title: string; order_index: number | null };
export type Session = Node & {
  summary: string | null;
  duration_minutes: number | null;
  access_tier: string;
  lesson_resources: (Node & { resource_type: string })[];
};
export type Lesson = Node & { sessions: Session[] };
export type Chapter = Node & { lessons: Lesson[] };
export type Book = {
  id: string;
  title: string;
  description: string | null;
  level: string | null;
  chapters: Chapter[];
};
export type Subject = { id: string; name: string; books: Book[] };
function order<T extends Node>(list: T[]) {
  return [...list].sort(
    (a, b) =>
      (a.order_index ?? 0) - (b.order_index ?? 0) || a.id.localeCompare(b.id),
  );
}

async function readCatalogue(): Promise<Subject[]> {
  const data = await loadLearningCatalog(undefined, {
    client: catalogClient,
    organizationId,
  });
  if (!data.enabled) return [];
  const { data: resources, error } = await catalogClient
    .from("lesson_resources")
    .select("id,session_id,title,order_index,resource_type")
    .eq("organization_id", organizationId)
    .eq("status", "active")
    .eq("access_tier", "free")
    .eq("distribution_authorized", true);
  if (error) throw error;
  return order(data.subjects.map((d) => ({ ...d, title: d.name }))).map(
    (d) => ({
      ...d,
      books: data.books
        .filter(
          (b) =>
            b.subject_id === d.id &&
            b.id !== "7d1d247e-6b96-47ad-a726-d39407a0aa22",
        )
        .sort((a, b) => a.title.localeCompare(b.title, "fr"))
        .map((b) => ({
          ...b,
          chapters: order(data.chapters.filter((c) => c.book_id === b.id)).map(
            (c) => ({
              ...c,
              lessons: order(
                data.lessons.filter((l) => l.chapter_id === c.id),
              ).map((l) => ({
                ...l,
                sessions: order(
                  data.sessions.filter(
                    (s) => s.lesson_id === l.id && s.access_tier === "free",
                  ),
                ).map((s) => ({
                  ...s,
                  access_tier: "free",
                  lesson_resources: order(
                    resources.filter((r) => r.session_id === s.id),
                  ),
                })),
              })),
            }),
          ),
        })),
    }),
  );
}
export function useQA(active: boolean) {
  const query = useQuery({
    queryKey: ["v3", "public", organizationId],
    queryFn: readCatalogue,
    enabled: active,
    staleTime: 60000,
    retry: false,
    networkMode: "always",
  });
  return {
    rows: query.isError ? undefined : query.data,
    state: query.isFetching ? "loading" : query.isError ? "error" : "ready",
    refresh: () => void query.refetch(),
  };
}
