export type MeetingProvider = "meet" | "zoom" | "teams";

export function meetingLink(input: string): string | undefined {
  for (const candidate of input.match(/https:\/\/[^\s<>"']+/gi) ?? []) {
    try {
      const url = new URL(candidate.replace(/[).,;\]}]+$/, ""));
      const hostname = url.hostname;
      if (url.protocol !== "https:" || url.username || url.password || url.port) continue;
      if (url.pathname === "/") continue;
      if (
        hostname === "meet.google.com" ||
        /^(?:[a-z0-9-]+\.)?zoom\.us$/.test(hostname) ||
        hostname === "teams.microsoft.com"
      ) return url.toString();
    } catch {
      continue;
    }
  }
}

export function meetingProvider(link: string): MeetingProvider {
  const hostname = new URL(link).hostname;
  if (hostname === "meet.google.com") return "meet";
  if (hostname === "teams.microsoft.com") return "teams";
  return "zoom";
}
