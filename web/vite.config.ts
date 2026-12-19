import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

export default defineConfig(({ command }) => ({
  define: { __PREVIEW__: JSON.stringify(command === "serve") },
  base: "./",
  plugins: [svelte()],
  build: {
    modulePreload: false,
    target: "chrome103",
    cssTarget: "chrome103",
    outDir: "../dist",
    emptyOutDir: true,
    rollupOptions: {
      output: {
        chunkFileNames: "[name].js",
        entryFileNames: "ui.js",
        assetFileNames: (asset) =>
          asset.names[0]?.endsWith(".woff2") ? "[name].[ext]" : "ui.[ext]",
      },
    },
  },
}));
