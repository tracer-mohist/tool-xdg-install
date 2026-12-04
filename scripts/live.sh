#!/usr/bin/env bash
# scripts/live.sh: real install of the latest ffmpeg build into a temporary HOME.
# Needs network, downloads about 65 MB, never touches the real HOME.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cli="$root/bin/tool-xdg-install"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
mkdir -p "$HOME"
unset XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME TOOL_XDG_INSTALL_BIN_DIR \
	TOOL_XDG_INSTALL_FFMPEG_URL TOOL_XDG_INSTALL_FFMPEG_ASSET
export PATH="$HOME/.local/bin:$PATH"
log="$HOME/.local/state/tool-xdg-install/install.log"

"$cli" install ffmpeg
[ "$(command -v ffmpeg)" = "$HOME/.local/bin/ffmpeg" ]
ffmpeg -version | head -n 1
ffprobe -version | head -n 1
"$cli" list ffmpeg
grep -E ' install ffmpeg master-[0-9a-f]{12} sha256=[0-9a-f]{64} ' "$log"

# A second run changes nothing.
"$cli" install ffmpeg
[ "$(grep -c ' install ffmpeg ' "$log")" -eq 1 ]
echo "live test passed"
