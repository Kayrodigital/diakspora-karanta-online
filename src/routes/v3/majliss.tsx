import { createFileRoute } from "@tanstack/react-router";
import { Majliss, type MajlissSearch } from "@/features/v3/Majliss";
function screen() {
  const search = Route.useSearch();
  return <Majliss search={search} />;
}
export const Route = createFileRoute("/v3/majliss")({
  head: () => ({ meta: [{ title: "Majliss · Karanta V3" }] }),
  validateSearch: (raw: Record<string, unknown>): MajlissSearch => {
    const out: MajlissSearch = {};
    for (const key of ["village", "teacher", "recording"] as const) {
      const value = raw[key];
      if (typeof value === "string" && /^[a-f0-9-]{36}$/i.test(value))
        out[key] = value;
    }
    return out;
  },
  component: screen,
});
