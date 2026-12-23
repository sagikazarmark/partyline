import { exports } from "cloudflare:workers";

// workers-rs 0.9 checks the constructor name in Env::durable_object. Adapt the
// two methods Partyline uses until it accepts LoopbackDurableObjectNamespace.
class DurableObjectNamespace {
  constructor(namespace) {
    this.idFromName = namespace.idFromName.bind(namespace);
    this.get = namespace.get.bind(namespace);
  }
}

// A binding that names a Worker would point previews at production. Resolve
// each namespace from this deployment's exports instead.
export function withNamespaces(Entrypoint, classes) {
  return class extends Entrypoint {
    constructor(ctx, env) {
      const local = { ...env };
      for (const [binding, name] of Object.entries(classes)) {
        local[binding] = new DurableObjectNamespace(exports[name]);
      }
      super(ctx, local);
    }
  };
}
