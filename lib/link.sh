#!/usr/bin/env bash
# lib/link.sh: idempotent symlinks. Never replaces something that is not ours.
# Needs lib/log.sh.

# link_check <target> <link>: succeed when <link> is absent or already points to
# <target>. Die when anything else (file, directory, other link) is there.
link_check() {
	local target="$1" link="$2"
	if [ -L "$link" ]; then
		[ "$(readlink "$link")" = "$target" ] ||
			die "refusing to replace $link (points to $(readlink "$link"), not $target)"
	elif [ -e "$link" ]; then
		die "refusing to replace $link (exists and is not a link)"
	fi
}

# link_ensure <target> <link>: create <link> -> <target> unless already so.
link_ensure() {
	local target="$1" link="$2"
	link_check "$target" "$link"
	if [ ! -L "$link" ]; then
		mkdir -p "$(dirname "$link")"
		ln -s "$target" "$link"
	fi
}

# link_replace <target> <link>: atomically point <link> at <target>.
# Only an existing symlink may be replaced, never a real file or directory.
link_replace() {
	local target="$1" link="$2" tmp
	if [ -e "$link" ] && [ ! -L "$link" ]; then
		die "refusing to replace $link (exists and is not a link)"
	fi
	tmp="$link.new.$$"
	ln -s "$target" "$tmp"
	mv -T "$tmp" "$link"
}
