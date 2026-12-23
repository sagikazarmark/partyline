# Partyline orders CLI example

**Follow an order from the terminal with [Partyline](../../../README.md).**

`orders-tail` prints events and connection status changes using the native
`partyline-client` transport on Tokio, without Dioxus.

[Project](../../../README.md) · [Orders](../README.md) · [Documentation](../../../docs/README.md) · [API reference](https://docs.rs/partyline-client)

## Run locally

Start the [orders app](../README.md#run-locally) and open <http://localhost:8787/>.
From the repository root in a second terminal with Rust installed, run:

```bash
cargo run -p orders-tail -- http://localhost:8787 demo
```

Once the status is `Open`, change the order status and add a note in the
browser. The terminal prints lines like these:

```text
status Connecting
status Open
event  4503599627370495.1 StatusChanged { status: Preparing }
event  4503599627370495.2 NoteAdded { note: "No onions" }
```

Stop the Worker and start it again to see the reconnect: `Waiting { .. }`, then `Open`.
Press Ctrl-C to close the socket with 1000. The client prints its last cursor; pass it as the third argument to resume from there.
It exits with status 0 after Ctrl-C, and 1 when the client stops for any other reason, such as a terminal close code or an event it cannot decode.

## Configuration

| Argument | Meaning |
|---|---|
| Base URL | The Worker's origin. `http` and `https` become `ws` and `wss`. |
| Order ID | The channel ID. The web client shows the order `demo`. |
| Cursor | Optional. `{epoch}.{seq}` resumes after this event. Without it, the client receives live events only. |

## Source code

The [native client](src/native.rs) prints the full connection status,
including the attempt number and last close code when available.
