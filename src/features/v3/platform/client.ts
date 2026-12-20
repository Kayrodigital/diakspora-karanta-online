import { createClient } from "@supabase/supabase-js";
import { releaseAllowed, live, liveOrigin, liveKey } from "./releaseGuard";
import type { Database } from "@/integrations/supabase/types";
export const organizationId = live ? "390a6abd-8712-490c-8f8d-846165bf9f9f" : "889bf42c-6b84-480b-9cda-8a5b47046eee";
const origin = live ? liveOrigin : "https://wtwrxxuqdvtfkkeimird.supabase.co";
const publishable = live ? liveKey : "sb_publishable_NuOnwzzJgfRknyw_k0xexQ_IZTjGfXQ";

const prefix = live ? "karanta-v3-live-" : "karanta-v3-qa-";
function isolated(session: boolean, recovery = false) {
  return createClient<Database>(origin, publishable, {
    auth: {
      persistSession: session,
      autoRefreshToken: session,
      detectSessionInUrl: false,
      storageKey: recovery
        ? prefix + "recovery"
        : session
          ? prefix + "session"
          : prefix + "public",
      storage:
        session && typeof window !== "undefined"
          ? window.sessionStorage
          : undefined,
    },
    global: {
      fetch: (input, options) => {
        if (typeof window === "undefined" || !releaseAllowed())
          throw Error("Karanta V3 : environnement non autorisé");
        const url = new URL(
          input instanceof Request ? input.url : input.toString(),
        );
        if (url.origin !== origin) throw Error("Destination invalide");
        const headers = new Headers(options?.headers);
        if (headers.get("Authorization") === "Bearer " + publishable)
          headers.delete("Authorization");
        return fetch(input, {
          ...options,
          headers,
          credentials: "omit",
          redirect: "error",
          referrerPolicy: "no-referrer",
          signal: options?.signal ?? AbortSignal.timeout(25000),
        });
      },
    },
  });
}
export const catalogClient = isolated(false);
export const authClient = isolated(true);

export const recoveryClient = isolated(false, true);
