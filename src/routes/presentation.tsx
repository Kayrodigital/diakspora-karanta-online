import { createFileRoute, redirect } from "@tanstack/react-router";
import { Landing } from "@/features/v3/landing/Landing";
import { releaseAllowed } from "@/features/v3/platform/releaseGuard";

export const Route = createFileRoute("/presentation")({
  ssr: false,
  beforeLoad: () => {
    if (!releaseAllowed()) throw redirect({ to: "/" });
  },
  head: () => ({
    meta: [
      { title: "Diakspora Karanta — Le savoir se transmet, sans frontières" },
      {
        name: "description",
        content:
          "Découvrez Karanta, l’académie en ligne d’arabe et de sciences islamiques. Cours vidéo, parcours d’apprentissage et enseignements audio.",
      },
      { name: "robots", content: import.meta.env.VITE_KARANTA_V3_RELEASE === "production" && import.meta.env.VITE_VERCEL_ENV === "production" ? "index,follow" : "noindex,nofollow" },
      { name: "theme-color", content: "#0a3026" },
    ],
  }),
  component: Landing,
});
