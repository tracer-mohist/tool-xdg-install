#!/usr/bin/env bats
# tests/ffmpeg.bats: the ffmpeg tool interface in tools/ffmpeg/main.sh.

load helper

setup() {
	use_sandbox_home
	unset TOOL_XDG_INSTALL_FFMPEG_URL TOOL_XDG_INSTALL_FFMPEG_ASSET
	load_libs
	# shellcheck source=/dev/null
	. "$REPO_ROOT/tools/ffmpeg/main.sh"
}

@test "defaults point at the FFmpeg-Builds latest linux64-gpl asset" {
	local base=https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/latest
	[ "$(tool_asset_name)" = ffmpeg-master-latest-linux64-gpl.tar.xz ]
	[ "$(tool_asset_url)" = "$base/ffmpeg-master-latest-linux64-gpl.tar.xz" ]
	[ "$(tool_checksum_url)" = "$base/checksums.sha256" ]
}

@test "base URL and asset name can be overridden" {
	export TOOL_XDG_INSTALL_FFMPEG_URL=file:///r TOOL_XDG_INSTALL_FFMPEG_ASSET=a.tar.xz
	# shellcheck source=/dev/null
	. "$REPO_ROOT/tools/ffmpeg/main.sh"
	[ "$(tool_asset_url)" = file:///r/a.tar.xz ]
	[ "$(tool_checksum_url)" = file:///r/checksums.sha256 ]
}

@test "version is named after the first 12 hex digits of the hash" {
	local sum=5335086945e5022facfaa1ae74e9a012e372eb6ab16dceabf666f59e47e380b8
	[ "$(tool_version "$sum")" = master-5335086945e5 ]
}

@test "platform is Linux x86_64" {
	[ "$(tool_platform)" = "Linux x86_64" ]
}

@test "exported commands: ffmpeg required, ffprobe optional" {
	run tool_exported_commands
	[ "${lines[0]}" = "ffmpeg required" ]
	[ "${lines[1]}" = "ffprobe optional" ]
}
