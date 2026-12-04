#!/usr/bin/env bash
# scripts/upstream.sh: quick check that the real upstream still matches what the
# ffmpeg tool expects, without downloading the full asset. Needs network.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

for lib in xdg log download link; do
	# shellcheck source=/dev/null
	. "$root/lib/$lib.sh"
done
unset TOOL_XDG_INSTALL_FFMPEG_URL TOOL_XDG_INSTALL_FFMPEG_ASSET
# shellcheck source=/dev/null
. "$root/tools/ffmpeg/main.sh"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The checksum file lists the asset with a well-formed sha256.
download_file "$(tool_checksum_url)" "$tmp/checksums.sha256"
sum="$(checksum_lookup "$tmp/checksums.sha256" "$(tool_asset_name)")"
echo "checksum: $sum"

# The version name derived from it is a plain directory name.
version="$(tool_version "$sum")"
[[ "$version" =~ ^master-[0-9a-f]{12}$ ]] || die "unexpected version: $version"
echo "version: $version"

# The asset resolves through redirects and starts with the XZ magic bytes.
magic="$(curl --fail --silent --show-error --location --range 0-5 "$(tool_asset_url)" |
	od -An -tx1 | tr -d ' \n')"
[ "$magic" = fd377a585a00 ] || die "asset does not start with the XZ header: $magic"
echo "asset: XZ header ok"

echo "upstream check passed"
