# Pico-Thing Build Recipes

Build recipes for the Pico-Thing (RP2350 / MC6809 SBC) port of NitrOS-9.

## Prerequisites

From the repository root, ensure:

- `NITROS9DIR` is set to your NitrOS-9 source tree
- toolchain is on `PATH`: `make`, `lwasm`, `lwlink`, `lwar`, `os9`

```sh
export NITROS9DIR=$HOME/nitros9
```

## Build Directories

| Recipe | Level | CPU | Boot | Output image |
| --- | --- | --- | --- | --- |
| [`l1/`](l1/)             | 1 | 6809 | PATA IDE  | `NOS9_6809_L1_DEV_picothing.dsk` |
| [`l1dw/`](l1dw/)         | 1 | 6809 | DriveWire | `NOS9_6809_L1_DEV_picothing_dw.dsk` |
| [`l2/`](l2/)             | 2 | 6809 | PATA IDE  | `NOS9_6809_L2_DEV_picothing.dsk` |
| [`l2dw/`](l2dw/)         | 2 | 6809 | DriveWire | `NOS9_6809_L2_DEV_picothing_dw.dsk` |
| [`l1_6309/`](l1_6309/)   | 1 | 6309 | PATA IDE  | `NOS9_6309_L1_DEV_picothing.dsk` |
| [`l1dw_6309/`](l1dw_6309/) | 1 | 6309 | DriveWire | `NOS9_6309_L1_DEV_picothing_dw.dsk` |
| [`l2_6309/`](l2_6309/)   | 2 | 6309 | PATA IDE  | `NOS9_6309_L2_DEV_picothing.dsk` |
| [`l2dw_6309/`](l2dw_6309/) | 2 | 6309 | DriveWire | `NOS9_6309_L2_DEV_picothing_dw.dsk` |
| [`l1_mega/`](l1_mega/)   | 1 | 6809 | PATA IDE  | `NOS9_6809_L1_DEV_picothing_mega.dsk` |
| [`l1dw_mega/`](l1dw_mega/) | 1 | 6809 | DriveWire | `NOS9_6809_L1_DEV_picothing_dw_mega.dsk` |
| [`l2_mega/`](l2_mega/)   | 2 | 6809 | PATA IDE  | `NOS9_6809_L2_DEV_picothing_mega.dsk` |
| [`l2dw_mega/`](l2dw_mega/) | 2 | 6809 | DriveWire | `NOS9_6809_L2_DEV_picothing_dw_mega.dsk` |

```sh
cd l2
make
```

Object, library and module intermediates stay local to each build
directory in `.obj/`, `.lib/` and `.mods/`.

Useful targets: `make` (same as `make all`), `make clean`.

The 6309 recipes set `CPU = 6309` and `AFLAGS_EXTRA += -DH6309=1` in their
leaf makefile (the `--6309` switch only enables instruction parsing;
`H6309` is the conditional symbol that turns on native-mode code). `PORT`
stays `picothing` for every variant, so all sources and the port
`defsfile` (which sets `Level`) resolve to the shared `level1/picothing`
and `level2/picothing` trees.

## How the Pico-Thing boots

The Pico-Thing boots the way the Wildbits does. The disk carries a single
boot file, `OS9Boot`, holding every module the system needs to start,
`krn` included; there is no `OS9Kernel` file, no boot module and no
OS9Gen, so nothing in LSN 0 (`DD.BT`) has to point at it.

