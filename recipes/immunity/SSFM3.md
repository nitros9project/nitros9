# V9958 graphics screen (SSFM=3) for NitrOS-9 Level 2, i-MMU-nity port

`SSFM=3` turns the extra `/V9` screen of `SSFM=1` (see [SSFM.md](SSFM.md)) into a
bitmap console on the Yamaha V9958 of John Whitworth's SuperSprite-FM+, with the
CoCo 3 CoWin/GFX2 commands: drawing, fills, patterns, logic operations,
Get/Put buffers, overlay windows, fonts, a graphics cursor and the GetStat calls
programs use to find out about the screen. BASIC09 programs using GFX2, and
machine-code programs sending CoWin escape sequences, run as on a CoCo 3.

Text and graphics share the screen, as in a CoCo 3 graphics window:

| `SSFM_COLS` | Screen | V9958 mode | Text |
|---|---|---|---|
| `40` | 256x192, 16 colours | GRAPHIC 4 | 40x24, 6x8 characters |
| `80` | 512x192, 16 colours | GRAPHIC 6 | 80x24, 6x8 characters |

`/Term` stays a VDG console (CoVDG, or Co42 / CoHR with `HIRES`), and CLEAR
switches between it and `/V9`.

Tested on a Dragon 64 (HD63C09, i-MMU-nity 1 MB, Tandy MPI, CoCo-SDC) and on
the same machine switched to CoCo 2 mode (DraCo64), with the SuperSprite-FM+
in MPI slot #0, against a CoCo 3 running the same programs.

## Building

`SSFM=3` takes the same options as `SSFM=1` (see [SSFM.md](SSFM.md)); for example,
Dragon with the SuperSprite in MPI slot #0 and the SDC in slot #1, with the
Co42 /Term (handier for BASIC09 than the 32-column one), in
`recipes/immunity/dragon` (`recipes/immunity/floppy` for the CoCo 2):

```
make clean
make SSFM=3 SSFM_COLS=80 SSFM_MPI=1 SSFM_SLOTSW=1 SSFM_SLOT=0 \
     HIRES=42 HIRES_INVERSE=1 HIRES_BUFF=1
```

The graphics code is in `vdpgfx.asm`, included by `ssfm.asm` only for
`SSFM=3`. For `SSFM=1` and `SSFM=2` the only change is that their palette
code moved to `vdppal.asm`, shared with `SSFM=3`; the code is the same, two
`leax` instructions now get 8-bit offsets, so those modules are 2 bytes shorter.

## VRAM use

| Lines (G4: 128 bytes each, G6: 256) | Use |
|---|---|
| 0-191 | the screen |
| 192-255 | fill work areas, sprite tables (graphics cursor), pattern tile |
| 256-263 | the list of Get/Put buffers (64 entries) |
| 264 up | saved areas under overlay windows |
| down from 992 (G4) / 496 (G6) | Get/Put buffers, fonts, patterns, pointers |
| last 16 bytes of VRAM | a copy of the palette (for SS.Palet) |

Buffers and saved areas grow towards each other; `E$NoRAM` (237) when they meet.

## Known limits

- With the 32-column CoVDG `/Term` built with `UPPERCASE=1`, the disks don't
  boot on the CoCo 2; the same happens with `SSFM=1` and that `/Term`, so it
  isn't specific to `SSFM=3`. With the Co42 `/Term` they boot on both machines.
- GPLoad of big pictures is slow (about 20 s for a 256x188 MSX SCREEN 5
  picture, 40 s for a 512x188 SCREEN 7 one): the data arrives through VTIO two
  bytes at a time.

SSFM=3 gives NitrOS-9 Level 2 on the iMMUnity port (Dragon 64 and CoCo 2 with a SuperSprite-FM+) the CoCo 3 CoWin/GFX2 graphics commands, drawn on the V9958. Programs written for CoCo 3 windows run unchanged; the few differences are listed at the end.

## Using the commands

