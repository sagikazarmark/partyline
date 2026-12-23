# Partyline examples

**See how [Partyline](../README.md) keeps browser tabs, phones and a terminal in sync.**

Try the live poll without installing anything. For a first look at the code,
start with Orders: it takes the [offline quick start](../README.md#quick-start)
to a Dioxus browser client and a Cloudflare Worker.

[Live demo](https://partyline-poll.mark-sagikazar.workers.dev/) · [Project](../README.md) · [Documentation](../docs/README.md) · [API reference](https://docs.rs/partyline)

## Examples

| Example | What to try | Source |
|---|---|---|
| [Orders](orders/README.md) | Change an order in one tab and watch it update in another or in the [terminal](orders/tail/README.md) | [Client](orders/web/src/main.rs) · [Worker](orders/worker/src/lib.rs) |
| [Chat](chat/README.md) | Reconnect with an expired token and sign out across tabs | [Client](chat/web/src/main.rs) · [Worker](chat/worker/src/lib.rs) |
| [Live poll](https://partyline-poll.mark-sagikazar.workers.dev/) | [Follow the walkthrough](poll/README.md#try-it) to catch up on votes missed while offline | [Client](poll/web/src/main.rs) · [Worker](poll/worker/src/lib.rs) |

## Run locally

Install [devenv](https://devenv.sh/getting-started/) and run these commands
from the repository root:

```bash
devenv shell
just examples dev orders
```

Open <http://localhost:8787/> in two tabs. Stop the server with Ctrl-C.
Replace `orders` with `chat` or `poll` to try another app. To choose another
port, add it after the name, for example `just examples dev chat 8788`.

Each example shares its channel and event types between `web/` and `worker/`
through `shared/`. The Worker serves the web client and handles its requests.

## Further reading

- [Run all examples or set up the tools manually](../docs/how-to/run-examples-locally.md)
- [Build your first channel](../docs/tutorial/first-channel.md)
- [Deploy your own copy](../docs/how-to/deploy-to-cloudflare.md#deploy-the-poll)
