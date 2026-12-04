# ffmpeg

Installs `ffmpeg` and `ffprobe` from the
[FFmpeg-Builds](https://github.com/FFmpeg-Builds/FFmpeg-Builds) `latest`
release.

## Source

- Asset: `ffmpeg-master-latest-linux64-gpl.tar.xz`, a static build of FFmpeg
  master for Linux x86_64.
- Checksum: `checksums.sha256` in the same release.
- The archive holds one directory with `bin/ffmpeg`, `bin/ffprobe`, `doc/`
  and the licence files; `ffmpeg` is required, `ffprobe` is linked when present.

The `gpl` variant has the widest set of codecs and filters (for example
`zscale`, `vidstab`, `srt`); `lgpl` has fewer, and `shared` needs extra library
paths. The static build is a single directory that can be placed and linked
as is, and is far smaller than the conda package.

## Versions

The asset keeps the same name for every build, so a version is named after
its published hash: `master-` plus the first 12 hex digits of the sha256, for
example `master-5335086945e5`. The name comes from the same checksum file that
verifies the download, so it always matches what was installed, and no API
call is needed. The build date is in `ffmpeg -version`; the install date is in
the log.

Upstream keeps only the latest build. Older builds stay available on disk
until their version directory is deleted. Directories named
`master-YYYYMMDD-HHMM` come from earlier releases of this project; `list` and
`switch` treat them like any other version.
