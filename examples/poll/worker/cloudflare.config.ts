import { bindings, defineConfig, exports } from "cf/config";

export default defineConfig(({ isPreview }) => ({
  worker: {
    name: "partyline-poll",
    compatibilityDate: "2026-09-01",
    entrypoint: "entry.js",
    previewUrls: true,
    // domains: ["partyline.example.com"],
    env: {
      ASSETS: bindings.assets(),
      VOTE_LIMITER: bindings.rateLimit({
        namespace: isPreview ? "1002" : "1001",
        simple: { limit: 20, period: 10 },
      }),
    },
    exports: {
      PollObject: exports.durableObject({ storage: "sqlite" }),
      ActivityChannel: exports.durableObject({ storage: "sqlite" }),
    },
    assets: {
      notFoundHandling: "single-page-application",
      runWorkerFirst: ["/api/*", "/partyline/*"],
    },
  },
}));
