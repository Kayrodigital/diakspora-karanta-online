import { createFileRoute } from "@tanstack/react-router";
import { PrivateSpace } from "@/features/v3/Access";
import { redirect } from "@tanstack/react-router";
import { familyAccess } from "@/features/v3/platform/access";
export const Route = createFileRoute("/v3/parent")({
  beforeLoad: async () => {
    const access = await familyAccess().catch(() => null);
    if (!access?.roles.includes("parent"))
      throw redirect({ to: "/v3/connexion", replace: true });
  },
  head: () => ({ meta: [{ title: "Ma famille · Karanta V3" }] }),
  component: () => <PrivateSpace role="parent" />,
});
