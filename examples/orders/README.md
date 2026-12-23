# Partyline orders example

**Follow an order's status and notes across tabs with [Partyline](../../README.md).**

Run the app locally to see how a new tab picks up the current order and
then receives changes as they happen.

[Project](../../README.md) · [Examples](../README.md) · [Documentation](../../docs/README.md) · [API reference](https://docs.rs/partyline)

## Try it

1. [Start the app](#run-locally) and open <http://localhost:8787/> in two tabs.
2. Change the status in one tab. The other tab updates without a reload.
3. Type a note and select **Add**. Check that the note appears in both tabs.
4. Open a third tab. The order already includes the latest status and note.

## Run locally

From the repository root in [devenv shell](../README.md#run-locally), run:

```bash
just examples dev orders
```

The browser shows order `demo` at <http://localhost:8787/>.
To watch the same events in a terminal, start the [native client](tail/README.md).

## How it works

The [Worker](worker/src/lib.rs) keeps the order and its event history
together in `OrderChannel`. It reads the order and its latest cursor in
one turn. The [web client](web/src/main.rs) subscribes from that cursor so
it can replay changes made while the snapshot was in transit.

## Limitations

Anyone can update this order or connect to its channel. Before using this
pattern for private orders, [authorize the requests](../../docs/how-to/authenticate-with-clerk.md).

## Further reading

- [Order and event types](shared/src/lib.rs)
- [Load initial state, then subscribe](../../docs/how-to/load-then-subscribe.md)
