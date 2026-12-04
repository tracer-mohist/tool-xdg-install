# shellcheck shell=bash
# shellcheck disable=SC2034 # the variables set here are read by the .bats files
# tests/helper.bash: shared bats setup. Every test gets its own HOME and a fake
# release generated in its temporary directory; nothing is read from the network.

REPO_ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
CLI="$REPO_ROOT/bin/tool-xdg-install"
FAKE_ASSET="fake-ffmpeg-for-tests.tar.xz"

use_sandbox_home() {
	export HOME="$BATS_TEST_TMPDIR/home"
	mkdir -p "$HOME"
	unset XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME TOOL_XDG_INSTALL_BIN_DIR \
		TOOL_XDG_INSTALL_FORCE_PYTHON_XZ
}

# make_release <dir>: write a fake release into <dir>: a tiny .tar.xz with
# shell scripts standing in for ffmpeg and ffprobe, and a checksums.sha256
# that also lists an unrelated asset, like the real one does.
make_release() {
	local dir="$1"
	mkdir -p "$dir"
	python3 - "$dir/$FAKE_ASSET" <<'PY'
import io, sys, tarfile

top = "fake-ffmpeg-for-tests"
with tarfile.open(sys.argv[1], "w:xz") as tar:
    for name in (top, top + "/bin"):
        info = tarfile.TarInfo(name)
        info.type, info.mode = tarfile.DIRTYPE, 0o755
        tar.addfile(info)
    for cmd in ("ffmpeg", "ffprobe"):
        data = f"#!/bin/sh\necho '{cmd} fake for tests'\n".encode()
        info = tarfile.TarInfo(f"{top}/bin/{cmd}")
        info.size, info.mode = len(data), 0o755
        tar.addfile(info, io.BytesIO(data))
PY
	{
		printf '%064d  %s\n' 0 other-asset.zip
		(cd "$dir" && sha256sum "$FAKE_ASSET")
	} >"$dir/checksums.sha256"
}

# use_release <base-url>: point the ffmpeg tool at a fake release.
use_release() {
	export TOOL_XDG_INSTALL_FFMPEG_URL="$1"
	export TOOL_XDG_INSTALL_FFMPEG_ASSET="$FAKE_ASSET"
}

# release_version <dir>: the version name the fake release installs as.
release_version() {
	printf 'master-%s\n' "$(sha256sum "$1/$FAKE_ASSET" | cut -c1-12)"
}

# start_http_server <root>: serve <root> on 127.0.0.1 and set HTTP_URL.
# A path under /redirect/ answers 302 to the same path without the prefix.
start_http_server() {
	local port_file="$BATS_TEST_TMPDIR/http.port"
	python3 - "$1" "$port_file" >/dev/null 2>&1 3>&- <<'PY' &
import functools, http.server, os, sys

root, port_file = sys.argv[1], sys.argv[2]

class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith("/redirect/"):
            self.send_response(302)
            self.send_header("Location", self.path[len("/redirect"):])
            self.end_headers()
            return
        super().do_GET()

    def log_message(self, *args):
        pass

server = http.server.HTTPServer(("127.0.0.1", 0), functools.partial(Handler, directory=root))
with open(port_file + ".tmp", "w") as f:
    f.write(str(server.server_address[1]))
os.rename(port_file + ".tmp", port_file)
server.serve_forever()
PY
	HTTP_PID=$!
	for _ in $(seq 50); do
		[ -f "$port_file" ] && break
		sleep 0.1
	done
	[ -f "$port_file" ] || return 1
	HTTP_URL="http://127.0.0.1:$(cat "$port_file")"
}

stop_http_server() {
	[ -z "${HTTP_PID:-}" ] || kill "$HTTP_PID" 2>/dev/null || true
}

# load_libs: source lib/ into the test shell, without the entry point.
load_libs() {
	local lib
	for lib in xdg log download link; do
		# shellcheck source=/dev/null
		. "$REPO_ROOT/lib/$lib.sh"
	done
}
