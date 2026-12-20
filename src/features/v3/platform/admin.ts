import { authClient } from "./client";
import type { SupabaseClient } from "@supabase/supabase-js";
export async function adminCall<T>(
  op: string,
  p: Record<string, unknown> = {},
): Promise<T> {
  const { data, error } = await (authClient as unknown as SupabaseClient).rpc(
    "qa28_admin",
    { op, p },
  );
  if (error)
    throw new Error(
      error.code === "42501"
        ? "Accès refusé."
        : error.code === "P0001"
          ? error.message
          : "Opération impossible. Actualisez le tableau.",
    );
  return data as T;
}
export type Entry = {
  id: string;
  parent: string;
  kind: "book" | "chapter" | "session" | "resource";
  title: string;
  summary?: string;
  tier?: string;
  allowed: boolean;
  swap?: Entry;
};
export type Proposal = {
  id: string;
  book: string;
  title: string;
  old: Entry;
  next: Entry;
  stale: boolean;
};
export type Board = {
  actor: string;
  people: {
    id: string;
    name: string;
    roles: Record<string, string>;
    staff?: string;
    enabled: boolean;
  }[];
  subjects: { id: string; name: string }[];
  books: {
    id: string;
    subject: string;
    stage: string;
    title: string;
    rev: number;
    course?: string;
    count: number;
  }[];
  queue: Proposal[];
  enrollments: { user: string; course: string; status: string }[];
  grants: { user: string; resource: string; until: string }[];
  history: {
    at: string;
    action: string;
    label: string;
    name: string;
    old: unknown;
    next: unknown;
  }[];
};
