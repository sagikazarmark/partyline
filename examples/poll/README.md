# Partyline live poll

**Vote on one screen and watch [Partyline](../../README.md) update a shared tally on another.**

Use a presenter window and two voter tabs or phones. The public poll is
shared with other visitors. Use a local copy to experiment with resets.

[Live demo](https://partyline-poll.mark-sagikazar.workers.dev/) · [Project](../../README.md) · [Documentation](../../docs/README.md) · [API reference](https://docs.rs/partyline)

## Try it

1. Open the [presenter view](https://partyline-poll.mark-sagikazar.workers.dev/present). Scan its QR code on two phones or open the [voter view](https://partyline-poll.mark-sagikazar.workers.dev/) in two tabs.
2. Vote in the first tab. Watch the tally bars move on all three screens.
3. Turn on **Go offline** in the second tab. Cast a few more votes in the first.
4. Turn **Go offline** off again. The tally jumps to the latest totals, and the activity feed fills in the missed votes. Check the replay count.
5. On a phone, lock the screen, vote elsewhere and unlock it to see the connection recover.

## Run locally

From the repository root in [devenv shell](../README.md#run-locally), run:

```bash
just examples dev poll
```

Open <http://localhost:8787/present> and <http://localhost:8787/> on the
same machine. Select **Reset demo** in the local presenter view. Each client
starts a new feed instead of replaying votes from the previous poll.

## How it works

The [client](web/src/main.rs) sends each vote over HTTP. The
[Worker](worker/src/lib.rs) uses two [channels](shared/src/lib.rs) so that
reconnecting voters can see both the result and how it changed.

| Channel | Mode | What arrives after reconnecting |
|---|---|---|
| `PollTally` | Latest | `PollObject` counts votes and publishes the full tally through its own hub. Only the current totals matter. |
| `PollActivity` | Log | The Worker publishes individual votes to `ActivityChannel`. The client resumes from its last cursor. |

## Limitations

- The activity log retains 200 events. A reconnect outside that window cannot replay every vote.
- Voting is rate limited to about 20 votes per client IP per 10 seconds.
- The poll resets daily at midnight UTC. A presenter can also reset it manually.

## Further reading

- [Share a Durable Object alarm with a hub](../../docs/how-to/share-the-alarm.md)
- [Deploy your own poll](../../docs/how-to/deploy-to-cloudflare.md#deploy-the-poll)