A small raw REL loader (`rel_picothing`, built alongside as a `.srec` for
firmware and `usim09pt` loading) runs from the main Pico's firmware. It
finds `OS9Boot` by name in the root directory, loads it (following its
segment list, so it may be fragmented) so that it ends at `Bt.End`
($FC00, below the Pico's debug monitor), and jumps to `krn` with the
bootfile's start in X and its size in Y. The kernel adopts the bootfile in
place instead of calling `F$Boot`. Replacing `OS9Boot` with an ordinary
`copy` is therefore enough to change what boots.

REL works out the level from where it finds `Krn`, so one REL boots both:

- **Level 2** `OS9Boot` holds `krnp2 krnp3_perr init ioman`, the driver
  stack and `sysgo`, padded at the start so they end at $E000, then a gap
  and `krn` at `Bt.Start` ($EC00). Nothing but `krn` may sit in
  $E000-$FFFF: that is the fixed window, one page shared by every task, and
  a program module there could not be mapped into a user task. The base
  image also carries a `/Modules` directory (graphical console, extra
  DriveWire descriptors).
  The shell is not in `OS9Boot`, as on the CoCo 3: SysGo sets the execution
  directory to `/CMDS` and starts Shell from `/CMDS/shell`, the merged pack
  of Shell+ with `echo`, `iniz`, `link`, `load`, `save` and `unlink`, which
  fits in one 8K block. Linking a module maps every block of the file it
  was loaded in, so from `OS9Boot` the shell and its utilities ran with the
  whole bootfile mapped and one block of their address space free, and
  `load` could not map in anything larger than 8K. `startup` also loads
  `utilpak1`, sixteen common commands in one block, so they stay resident.
  `/r0` is a 512K RAM disk (128 cylinders of 16 sectors), which `startup`
  formats, so it is ready as scratch space, for example for `sort`'s
  temporary files.
- **Level 1** `OS9Boot` starts with `krn krnp2 init ioman sysgo`, and the
  standalone `shell_21` module is renamed to `shell` on the disk. Level 1
  links against `libcoco` rather than the level system library.

The build fails if `OS9Boot` would start below $4000, which caps it at
$BC00 bytes.

The IDE and DriveWire recipes build the same modules; they differ only in
`/DD`, which is the PATA master (`ddi0_pt.dd`) or DriveWire drive 0
(`ddx0.dd`, selected by `BOOTDEV = dw`). The boot device itself is chosen
at the Pico's monitor: `nitros9 ide` or `nitros9 drivewire`.

## Expanded "mega" images

`l2_mega/`, `l2dw_mega/`, `l1_mega/` and `l1dw_mega/`, with their `_6309`
forms, build the standard IDE and DriveWire images as a whole drive of 512 MiB
partitions: **4 GiB** on Level 2, for `/I0`-`/I7`, and **1 GiB** on Level 1, for
`/I0` and `/I1`. Partition 0 holds the system, with an expanded software set
drawn from the sibling `nitros9-languages` checkout, and the others are
formatted and empty. The image is a sparse file, so it takes up only a few
megabytes until it is copied to a drive. A DriveWire server shows partition 0
only. The software is:

- **BASIC09** — the Microware BASIC09 interpreter, the `RunB` runtime, and
  the sample programs (installed under `/BASIC09`).
- **The OS-9 C compiler** — its `CMDS`, `LIB`, `DEFS` and `SOURCES` trees
  dsaved onto the disk from the `nitros9-languages/ccompiler` build.
- **c3 (C-Cubed)** — from the `nitros9-languages/c3` build: its commands and
  the Microware `rma`, `rlink`, `mold` and `rdump` in `/CMDS`, and its
  headers and sources under `/C3`, apart from the C compiler's `DEFS` and
  `LIB`. The C libraries are built on the target, once, before the first
  compile: `chx /dd/cmds; chd /dd/c3/src; shell <mklibs`. The r-utils come
  from a CoCo C checkout that the build fetches into `.external/`.
- **ar** — Carl Kreider's OS-9 archiver (`.ar` files, LZ compression), as
  K&R C source only, in `/SRC/AR`, from the same CoCo C checkout.
  It links against Carl Kreider's C library (KLibc), for `patmatch`, `strucmp`
  and the `_gs_*`/`_ss_*` calls, so build KLibc first, copy its `clib.l` to
  `/dd/lib/kclib.l`, then `chd /dd/src/ar; cc1 -r ar.c arsup.c dir.c`,
  `cc1 -r lz1.c delz1.c lz1glob.c lz1init.c`, and link as the KLibc README
  describes, adding `-M=2k`.
- **MicroEMACS**: source only, in `/SRC/UEMACS`, from a `nitros9-apps` checkout
  beside this one (`NITROS9_APPS_DIR`). Build it with
  `chd /dd/src/uemacs; make`, which puts two programs in `/dd/cmds`: `umacs`
  for a 24x80 ANSI terminal and `umacsc` for the 25x80 Pico-Thing consoles.
- **ed** — the line editor, from the same `nitros9-apps` checkout, ready to
  run in `/CMDS` (cross-built with c3), and as source in `/SRC/ED`. Build it
  on the target with `chd /dd/src/ed; make`, which compiles it with `cc1`
  and puts `ed` in the execution directory.
- **Carl Kreider's C tools** — from the same `nitros9-apps` checkout, ready to
  run in `/CMDS` (cross-built with c3), each with its source in `/SRC`:
  `uniq` (repeated lines), `cb` (C beautifier), `ppc` (paged, numbered C
  listing), `dgrep` (DECUS grep with regular expressions, named so it does
  not replace `grep`) and `lb` (splits a ROF library such as `clib.l` into
  its modules). `chd /dd/src/<tool>; make` builds one with `cc1`.
- **mroff and man** — Mark Griffith's `mroff` text formatter and `man` page
  reader, from the same `nitros9-apps` checkout, ready to run in `/CMDS`
  (cross-built with c3), with their sources in `/SRC/MROFF` and `/SRC/MAN`.
  Griffith's manual pages for KLibc are in `/TEXT/CLIB` as mroff sources;
  format them once with `chd /dd/text/clib; make.mans`, after which
  `man fopen` shows a page and `man -k close` searches the summaries.
  `man mroff` shows mroff's own manual, from `/TEXT/DOCS`. The `/SRC`
  copies link against KLibc, so build it first; `make` then links each
  with `rlink`.
- **Kermit** — OS-9 Kermit 21.5, public-domain file transfer over a serial
  line, from the same `nitros9-apps` checkout: ready to run in `/CMDS`
  (cross-built with c3), with its source, manual and release notes in
  `/SRC/KERMIT`; `man kermit` shows the manual. On the console, run
  `kermit -r` or `kermit -s file` and drive the transfer from the terminal's
  own Kermit; `kermit -l /n1 ...` uses a DriveWire virtual serial channel
  instead. `chd /dd/src/kermit; make` builds it with `cc1` against KLibc,
  so build KLibc first.
- **sort** — a text sort with no limit on the number of lines, from the same
  `nitros9-apps` checkout: ready to run in `/CMDS` (cross-built with c3), with
  its source in `/SRC/SORT`. Input too large for memory is sorted in runs in
  temporary files, in `/r0` if it can be used and otherwise the current
  directory (`-T` chooses another). `chd /dd/src/sort; make` builds it with
  `cc1`.
- **KLibc** — Carl Kreider's C library, a Microware-compatible replacement
  for `clib.l`, as source in `/SRC/KLIBC` (from `nitros9-languages/ccompiler/klibc`),
  with its headers added to `/DEFS`. Its makefiles need Tim Kientzle's
  make, installed as `kmake` (with `/SYS/make.default`) beside the Tandy
  `make`. Build it on the target with `cc1`:
  `chx /dd/cmds; chd /dd/src/klibc; kmake`. Its `time.h` replaces the
  Microware one in `/DEFS`, which it extends. Programs link against it with
  `rlink` and `/LIB/sys.l`, as `ccompiler/klibc/README.md` describes.
- On Level 2, the standard `cputype` and `reboot` commands, which the base
  Level 2 command list omits, and BASIC09's `gfx2`.

Unlike the CoCo 3 and Wildbits mega images, these deliberately leave out
Forth, the Level 2 BBS, and the Infocom interpreter/stories. The shared
payload lives in [`mega.mak`](mega.mak); each leaf `recipe.mak` selects the
boot medium and includes it.

Level 1 has about 36 KB of RAM free for all programs together, against a
64 KB map per process on Level 2, so the Level 1 mega images are mainly a
larger volume. BASIC09 and `RunB` run, but the compilers do not: `cc1` and
`c.pass1` alone need about 46 KB, so `cc1` stops with error #207, and the C
sources on these images cannot be built on them. Level 1's module directory
holds 64 modules, so it has only `/I0`, `/I1`, `/J0` and `/J1`, and the
DriveWire channels are not in the bootfile as they are on Level 2; `load`
them from `/DD/Modules`.

The system and payload use about 6.5 MB of partition 0, so there is ample
room to add more software. These recipes need the `nitros9-languages`
checkout beside the NitrOS-9 tree (override `LANGUAGES` for another layout);
CI provides it, so the mega images are part of the routine CI build.

```sh
cd l2_mega
make
```

## Customizing

Copy `l2/` (or `l2dw/`) to a new directory and drop in a `recipe.mak` to
override, for example:

- `RECIPE`         — changes the output disk-image name
- `BOOTDEV`        — `dw` makes `/DD` the DriveWire drive instead of the PATA master
- `CMDS_EXTRA`     — extra commands copied into `/CMDS`
- `BOOTMODS_EXTRA` — extra modules merged into the bootfile
- `AFLAGS_EXTRA` / `LFLAGS_EXTRA` — extra assembler / linker flags

## Not yet converted

These pieces of the old top-level build have not been carried into recipes;
none are needed to boot or run the base images:

- The `bf` interpreter and the `/3rdparty` population step from the old
  `dskcopy` target. (The old `_i0` / `_x0` "giant volume" idea — a large
  bootable image carrying `/Modules`, BASIC09 and more — is now served by
  the `l2_mega` / `l2dw_mega` recipes above.)
- The on-disk `/DD/DEFS` reference directory that the old Level 1 build
  generated (preprocessed `os9.d`/`rbf.d`/`scf.d`/`picothing.d`). It is
  developer reference material only.
