#!/bin/bash
# Deploy the AgentLab site to Cloudflare Pages from the committed files only.
#
# Why not `wrangler pages deploy .`: that uploads the whole folder, including
# files git ignores (.claude/, .devin/, AGENTS.md, _agent-inbox/, private docs).
# On 2026-12-12 the live site was found serving .claude/settings.local.json.
# This script exports HEAD with `git archive`, deploys that export, purges the
# CDN, and then checks that the private paths are not served.
#
#   scripts/deploy.sh            deploy, purge, audit
#   scripts/deploy.sh --dry-run  export and list only; no deploy, no purge
#   scripts/deploy.sh --check    audit the live site only
set -euo pipefail

SITE="https://agentlab.illinihunt.org"
ZONE="3d671dada34cb589cc78de7e9153408a"
MODE="${1:-deploy}"
cd "$(dirname "$0")/.."

# Paths that must never be served. The site answers 200 with its HTML page for
# any missing path, so "not served" means the content type is text/html.
PRIVATE_PATHS=(
  ".claude/settings.local.json"
  ".devin/config.local.json"
  "AGENTS.md"
  "docs/deployment-guide.md"
  "_agent-inbox/README.md"
)

audit() {
  local bad=0 type path
  # Positive control: a real file must come back with its own type, or the
  # check below proves nothing.
  type=$(curl -sS -o /dev/null -w '%{content_type}' "$SITE/css/main.css?cb=$RANDOM")
  case "$type" in
    text/css*) ;;
    *) echo "AUDIT BROKEN: css/main.css returned '$type', expected text/css" >&2; return 2 ;;
  esac
  for path in "${PRIVATE_PATHS[@]}"; do
    type=$(curl -sS -o /dev/null -w '%{content_type}' "$SITE/$path?cb=$RANDOM")
    case "$type" in
      text/html*) echo "ok       $path" ;;
      *) echo "SERVED   $path ($type)" >&2; bad=1 ;;
    esac
  done
  return $bad
}

if [ "$MODE" = "--check" ]; then
  audit
  exit $?
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "Uncommitted changes are not deployed. Commit first, then deploy." >&2
  git status --short >&2
  exit 1
fi

OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
git archive HEAD | tar -x -C "$OUT"
echo "Exported $(find "$OUT" -type f | wc -l | tr -d ' ') tracked files from $(git rev-parse --short HEAD)"

if [ "$MODE" = "--dry-run" ]; then
  (cd "$OUT" && find . -maxdepth 1 | sort)
  exit 0
fi

# Tokens live in ~/.env. wrangler and the purge both use CLOUDFLARE_API_TOKEN.
set -a
# shellcheck disable=SC1091
. "$HOME/.env"
set +a
: "${CLOUDFLARE_API_TOKEN:?CLOUDFLARE_API_TOKEN is not set in ~/.env}"

npx wrangler pages deploy "$OUT" --project-name agentlab --branch main \
  --commit-hash "$(git rev-parse HEAD)" --commit-dirty=true

curl --fail -sS -o /dev/null -X POST \
  "https://api.cloudflare.com/client/v4/zones/$ZONE/purge_cache" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"purge_everything":true}'
echo "CDN purged"

sleep 20
audit
