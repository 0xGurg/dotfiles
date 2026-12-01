#!/usr/bin/env bash
# Check OpenCode config for models that no longer exist upstream.
#
#   opencode-models-check.sh         report missing / temporary / new free models
#   opencode-models-check.sh --fix   also remove missing models from fallback chains
#
# Exit codes: 0 = all models available, 1 = missing models found, 2 = error.

set -euo pipefail

OC_DIR="${OC_DIR:-$HOME/dotfiles/.config/opencode}"
SLIM="$OC_DIR/oh-my-opencode-slim.json"
GO_URL="https://opencode.ai/inference/go/v1/models"
ZEN_URL="https://opencode.ai/zen/v1/models"
TEMP_PATTERN='free|preview|contributor|alpha|beta'

FIX=0
[[ "${1:-}" == "--fix" ]] && FIX=1

for cmd in jq curl; do
  command -v "$cmd" >/dev/null || { echo "missing dependency: $cmd" >&2; exit 2; }
done

red() { printf '\033[31m%s\033[0m\n' "$*"; }
yellow() { printf '\033[33m%s\033[0m\n' "$*"; }
green() { printf '\033[32m%s\033[0m\n' "$*"; }

fetch_ids() {
  curl -fsS -m 15 "$1" | jq -r '.data[].id' | sort -u
}

go_ids=$(fetch_ids "$GO_URL") || { echo "failed to fetch $GO_URL" >&2; exit 2; }
zen_ids=$(fetch_ids "$ZEN_URL") || { echo "failed to fetch $ZEN_URL" >&2; exit 2; }
local_ids=""
command -v opencode >/dev/null && local_ids=$(opencode models 2>/dev/null | sort -u || true)

used=$(
  {
    jq -r '[.presets[][]?.model, .council.presets[][]?.model]
           | flatten | .[] | select(. != null)
           | if type == "object" then .id else . end' "$SLIM"
    for f in "$OC_DIR/opencode.json" "$OC_DIR"/profiles/*/opencode.json; do
      [[ -f "$f" ]] && jq -r '.model // empty, .small_model // empty' "$f"
    done
  } | sort -u
)

missing=()
temporary=()
while IFS= read -r model; do
  [[ -z "$model" ]] && continue
  provider=${model%%/*}
  id=${model#*/}
  case "$provider" in
    opencode-go) grep -qxF "$id" <<<"$go_ids" || missing+=("$model") ;;
    opencode) grep -qxF "$id" <<<"$zen_ids" || missing+=("$model") ;;
    *) [[ -n "$local_ids" ]] && ! grep -qxF "$model" <<<"$local_ids" && missing+=("$model") ;;
  esac
  [[ "$provider" == opencode* && "$id" =~ $TEMP_PATTERN ]] && temporary+=("$model")
done <<<"$used"

echo "Checked $(wc -l <<<"$used" | tr -d ' ') models against live Go/Zen lists."
echo

if ((${#missing[@]})); then
  red "MISSING (no longer offered):"
  printf '  %s\n' "${missing[@]}"
else
  green "No missing models."
fi
echo

if ((${#temporary[@]})); then
  yellow "TEMPORARY (free / preview / contributor; recheck periodically):"
  printf '  %s\n' "${temporary[@]}"
  echo
fi

new_free=$(
  {
    grep -E "$TEMP_PATTERN" <<<"$go_ids" | sed 's#^#opencode-go/#'
    grep -E -- '-free$' <<<"$zen_ids" | sed 's#^#opencode/#'
  } | grep -vxF -f <(printf '%s\n' "$used") || true
)
if [[ -n "$new_free" ]]; then
  echo "Free / preview models available but unused:"
  sed 's/^/  /' <<<"$new_free"
  echo
fi

((${#missing[@]})) || exit 0
((FIX)) || { echo "Run with --fix to remove missing models from fallback chains."; exit 1; }

tmp=${TMPDIR:-/tmp}
backup="${tmp%/}/oh-my-opencode-slim.$(date +%Y%m%d%H%M%S).json"
cp "$SLIM" "$backup"
unfixable=()
for model in "${missing[@]}"; do
  q=$(printf '%s' "$model" | sed 's/[.[\*^$/]/\\&/g')
  if jq -e --arg m "$model" '[.presets[][]?.model | select(. == $m)] | length > 0' "$SLIM" >/dev/null; then
    unfixable+=("$model")
    continue
  fi
  sed -i.tmp -E "/^[[:space:]]*\"$q\",?[[:space:]]*$/d; /^[[:space:]]*\"[^\"]+\": \{ \"model\": \"$q\" \},?[[:space:]]*$/d" "$SLIM"
done
rm -f "$SLIM.tmp"
perl -0pi -e 's/,(\s*[\]\}])/$1/g' "$SLIM"

if ! jq -e '[.presets[][]?.model | select(type == "array" and length == 0)] | length == 0' "$SLIM" >/dev/null 2>&1; then
  mv "$backup" "$SLIM"
  red "Fix aborted: result was invalid JSON or left an empty chain. Original restored."
  exit 2
fi

green "Removed missing models from chains (backup: $backup)."
if ((${#unfixable[@]})); then
  yellow "Used as a single (non-chain) model; replace manually:"
  printf '  %s\n' "${unfixable[@]}"
fi
command -v opencode >/dev/null && opencode reload >/dev/null 2>&1 && echo "OpenCode configuration reloaded."
exit 1
