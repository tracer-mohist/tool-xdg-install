#!/usr/bin/env bash
# lib/download.sh: download, sha256 verification and .tar.xz extraction.
# Needs lib/log.sh. Uses curl, sha256sum and tar; python3 replaces xz if absent.

# download_file <url> <dest>: fetch to <dest>.part, then rename into place.
download_file() {
	local url="$1" dest="$2"
	mkdir -p "$(dirname "$dest")"
	curl --fail --silent --show-error --location --retry 3 \
		--output "$dest.part" "$url" || {
		rm -f "$dest.part"
		die "download failed: $url"
	}
	mv -f "$dest.part" "$dest"
}

# sha256_of <file>: print the sha256 of a file.
sha256_of() {
	sha256sum "$1" | cut -d' ' -f1
}

# checksum_lookup <checksums-file> <asset-name>: print the sha256 of one asset.
# The file uses the sha256sum format: "<hash>  <name>".
checksum_lookup() {
	local sum
	sum="$(awk -v name="$2" '$2 == name { print $1; exit }' "$1")"
	[ -n "$sum" ] || die "no checksum for $2 in $1"
	[[ "$sum" =~ ^[0-9a-f]{64}$ ]] || die "malformed checksum for $2 in $1"
	printf '%s\n' "$sum"
}

# verify_sha256 <file> <expected>: succeed only when the hashes are equal.
verify_sha256() {
	[ "$(sha256_of "$1")" = "$2" ]
}

# _extract_with_python <archive> <dir>: stdlib-only replacement for tar -xJ.
_extract_with_python() {
	python3 -c '
import sys, tarfile
with tarfile.open(sys.argv[1], "r:xz") as tar:
    if hasattr(tarfile, "data_filter"):
        tar.extractall(sys.argv[2], filter="data")
    else:
        tar.extractall(sys.argv[2])
' "$1" "$2"
}

# extract_tar_xz <archive> <dest>: unpack an archive that holds exactly one
# top-level directory, so that its content ends up directly in <dest>.
# <dest> must not exist. Work happens in <dest-parent>/.extract.* and the
# result appears with one rename, so <dest> is never half written.
extract_tar_xz() {
	local archive="$1" dest="$2" staging top
	[ ! -e "$dest" ] || die "destination exists: $dest"
	mkdir -p "$(dirname "$dest")"
	staging="$(mktemp -d "$(dirname "$dest")/.extract.XXXXXX")"
	if command -v xz >/dev/null 2>&1 && [ -z "${TOOL_XDG_INSTALL_FORCE_PYTHON_XZ:-}" ]; then
		tar -xJf "$archive" -C "$staging" || {
			rm -rf "$staging"
			die "tar failed: $archive"
		}
	elif command -v python3 >/dev/null 2>&1; then
		_extract_with_python "$archive" "$staging" || {
			rm -rf "$staging"
			die "python extraction failed: $archive"
		}
	else
		rm -rf "$staging"
		die "need xz or python3 to extract .tar.xz"
	fi
	top="$(find "$staging" -mindepth 1 -maxdepth 1)"
	if [ -z "$top" ] || [ "$(printf '%s\n' "$top" | wc -l)" -ne 1 ] || [ ! -d "$top" ]; then
		rm -rf "$staging"
		die "unexpected archive layout: $archive"
	fi
	mv "$top" "$dest"
	rmdir "$staging"
}
