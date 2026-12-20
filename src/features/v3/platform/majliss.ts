import type { SupabaseClient } from "@supabase/supabase-js";
import type {
  MajlissVillage,
  MajlissTeacher,
  MajlissTeacherVillage,
  MajlissRecording,
  MediaProgress,
} from "@/features/majliss/majliss-data";
import { getAccessibleProfiles } from "@/lib/identity/profile-identity";
import { authClient, catalogClient, organizationId } from "./client";

type Village = Pick<MajlissVillage, "id" | "name" | "slug" | "description">;
type Teacher = Pick<
  MajlissTeacher,
  "id" | "display_name" | "slug" | "biography"
>;
type Membership = Pick<
  MajlissTeacherVillage,
  "village_id" | "teacher_id" | "order_index"
>;
export type Recording = Pick<
  MajlissRecording,
  | "id"
  | "title"
  | "slug"
  | "description"
  | "teacher_id"
  | "village_id"
  | "duration_seconds"
  | "language"
  | "order_index"
>;
export type Catalog = {
  villages: Village[];
  teachers: Teacher[];
  links: Membership[];
  recordings: Recording[];
};
export type Position = Pick<
  MediaProgress,
  | "recording_id"
  | "position_seconds"
  | "duration_seconds"
  | "last_played_at"
  | "completed_at"
>;
export type Library = { history: Position[]; favorites: string[] };
export type Identity =
  | { kind: "guest" }
  | { kind: "session" }
  | { kind: "profile"; profile: string; actor: string; name: string };
export const keyFor = (i: Identity) =>
  i.kind === "profile" ? i.actor + ":" + i.profile : i.kind;
export const emptyLibrary = (): Library => ({ history: [], favorites: [] });
const pub = catalogClient as unknown as SupabaseClient;
const member = authClient as unknown as SupabaseClient;
const guestKey = "karanta-v3-majliss-guest-v1";
function fail(error: { message: string } | null) {
  if (error) throw new Error(error.message);
}

