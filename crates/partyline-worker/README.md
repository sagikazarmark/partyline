# partyline-worker

[![crates.io](https://img.shields.io/crates/v/partyline-worker?style=flat-square)](https://crates.io/crates/partyline-worker)
[![docs.rs](https://img.shields.io/docsrs/partyline-worker?style=flat-square)](https://docs.rs/partyline-worker)
[![Rust version](https://img.shields.io/crates/msrv/partyline-worker?style=flat-square)](https://crates.io/crates/partyline-worker)

**Host WebSocket channels in a Cloudflare Durable Object.**

The [partyline](https://github.com/sagikazarmark/partyline) hub uses SQLite storage
and lets objects hibernate with sockets open. By default each channel ID is one Durable Object that owns the sockets and the event log. One object can also hold several channels, so it can change its state and publish to all of them in one turn.

- **`Hub`**: embed it in your own Durable Object, or generate the object with `channel_object!`. `Hub::channel` reaches one of several channels in the object.
- **`Connect`**: forward a client's WebSocket upgrade from the Worker.
- **`Publisher`**: publish, read the head, close sockets by tag, and reset a channel.
- **`reject`**: refuse an upgrade with a close code, such as 4401 or 4403.

## Quick start

In your Worker crate, add the hub and Workers runtime:

```bash
cargo add partyline-worker worker
```

Import the `Orders` channel from your [shared crate](https://docs.rs/partyline)
and declare its Durable Object in `src/lib.rs`:

```rust
partyline_worker::channel_object! {
    /// Durable Object for the orders channel.
    pub struct OrderChannel: Orders;
}
```

For a second channel, `Activity`, you can customize retention:

```rust
use partyline_worker::HubConfig;

partyline_worker::channel_object! {
    pub struct ActivityChannel: Activity {
        config = HubConfig::default().retain_events(500);
    }
}
```

The struct name is the `class_name` in the wrangler configuration.
`#[durable_object]` emits absolute `::worker::` paths, so your crate must depend on `worker` under that name.

Bind the class and configure a SQLite migration, then forward authorized
upgrades to it. The [first channel tutorial](https://github.com/sagikazarmark/partyline/blob/main/docs/tutorial/first-channel.md)
walks through the configuration and a working client.

## Feature flags

| Feature | Default | Description |
|---|:---:|---|
| `http` | | Enable `Connect::forward_http` for `http::Request`, including [axum](https://github.com/sagikazarmark/partyline/blob/main/docs/how-to/use-with-axum.md). |

## Embed the hub by hand

An object that owns its own state or routes embeds the hub as a field.
`hub_handlers!` writes the `websocket_message`, `websocket_close`, `websocket_error`, and `alarm` handlers, so none is missed.
`Hub::fetch_with` calls a closure with each event that `Publisher::publish` sends, before the hub stores and sends it, so the object applies the event to its own state in the same turn:

```rust
impl DurableObject for OrderChannel {
    fn new(state: State, _env: Env) -> Self {
        Self { hub: Hub::new(state, HubConfig::default()) }
    }

    async fn fetch(&self, req: Request) -> Result<Response> {
        self.hub.fetch_with(req, |event| self.apply(event)).await
    }

    partyline_worker::hub_handlers!(hub);
}
```

See [`examples/orders`](https://github.com/sagikazarmark/partyline/tree/main/examples/orders) for the full object.

## Share the alarm

A Durable Object has one alarm, and a Log-mode hub uses it for age-based trimming.
An object that needs its own alarm uses `hub_websocket_handlers!` and writes `alarm` itself:

- Schedule with `Hub::schedule_alarm(at_ms)`. It keeps the earlier of the current alarm and `at_ms`, and the hub schedules its trimming the same way.
- In `alarm`, call `Hub::on_alarm` first, then do the object's own work only if it is due, then schedule its next time again. The alarm can fire early for either side.

See `PollObject` in [`examples/poll`](https://github.com/sagikazarmark/partyline/tree/main/examples/poll).

## Use it from the Worker

Route parameters usually arrive percent-encoded, because the client encodes the channel ID in the connect path. Decode the ID with `decode_segment` before you pass it to `Connect` or `Publisher`, so both name the same Durable Object. axum's `Path` extractor decodes for you, and `Connect::from_path` matches `/partyline/{channel}/{id}` and decodes the ID in one step.

```rust
// Forward a client upgrade. Authorize first.
let response = Connect::<Orders>::new(&order_id)
    .tag(&user_id)
    .forward(&env, "ORDER_CHANNEL", req)
    .await?;

// Publish from any code path.
let cursor = Publisher::<Orders>::new(&env, "ORDER_CHANNEL")?
    .publish(&order_id, &OrderEvent::StatusChanged { status })
    .await?;

// Close a user's sockets on sign-out. 4403 stops the client.
Publisher::<Orders>::new(&env, "ORDER_CHANNEL")?
    .close_tagged(&order_id, &user_id, close::FORBIDDEN)
    .await?;
```

## Defaults

| Setting | Default |
| --- | --- |
| Retention, Log mode | 1,000 events or 24 hours, whichever is smaller |
| Retention, Latest mode | 1 event |
| Largest event | 64 KiB, set with `HubConfig::max_event_bytes`. Aim for under 16 KB: send IDs and let the client fetch large payloads |
| Largest replay | 8 MiB, set with `HubConfig::max_replay_bytes`. A client further behind gets `Reset` |

`Connect::forward` removes the `token` query parameter before it forwards the upgrade, so tokens stay out of the Durable Object's request logs.
One Durable Object accepts at most 32,768 WebSocket connections.
A socket carries at most 9 app tags of at most 256 characters each. The hub adds a tenth for the socket's channel, and reserves the prefix `partyline:`.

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
