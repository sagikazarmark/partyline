# partyline

[![CI](https://img.shields.io/github/actions/workflow/status/sagikazarmark/partyline/ci.yaml?style=flat-square&label=CI)](https://github.com/sagikazarmark/partyline/actions/workflows/ci.yaml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/sagikazarmark/partyline/badge?style=flat-square)](https://securityscorecards.dev/viewer/?uri=github.com/sagikazarmark/partyline)
[![crates.io](https://img.shields.io/crates/v/partyline?style=flat-square)](https://crates.io/crates/partyline)
[![docs.rs](https://img.shields.io/docsrs/partyline?style=flat-square)](https://docs.rs/partyline)
[![Rust version](https://img.shields.io/crates/msrv/partyline?style=flat-square)](https://crates.io/crates/partyline)

**Send resumable events from Cloudflare Durable Objects to Rust clients over WebSockets.**

Define an event type once and share it between your Worker and client. When a
connection drops, the client reconnects with its last cursor. An order tracker
can replay retained status changes; a live poll can skip straight to the latest tally.

[Live demo](https://partyline-poll.mark-sagikazar.workers.dev/) · [Examples](examples/) · [Documentation](docs/README.md) · [API reference](https://docs.rs/partyline)

## Features

- 🦀 **Shared types** — Use the same Rust channel definition on both sides.
- 🔄 **Automatic recovery** — Reconnect with backoff and discard duplicate events.
- 📡 **Two channel modes** — Replay a log or synchronize just the latest value.
- 🔀 **Multiple channels** — Publish to a shared feed and private views in one Durable Object turn.
- 💤 **Hibernation** — Keep sockets open while the Durable Object sleeps.
- 🪝 **Dioxus hooks** — Read connection status, fold events into state, or follow a live value.
- 🧪 **Offline testing** — Simulate disconnects and retries in virtual time.

## Crates

| Crate | Description | Version | Documentation |
|---|---|---|---|
| [`partyline`](crates/partyline/) | Define shared channels and test replay offline. | [![crates.io](https://img.shields.io/crates/v/partyline?style=flat-square)](https://crates.io/crates/partyline) | [![docs.rs](https://img.shields.io/docsrs/partyline?style=flat-square)](https://docs.rs/partyline) |
| [`partyline-worker`](crates/partyline-worker/) | Host the channel in a Durable Object and publish events from a Worker. | [![crates.io](https://img.shields.io/crates/v/partyline-worker?style=flat-square)](https://crates.io/crates/partyline-worker) | [![docs.rs](https://img.shields.io/docsrs/partyline-worker?style=flat-square)](https://docs.rs/partyline-worker) |
| [`partyline-client`](crates/partyline-client/) | Connect a browser or native client without Dioxus. | [![crates.io](https://img.shields.io/crates/v/partyline-client?style=flat-square)](https://crates.io/crates/partyline-client) | [![docs.rs](https://img.shields.io/docsrs/partyline-client?style=flat-square)](https://docs.rs/partyline-client) |
| [`partyline-dioxus`](crates/partyline-dioxus/) | Subscribe in components with hooks for events, snapshots, and reducers. | [![crates.io](https://img.shields.io/crates/v/partyline-dioxus?style=flat-square)](https://crates.io/crates/partyline-dioxus) | [![docs.rs](https://img.shields.io/docsrs/partyline-dioxus?style=flat-square)](https://docs.rs/partyline-dioxus) |

## Quick start

Try a disconnect and replay locally with the same client state machine and
replay rules used by the network transports. No Cloudflare account is needed.

```bash
cargo new replay-demo
cd replay-demo
cargo add partyline
```

Replace `src/main.rs` with:

```rust
use partyline::testing::{Faults, Loopback};
use partyline::{Channel, Mode};

struct Orders;

impl Channel for Orders {
    const NAME: &'static str = "orders";
    const MODE: Mode = Mode::Log;
    type Event = String;
}

fn main() {
    let mut link = Loopback::<Orders>::new(1, Faults::NONE);
    link.start();
    link.settle();
    link.publish(&"packed".to_owned());
    link.settle();

    link.disconnect();
    link.publish(&"shipped".to_owned());
    link.settle();

    for (seq, status) in link.events() {
        println!("{seq}: {status}");
    }
}
```

```bash
cargo run
```

The client prints `1: packed` and `2: shipped` in order, even though the second
event was published while it was offline. `settle()` advances the virtual clock.

Next, [build your first channel](docs/tutorial/first-channel.md) with a real
Worker and Dioxus client. The tutorial covers the shared crate, SQLite-backed
Durable Object, WebSocket upgrade route, and subscription.

## Examples

| Example | What to try |
|---|---|
| [Orders](examples/orders/) | Follow an order from its initial snapshot, then receive updates in Dioxus or a [native CLI](examples/orders/tail/). |
| [Chat](examples/chat/) | Refresh a short-lived access token and close sockets on sign-out. |
| [Poll](examples/poll/) | Run a [live poll](https://partyline-poll.mark-sagikazar.workers.dev/) with a presenter screen and phone voters. |

[Run the examples locally](docs/how-to/run-examples-locally.md) to try them with your own changes.

## Documentation

| I want to… | Start here |
|---|---|
| Understand connection and replay | [How partyline works](docs/explanation/how-it-works.md) |
| Pick a delivery model | [Choosing a mode](docs/explanation/choosing-a-mode.md) |
| Avoid a gap after fetching initial state | [Load, then subscribe](docs/how-to/load-then-subscribe.md) |
| Test recovery without a network | [Loopback testing](docs/how-to/test-your-app-with-loopback.md) |
| Deploy a Worker | [Deploy to Cloudflare](docs/how-to/deploy-to-cloudflare.md) |
| Implement a client in another language | [Protocol reference](docs/protocol.md) |

See the [documentation index](docs/README.md) for all guides.

## Feature flags

### `partyline-client`

| Feature | Default | Description |
|---|:---:|---|
| `tracing` | | Log driver inputs, outputs, and transport errors. |
| `web-wake` | | Probe the connection when a browser tab resumes or the network changes. Enabled by `partyline-dioxus` on WASM. |

### `partyline-worker`

| Feature | Default | Description |
|---|:---:|---|
| `http` | | Use `Connect::forward_http` with `http::Request`, including [axum](docs/how-to/use-with-axum.md). |

## Platform support

| Platform | Support | Notes |
|---|---|---|
| Cloudflare Workers | Supported | Use SQLite-backed Durable Objects for the hub. |
| Browser | Supported | The client uses browser WebSockets and defaults to the page origin in Dioxus. |
| Native | Supported | Desktop, mobile, and CLI clients use Tokio for socket I/O. |

## Compatibility

The four packages share one release version and declare Rust 1.91 as the minimum.
The hooks target Dioxus 0.7. For clients that stay open across deployments, see
[evolving event types](docs/how-to/evolve-event-types.md).

## Delivery guarantees

Log mode uses at-least-once delivery with per-channel sequence numbers and
client-side deduplication. If the cursor is too old, replay exceeds its budget,
or the channel was reset, the client receives `Reset`. Refetch the snapshot and
its cursor together. Latest mode intentionally skips intermediate values.
See [retention and replay limits](docs/explanation/limits.md).

## Security considerations

Authenticate the caller and authorize access to the requested channel before
forwarding an upgrade. Apply the same checks to writes. A channel ID is not a
credential. The Orders example accepts anonymous writes and Chat uses a
stand-in sign-in flow; replace these before public deployment.

## Related projects

| Project | Description |
|---|---|
| [dioxus-clerk](https://github.com/sagikazarmark/dioxus-clerk) | [Authenticate connections with Clerk](docs/how-to/authenticate-with-clerk.md) and close a user's sockets on sign-out. |

## Acknowledgements

Partyline is inspired by [PartyKit](https://www.partykit.io/). It is an
independent implementation, unaffiliated with Cloudflare or PartyKit, and is
not wire-compatible with PartyServer or partysocket.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 license, shall be
dual licensed as above, without any additional terms or conditions.
