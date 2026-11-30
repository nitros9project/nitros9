# NitrOS-9 Build Recipes

This repository contains standalone build recipes for NitrOS-9 ports, separated from the main NitrOS-9 source tree.

## What This Repository Does

- Defines reusable build rules in [`rules.mak`](rules.mak)
- Defines shared library build rules in [`libs.mak`](libs.mak)
- Hosts platform-specific recipe folders (for example, [`wildbits/`](wildbits/), [`coco/`](coco/), and [`coco3/`](coco3/))

Platform-specific usage, targets, and workflows should be documented in each platform folder README.

## Prerequisites

You need these tools available on your `PATH`:

- `make`
- `lwasm`, `lwlink`, `lwar` (LWTOOLS)
- `os9` command suite (used for `format`, `copy`, `attr`, `padrom`, etc.)
- `zip` (for FEU packaging targets)

You must set:

- `NITROS9DIR` to the root of your NitrOS-9 source tree

Recipes that package BASIC09 expect `nitros9-languages` beside the NitrOS-9
checkout. Expanded application recipes may also expect `nitros9-apps` there.
Override `LANGUAGES` or `NITROS9_APPS_DIR` for another checkout layout.

Example:

```sh
export NITROS9DIR=/Users/boisy/Projects/coco-shelf/nitros9
```

## Reproducible Builds

Set `SOURCE_DATE_EPOCH` to a Unix timestamp to use a fixed UTC build date:

```sh
export SOURCE_DATE_EPOCH="$(git log -1 --format=%ct)"
make -C recipes/coco3/floppy -j1
```

The shared rules export the epoch to ToolShed and recursive builds, and set
`TZ=UTC` and `LC_ALL=C`. Build-info modules, the FEU startup date banner,
and FEU zip member timestamps use that epoch. This requires a ToolShed
version that supports `SOURCE_DATE_EPOCH`; use the same tool versions when
comparing images byte for byte, since padding can differ between versions.
ZIP member timestamps have two-second resolution.

Without `SOURCE_DATE_EPOCH`, build-info modules retain the last commit date
and the FEU banner uses the current date. The date helper supports both GNU
and BSD `date`.

Rebuild existing images and packaged dependencies when changing the epoch;
make does not track environment-variable changes for every output. FEU
startup files are regenerated on each build, and Wildbits startup generation
overwrites the file rather than appending duplicate commands.

## Build Artifact Layout

Object and library intermediates are now isolated per build directory:

- `$(OBJDIR)` defaults to `.obj`
- `$(LIBDIR)` defaults to `.lib`

So when you build from [`wildbits/l1`](wildbits/l1/), [`wildbits/l2`](wildbits/l2/), or [`wildbits/feu`](wildbits/feu/), that directory will contain:

- `.obj/` for intermediate objects (`*.o`)
- `.lib/` for generated libraries (`*.a`)
- final outputs as defined by the local platform makefile in that directory

## Repository Structure

- [`rules.mak`](rules.mak): shared compiler/linker/tool definitions and pattern rules
- [`libs.mak`](libs.mak): shared library targets consumed by port makefiles
- [`support/`](support/): small reusable generators and compatibility rules
- `<platform>/`: platform-specific recipes and usage documentation

## Platform Documentation

- Wildbits: see [`wildbits/README.md`](wildbits/README.md)
- CoCo 1/2: see [`coco/README.md`](coco/README.md)
- CoCo 3: see [`coco3/README.md`](coco3/README.md)

## Release banner

Release builds accept `NOS9VER`, `NOS9MAJ`, and `NOS9MIN`. Set `NOS9RC` to
show a release-candidate line below the version:

```sh
make -C recipes/coco3/floppy clean
make -C recipes/coco3/floppy NOS9VER=3 NOS9MAJ=4 NOS9MIN=0 NOS9RC=1 NOS9DATE=2026-11-29
```

This displays `NitrOS-9/6809 Level 2 v3.4.0`, followed by
`2026-11-29 Release candidate 1` and the machine name. Omit `NOS9RC` (or set it to zero)
for a final release, which displays `2026-11-29 Official release` on the second line.
The status line includes a date for both RC and final releases. Set
`NOS9DATE=YYYY-MM-DD` to pin the release date; when omitted, the date comes
from `SOURCE_DATE_EPOCH` if set, otherwise the last commit date. It does
not use the current clock.

An optional `NOS9SUFFIX` is appended to the first-line version only when
`NOS9RC=0`.

A build with `NOS9VER=0` displays `Development version` on the second line
and ignores the release-candidate number and suffix. Build information
(date, commit hash, and branch) is shown only for development builds. These variables can also be set in
`release_<port>` at the repository root. Use a plain suffix without quotes
or shell metacharacters. Clean before changing release settings, since make
does not track flag changes.