export async function loadCatalog(): Promise<Catalog> {
  const [v, t, l, r] = await Promise.all([
    pub
      .from("majliss_villages")
      .select("id,name,slug,description")
      .eq("organization_id", organizationId)
      .eq("status", "published")
      .lte("published_at", new Date().toISOString())
      .order("order_index")
      .order("name"),
    pub
      .from("majliss_teachers")
      .select("id,display_name,slug,biography")
      .eq("organization_id", organizationId)
      .eq("status", "published")
      .lte("published_at", new Date().toISOString())
      .order("order_index")
      .order("display_name"),
    pub
      .from("majliss_teacher_villages")
      .select("village_id,teacher_id,order_index")
      .eq("organization_id", organizationId)
      .order("order_index"),
    pub
      .from("majliss_recordings")
      .select(
        "id,title,slug,description,teacher_id,village_id,duration_seconds,language,order_index",
      )
      .eq("organization_id", organizationId)
      .eq("status", "published")
      .eq("review_status", "approved")
      .eq("access_tier", "free")
      .eq("media_type", "audio")
      .in("processing_status", ["ready", "needs_normalization"])
      .lte("published_at", new Date().toISOString())
      .order("order_index")
      .order("recorded_on", { ascending: false, nullsFirst: false }),
  ]);
  [v, t, l, r].forEach((x) => fail(x.error));
  const villages = (v.data ?? []) as Village[],
    teachers = (t.data ?? []) as Teacher[];
  const links = ((l.data ?? []) as Membership[]).filter(
    (x) =>
      villages.some((y) => y.id === x.village_id) &&
      teachers.some((y) => y.id === x.teacher_id),
  );
  const recordings = ((r.data ?? []) as Recording[]).filter((x) =>
    links.some(
      (y) => y.village_id === x.village_id && y.teacher_id === x.teacher_id,
    ),
  );
  return { villages, teachers, links, recordings };
}
export async function resolveIdentity(): Promise<Identity> {
  const { data, error } = await authClient.auth.getSession();
  fail(error);
  if (!data.session) return { kind: "guest" };
  const actor = data.session.user.id;
  const profiles = await getAccessibleProfiles(organizationId, authClient);
  const own = profiles.find(
    (p) => p.auth_user_id === actor && p.status === "active",
  );
  if (!own) return { kind: "session" };
  const chosen = sessionStorage.getItem("qa-profile:" + own.id);
  const p =
    profiles.find((p) => p.id === chosen && p.status === "active") ?? own;
  return {
    kind: "profile",
    profile: p.id,
    actor,
    name: p.preferred_name || p.full_name || "Mon profil",
  };
}
export async function loadLibrary(i: Identity): Promise<Library> {
  if (i.kind === "guest") {
    try {
      const x = JSON.parse(localStorage.getItem(guestKey) || "null");
      return {
        history: Array.isArray(x?.history)
          ? x.history
              .filter(
                (p: Position) =>
                  typeof p.recording_id === "string" &&
                  Number.isFinite(p.position_seconds),
              )
              .slice(0, 40)
          : [],
        favorites: Array.isArray(x?.favorites)
          ? x.favorites
              .filter((id: unknown) => typeof id === "string")
              .slice(0, 100)
          : [],
      };
    } catch {
      return emptyLibrary();
    }
  }
  if (i.kind === "session") return emptyLibrary();
  const [h, f] = await Promise.all([
    member
      .from("profile_media_progress")
      .select(
        "recording_id,position_seconds,duration_seconds,last_played_at,completed_at",
      )
      .eq("organization_id", organizationId)
      .eq("profile_id", i.profile)
      .order("last_played_at", { ascending: false })
      .limit(40),
    member
      .from("profile_media_favorites")
      .select("recording_id")
      .eq("organization_id", organizationId)
      .eq("profile_id", i.profile)
      .order("created_at", { ascending: false })
      .limit(100),
  ]);
  fail(h.error);
  fail(f.error);
  return {
    history: (h.data ?? []) as Position[],
    favorites: (f.data ?? []).map(
      (x: { recording_id: string }) => x.recording_id,
    ),
  };
}
export function saveGuest(l: Library) {
  try {
    localStorage.setItem(guestKey, JSON.stringify(l));
  } catch {
    /* private mode/quota */
  }
}
export function clearGuest() {
  try {
    localStorage.removeItem(guestKey);
  } catch {
    /* unavailable */
  }
}
export async function savePosition(i: Identity, p: Position) {
  if (i.kind !== "profile") return;
  // Même table et clé que le lecteur historique. La date de lecture est confirmée par le serveur.
  const { error } = await member.from("profile_media_progress").upsert(
    {
      organization_id: organizationId,
      profile_id: i.profile,
      actor_user_id: i.actor,
      recording_id: p.recording_id,
      position_seconds: p.position_seconds,
      duration_seconds: p.duration_seconds,
      completed_at: p.completed_at,
    },
    { onConflict: "profile_id,recording_id" },
  );
  fail(error);
}
export async function saveFavorite(i: Identity, id: string, on: boolean) {
  if (i.kind !== "profile") return;
  const query = on
    ? member
        .from("profile_media_favorites")
        .insert({
          organization_id: organizationId,
          profile_id: i.profile,
          recording_id: id,
        })
    : member
        .from("profile_media_favorites")
        .delete()
        .eq("organization_id", organizationId)
        .eq("profile_id", i.profile)
        .eq("recording_id", id);
  const { error } = await query;
  if (on && error?.code === "23505") return;
  fail(error);
}
const demos: Record<string, string> = {
  "https://karanta.invalid/v3/media/majliss-demo-1.mp3":
    "/v3/media/majliss-demo-1.mp3",
  "https://karanta.invalid/v3/media/majliss-demo-2.mp3":
    "/v3/media/majliss-demo-2.mp3",
};
export async function resolveSource(id: string): Promise<string> {
  // Revalider au moment du clic. La RLS contrôle aussi village, professeur, revue et gratuité.
  const { data, error } = await pub
    .from("majliss_recordings")
    .select("media_url,storage_bucket,storage_path,slug")
    .eq("id", id)
    .eq("organization_id", organizationId)
    .eq("status", "published")
    .eq("review_status", "approved")
    .eq("access_tier", "free")
    .eq("media_type", "audio")
    .in("processing_status", ["ready", "needs_normalization"])
    .lte("published_at", new Date().toISOString())
    .maybeSingle();
  fail(error);
  if (!data) throw new Error("Contenu retiré ou indisponible.");
  if (data.storage_bucket === "majliss-ingestion" && data.storage_path) {
    const { data: signed, error: signError } = await pub.storage
      .from("majliss-ingestion")
      .createSignedUrl(data.storage_path, 900);
    fail(signError);
    if (signed?.signedUrl) return signed.signedUrl;
  }
  if (data.slug.startsWith("qa-majliss-audio-") && demos[data.media_url])
    return demos[data.media_url];
  // Les URL externes non vérifiées et les médias vidéo ne sont pas lus via ce lecteur.
  throw new Error("Format audio ou source à vérifier.");
}