- **Screens.** The 40-column screen is a 256x192 bitmap in 16 colours (V9958 G4); the 80-column screen is 512x192 in 16 colours (G6). Characters are 6 pixels wide, so the text window is 240 (or 480) pixels wide, centred.
- **Sending a command.** Every command is a string of bytes written to the screen. From the shell, `display` takes the bytes in hex: `display 1b 32 05` sets the foreground to colour 5. From BASIC09, print the same bytes: `PRINT CHR$($1B); CHR$($32); CHR$(5);`. The examples below use the shell form; each byte becomes one `CHR$()` in BASIC09.
- **Coordinates** are two bytes each, high byte first: X = 300 is `01 2c`. By default they are scaled, as on the CoCo 3: X 0-639 and Y 0-191 cover the whole window, whatever its size. ScaleSw off (`1b 35 00`) switches to the window's own pixels.
- **Colours** are palette registers 0-15. The default palette follows the NitrOS-9 manual: 0 white, 1 blue, 2 black, 3 green, 4 red, 5 yellow, 6 magenta, 7 cyan; 8-15 are lighter versions.
- **Errors** come back as with CoWin: 189 `E$ICoord` (a point outside the window, nothing drawn), 195 `E$IWDef` (illegal window definition or style), 194 `E$BadBuf` (no such buffer), 193 `E$TblFul`, 187 `E$IllArg`, 237 `E$NoRAM` (no VRAM left for a buffer or an overlay).

## Text and cursor control

These are the usual one-byte control codes and the `1f` attribute codes. Column and row in GotoXY are sent plus `$20`, as on the CoCo 3.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `01` | Home | none | `display 01` |
| `02 cc rr` | CurXY | column + `$20`, row + `$20` | `display 02 2a 25` (column 10, row 5) |
| `03` | Erase line | none | `display 03` |
| `04` | Erase to end of line | none | `display 04` |
| `05 xx` | Cursor off / on | `20` off, `21` on | `display 05 20` |
| `06` | Cursor right | none | `display 06` |
| `07` | Bell | none | `display 07` |
| `08` | Cursor left | none | `display 08` |
| `09` | Cursor up | none | `display 09` |
| `0a` | Cursor down (line feed) | none | `display 0a` |
| `0b` | Erase to end of screen | none | `display 0b` |
| `0c` | Clear screen (the whole screen, in the background colour, side margins in the border colour) | none | `display 0c` |
| `0d` | Carriage return | none | `display 0d` |
| `1f 20` / `1f 21` | Reverse video on / off | none | `display 1f 20` |
| `1f 22` / `1f 23` | Underline on / off | accepted, no effect | `display 1f 22` |
| `1f 24` / `1f 25` | Blink on / off: text is drawn in a second colour pair instead | none | `display 1f 24 1b 32 04 1f 25` |
| `1f 30` | Insert line | none | `display 1f 30` |
| `1f 31` | Delete line | none | `display 1f 31` |

While `1f 24` is on, FColor and BColor set the second colour pair rather than the normal one.

## Windows, overlays and colours

Window positions and sizes are in character cells. Overlays are relative to the device window and can be nested; each saves what is under it in VRAM.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 20` | DWSet | STY CPX CPY SZX SZY PRN1 PRN2 PRN3: style (ignored), position, size, foreground, background, border | `display 1b 20 08 00 00 28 18 05 01 01` (40x24, yellow on blue) |
| `1b 21` | Select | none: show this screen | `display 1b 21` |
| `1b 22` | OWSet | SVS CPX CPY SZX SZY PRN1 PRN2: SVS 1 = save the area under it and clear the overlay; PRN1, PRN2 = its foreground and background (all 7 bytes are needed) | `display 1b 22 01 05 05 14 08 02 06` |
| `1b 23` | OWEnd | none: close the top overlay, restoring what was under it and the parent's colours | `display 1b 23` |
| `1b 24` | DWEnd | accepted, no effect | `display 1b 24` |
| `1b 25` | CWArea | CPX CPY SZX SZY: the working area inside the current window | `display 1b 25 02 02 10 08` |
| `1b 30` | DefColr | none: default palette | `display 1b 30` |
| `1b 31` | Palette | PRN CTN: register 0-15 := CoCo 3 colour 0-63 | `display 1b 31 03 24` (register 3 red) |
| `1b 31 8n` | Palette, V9958 colour | `8n` RB 0G: register n := 3 bits each of red, blue, green (MSX style) | `display 1b 31 83 07 00` (register 3 blue) |
| `1b 32` | FColor | PRN: foreground colour | `display 1b 32 05` |
| `1b 33` | BColor | PRN: background colour; the border follows it until Border or DWSet gives it its own | `display 1b 33 01` |
| `1b 34` | Border | PRN: border colour; the side margins are painted in it too | `display 1b 34 04` |
| `1b 36` | DWProtSw | accepted, no effect | `display 1b 36 00` |

After BColor, a `0c` repaints the window in the new background.

## Drawing

Shapes are drawn in the foreground colour from the draw pointer, which starts at 0,0. Every X and Y is two bytes; the R commands take signed offsets from the draw pointer (`ff f0` is -16). Pattern and LSet, below, apply to all of them.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 35` | ScaleSw | BSW: `00` window pixels, else scaled 0-639, 0-191 (the default) | `display 1b 35 00` |
| `1b 40` | SetDPtr | X Y: move the draw pointer | `display 1b 40 00 a0 00 60` |
| `1b 41` | RSetDPtr | dX dY | `display 1b 41 00 10 00 08` |
| `1b 42` | Point | X Y | `display 1b 42 01 40 00 60` |
| `1b 43` | RPoint | dX dY | `display 1b 43 00 08 00 00` |
| `1b 44` | Line | X Y: from the draw pointer, which stays where it was | `display 1b 40 00 00 00 00 1b 44 02 7f 00 bf` |
| `1b 45` | RLine | dX dY | `display 1b 45 00 40 00 00` |
| `1b 46` | LineM | X Y: line, then the pointer moves to its end | `display 1b 46 01 40 00 60` |
| `1b 47` | RLineM | dX dY | `display 1b 47 00 00 00 20` |
| `1b 48` | Box | X Y: opposite corner to the draw pointer | `display 1b 40 00 50 00 20 1b 48 01 90 00 80` |
| `1b 49` | RBox | dX dY | `display 1b 49 00 80 00 40` |
| `1b 4a` | Bar (filled box) | X Y | `display 1b 40 00 50 00 20 1b 4a 01 90 00 80` |
| `1b 4b` | RBar | dX dY | `display 1b 4b 00 80 00 40` |
| `1b 4f` | FFill | none: flood-fill the area under the draw pointer | `display 1b 40 00 60 00 40 1b 4f` |
| `1b 50` | Circle | R: radius, centred on the draw pointer | `display 1b 40 01 40 00 60 1b 50 00 40` |
| `1b 51` | Ellipse | RX RY | `display 1b 51 00 80 00 30` |
| `1b 52` | Arc | RX RY X1 Y1 X2 Y2: the part of the ellipse on one side of the line X1,Y1-X2,Y2 (relative to the centre) | `display 1b 52 00 80 00 30 ff 80 00 00 00 80 00 00` |
| `1b 53` | FCircle (filled) | R | `display 1b 53 00 30` |
| `1b 54` | FEllipse (filled) | RX RY | `display 1b 54 00 60 00 20` |

