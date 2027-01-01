import { defineConfig, exports } from "../../examples/fixture-config.ts";

export default defineConfig({
  worker: {
    name: "partyline-e2e-fixture",
    compatibilityDate: "2026-09-01",
    entrypoint: "entry.js",
    workersDev: false,
    exports: {
      TickChannel: exports.durableObject({ storage: "sqlite" }),
      LegacyChannel: exports.durableObject({ storage: "sqlite" }),
      RoomChannel: exports.durableObject({ storage: "sqlite" }),
    },
  },
});
