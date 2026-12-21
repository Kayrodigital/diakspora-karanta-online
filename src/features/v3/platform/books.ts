import { live } from "./releaseGuard";
// En production, les livres importés portent de nouveaux identifiants, fournis à la construction.
const env =
  (import.meta as ImportMeta & { env?: Record<string, string> }).env ?? {};
const book = (imported: string | undefined, qa: string) =>
  !live ? qa : /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/.test(imported ?? "") ? imported! : "";
export const nahou = book(env.VITE_KARANTA_NAHOU_ID, "152dae1f-3f6b-41af-a2e7-6ff10e120e01");
export const akhdari = book(env.VITE_KARANTA_AKHDARI_ID, "cbfcd804-4499-4def-9496-7485e3fae821");
export const tajwid = book(env.VITE_KARANTA_TAJWID_ID, "aff45b88-0d49-4573-a7c5-ce550d0efe2e");
export const tafsir = book(env.VITE_KARANTA_TAFSIR_ID, "4972b20c-794b-447a-a61a-322d3741a220");
export const bookScreen = (id: string) => (id ? "cours/" + id : "apprendre");
