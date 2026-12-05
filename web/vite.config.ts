import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
export default defineConfig({
  plugins: [vue()],
  base: "/fabric/",
  server: {
    proxy: {
      "/fabric/api": {
        target: "http://127.0.0.1:18082",
        rewrite: (p) => p.replace("/fabric", ""),
      },
      "/fabric/media": {
        target: "http://127.0.0.1:18082",
        rewrite: (p) => p.replace("/fabric", ""),
      },
    },
  },
});
