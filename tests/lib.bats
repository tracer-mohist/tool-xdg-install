#!/usr/bin/env bats
# tests/lib.bats: lib/*.sh in isolation.

load helper

setup() {
	use_sandbox_home
	load_libs
	RELEASE="$BATS_TEST_TMPDIR/release"
	make_release "$RELEASE"
}

@test "xdg: defaults come from HOME" {
	[ "$(data_dir)" = "$HOME/.local/share/tool-xdg-install" ]
	[ "$(state_dir)" = "$HOME/.local/state/tool-xdg-install" ]
	[ "$(cache_dir)" = "$HOME/.cache/tool-xdg-install" ]
	[ "$(bin_dir)" = "$HOME/.local/bin" ]
}

@test "xdg: XDG variables and the bin override are honored" {
	export XDG_DATA_HOME=/d XDG_STATE_HOME=/s XDG_CACHE_HOME=/c TOOL_XDG_INSTALL_BIN_DIR=/b
	[ "$(data_dir)" = /d/tool-xdg-install ]
	[ "$(log_file)" = /s/tool-xdg-install/install.log ]
	[ "$(lock_dir)" = /s/tool-xdg-install/lock ]
	[ "$(cache_dir)" = /c/tool-xdg-install ]
	[ "$(bin_dir)" = /b ]
}

@test "log: log_record appends one line with details" {
	log_record install demo v1 sha256=abc
	log_record switch demo v2
	run cat "$(log_file)"
	[ "${#lines[@]}" -eq 2 ]
	[[ "${lines[0]}" == *" install demo v1 sha256=abc" ]]
	[[ "${lines[1]}" == *" switch demo v2" ]]
}

@test "download: checksum_lookup finds the asset among other lines" {
	run checksum_lookup "$RELEASE/checksums.sha256" "$FAKE_ASSET"
	[ "$status" -eq 0 ]
	[ "$output" = "$(sha256_of "$RELEASE/$FAKE_ASSET")" ]
	run checksum_lookup "$RELEASE/checksums.sha256" missing.tar.xz
	[ "$status" -ne 0 ]
	[[ "$output" == *"no checksum"* ]]
}

@test "download: checksum_lookup rejects a malformed hash" {
	printf 'XYZ  %s\n' "$FAKE_ASSET" >"$BATS_TEST_TMPDIR/bad.sha256"
	run checksum_lookup "$BATS_TEST_TMPDIR/bad.sha256" "$FAKE_ASSET"
	[ "$status" -ne 0 ]
	[[ "$output" == *"malformed checksum"* ]]
}

@test "download: verify_sha256 accepts the match and rejects a mismatch" {
	verify_sha256 "$RELEASE/$FAKE_ASSET" "$(sha256_of "$RELEASE/$FAKE_ASSET")"
	run verify_sha256 "$RELEASE/$FAKE_ASSET" 0000
	[ "$status" -ne 0 ]
}

@test "download: download_file fetches and leaves no partial file on failure" {
	download_file "file://$RELEASE/checksums.sha256" "$HOME/out/sums"
	cmp "$RELEASE/checksums.sha256" "$HOME/out/sums"
	run download_file "file://$RELEASE/missing" "$HOME/out/missing"
	[ "$status" -ne 0 ]
	[[ "$output" == *"download failed"* ]]
	[ ! -e "$HOME/out/missing" ]
	[ ! -e "$HOME/out/missing.part" ]
}

@test "download: extract_tar_xz strips the top directory" {
	extract_tar_xz "$RELEASE/$FAKE_ASSET" "$HOME/x"
	[ -x "$HOME/x/bin/ffmpeg" ]
	[ -z "$(find "$HOME" -name '.extract.*')" ]
}

@test "download: extract_tar_xz works with the python fallback" {
	TOOL_XDG_INSTALL_FORCE_PYTHON_XZ=1 extract_tar_xz "$RELEASE/$FAKE_ASSET" "$HOME/x"
	[ -x "$HOME/x/bin/ffprobe" ]
}

@test "download: extract_tar_xz refuses an existing destination" {
	mkdir -p "$HOME/x"
	run extract_tar_xz "$RELEASE/$FAKE_ASSET" "$HOME/x"
	[ "$status" -ne 0 ]
	[[ "$output" == *"destination exists"* ]]
}

@test "link: link_ensure is idempotent" {
	link_ensure /target "$HOME/bin/cmd"
	link_ensure /target "$HOME/bin/cmd"
	[ "$(readlink "$HOME/bin/cmd")" = /target ]
}

@test "link: link_ensure refuses a regular file and a foreign link" {
	mkdir -p "$HOME/bin"
	echo hi >"$HOME/bin/file"
	ln -s /elsewhere "$HOME/bin/foreign"
	run link_ensure /target "$HOME/bin/file"
	[ "$status" -ne 0 ]
	[[ "$output" == *"refusing to replace"* ]]
	run link_ensure /target "$HOME/bin/foreign"
	[ "$status" -ne 0 ]
	[ "$(cat "$HOME/bin/file")" = hi ]
	[ "$(readlink "$HOME/bin/foreign")" = /elsewhere ]
}

@test "link: link_replace swaps a link but not a real file" {
	ln -s old "$HOME/current"
	link_replace new "$HOME/current"
	[ "$(readlink "$HOME/current")" = new ]
	echo hi >"$HOME/file"
	run link_replace new "$HOME/file"
	[ "$status" -ne 0 ]
	[ "$(cat "$HOME/file")" = hi ]
}
