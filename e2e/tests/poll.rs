//! Smoke-test the public demo's SPA, API, rate limiter, and both Durable Objects.
//! Run with `just examples e2e poll`.

use poll_shared::{PollSnapshot, Tally, Vote};

#[tokio::test]
async fn presenter_and_vote_reach_the_right_routes() -> Result<(), reqwest::Error> {
    let Ok(base) = std::env::var("PARTYLINE_E2E_POLL_URL") else {
        return Ok(());
    };
    let client = reqwest::Client::new();
    let presenter = client
        .get(format!("{base}/present"))
        .send()
        .await?
        .error_for_status()?;
    assert!(
        presenter.headers()["content-type"]
            .to_str()
            .unwrap()
            .starts_with("text/html")
    );

    let poll = format!("{base}/api/polls/smoke-test");
    let before: PollSnapshot = client.get(&poll).send().await?.json().await?;
    let tally: Tally = client
        .post(format!("{poll}/vote"))
        .json(&Vote {
            option: 0,
            voter: "Ada".into(),
        })
        .send()
        .await?
        .error_for_status()?
        .json()
        .await?;
    let after: PollSnapshot = client.get(&poll).send().await?.json().await?;
    assert_eq!(tally.counts[0], before.tally.counts[0] + 1);
    assert_eq!(after.tally, tally);
    assert_ne!(after.activity_head, before.activity_head);

    // Reset publishes from PollObject itself, exercising its activity namespace.
    client
        .post(format!("{poll}/reset"))
        .send()
        .await?
        .error_for_status()?;
    let reset: PollSnapshot = client.get(&poll).send().await?.json().await?;
    assert_eq!(reset.tally, Tally::default());
    assert_ne!(reset.activity_head, after.activity_head);
    Ok(())
}
