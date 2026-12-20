import { getAccessibleProfiles } from "@/lib/identity/profile-identity";
import { authClient, organizationId } from "./client";
export async function familyAccess() {
  const { data } = await authClient.auth.getSession();
  if (!data.session) return null;
  const {
    data: { user },
    error,
  } = await authClient.auth.getUser();
  if (error || !user) return null;
  const { data: roles, error: roleError } = await authClient
    .from("organization_memberships")
    .select("role")
    .eq("user_id", user.id)
    .eq("organization_id", organizationId)
    .eq("status", "active")
    .in("role", ["learner", "parent"]);
  if (roleError || !roles?.length) return null;
  const profiles = await getAccessibleProfiles(organizationId, authClient);
  const own = profiles.find(
    (p) => p.auth_user_id === user.id && p.status === "active",
  );
  if (!own) return null;
  return {
    profiles: profiles.filter((p) => p.status === "active"),
    own,
    roles: roles.map((r) => r.role),
  };
}

export type Family = NonNullable<Awaited<ReturnType<typeof familyAccess>>>;
export function profileFor(a: Family) {
  const chosen = sessionStorage.getItem("qa-profile:" + a.own.id);
  return (
    (a.roles.includes("parent") && a.profiles.find((p) => p.id === chosen)) ||
    a.own
  );
}
