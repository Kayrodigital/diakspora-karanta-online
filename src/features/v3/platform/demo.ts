import { useEffect, useState } from "react";
export const profiles = ["Visiteur", "Aminata", "Moussa"];
export let person = 0;
try {
  person = Math.max(
    0,
    profiles.indexOf(sessionStorage.getItem("karanta:qa:person") || ""),
  );
} catch {}
const scoped = (k: string) =>
  person ? "local-profile-" + person + ":" + k : k;
export function changePerson(i: number) {
  person = i;

  try {
    sessionStorage.setItem("karanta:qa:person", profiles[i]);
  } catch {}
}
const memory: Record<string, string> = {};
export function saved(k: string) {
  k = scoped(k);
  try {
    return localStorage.getItem("karanta:demo:v3:" + k) ?? memory[k] ?? "";
  } catch {
    return memory[k] ?? "";
  }
}
export function save(k: string, v: string) {
  k = scoped(k);
  memory[k] = v;
  try {
    localStorage.setItem("karanta:demo:v3:" + k, v);
  } catch {
    /* session temporaire */
  }
}
export function useSaved(k: string) {
  let [s, set] = useState(() => saved(k));
  useEffect(() => {
    const refresh = () => set(saved(k));
    window.addEventListener("karanta-" + k, refresh);
    return () => window.removeEventListener("karanta-" + k, refresh);
  }, [k]);
  return [
    s,
    (v: string) => {
      save(k, v);
      set(v);
      window.dispatchEvent(new Event("karanta-" + k));
    },
  ] as const;
}
