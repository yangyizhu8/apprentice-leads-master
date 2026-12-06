#!/usr/bin/env bash
# AgentLimb bootstrap installer (macOS / Linux)
# Downloads the latest AgentLimb release, verifies SHA256, extracts it, and
# installs the MCP host into ~/.agentlimb.
set -euo pipefail

INSTALL_DIR="${HOME}/AgentLimb"
CLIENT_NAME="AI Agent"
CLIENT_KIND="generic"
CHECK=0

usage() {
  cat <<'EOF'
Usage: install-agentlimb.sh [options]
  --install-dir DIR    ASCII-only install directory (default: $HOME/AgentLimb)
  --client-name NAME   MCP client label (default: "AI Agent")
  --client-kind KIND   MCP client kind (default: generic)
  --check              Resolve the latest release and exit without downloading
  -h, --help           Show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --install-dir) INSTALL_DIR="$2"; shift 2 ;;
    --client-name) CLIENT_NAME="$2"; shift 2 ;;
    --client-kind) CLIENT_KIND="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

command -v node >/dev/null 2>&1 || { echo "Node.js 18+ is required." >&2; exit 1; }
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
[ "$NODE_MAJOR" -ge 18 ] || { echo "Node.js 18+ is required (found $(node -v))." >&2; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl is required." >&2; exit 1; }
command -v unzip >/dev/null 2>&1 || { echo "unzip is required." >&2; exit 1; }

if printf '%s' "$INSTALL_DIR" | LC_ALL=C grep -q '[^ -~]'; then
  echo "InstallDir must contain ASCII characters only: $INSTALL_DIR" >&2
  exit 1
fi

API='https://api.github.com/repos/hooosberg/AgentLimb/releases/latest'
JSON="$(curl -fsSL -H 'User-Agent: apprentice-leads-master-installer' -H 'Accept: application/vnd.github+json' "$API")"

read -r TAG ZIP_URL SUMS_URL <<EOF
$(printf '%s' "$JSON" | node -e '
let d="";process.stdin.on("data",c=>d+=c).on("end",()=>{
  const j=JSON.parse(d);
  const assets=j.assets||[];
  const zip=assets.find(a=>a.name==="agentlimb-chrome.zip");
  const sums=assets.find(a=>a.name==="SHA256SUMS.txt");
  if(!j.tag_name||!zip||!sums){console.error("Missing tag/agentlimb-chrome.zip/SHA256SUMS.txt");process.exit(1);}
  console.log([j.tag_name,zip.browser_download_url,sums.browser_download_url].join(" "));
});')
EOF

[ -n "${TAG:-}" ] || { echo "Could not resolve latest AgentLimb release." >&2; exit 1; }
echo "Latest AgentLimb: $TAG"
if [ "$CHECK" -eq 1 ]; then
  echo "Check-only mode: nothing downloaded or installed."
  exit 0
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -H 'User-Agent: apprentice-leads-master-installer' -o "$TMP/agentlimb-chrome.zip" "$ZIP_URL"
curl -fsSL -H 'User-Agent: apprentice-leads-master-installer' -o "$TMP/SHA256SUMS.txt" "$SUMS_URL"

EXPECTED="$(awk '$2=="agentlimb-chrome.zip" || $2=="*agentlimb-chrome.zip" {print tolower($1)}' "$TMP/SHA256SUMS.txt" | head -n1)"
[ -n "$EXPECTED" ] || { echo "No checksum entry for agentlimb-chrome.zip." >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL="$(sha256sum "$TMP/agentlimb-chrome.zip" | awk '{print tolower($1)}')"
else
  ACTUAL="$(shasum -a 256 "$TMP/agentlimb-chrome.zip" | awk '{print tolower($1)}')"
fi
[ "$EXPECTED" = "$ACTUAL" ] || { echo "SHA256 mismatch. expected=$EXPECTED actual=$ACTUAL" >&2; exit 1; }
echo "SHA256 verified: $ACTUAL"

VER_DIR="$INSTALL_DIR/v${TAG#v}"
mkdir -p "$VER_DIR"
unzip -q -o "$TMP/agentlimb-chrome.zip" -d "$VER_DIR"
MANIFEST="$(find "$VER_DIR" -maxdepth 3 -name manifest.json -print -quit)"
[ -n "$MANIFEST" ] || { echo "manifest.json not found in release." >&2; exit 1; }
EXT_DIR="$(dirname "$MANIFEST")"
CLI="$EXT_DIR/bin/agentlimb.mjs"
[ -f "$CLI" ] || { echo "Missing $CLI" >&2; exit 1; }

echo
echo "Installing AgentLimb MCP host (client: $CLIENT_NAME / $CLIENT_KIND) ..."
node "$CLI" install --client-name "$CLIENT_NAME" --client-kind "$CLIENT_KIND"

cat <<EOF

Next steps:
  1) Open chrome://extensions (or edge://extensions), enable Developer mode,
     choose "Load unpacked" and select: $EXT_DIR
  2) Open the AgentLimb side panel and click "Copy connection prompt".
  3) Add/adapt the MCP JSON printed above into your agent MCP settings,
     trust/enable it there, then open a NEW session and call ping/tabs_context.
EOF
