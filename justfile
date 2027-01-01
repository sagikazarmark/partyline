set lazy
set default-list
set ignore-comments
set shell := ["bash", "-euo", "pipefail", "-c"]

# Build, run, and deploy the examples
mod examples

# Check all hosted examples together.
mod demo

# The published crates
published := "-p partyline -p partyline-client -p partyline-dioxus -p partyline-worker"

# Crates that only build natively
native_only := "--exclude partyline-e2e --exclude orders-tail"

# Run the CI checks, including the example builds and browser tests.
ci: ci-lib demo::ci

# Run workspace checks and the fixture tests.
ci-lib: check-workflows check audit deny links e2e-fixture

# Run every Rust check: formatting, lints, tests, and docs
check: fmt clippy test doc

alias fmt-check := fmt

# Check formatting.
fmt:
    cargo fmt --all --check

# Lint the workspace natively and for wasm32
clippy:
    cargo clippy --workspace --all-targets --all-features --locked -- --deny warnings
    cargo clippy --workspace {{ native_only }} --target wasm32-unknown-unknown --all-features --locked -- --deny warnings

# Run the native tests, including the example crates. The e2e suite needs live Workers.
test:
    cargo test --workspace --exclude partyline-e2e --all-features --locked

# Build the published docs, including browser sockets and the Worker on wasm32
[env("RUSTDOCFLAGS", "--deny warnings")]
doc:
    cargo doc {{ published }} --all-features --no-deps --locked
    cargo doc -p partyline-client -p partyline-worker --target wasm32-unknown-unknown --all-features --no-deps --locked

# Audit Cargo.lock for vulnerable crates.
audit:
    cargo audit

# Check the dependencies for advisories, licenses, and sources
deny:
    cargo deny --workspace --all-features --locked check

# Build the published crates natively and for wasm32. Run it on the minimum supported Rust version, as docs/testing.md shows.
msrv:
    cargo check --locked {{ published }}
    cargo check --locked --target wasm32-unknown-unknown {{ published }}

# Check the relative links and anchors in the Markdown files. Links to other sites are not checked.
links:
    lychee --offline --no-progress --include-fragments --exclude-path target --exclude-path .devenv --exclude-path .claude --exclude-path node_modules --exclude-path .wrangler --exclude-path .cloudflare --exclude-path build --exclude-path public .

# Build the Worker the end-to-end tests use for hooks only tests need
fixture:
    #!/usr/bin/env bash
    set -euo pipefail
    out=$(devenv build --no-tui outputs.fixture | jq -er '."outputs.fixture"')
    rm -rf e2e/fixture/build
    cp -R "$out" e2e/fixture/build
    chmod -R u+w e2e/fixture/build

# Run every end-to-end test against the examples and the fixture under wrangler dev.
e2e: e2e-examples e2e-fixture

# Exercise all three example Workers.
e2e-examples: (examples::e2e "orders" "8790") (examples::e2e "chat" "8792") (examples::e2e "poll" "8793")

# Run the end-to-end tests against the fixture under wrangler dev
e2e-fixture: examples::install fixture
    #!/usr/bin/env bash
    set -euo pipefail
    source scripts/wrangler-dev.sh
    serve e2e/fixture 8791
    PARTYLINE_E2E_FIXTURE_URL=http://localhost:8791 \
        cargo test --locked -p partyline-e2e --test fixture -- --test-threads=1

# Run the browser transport tests in a headless browser against the orders example under wrangler dev. Set CHROMEDRIVER to pick the driver.
browser: (examples::build "orders") browser-staged

# Test the orders Worker already staged by CI or the local build.
browser-staged: examples::install
    #!/usr/bin/env bash
    set -euo pipefail
    source scripts/wrangler-dev.sh
    serve examples/orders/worker 8790
    CHROMEDRIVER="${CHROMEDRIVER:-$(command -v chromedriver)}" \
    CARGO_TARGET_WASM32_UNKNOWN_UNKNOWN_RUNNER="$(command -v wasm-bindgen-test-runner)" \
    PARTYLINE_TEST_URL=http://localhost:8790 \
        cargo test --locked -p partyline-client --target wasm32-unknown-unknown --features web-wake --test browser

# Validate GitHub Actions workflows.
check-workflows:
    actionlint .github/workflows/*.yaml
