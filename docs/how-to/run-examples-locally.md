# How to run the examples locally

This guide shows two ways to run an example on your machine: one `just` command, or the tools by hand.

| Example | Open |
| --- | --- |
| `orders` | <http://localhost:8787/> in two tabs |
| `chat` | <http://localhost:8787/> in two browsers |
| `poll` | <http://localhost:8787/present> and <http://localhost:8787/> |

## With just: one command

You need [devenv](https://devenv.sh). It provides Rust, `dx`, `worker-build`, Node.js, and [just](https://just.systems). The recipes install the locked Cloudflare CLI and Wrangler. From the workspace root:

```bash
devenv shell
just examples dev orders
```

Replace `orders` with `chat` or `poll`. The command builds the Worker and the web client, then runs `wrangler dev` on port 8787 until you stop it with Ctrl-C.
Pass another port as a second argument: `just examples dev chat 8788`.

For `chat`, the command copies `.dev.vars.example` to `.dev.vars` if `.dev.vars` does not exist, so the Worker has a development `SESSION_SECRET`.

`just examples dev-all` runs all three at once, on ports 8787 (orders), 8788 (chat), and 8789 (poll).
You can also use `devenv up` or start one managed process, such as `devenv up examples:chat`.
Devenv allocates another port if the preferred port is busy.
To list every recipe:

```bash
just --list examples
```

## By hand

You need the Dioxus CLI (`dx`), `worker-build` (`cargo install worker-build`), and Node.js.

```bash
# From the workspace root. dx fails inside a member directory.
npm ci --prefix examples --ignore-scripts
dx bundle --package orders-web --platform web --release
mkdir -p examples/orders/worker/public
cp -r target/dx/orders-web/release/web/public/. examples/orders/worker/public/

cd examples/orders/worker
worker-build --release
../../node_modules/.bin/wrangler dev --experimental-new-config
```

For another example, replace `orders` in the paths and in the package name.
For `chat`, first copy `examples/chat/worker/.dev.vars.example` to `.dev.vars`.

`wrangler dev` does not pick up new assets while it runs: restart it after each web build.

## Change the styles

All three web clients use Tailwind CSS v4 through the Dioxus CLI. Edit
`web/style.css` or the classes in `web/index.html` and `web/src/` inside the example.
`dx` compiles the result to `web/assets/style.css`. The `asset!` macro
checks for that file at compile time, so include the regenerated CSS when
committing a style change. This keeps `cargo check` usable without `dx`.

## Follow an order from the terminal

With the orders example running, the native client in [`examples/orders/tail`](../../examples/orders/tail) prints each event and status change:

```bash
cargo run -p orders-tail -- http://localhost:8787 demo
```

`demo` is the order the web client shows. Change its status in the browser and watch the terminal.

## Run the end-to-end tests

```bash
# Against all three examples and the e2e fixture
just e2e

# Against one example
just examples e2e orders
```

The tests run their Workers under `wrangler dev` on ports 8790 to 8793 and stop them when they end, so they do not clash with `just examples dev` on ports 8787 to 8789.

See [Testing](../testing.md) for every test layer.

## Related

- [Deploy to Cloudflare](deploy-to-cloudflare.md)
- [Examples](../../examples/README.md)