A point outside the window returns error 189 and nothing is drawn, as on the CoCo 3.

## Pattern and LSet

A pattern is a 32x8 pixel tile repeated over everything drawn: lines, boxes, bars, circles and fills. Where the tile has a set pixel the foreground is drawn, elsewhere nothing. LSet combines what is drawn with what is already on the screen.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 2e` | Pattern | GRP BFN: a 32x8 buffer as the pattern; GRP `00` = no pattern | `display 1b 2e cb 01` |
| `1b 2f` | LSet | n: `00` normal, `01` AND, `02` OR, `03` XOR | `display 1b 2f 03` |

The CoCo 3 standard patterns (`stdpats_2`, `stdpats_4` and `stdpats_16`, from `level2/sys`) load as they are, with `merge`, into groups 203, 204 and 205; then, for example, `display 1b 2e cd 01` selects the first 16-colour one. Any pattern of your own is a GPLoad of a 32x8 buffer.

With XOR, drawing the same shape twice leaves the screen as it was: `display 1b 2f 03 1b 40 00 50 00 20 1b 4a 01 90 00 80` twice.

## Get/Put buffers

Buffers are kept in VRAM, named by a group (1-199 for programs) and a buffer number. They hold screen blocks, patterns, fonts and pictures.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 29` | DfnGPBuf | GRP BFN HBL LBL: reserve a buffer of that many bytes | `display 1b 29 01 01 00 40` |
| `1b 2a` | KilBuf | GRP BFN: free it; BFN `00` frees the whole group | `display 1b 2a 01 00` |
| `1b 2b` | GPLoad | GRP BFN STY HSX LSX HSY LSY HBL LBL, then HBL:LBL data bytes | `display 1b 2b 01 01 05 00 08 00 02 00 02 ff 81` (8x2, 2 colours) |
| `1b 2c` | GetBlk | GRP BFN X Y SX SY: copy a screen block into a buffer | `display 1b 2c 01 02 00 00 00 00 00 a0 00 60` |
| `1b 2d` | PutBlk | GRP BFN X Y: put a buffer on the screen | `display 1b 2d 01 02 01 40 00 60` |

GPLoad styles 5 to 8 are the CoCo 3 screen types (2, 4 or 16 colours); the bytes per pixel follow from the length, so the same data loads on either screen.

