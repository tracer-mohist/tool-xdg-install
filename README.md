# tool-xdg-install

A small personal toolbox for installing prebuilt command-line tools into the
home directory. Each tool is downloaded, checked against its published
sha256, unpacked into its own version directory under the XDG data directory
and linked into `~/.local/bin`. Nothing outside the home directory is touched.

One tool so far: `ffmpeg`, the static GPL build from
[FFmpeg-Builds](https://github.com/FFmpeg-Builds/FFmpeg-Builds)
(see [tools/ffmpeg](tools/ffmpeg/README.md)). Linux x86_64 only.

## Install

    git clone https://github.com/tracer-mohist/tool-xdg-install.git
    ln -s "$PWD/tool-xdg-install/bin/tool-xdg-install" ~/.local/bin/

Needs `bash`, `curl`, `tar`, `sha256sum`, and `xz` or `python3` to unpack
`.tar.xz`. `~/.local/bin` should be on `PATH`.

## Use

    tool-xdg-install install ffmpeg            # latest build; reruns are no-ops
    tool-xdg-install list ffmpeg               # installed versions, * is current
    tool-xdg-install switch ffmpeg <version>   # make another version current
    tool-xdg-install help

## Where files go

| What       | Path                                                     |
| ---------- | -------------------------------------------------------- |
| versions   | `$XDG_DATA_HOME/tool-xdg-install/<tool>/<version>/`      |
| current    | `$XDG_DATA_HOME/tool-xdg-install/<tool>/current` (link)  |
| commands   | `~/.local/bin/<command>` (`TOOL_XDG_INSTALL_BIN_DIR`)    |
| log        | `$XDG_STATE_HOME/tool-xdg-install/install.log`           |
| downloads  | `$XDG_CACHE_HOME/tool-xdg-install/<tool>/`               |

The XDG variables default to `~/.local/share`, `~/.local/state` and
`~/.cache`. A file or link that tool-xdg-install did not create is never
replaced, and only one install or switch runs at a time.

## What the checksum guarantees

The sha256 is read from the checksum file published in the same release as
the download. It catches corrupt or truncated downloads and a build replaced
halfway through. It does not protect against a compromised release: whoever
can replace the file can replace the checksum file too.

## Adding a tool

Create `tools/<name>/main.sh` defining these functions, and describe the
source and version rule in `tools/<name>/README.md`:

| Function                 | Prints                                                   |
| ------------------------ | -------------------------------------------------------- |
| `tool_platform`          | supported `uname -s` and `uname -m`, e.g. `Linux x86_64` |
| `tool_asset_name`        | file name of the `.tar.xz` asset                         |
| `tool_asset_url`         | URL of the asset                                         |
| `tool_checksum_url`      | URL of a `sha256sum`-format file listing the asset       |
| `tool_version <sha256>`  | version directory name for that build                    |
| `tool_exported_commands` | `<command> <required\|optional>` lines from `bin/`       |

The archive must contain one top-level directory; its content becomes the
version directory.

## Develop

    mise install              # shellcheck, shfmt, bats
    mise run check            # lint and offline tests (fake release, no network)
    mise run upstream         # about a second: upstream still looks as expected
    mise run live             # full real install into a temporary HOME

`mise` tasks call `scripts/`; those scripts also run on their own when the
tools are on `PATH`.

## License

MIT, see [LICENSE](LICENSE).
