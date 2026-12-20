import { createClient } from "@supabase/supabase-js";
import { qaPreviewAllowed } from "./releaseGuard";
import type { Database } from "@/integrations/supabase/types";
export const organizationId = "889bf42c-6b84-480b-9cda-8a5b47046eee";
const origin = "https://wtwrxxuqdvtfkkeimird.supabase.co";
const publishable = "sb_publishable_NuOnwzzJgfRknyw_k0xexQ_IZTjGfXQ";

function isolated(session: boolean, recovery = false) {
  return createClient<Database>(origin, publishable, {
    auth: {
      persistSession: session,
      autoRefreshToken: session,
      detectSessionInUrl: false,
      storageKey: recovery
        ? "karanta-v3-qa-recovery"
        : session
          ? "karanta-v3-qa-session"
          : "karanta-v3-qa-public",
      storage:
        session && typeof window !== "undefined"
          ? window.sessionStorage
          : undefined,
    },
    global: {
      fetch: (input, options) => {
        if (typeof window === "undefined" || !qaPreviewAllowed())
          throw Error("Karanta V3 : environnement QA uniquement");
        const url = new URL(
          input instanceof Request ? input.url : input.toString(),
        );
        if (url.origin !== origin) throw Error("Destination QA invalide");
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
