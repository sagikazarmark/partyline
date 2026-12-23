# Examples

| Example | What it is |
| --- | --- |
| [`orders`](orders) | The smallest partyline app: follow an order's status and notes live. The README quick start is a summary of it. Start here |
| [`chat`](chat) | Authentication: a stand-in sign-in, short-lived access tokens, the 4401 refresh path, and sign-out with 4403. Read it before you add auth to your app |
| [`poll`](poll) | The live poll demo: a presenter view and a phone view, both channel modes, and both ways to build a Durable Object. It is deployed as the public demo |

Each example has three crates: `shared` (the channels and event types), `worker` (the Worker and its Durable Objects), and `web` (the Dioxus client).
`orders` has a fourth, [`tail`](orders/tail): a native command-line client on tokio that prints an order's events.

Run any example with one command, in `devenv shell` from the workspace root:

```shell
just examples dev orders
```

Replace `orders` with `chat` or `poll`, then open <http://localhost:8787/>. See [how to run the examples locally](../docs/how-to/run-examples-locally.md) for the manual steps.

`devenv up` runs all three examples. Use `devenv up examples:poll` for just the poll.
The [example module](_devenv.nix) gets `dx` and `worker-build` from the workspace
`Cargo.lock`. The examples and the [test fixture](../e2e/fixture) share a
[locked Wrangler CLI](package-lock.json). Each example's `cloudflare.config.ts`
declares the Worker's SQLite classes and bindings. `wrangler.config.ts` points
at the Dioxus assets in `public/`.

## Deploy to Cloudflare

From `devenv shell`, replace `poll` with the example name:

```shell
just examples package poll          # package production without credentials
just examples package poll preview  # package a preview without credentials
just examples preview poll my-test  # deploy a named preview
just examples deploy poll           # deploy production
```

For the last two commands, use `npx cf auth login` from `examples/` after
`just examples install`, or set `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`
in your environment. The root [`.env.dist`](../.env.dist) lists the account setting.
See [Deploy the demo](poll/README.md#deploy-the-demo) for custom domains.

`package` runs `worker-build` and `dx`, then calls `cf-wrangler`, the build
delegate used by `cf build`, from the shared installation in `examples/`.
The result is a self-contained `.cloudflare/output/v1/` in the Worker's directory.
`cf deploy --prebuilt` and `cf previews deploy --prebuilt` require different
builds, so select `preview` when packaging a preview manually.

### GitHub Actions

[CI](../.github/workflows/ci.yaml) builds, tests and packages all three examples.
After the checks pass, [Deploy](../.github/workflows/deploy.yaml) downloads each
selected Worker's Cloudflare Build Output. It authenticates through
GitHub OIDC and Cloudflare STS. Authorize the repository's `ci.deploy` scope
for the `production` and `preview` environments in STS.

- Pushes to `main` deploy production. The job summary links to the Worker.
- Same-repository pull requests from non-bot authors get a `pr-<number>` preview
  and an updated comment per example. Fork and bot PRs only run checks.
- Only `poll` deploys by default. To change this, set the Actions repository
  variable `DEPLOY_EXAMPLES` to a JSON array, for example `["poll","orders"]`.
  Orders accepts anonymous writes. Before adding `chat`, [replace the stand-in
  sign-in and provision its signing key](chat/README.md#deployment).

Each `entry.js` uses [a shared adapter](namespaces.js) to expose this deployment's
Durable Object namespaces to Rust. A binding that names the production Worker
would send preview traffic to production. Cloudflare's local exports avoid that,
but workers-rs 0.9 expects a different JavaScript constructor name.

Poll uses a separate rate limit namespace for previews. Chat previews get a new
signing key on each deployment. Local `.dev.vars` files stay out of the artifacts.
