# partyline-dioxus

[![crates.io](https://img.shields.io/crates/v/partyline-dioxus?style=flat-square)](https://crates.io/crates/partyline-dioxus)
[![docs.rs](https://img.shields.io/docsrs/partyline-dioxus?style=flat-square)](https://docs.rs/partyline-dioxus)
[![Rust version](https://img.shields.io/crates/msrv/partyline-dioxus?style=flat-square)](https://crates.io/crates/partyline-dioxus)

**Follow [partyline](https://github.com/sagikazarmark/partyline) channels from Dioxus 0.7 components.**

The hooks own the driver's lifetime, expose status and cursor as signals,
and open no sockets during server-side rendering.

## Quick start

In your Dioxus web application:

```bash
cargo add partyline-dioxus
```

For a Worker serving a Latest-mode channel named `tally` with `u64` events,
render the current vote count. In a real app, share the channel definition
with the Worker.

```rust
use dioxus::prelude::*;
use partyline_dioxus::{Channel, ChannelOptions, Mode, use_channel_latest};

struct Tally;

impl Channel for Tally {
    const NAME: &'static str = "tally";
    const MODE: Mode = Mode::Latest;
    type Event = u64;
}

#[component]
fn Votes() -> Element {
    let (tally, _channel) = use_channel_latest::<Tally>(ChannelOptions::new("poll-1"));
    match tally() {
        Some(count) => rsx! { p { "Votes: {count}" } },
        None => rsx! { p { "Waiting for votes…" } },
    }
}
```

On the web, the socket connects to the page origin by default. Use
`PartylineProvider` to set the base URL, token provider, and client configuration.

## Examples

- [Orders](https://github.com/sagikazarmark/partyline/tree/main/examples/orders) loads a snapshot and subscribes from its cursor.
- [Poll](https://github.com/sagikazarmark/partyline/tree/main/examples/poll) combines both channel modes.

## Choosing a hook

| Hook | Use it for | Returns |
| --- | --- | --- |
| `use_channel::<C>(options, on_message)` | Any channel. Full control over events and resets | `UseChannel`: `status()`, `cursor()`, `wake()`, `reconnect()` |
| `use_channel_latest::<C>(options)` | Latest-mode channels | `ReadSignal<Option<C::Event>>` and the handle |
| `use_channel_reducer::<C, S>(options, initial, reduce, refetch)` | Log-mode channels that fold events into state | `ReadSignal<S>` and the handle |

## Lifecycle

- **Start.** The driver starts from an effect. Effects do not run during server-side rendering.
- **Stop.** On unmount the hook closes the socket with 1000.
- **Change.** When the channel ID changes, the hook stops the old driver and starts a new one from the new `since`. When the effective base URL or client config changes, or after `reconnect()`, it starts a new one from the current cursor. A new handler or token provider does not restart the driver: the latest one is called.
- **Disable.** `ChannelOptions::enabled(false)` stops the driver, keeps the cursor, and sets the status to `Stopped { reason: StopReason::App }`. Enabling again resumes from the cursor.
- **Wake.** On wasm, the client wakes on `visibilitychange`, `online`, `pageshow` from the back-forward cache, `resume`, and network changes.

A client that receives an event it cannot decode stops with `Stopped { reason: StopReason::Incompatible { .. } }` instead of reconnecting. The app is older than the server: ask the user to reload.

## Reducer

`use_channel_reducer` folds events into state, and refetches the state after a reset:

```rust
let (order, channel) = use_channel_reducer::<Orders, Order, _, _, _>(
    ChannelOptions::new(id.clone()).since(head),
    move || initial.clone(),                      // the state at `since`, again after an ID change
    |order, event| order.apply(&event),
    move || fetch_order(id.clone()),               // Result<(Order, Cursor), impl Display>
);
```

Events that arrive during a refetch are buffered and applied to the fresh state when they are newer than its head. A failed refetch is logged with `tracing` and retried after 1 s, doubling up to 30 s. A change of channel ID resets the state with `initial` and discards a refetch in flight.

Two components subscribing independently to the same channel open two sockets.

## Acknowledgements

Partyline is inspired by [PartyKit](https://www.partykit.io/). It is unaffiliated
with Cloudflare or PartyKit and is not wire-compatible with PartyServer or partysocket.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <https://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally submitted
for inclusion in the work by you, as defined in the Apache-2.0 license, shall be
dual licensed as above, without any additional terms or conditions.
