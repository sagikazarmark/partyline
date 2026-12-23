# partyline

[![crates.io](https://img.shields.io/crates/v/partyline?style=flat-square)](https://crates.io/crates/partyline)
[![docs.rs](https://img.shields.io/docsrs/partyline?style=flat-square)](https://docs.rs/partyline)
[![Rust version](https://img.shields.io/crates/msrv/partyline?style=flat-square)](https://crates.io/crates/partyline)

**Define typed channels and test how clients recover from dropped connections.**

This is the I/O-free core of [partyline](https://github.com/sagikazarmark/partyline).
It runs on native targets and `wasm32-unknown-unknown`.

## Quick start

In the library crate shared by the Worker and client, install:

```bash
cargo add partyline
cargo add serde --features derive
```

Define your channel in `src/lib.rs`:

```rust
use partyline::{Channel, Mode};
use serde::{Deserialize, Serialize};

#[derive(Clone, Serialize, Deserialize)]
pub enum OrderEvent {
    StatusChanged { status: String },
}

pub struct Orders;

impl Channel for Orders {
    const NAME: &'static str = "orders";
    const MODE: Mode = Mode::Log;
    type Event = OrderEvent;
}
```

Use `Mode::Latest` when a client that missed updates only needs the final value.
Use `Mode::Log` only where a missed intermediate event is a bug.

## Examples

Add this test to the same file and run `cargo test`. The loopback harness
simulates a dropped socket and verifies that the client catches up.

```rust
#[test]
fn replay_after_disconnect() {
    use partyline::testing::{Faults, Loopback};

    let mut link = Loopback::<Orders>::new(1, Faults::NONE);
    link.start();
    link.settle();
    link.disconnect();
    let seq = link.publish(&OrderEvent::StatusChanged { status: "shipped".into() });
    link.settle();
    assert_eq!(link.events()[0].0, seq);
    assert_eq!(link.client().cursor(), Some(link.head()));
}
```

## Documentation

- [Choose a channel mode](https://github.com/sagikazarmark/partyline/blob/main/docs/explanation/choosing-a-mode.md)
- [Inject faults and test recovery](https://github.com/sagikazarmark/partyline/blob/main/docs/how-to/test-your-app-with-loopback.md)
- [Read the wire protocol](https://github.com/sagikazarmark/partyline/blob/main/docs/protocol.md)

## Modules

| Module | Contents |
| --- | --- |
| `frame` | `ServerFrame`, `Cursor`, `Mode`, connect parameters, close codes |
| `codec` | JSON encoding |
| `client` | The sans-IO client state machine: backoff, heartbeat, dedupe, gap detection |
| `server` | The replay decision, the retention policy, the `Log` trait, and the in-memory `MemLog` |
| `testing` | A loopback harness that runs the client against the server logic over a faulty pipe |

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