Style 9 is SSFM=3's own: raw V9958 bytes, 2 pixels a byte, as an MSX SCREEN 5 (40 columns) or SCREEN 7 (80 columns) picture holds them. The width must be the whole line, 256 or 512 pixels. A PutBlk of such a buffer at 0,0 covers the full screen width, margins included. An MSX `.SC5` or `.SC7` picture loads this way: its palette with Palette `8n`, then its pixels with a style 9 GPLoad, and a PutBlk.

## Fonts and text attributes

Text is drawn in 6x8 cells. A font is a buffer in group 200 holding characters `$00`-`$7F`, 8 bytes each; the leftmost 6 pixels of each byte are used.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 3a` | Font | GRP BFN: select a font from group 200; GRP `00` = the built-in font | `display 1b 3a c8 0d` |
| `1b 3c` | TCharSw | `01` transparent characters (no background box), `00` normal | `display 1b 3c 01` |
| `1b 3d` | BoldSw | `01` bold, `00` normal | `display 1b 3d 01` |
| `1b 3f` | PropSw | accepted, no effect (text is always fixed width) | `display 1b 3f 00` |

A font is a GPLoad into group 200 of 1024 bytes (characters `$00`-`$7F`, 8 bytes each), as the CoCo 3's font files are; Font then selects it, for example `display 1b 3a c8 01` for buffer 1. Reverse video is `1f 20` / `1f 21` (Text and cursor control).

## Graphics cursor

The graphics cursor (mouse pointer) is a V9958 sprite, so it moves without touching the picture under it.

| Bytes | Name | Parameters | Example |
| --- | --- | --- | --- |
| `1b 39` | GCSet | GRP BFN: the pointer shape; GRP `00` hides it | `display 1b 39 ca 01` |
| `1b 4e` | PutGC | X Y: move it, in unscaled window pixels (0-319 or 0-639 across, 0-191 down); past an edge it wraps round | `display 1b 4e 00 a0 00 60` |

The CoCo 3 standard pointers (`stdptrs`, from `level2/sys`) load as group 202 with `merge`; then GCSet with BFN 1-7 (arrow, pencil, cross, hourglass, no-entry, text bar, small cross). GCSet keeps the pointer where it was.

## Status calls

These are `I$GetStt` calls on a path to the screen.

| Call | Returns |
| --- | --- |
| SS.ScSiz | X = columns, Y = rows of the working area |
| SS.Cursr | X = column + `$20`, Y = row + `$20`, A = a space (a bitmap holds no character codes) |
| SS.ScTyp | A = 8 on the 40-column screen (as a CoCo 3 320x192, 16 colours), 7 on the 80-column one (640x192) |
| SS.FBRgs | A = foreground, B = background, X = border |
| SS.Palet | the 16 palette registers as CoCo 3 colour codes, copied to the 16-byte buffer at X |

The V9958 palette can't be read back, so the driver keeps a copy of it in the last 16 bytes of VRAM. A colour set with the V9958 form of Palette reads back as the nearest CoCo 3 code.

## Differences from the CoCo 3

- **Character width.** Characters are 6 pixels wide, so a 40-column window is 240 pixels wide (480 in 80 columns), not 320 (640). Scaled coordinates hide this; ScaleSw off and PutGC show it. 8-pixel-wide fonts lose their right 2 pixels.
- **Border.** Until a program sets one with Border (`1b 34`) or DWSet, the border follows the background. The side margins inside the bitmap are painted in the border colour by Border and by every clear screen, so they look like part of the border.
- **Accepted, no effect:** underline (`1f 22`/`23`), DWEnd (`1b 24`), DWProtSw (`1b 36`), PropSw (`1b 3f`). Blink (`1f 24`) draws in a second colour pair instead.
- **Extras:** GPLoad style 9 (native V9958 pictures), full-width PutBlk, and Palette `8n` with the V9958's own colour.
- **GPLoad of a 32x8 pattern in style 8** loads correctly here; the CoCo 3 reads garbage.
- **PutGC** from any window moves the pointer; on the CoCo 3 it doesn't from a window other than the mouse's.
- **GPLoad is slow for big pictures** (about 42 s for a full 80-column picture), because the data arrives through VTIO two bytes at a time.

### Private and debugging codes

| Bytes | Purpose |
| --- | --- |
| `1b 28 n` | `n` not 0: CWArea clears the whole window; `00`: it leaves the text as it is (CoWin's behaviour) |
| `1b 37` | print five state bytes of this screen in hex |
| `1b 38 hh ll` | print the VRAM byte at hhll in hex |
| `1b 3b hh ll vv` | VRAM byte at hhll := vv |
| `1b 3e rr vv` | VDP register rr := vv (CLEAR to the screen restores R#2, R#3, R#7 and R#10) |
