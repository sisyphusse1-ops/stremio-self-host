#!/bin/bash
# Build the iOS-compatible Comet manifest URL.
# Usage: scripts/build-manifest.sh
# Reads .env in repo root for TORBOX_API_KEY.

set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

[ -f .env ] || { echo ".env not found — copy .env.example first"; exit 1; }
set -a; source .env; set +a

[ -z "${TORBOX_API_KEY:-}" ] && { echo "TORBOX_API_KEY missing in .env"; exit 1; }

CONFIG=$(cat <<JSON
{
  "maxResultsPerResolution": 20,
  "maxSize": 75161927680,
  "cachedOnly": false,
  "sortCachedUncachedTogether": true,
  "removeTrash": true,
  "resultFormat": ["all"],
  "deduplicateStreams": true,
  "scrapeDebridAccountTorrents": true,
  "enableTorrent": true,
  "debridStreamProxyPassword": "",
  "debridServices": [
    {"service": "torbox", "apiKey": "${TORBOX_API_KEY}"}
  ],
  "languages": {
    "required": [],
    "allowed": [],
    "exclude": [],
    "preferred": ["en"]
  },
  "resolutions": {
    "r2160p": true,
    "r1440p": true,
    "r1080p": true,
    "r720p": false,
    "r576p": false,
    "r480p": false,
    "r360p": false,
    "r240p": false,
    "unknown": false
  },
  "options": {
    "remove_ranks_under": -10000000000,
    "allow_english_in_languages": true,
    "remove_unknown_languages": false
  }
}
JSON
)

B64=$(python3 -c "import base64,json,sys; print(base64.urlsafe_b64encode(json.dumps(json.loads(sys.stdin.read()),separators=(',',':')).encode()).decode())" <<<"$CONFIG")

# Manifest URL — replace HOST placeholder with your tailnet-funnel hostname.
HOST="${MANIFEST_HOST:-localhost:8000}"
SCHEME="${MANIFEST_SCHEME:-http}"

URL="${SCHEME}://${HOST}/${B64}/manifest.json"
echo "$URL"

# Verify it returns the expected name
NAME=$(curl -s -m 8 "${SCHEME}://localhost:${COMET_PORT:-8000}/${B64}/manifest.json" | python3 -c "import json,sys; print(json.load(sys.stdin).get('name','?'))" 2>/dev/null || echo "(local check failed)")
echo "manifest.name → $NAME"
[[ "$NAME" == *"❌"* ]] && { echo "ERROR: Comet rejected the config — check schema"; exit 1; }

# iOS-friendly variant (Stremio iOS strips trailing =)
URL_NOPAD="${SCHEME}://${HOST}/${B64%=*}/manifest.json"
echo
echo "iOS-safe URL (padding stripped — patched config_validation.py handles this):"
echo "  stremio://${HOST}/${B64%=*}/manifest.json"
echo
echo "Web Stremio:"
echo "  $URL"
