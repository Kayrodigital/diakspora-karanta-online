import { build } from "esbuild";
await build({
  nodePaths: ["karanta-v3/node_modules"],
  entryPoints: ["karanta-v3/main.tsx"],
  bundle: true,
  minify: true,
  external: ["media/*"],
  outfile: "public/v3/app.js",
  define: { "process.env.NODE_ENV": '"production"' },
});
