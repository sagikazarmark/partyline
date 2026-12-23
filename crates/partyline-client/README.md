# partyline-client

[![crates.io](https://img.shields.io/crates/v/partyline-client?style=flat-square)](https://crates.io/crates/partyline-client)
[![docs.rs](https://img.shields.io/docsrs/partyline-client?style=flat-square)](https://docs.rs/partyline-client)
[![Rust version](https://img.shields.io/crates/msrv/partyline-client?style=flat-square)](https://crates.io/crates/partyline-client)

**Subscribe to a [partyline](https://github.com/sagikazarmark/partyline) channel over a browser or native WebSocket.**

`connect` returns a driver future and never spawns it. Use your browser executor
or run it on Tokio for native socket I/O.

## Quick start

For a browser client, add:

```bash
cargo add partyline-client futures wasm-bindgen-futures
```

In an async function, subscribe to your shared `Orders` channel using the ID
and cursor from an initial snapshot. Supply your application's `apply`,
`refetch`, and `show` handlers.

```rust
use futures::StreamExt;
use partyline_client::{BaseUrl, ClientEvent, ConnectOptions};
use wasm_bindgen_futures::spawn_local;

let (handle, mut events, driver) = partyline_client::connect::<Orders>(ConnectOptions {
    since: Some(head),
    ..ConnectOptions::new(BaseUrl::SameOrigin, order_id.clone())
});

spawn_local(driver);

while let Some(msg) = events.next().await {
    match msg {
        ClientEvent::Event { event, .. } => apply(event),
        ClientEvent::Reset => refetch().await,
        ClientEvent::Status(status) => show(status),
    }
}
```

Keep the handle alive for the lifetime of the subscription. Call `handle.stop()`
to close with code 1000 and end the driver.

## Examples

The [Orders CLI](https://github.com/sagikazarmark/partyline/tree/main/examples/orders/tail)
shows how to set an explicit base URL and follow events with Tokio.

## Feature flags

| Feature | Default | Description |
|---|:---:|---|
| `tracing` | | Log driver inputs and outputs at `trace` and transport errors at `debug`. |
| `web-wake` | | Wake on `visibilitychange`, `online`, `pageshow` from the back-forward cache, `resume` after a freeze, and network changes where supported. |

## Platform support

| Platform | Support | Notes |
|---|---|---|
| Browser | Supported | `BrowserSocket` uses `gloo-net`. The browser sends same-origin cookies during the handshake. |
| Native | Supported | `NativeSocket` uses `tokio-tungstenite`, `rustls`, and Mozilla roots. No system OpenSSL is needed. |

Native targets have no automatic wake source. The default heartbeat detects a
dead socket within 35 seconds.

## Connection status

| Status | Meaning |
| --- | --- |
| `Idle` | Not started |
| `Connecting` | Opening a socket and waiting for `Hello` |
| `Open` | Connected and receiving events |
| `Waiting { retry_in, attempt, last_code }` | Waiting `retry_in` before connect attempt `attempt`. `last_code` is the close code of the failed connection |
| `Unauthorized { retry_in, attempt }` | The server rejected the token. The next connect asks the token provider for a fresh one |
| `Stopped { reason }` | Stopped for good. The driver has ended |

`StopReason` says why the client stopped:

| Reason | Meaning |
| --- | --- |
| `App` | The app called `stop`, or dropped every handle |
| `Closed(code)` | The server closed with a terminal code, such as 4403 |
| `Incompatible { seq }` | The server sent an event this build cannot decode. The app is outdated: ask the user to reload. The client does not reconnect, because the server would replay the same event |
| `InvalidUrl` | The base URL could not be resolved |

## Wake

`handle.wake()` resets the reconnect backoff and connects at once while waiting. A connect attempt in progress that did not start with a wake is replaced, because it likely started while offline. On an open socket it sends a ping with a short timeout, to find a dead socket quickly.

## Authentication

Set a `TokenProvider`. The driver calls it before every connect and puts the result in the `token` query parameter, because browsers cannot set headers on a WebSocket.
After a 4401 close, the provider receives `TokenRequest { refresh: true }`.
See [how to authenticate with Clerk](https://github.com/sagikazarmark/partyline/blob/main/docs/how-to/authenticate-with-clerk.md).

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
