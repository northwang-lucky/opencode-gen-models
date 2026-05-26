#!/usr/bin/env bash
set -euo pipefail

# ── dependencies check ──────────────────────────────────────────────
deps=(curl jq fzf)
for cmd in "${deps[@]}"; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "Error: '$cmd' is required but not installed." >&2
    exit 1
  fi
done

# ── 1. fetch API data ───────────────────────────────────────────────
API_URL="https://models.dev/api.json"
TMP_JSON=$(mktemp)
trap 'rm -f "$TMP_JSON"' EXIT

echo "Fetching $API_URL ..."
if ! curl -sL --fail "$API_URL" -o "$TMP_JSON"; then
  echo "Error: failed to fetch API data." >&2
  exit 1
fi

# ── 2. select provider (fuzzy search, default openrouter) ───────────
# Build "id|name" list for fzf; pre-select "openrouter" if exists.
PROVIDER_LIST=$(jq -r 'to_entries[] | "\(.value.id)\t\(.value.name // .value.id)"' "$TMP_JSON" | sort -t$'\t' -k2)

SELECTED_PROVIDER=$(
  echo "$PROVIDER_LIST" \
    | fzf --header="Select a model provider (type to fuzzy search, Enter to confirm)" \
          --delimiter=$'\t' \
          --with-nth=2 \
          --height=~40% \
          --layout=reverse \
          --border \
    | cut -f1
)

if [[ -z "$SELECTED_PROVIDER" ]]; then
  echo "No provider selected. Exiting." >&2
  exit 1
fi

echo "Provider selected: $SELECTED_PROVIDER"

# ── 3. select models (fuzzy search + multi-select) ──────────────────
# Build model list as "id\tname" for fzf multi-select.
MODEL_LIST=$(
  jq -r --arg p "$SELECTED_PROVIDER" '
    .[$p].models // {} | to_entries[] | "\(.value.id)\t\(.value.name // .value.id)"
  ' "$TMP_JSON" | sort -t$'\t' -k2
)

if [[ -z "$MODEL_LIST" ]]; then
  echo "No models found for provider '$SELECTED_PROVIDER'." >&2
  exit 1
fi

SELECTED_IDS=$(
  echo "$MODEL_LIST" \
    | fzf --multi \
          --header="Select models (Tab to select multiple, Ctrl+A to select all, Enter to confirm)" \
          --delimiter=$'\t' \
          --with-nth=2 \
          --height=~60% \
          --layout=reverse \
          --border \
          --bind 'ctrl-a:select-all' \
          --bind 'ctrl-d:deselect-all' \
    | cut -f1 \
    | jq -R . \
    | jq -s .
)

if [[ "$SELECTED_IDS" == '[]' ]]; then
  echo "No models selected. Exiting." >&2
  exit 1
fi

echo "Models selected: $(echo "$SELECTED_IDS" | jq -r 'length') model(s)"

# ── 4. filter models & strip unwanted fields ────────────────────────
# Fields to remove: structured_output, knowledge, release_date, last_updated, open_weights
# Output as an object keyed by model id instead of an array.
RESULT=$(
  jq --arg p "$SELECTED_PROVIDER" --argjson ids "$SELECTED_IDS" '
    .[$p].models
    | to_entries
    | map(select(.value.id as $id | $ids | index($id)))
    | map(.value |= del(.structured_output, .knowledge, .release_date, .last_updated, .open_weights))
    | from_entries
  ' "$TMP_JSON"
)

# ── 5. write output file ────────────────────────────────────────────
# Generate filename with timestamp: models-YYYYMMDD_HHmmssmss.json
TS=$(date '+%Y%m%d_%H%M%S%3N')

OUTFILE="models-${TS}.json"

# Write with 2-space indentation
jq --indent 2 '.' <<< "$RESULT" > "$OUTFILE"

echo ""
echo "Output written to: $OUTFILE ($(echo "$RESULT" | jq 'length') models)"