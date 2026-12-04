#!/usr/bin/env bash
# tools/ffmpeg/main.sh: ffmpeg and ffprobe from the FFmpeg-Builds static
# linux64-gpl build. Implements the tool interface; see README.md.
# Needs lib/ only. Sourced by bin/tool-xdg-install.

# The base URL and asset name can be overridden; the tests point them at a
# fake release on disk or on a local HTTP server.
FFMPEG_BASE_URL="${TOOL_XDG_INSTALL_FFMPEG_URL:-https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/latest}"
FFMPEG_ASSET="${TOOL_XDG_INSTALL_FFMPEG_ASSET:-ffmpeg-master-latest-linux64-gpl.tar.xz}"

# tool_platform: the only "uname -s" and "uname -m" pair this build runs on.
tool_platform() { printf 'Linux x86_64\n'; }

tool_asset_name() { printf '%s\n' "$FFMPEG_ASSET"; }
tool_asset_url() { printf '%s/%s\n' "$FFMPEG_BASE_URL" "$FFMPEG_ASSET"; }
tool_checksum_url() { printf '%s/checksums.sha256\n' "$FFMPEG_BASE_URL"; }

# tool_version <sha256>: the asset name never changes between builds, so the
# version is named after the published hash of the asset.
tool_version() { printf 'master-%s\n' "${1:0:12}"; }

# tool_exported_commands: "<command> <required|optional>" for bin/ of a version.
tool_exported_commands() {
	printf 'ffmpeg required\n'
	printf 'ffprobe optional\n'
}
