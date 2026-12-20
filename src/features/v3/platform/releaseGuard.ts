/** V3 still relies on services specific to the QA database.
 * The existing production application must not call that database.
 * Remove this restriction only with the production service migration.
 */
export function qaHostAllowed(hostname: string, target?: string): boolean {
  if (target === "production") return false;
  const host = hostname.toLowerCase();
  return (
    host === "localhost" ||
    host === "127.0.0.1" ||
    host === "[::1]" ||
    /^diakspora-karanta-online-[a-z0-9-]+\.vercel\.app$/.test(host)
  );
}

export function qaPreviewAllowed(): boolean {
  const target = (
    import.meta as ImportMeta & {
      env?: { VITE_VERCEL_ENV?: string };
    }
  ).env?.VITE_VERCEL_ENV;
  if (target === "production") return false;
  // The route is client-only. During route preloading on the server, no
  // request to QA may be made via the isolated client below.
  if (typeof window === "undefined") return true;
  return qaHostAllowed(window.location.hostname, target);
}
