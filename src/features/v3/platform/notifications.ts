import type { SupabaseClient } from "@supabase/supabase-js";
import { authClient } from "./client";

export type Preferences = {
  revision: boolean;
  live: boolean;
  homework: boolean;
  parent: boolean;
  lead_minutes: 15 | 60 | 1440;
};
export type Notice = {
  id: string;
  kind:
    "review" | "live" | "correction" | "homework" | "attendance" | "validation";
  title: string;
  body: string;
  subject: string | null;
  profile: string | null;
  target: "review" | "class" | "progress";
  is_child: boolean;
  when_at: string;
  event_at: string;
  read_at: string | null;
};
export type Inbox = {
  owner_profile: string;
  family: boolean;
  parent: boolean;
  teacher: boolean;
  preferences: Preferences;
  unread: number;
  total: number;
  items: Notice[];
};
export class InboxError extends Error {
  constructor(public denied: boolean) {
    super("Notifications indisponibles");
  }
}
export async function notificationCall(
  action: "list" | "read" | "unread" | "read_all" | "settings" = "list",
  payload: { id: string } | Preferences | Record<string, never> = {},
): Promise<Inbox> {
  const { data, error } = await (authClient as unknown as SupabaseClient).rpc(
    "qa27_center",
    {
      p_action: action,
      p_payload: payload,
    },
  );
  if (error || !data) throw new InboxError(error?.code === "42501");
  return data as Inbox;
}

export function notificationDestination(notice: Notice, inbox: Inbox) {
  // Only application-owned routes. Never trust a URL from a notification.
  if (notice.target === "class") return "/v3/classe";
  const space = inbox.parent ? "/v3/parent" : "/v3/eleve";
  return notice.target === "review" ? space + "#revisions" : space;
}
