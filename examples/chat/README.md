# Partyline chat example

**See how [Partyline](../../README.md) refreshes an expired token and disconnects a user across tabs.**

This local chat room uses simulated sign-in: anyone can choose any name.
Use two browser profiles or a regular and a private window to play both users.

[Project](../../README.md) · [Examples](../README.md) · [Documentation](../../docs/README.md) · [API reference](https://docs.rs/partyline)

## Try it

1. [Start the app](#run-locally). Open <http://localhost:8787/> in a regular window as Alice and in a private window as Bob.
2. Send a message from each window. Both show the author taken from the session.
3. Wait just over a minute, then select **Reconnect** as Alice. Look for **Token rejected** followed by a fresh connection.
4. Open another regular tab as Alice. Select **Sign out** in the first tab. The other Alice tab returns to sign-in while Bob stays connected.

## Run locally

From the repository root in [devenv shell](../README.md#run-locally), run:

```bash
just examples dev chat
```

Open <http://localhost:8787/>. Two tabs in the same profile share a session
cookie, so use a separate profile for the second user.

## Configuration

| Variable | Required | Description |
|---|---|---|
| `SESSION_SECRET` | Worker | The start command creates `worker/.dev.vars` from the [local example](worker/.dev.vars.example) if missing. The Worker uses it to sign sessions and access tokens. |

## How it works

| Step | [Web client](web/src/main.rs) | [Worker](worker/src/lib.rs) |
|---|---|---|
| Sign in | Posts a name to `/api/login` | Sets an eight-hour session cookie and returns a 60-second access token |
| Connect | Sends the cached access token in the `token` query parameter | Verifies it at upgrade and tags the socket with the user |
| Refresh | After `4401`, asks `/api/token` for a new token and reconnects | Checks the session cookie before issuing a replacement |
| Sign out | Posts to `/api/logout` | Clears the cookie and closes that user's sockets with `4403` |

The [token code](worker/src/token.rs) distinguishes the two kinds of signed
claims. The cookie alone cannot open a socket. `ChatChannel` keeps the last
50 messages and replays them when you join.

## Limitations

- Two people who choose the same name are the same user to the app.
- Signing out clears the browser cookie but does not revoke a copied session token before expiry.
- An open socket can outlive its access token. The check happens at connection time.

## Further reading

- [Replace simulated sign-in with Clerk](../../docs/how-to/authenticate-with-clerk.md)
- [Configure a signing key for your own Worker](../../docs/how-to/deploy-to-cloudflare.md#chat-signing-key)
