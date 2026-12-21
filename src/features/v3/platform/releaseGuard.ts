export function qaHostAllowed(hostname: string, target?: string): boolean {
  if (target === "production") return false;
  const host = hostname.toLowerCase();
  return (
    host === "localhost" ||
    host === "127.0.0.1" ||
    host === "[::1]" ||
    /^diakspora-karanta-online-[a-z0-9-]+\.vercel\.app$/.test(host)
  );
}


type ReleaseEnv = {
  VITE_VERCEL_ENV?: string;
  VITE_KARANTA_V3_RELEASE?: string;
  VITE_SUPABASE_URL?: string;
  VITE_SUPABASE_PUBLISHABLE_KEY?: string;
  VITE_KARANTA_LIVE_EMAILS?: string;
};
const env = (import.meta as ImportMeta & { env?: ReleaseEnv }).env ?? {};
export const liveOrigin = "https://tcbxscwgorxixlwyiico.supabase.co";
export function releaseMode(host: string, vars: ReleaseEnv) {
  if (vars.VITE_KARANTA_V3_RELEASE === "production") {
    return vars.VITE_VERCEL_ENV === "production" &&
      host === "karanta.diakspora.com" &&
      vars.VITE_SUPABASE_URL === liveOrigin &&
      /^sb_publishable_[A-Za-z0-9_-]+$/.test(vars.VITE_SUPABASE_PUBLISHABLE_KEY ?? "")
      ? "production" : "blocked";
  }
  if (vars.VITE_KARANTA_V3_RELEASE && vars.VITE_KARANTA_V3_RELEASE !== "qa") return "blocked";
  return qaHostAllowed(host, vars.VITE_VERCEL_ENV) ? "qa" : "blocked";
}
// Explicit opt-in, set only once the notification worker is confirmed. Anything else means manual sharing.
export function shareNotice(host: string, vars: ReleaseEnv) {
  const mode = releaseMode(host, vars);
  if (mode === "qa") return "En test, partagez cette invitation vous-même. Les e-mails automatiques sont désactivés.";
  return mode === "production" && vars.VITE_KARANTA_LIVE_EMAILS === "enabled"
    ? "Les élèves recevront automatiquement un e-mail d’invitation. Vous pouvez également partager le lien directement."
    : "Partagez cette invitation avec vos élèves par WhatsApp ou par e-mail.";
}
export const liveShareNotice = typeof window === "undefined" ? "" : shareNotice(window.location.hostname, env);
export const live = typeof window !== "undefined" &&
  releaseMode(window.location.hostname, env) === "production";
export const liveKey = live ? env.VITE_SUPABASE_PUBLISHABLE_KEY! : "";
export function releaseAllowed() {
  if (typeof window === "undefined") return true; // client-only routes, fetch still denied on server
  return releaseMode(window.location.hostname, env) !== "blocked" &&
    (!live || window.location.protocol === "https:");
}
