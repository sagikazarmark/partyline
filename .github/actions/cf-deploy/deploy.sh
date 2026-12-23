#!/usr/bin/env bash
set -euo pipefail

# Read Wrangler's structured events rather than parsing the human-readable log.
output=$(mktemp)
trap 'rm -f "$output"' EXIT
export WRANGLER_OUTPUT_FILE_PATH="$output"

if [[ -n $PR_NUMBER ]]; then
  just examples preview-built "$EXAMPLE" "pr-$PR_NUMBER"
  preview=$(jq -ces 'map(select(.type == "preview")) | last' "$output")
  url=$(jq -er 'first((.preview_urls[]?, .deployment_urls[]?) | select(test("^https://[^[:space:]]+$")))' <<<"$preview")
  deployment=$(jq -r 'first(.deployment_urls[]? | select(test("^https://[^[:space:]]+$"))) // ""' <<<"$preview")
  summary=$(printf '%s\n' \
    "### ☁️ $EXAMPLE preview" '' \
    '| Deployment | URL |' '| --- | --- |' \
    "| Commit (\`${COMMIT:0:7}\`) | ${deployment:-n/a} |" \
    "| Preview (\`pr-$PR_NUMBER\`) | $url |")
else
  examples/node_modules/.bin/wrangler deploy --cwd "examples/$EXAMPLE/worker" --message "$COMMIT"
  deploy=$(jq -ces 'map(select(.type == "deploy")) | last' "$output")
  version=$(jq -er '.version_id | strings | select(test("^[a-zA-Z0-9_-]+$"))' <<<"$deploy")
  targets=$(jq -c '.targets // []' <<<"$deploy")

  # Wrangler can list workers.dev first, even when a custom domain is configured.
  url=$(jq -r '
    first(.[] | select(test("^[a-zA-Z0-9.-]+ \\(custom domain")) | "https://" + split(" ")[0])
    // first(.[] | select(test("^https?://[^*[:space:]]+$")))
    // ""
  ' <<<"$targets")
  summary=$(printf '%s\n' \
    "### ☁️ $EXAMPLE production" '' \
    '| Version | URL |' '| --- | --- |' \
    "| \`$version\` | ${url:-n/a} |")
fi

printf 'url=%s\nsummary<<EOF\n%s\nEOF\n' "$url" "$summary" >> "$GITHUB_OUTPUT"
printf '%s\n' "$summary" >> "$GITHUB_STEP_SUMMARY"
