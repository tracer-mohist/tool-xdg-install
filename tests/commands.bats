#!/usr/bin/env bats
# tests/commands.bats: bin/tool-xdg-install end to end against a fake release,
# over file:// and over a local HTTP server. Temporary HOME, no network.

bats_require_minimum_version 1.5.0
load helper

setup() {
	use_sandbox_home
	RELEASE="$BATS_TEST_TMPDIR/release"
	make_release "$RELEASE"
	use_release "file://$RELEASE"
	VERSION="$(release_version "$RELEASE")"
	TOOL_DIR="$HOME/.local/share/tool-xdg-install/ffmpeg"
	CACHE="$HOME/.cache/tool-xdg-install/ffmpeg"
}

teardown() {
	stop_http_server
}

# --- dispatch ----------------------------------------------------------------

@test "help lists the commands and exits 0" {
	run "$CLI" help
	[ "$status" -eq 0 ]
	[[ "$output" == *"install <tool>"* ]]
	[[ "$output" == *"switch <tool> <ver>"* ]]
}

@test "unknown command, unknown tool and bad tool name fail" {
	run "$CLI" bogus
	[ "$status" -ne 0 ]
	run "$CLI" install nothing
	[ "$status" -ne 0 ]
	[[ "$output" == *"unknown tool"* ]]
	run "$CLI" install ../x
	[ "$status" -ne 0 ]
	[[ "$output" == *"invalid tool name"* ]]
}

# --- install -----------------------------------------------------------------

@test "install places, verifies, links and logs" {
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[ -x "$TOOL_DIR/$VERSION/bin/ffmpeg" ]
	[ "$(readlink "$TOOL_DIR/current")" = "$VERSION" ]
	[ "$(readlink "$HOME/.local/bin/ffmpeg")" = "$TOOL_DIR/current/bin/ffmpeg" ]
	[ "$(readlink "$HOME/.local/bin/ffprobe")" = "$TOOL_DIR/current/bin/ffprobe" ]
	[ ! -e "$HOME/.local/bin/tool-xdg-install" ]
	run "$HOME/.local/bin/ffmpeg"
	[ "$output" = "ffmpeg fake for tests" ]
	run cat "$HOME/.local/state/tool-xdg-install/install.log"
	[[ "$output" == *" install ffmpeg $VERSION sha256="* ]]
	[ ! -e "$HOME/.local/state/tool-xdg-install/lock" ]
}

@test "install honors XDG variables and the bin dir override" {
	export XDG_DATA_HOME="$BATS_TEST_TMPDIR/d" XDG_STATE_HOME="$BATS_TEST_TMPDIR/s" \
		XDG_CACHE_HOME="$BATS_TEST_TMPDIR/c" TOOL_XDG_INSTALL_BIN_DIR="$BATS_TEST_TMPDIR/b"
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[ -x "$BATS_TEST_TMPDIR/d/tool-xdg-install/ffmpeg/$VERSION/bin/ffmpeg" ]
	[ -f "$BATS_TEST_TMPDIR/s/tool-xdg-install/install.log" ]
	[ -d "$BATS_TEST_TMPDIR/c/tool-xdg-install/ffmpeg" ]
	[ -L "$BATS_TEST_TMPDIR/b/ffmpeg" ]
	[ ! -e "$HOME/.local" ]
}

@test "install twice changes nothing" {
	"$CLI" install ffmpeg
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[[ "$output" == *"already installed"* ]]
	[ "$(grep -c ' install ffmpeg ' "$HOME/.local/state/tool-xdg-install/install.log")" -eq 1 ]
}

@test "install works with the python extraction fallback" {
	TOOL_XDG_INSTALL_FORCE_PYTHON_XZ=1 run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[ -x "$TOOL_DIR/$VERSION/bin/ffmpeg" ]
}

@test "install rejects a checksum mismatch and leaves nothing behind" {
	local wrong
	wrong="$(printf 'wrong' | sha256sum | cut -d' ' -f1)"
	printf '%s  %s\n' "$wrong" "$FAKE_ASSET" >"$RELEASE/checksums.sha256"
	run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"sha256 mismatch"* ]]
	[ ! -e "$TOOL_DIR/master-${wrong:0:12}" ]
	[ ! -e "$TOOL_DIR/current" ]
	[ ! -e "$CACHE/$FAKE_ASSET" ]
	[ ! -e "$HOME/.local/bin/ffmpeg" ]
}

@test "install reuses a valid cached asset and replaces a corrupt one" {
	"$CLI" install ffmpeg
	rm -rf "${TOOL_DIR:?}/$VERSION"
	mv "$RELEASE/$FAKE_ASSET" "$BATS_TEST_TMPDIR/asset"
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[[ "$output" == *"using cached"* ]]
	rm -rf "${TOOL_DIR:?}/$VERSION"
	mv "$BATS_TEST_TMPDIR/asset" "$RELEASE/$FAKE_ASSET"
	echo corrupt >"$CACHE/$FAKE_ASSET"
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[[ "$output" == *"downloading"* ]]
	[ -x "$TOOL_DIR/$VERSION/bin/ffmpeg" ]
}

