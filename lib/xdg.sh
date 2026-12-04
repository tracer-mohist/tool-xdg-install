#!/usr/bin/env bash
# lib/xdg.sh: resolve XDG base directories and the paths this project owns.

TOOL_XDG_INSTALL_NAME="tool-xdg-install"

xdg_data_home() { printf '%s\n' "${XDG_DATA_HOME:-$HOME/.local/share}"; }
xdg_state_home() { printf '%s\n' "${XDG_STATE_HOME:-$HOME/.local/state}"; }
xdg_cache_home() { printf '%s\n' "${XDG_CACHE_HOME:-$HOME/.cache}"; }

# Directory for command links. Not an XDG base dir, so it has its own override.
bin_dir() { printf '%s\n' "${TOOL_XDG_INSTALL_BIN_DIR:-$HOME/.local/bin}"; }

data_dir() { printf '%s/%s\n' "$(xdg_data_home)" "$TOOL_XDG_INSTALL_NAME"; }
state_dir() { printf '%s/%s\n' "$(xdg_state_home)" "$TOOL_XDG_INSTALL_NAME"; }
cache_dir() { printf '%s/%s\n' "$(xdg_cache_home)" "$TOOL_XDG_INSTALL_NAME"; }
log_file() { printf '%s/install.log\n' "$(state_dir)"; }
lock_dir() { printf '%s/lock\n' "$(state_dir)"; }

# tool_dir <tool>: holds one directory per version plus the current link.
tool_dir() { printf '%s/%s\n' "$(data_dir)" "$1"; }
