# How to deploy a partyline Worker to Cloudflare

This guide covers what a partyline Worker needs in production: the Durable Object migrations, secrets, a custom domain, and rate limits.
The poll example's [cloudflare.config.ts](../../examples/poll/worker/cloudflare.config.ts) shows SQLite exports, bindings and rate limits. [Chat](#chat-signing-key) uses a signing secret.

## Deploy

For an app with a `wrangler.toml` like the [tutorial](../tutorial/first-channel.md), run these commands from the Worker's directory after building the web client into `public/`:

```bash
npx wrangler login
npx wrangler deploy
```

`wrangler deploy` runs the `[build]` command if configured, uploads the Worker and the assets, and applies new migrations.

## Deploy the poll

The [poll](../../examples/poll/README.md) uses the Cloudflare CLI (`cf`).
Cloudflare creates the SQLite-backed `PollObject` and `ActivityChannel`
classes and the `VOTE_LIMITER` binding. The poll needs no secrets, KV or D1.
To use your own subdomain, set `domains: ["partyline.example.com"]` in the
[Worker configuration](../../examples/poll/worker/cloudflare.config.ts),
replacing the example with a domain in your Cloudflare account.

Enter `devenv shell` at the workspace root. Authenticate with the CLI:

```bash
just examples install
(cd examples && npx cf auth login)
```

Alternatively, export `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`.
The token needs permission to edit Workers and, for a custom domain, to
edit Workers Routes on that zone. Cloudflare creates the DNS record.

Build and deploy your own copy:

```bash
just examples deploy poll
```

Open `/present` on the resulting URL and scan the QR code on a phone to vote.
For a separate copy with isolated Durable Objects and its own rate limit
namespace, run `just examples preview poll my-test` instead.

### Package without deploying

`just examples package poll` builds the client and Worker and packages
`.cloudflare/output/v1/` in the Worker directory without using credentials.
Use `just examples package poll preview` for a preview: the two builds
are not interchangeable.

To reproduce the production steps manually from the workspace root:

```bash
npm ci --prefix examples --ignore-scripts
dx bundle --package poll-web --platform web --release
mkdir -p examples/poll/worker/public
cp -r target/dx/poll-web/release/web/public/. examples/poll/worker/public/
cd examples/poll/worker
worker-build --release
../../node_modules/.bin/cf-wrangler build
```

To publish the result, run `../../node_modules/.bin/cf deploy --prebuilt`
from `examples/poll/worker/`.

### Chat signing key

Replace the [simulated sign-in](../../examples/chat/README.md#limitations)
before making Chat public. For the first deployment, create a JSON file
outside the repository with a `SESSION_SECRET` property containing a random
string of at least 32 characters. Pass its absolute path from the workspace root:

```bash
just examples deploy chat --secrets-file /path/to/chat-secrets.json
```

Later production deployments inherit the secret. Pass a new file to rotate it.

Before creating Chat previews or enabling Chat in `DEPLOY_EXAMPLES`, set a
**different** random `SESSION_SECRET` of at least 32 characters in the Worker's
Preview base config. From the repository root after `just examples install`:

```bash
examples/node_modules/.bin/wrangler preview base-config secret put SESSION_SECRET --worker-name partyline-chat
```

New previews share this preview-only key and keep it across redeployments.
Existing previews with their own key can keep that override; recreate them
to pick up the base config.

Orders accepts anonymous writes, so add authorization before publishing it.

## Durable Object migrations

The hub stores its log in SQLite, so every class that embeds a hub must use the SQLite storage backend.
In `cloudflare.config.ts`, declare the class with `exports.durableObject({ storage: "sqlite" })`.
In `wrangler.toml`, declare it in the migration that creates the class:

```toml
[[durable_objects.bindings]]
name = "POLL_OBJECT"
class_name = "PollObject"

[[migrations]]
tag = "v1"
new_sqlite_classes = ["PollObject", "ActivityChannel"]
```

Rules for later changes:

- **Never edit an applied migration.** Add a new one with a new tag, such as `v2`.
- **A new class** goes in `new_sqlite_classes` of the new migration.
- **A renamed class** goes in `renamed_classes = [{ from = "Old", to = "New" }]`. Without it, the old objects and their logs are lost to the new name.
- **A class created without SQLite** cannot switch to it. A hub in it logs `partyline: creating tables failed`. Create a new SQLite class and move to it.
- **The class name is the struct name**, from `#[durable_object]` or `channel_object!`.

## Secrets

Values like signing keys are secrets, not `[vars]`. Set them per Worker:

```bash
npx wrangler secret put SESSION_SECRET
```

For `wrangler dev`, put them in `.dev.vars` next to `wrangler.toml`, and keep that file out of git. The chat example ships a `.dev.vars.example`.
Read a secret in the Worker with `env.secret("SESSION_SECRET")?.to_string()`.

partyline itself needs no secret.

## A custom domain

Run a public deployment on a custom domain. Zone-level rate limiting and firewall rules then apply to it.

```toml
routes = [{ pattern = "partyline.example.com", custom_domain = true }]
```

The zone must be in the same Cloudflare account. `wrangler deploy` creates the DNS record and the certificate.
The client connects to the page's own origin by default, so the web client needs no change.

## Rate limits

A public write route needs a rate limit. The poll example limits votes per client IP with the Workers rate limiting binding:

```toml
[[ratelimits]]
name = "VOTE_LIMITER"
namespace_id = "1001"
simple = { limit = 20, period = 10 }
```

```rust
let limiter = ctx.env.rate_limiter("VOTE_LIMITER")?;
let ip = req.headers().get("cf-connecting-ip")?.unwrap_or_default();
if !limiter.limit(ip).await?.success {
    return Response::error("Too many votes", 429);
}
```

`period` is 10 or 60 seconds. The limit is per Cloudflare location and is approximate, so treat it as abuse protection, not as an exact quota.
The socket itself is read-only, so connects need no rate limit for correctness. Use zone-level rules if you need one.

## Assets and routing

The Worker serves the Dioxus build as static assets, so the socket is same-origin: cookies work and CORS is not needed.

```toml
[assets]
directory = "./public"
binding = "ASSETS"
not_found_handling = "single-page-application"
run_worker_first = ["/api/*", "/partyline/*"]
```

Without `/partyline/*` in `run_worker_first`, upgrades get `index.html` and fail.

## Compatibility date

The examples pin `compatibilityDate: "2026-09-01"`, the date partyline is tested with.
Hibernation, the WebSocket auto-response, and close handling depend on compatibility flags, so test before you move an existing Worker to a much newer date.

## Before going public

- [ ] Every hub class uses SQLite storage.
- [ ] Required secrets are set on the Worker.
- [ ] Write routes have a rate limit.
- [ ] The connect route authorizes, or the channel is meant to be public.
- [ ] Retention suits the audience: `HubConfig::retain_events`, `retain_for`. See [Limits](../explanation/limits.md).
- [ ] Test-only routes are not deployed.

## Related

- [Try the live poll](../../examples/poll/README.md#try-it)
- [Debug a connection](debug-a-connection.md)
- [Hibernation and cost](../explanation/hibernation-and-cost.md)
