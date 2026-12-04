#!/usr/bin/env bash
# lib/log.sh: messages for people (stderr) and the install log file.
# Needs lib/xdg.sh.

# log_info and log_error print one line for people on stderr.
log_info() { printf '%s: %s\n' "$TOOL_XDG_INSTALL_NAME" "$*" >&2; }
log_error() { printf '%s: error: %s\n' "$TOOL_XDG_INSTALL_NAME" "$*" >&2; }

# die <message>: report an error and stop.
die() {
	log_error "$*"
	exit 1
}

# log_record <action> <tool> <version> [key=value ...]
# Appends one line to the install log: time, action, tool, version, details.
log_record() {
	local file
	file="$(log_file)"
	mkdir -p "$(dirname "$file")"
	printf '%s %s %s %s' "$(date +%Y-%m-%dT%H:%M:%S%z)" "$1" "$2" "$3" >>"$file"
	shift 3
	if [ "$#" -gt 0 ]; then
		printf ' %s' "$@" >>"$file"
	fi
	printf '\n' >>"$file"
}
