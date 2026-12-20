import { createFileRoute } from "@tanstack/react-router";
import { Shell } from "@/features/v3/Shell";
export const Route = createFileRoute("/v3")({
  ssr: false,
  component: Shell,
  head: () => ({
    meta: [
      { name: "robots", content: "noindex,nofollow" },
      { name: "theme-color", content: "#0a3026" },
    ],
    links: [{ rel: "manifest", href: "/v3/manifest.webmanifest" }],
  }),
});
