import { authClient } from "./client";
export type Learner = { id: string; name: string };
export type Attempt = {
  id: string;
  path: string;
  reply: string | null;
  date: string;
};
export type Roll = {
  learner: string;
  status: string | null;
  absence: boolean;
  work: Attempt[];
};
export type Meeting = {
  id: string;
  title: string;
  start: string;
  end: string;
  link: string | null;
  hasLink: boolean;
  directAllowed: boolean;
  replay: string | null;
  status: string;
  task: string | null;
  roll: Roll[];
};
export type Group = {
  id: string;
  name: string;
  pilot: boolean;
  active: boolean;
  code: string | null;
  courses: Learner[];
  members: Learner[];
  requests: Learner[];
  lessons: Meeting[];
};
export type Board = {
  teacher: boolean;
  courses: Learner[];
  me: string | null;
  groups: Group[];
  pool: Learner[];
  pending: string[];
};
export type Params = Record<string, unknown>;
export type Act = (op: string, p?: Params) => Promise<boolean>;
export async function classCall<T = Board>(op: string, p: Params) {
  const client = authClient as unknown as {
    rpc: (
      name: "qa_classes_v3",
      args: { op: string; p: Params },
    ) => Promise<{ data: T; error: null | { message: string } }>;
  };
  const { data, error } = await client.rpc("qa_classes_v3", { op, p });
  if (error) throw new Error(error.message);
  return data;
}
export function localInput(value: string) {
  const d = new Date(value);
  return new Date(+d - d.getTimezoneOffset() * 60000)
    .toISOString()
    .slice(0, 16);
}
export function calendar(s: Meeting) {
  const stamp = (date: string) =>
    new Date(date).toISOString().replace(/[-:]/g, "").split(".")[0] + "Z";
  const title = s.title.replace(/[\r\n]/g, " ").replace(/[\\;,]/g, "\\$&");
  const data = [
    "BEGIN:VCALENDAR",
    "VERSION:2.0",
    "PRODID:-//Diakspora Karanta//Classes//FR",
    "BEGIN:VEVENT",
    "UID:" + s.id + "@karanta.qa",
    "DTSTAMP:" + stamp(new Date().toISOString()),
    "DTSTART:" + stamp(s.start),
    "DTEND:" + stamp(s.end),
    "SUMMARY:" + title,
    "URL:" + new URL("/v3/classe", window.location.origin).href,
    "BEGIN:VALARM",
    "TRIGGER:-PT15M",
    "ACTION:DISPLAY",
    "DESCRIPTION:Cours Karanta dans 15 minutes",
    "END:VALARM",
    "END:VEVENT",
    "END:VCALENDAR",
    "",
  ].join("\r\n");
  const a = document.createElement("a");
  a.href = URL.createObjectURL(
    new Blob([data], { type: "text/calendar;charset=utf-8" }),
  );
  a.download = "Karanta-" + s.id + ".ics";
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 30000);
}
