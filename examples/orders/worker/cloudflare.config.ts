import { bindings, defineConfig, exports } from "cf/config";

export default defineConfig({
  worker: {
    name: "partyline-orders",
    compatibilityDate: "2026-09-01",
    entrypoint: "entry.js",
    previewUrls: true,
    env: {
      ASSETS: bindings.assets(),
    },
    exports: {
      OrderChannel: exports.durableObject({ storage: "sqlite" }),
    },
    assets: {
      notFoundHandling: "single-page-application",
      runWorkerFirst: ["/api/*", "/partyline/*"],
    },
  },
});
