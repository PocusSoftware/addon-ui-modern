import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

export default defineConfig({
  base: "./",
  plugins: [svelte()],
  build: {
    target: "chrome103",
    cssTarget: "chrome103",
    outDir: "../dist",
    emptyOutDir: true,
    rollupOptions: {
      output: {
        inlineDynamicImports: true,
        entryFileNames: "ui.js",
        assetFileNames: (asset) =>
          asset.names[0]?.endsWith(".woff2") ? "[name].[ext]" : "ui.[ext]",
      },
    },
  },
});
