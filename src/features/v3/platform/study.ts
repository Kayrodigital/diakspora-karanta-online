import { authClient } from "./client";
export type Study = {
  session_id: string;
  resource_id: string | null;
  seconds: number;
  viewed: string;
  attempts: number;
  correct: boolean | null;
};
export type Thread = {
  available: boolean;
  items: { id: string; author: string; body: string }[];
};
export async function study<T = unknown>(
  profile: string,
  action: "open" | "position" | "messages" | "ask" | "exercise" | "list",
  session?: string,
  extra: { p_body?: string; p_resource?: string; p_seconds?: number } = {},
): Promise<T> {
  const args = {
    p_profile: profile,
    p_action: action,
    p_session: session,
    ...extra,
  };
  // Fonction installée uniquement dans la base QA, absente des types de production.
  const client = authClient as unknown as {
    rpc: (
      name: "qa_study_v3",
      params: typeof args,
    ) => Promise<{ data: T; error: unknown }>;
  };
  const { data, error } = await client.rpc("qa_study_v3", args);
  if (error) throw error;
  return data;
}
export const journal = (id: string) => study<Study[]>(id, "list");
export const clock = (sec: number) =>
  Math.floor(sec / 60) + ":" + String(sec % 60).padStart(2, "0");