@test "install refuses to overwrite a foreign command and installs nothing" {
	mkdir -p "$HOME/.local/bin"
	echo mine >"$HOME/.local/bin/ffmpeg"
	run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"refusing to replace"* ]]
	[ "$(cat "$HOME/.local/bin/ffmpeg")" = mine ]
	[ ! -e "$TOOL_DIR" ]
}

@test "install stops on an unsupported platform before downloading" {
	mkdir -p "$BATS_TEST_TMPDIR/fakebin"
	printf '#!/bin/sh\n[ "$1" = -m ] && echo aarch64 || echo Linux\n' >"$BATS_TEST_TMPDIR/fakebin/uname"
	chmod +x "$BATS_TEST_TMPDIR/fakebin/uname"
	PATH="$BATS_TEST_TMPDIR/fakebin:$PATH" run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"supports Linux x86_64 only, not Linux aarch64"* ]]
	[ ! -e "$CACHE" ]
}

@test "install refuses to run while another one holds the lock" {
	mkdir -p "$HOME/.local/state/tool-xdg-install/lock"
	run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"another tool-xdg-install is running"* ]]
	[ -d "$HOME/.local/state/tool-xdg-install/lock" ]
	[ ! -e "$TOOL_DIR" ]
}

@test "install removes leftovers of an interrupted run" {
	mkdir -p "$TOOL_DIR/.extract.old" "$CACHE"
	touch "$CACHE/$FAKE_ASSET.part"
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[ ! -e "$TOOL_DIR/.extract.old" ]
	[ ! -e "$CACHE/$FAKE_ASSET.part" ]
}

# --- over HTTP ---------------------------------------------------------------

@test "http: install follows a redirect to the release" {
	start_http_server "$BATS_TEST_TMPDIR"
	use_release "$HTTP_URL/redirect/release"
	run "$CLI" install ffmpeg
	[ "$status" -eq 0 ]
	[ -x "$TOOL_DIR/$VERSION/bin/ffmpeg" ]
}

@test "http: a 404 fails cleanly and leaves no partial state" {
	start_http_server "$BATS_TEST_TMPDIR"
	use_release "$HTTP_URL/missing"
	run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"download failed: $HTTP_URL/missing/checksums.sha256"* ]]
	[ ! -e "$TOOL_DIR" ]
	[ -z "$(find "$HOME" -name '*.part')" ]
	[ ! -e "$HOME/.local/state/tool-xdg-install/lock" ]
}

@test "http: a missing asset fails after the checksum is read" {
	start_http_server "$BATS_TEST_TMPDIR"
	use_release "$HTTP_URL/release"
	rm "$RELEASE/$FAKE_ASSET"
	run "$CLI" install ffmpeg
	[ "$status" -ne 0 ]
	[[ "$output" == *"download failed: $HTTP_URL/release/$FAKE_ASSET"* ]]
	[ -z "$(find "$HOME" -name '*.part')" ]
	[ ! -e "$TOOL_DIR/current" ]
}

# --- list and switch ---------------------------------------------------------

@test "list shows no versions, then the current one" {
	run --separate-stderr "$CLI" list ffmpeg
	[ "$output" = "no versions installed" ]
	"$CLI" install ffmpeg
	run --separate-stderr "$CLI" list ffmpeg
	[ "$output" = "* $VERSION" ]
}

@test "switch changes current, also to a differently named older version" {
	"$CLI" install ffmpeg
	cp -a "$TOOL_DIR/$VERSION" "$TOOL_DIR/master-20261202-1556"
	run "$CLI" switch ffmpeg master-20261202-1556
	[ "$status" -eq 0 ]
	[ "$(readlink "$TOOL_DIR/current")" = master-20261202-1556 ]
	run --separate-stderr "$CLI" list ffmpeg
	[[ "$output" == *"* master-20261202-1556"* ]]
	[[ "$output" == *"  $VERSION"* ]]
}

@test "switch rejects unknown, unsafe and broken versions and keeps current" {
	"$CLI" install ffmpeg
	mkdir -p "$TOOL_DIR/empty"
	run "$CLI" switch ffmpeg nope
	[ "$status" -ne 0 ]
	run "$CLI" switch ffmpeg ../x
	[ "$status" -ne 0 ]
	run "$CLI" switch ffmpeg empty
	[ "$status" -ne 0 ]
	[[ "$output" == *"has no bin/ffmpeg"* ]]
	[ "$(readlink "$TOOL_DIR/current")" = "$VERSION" ]
	run "$HOME/.local/bin/ffmpeg"
	[ "$output" = "ffmpeg fake for tests" ]
}
