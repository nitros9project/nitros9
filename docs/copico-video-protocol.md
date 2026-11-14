# CoPico → Video Pico message protocol

The messages the 6809 sends to the Video Pico, and what it reads back. The
command stream is the CoCo3 windowing display codes (the protocol Basic09 GFX2
emits), so matching them makes GFX2 and `minted`/`ded` work unmodified.
Reference implementation to match is `level2/cmds/grfdrv.asm`. For what a
program can and cannot do with the console today, see
[picothing-video-programming.md](picothing-video-programming.md).

The shipped guest driver is the standalone **`vcon`** (`vconw.asm`). Passages
naming **`copico`** describe the deferred co-module design and are kept as
reference; the register window and the byte streams are the same for both.
The firmware side is `pico-thing-video` (`vid_link.cpp`, `vid_console.cpp`).

## Register window (`$FF10`–`$FF17`)

MC6850-shaped. **Read it one byte at a time** — never a 16-bit load (`LDD`,
`LDX`, `LDU`) across `$FF10`/`$FF11`: reads have side effects, and a 16-bit
load is the only way to put two window accesses on consecutive bus cycles.

| Address | Read | Write |
|---|---|---|
| `$FF10` VID.Data | next **input** byte (keyboard; see *Keyboard input*) | next **command** byte (this document) |
| `$FF11` VID.Stat / Ctl | b0 RDRF, b1 TDRE, b2 READY, b5–3 protocol version (= 1), b6 MOUSE (moved since last pass), b7 IRQ (mirrors `!IRQ`) | b0 soft reset (flushes both FIFOs), b1 loopback, b7 RIE |
| `$FF12` VID.Mouse | next byte of the 7-byte mouse snapshot | any value: take a sample and home the index |
| `$FF13` VID.Info | next byte of the 6-byte surface description | any value: home the index |
| `$FF14`–`$FF17` | scratch | scratch |

- **The version field is the liveness check.** A reset, reflashing or unpowered
  Pico does not drive the bus: `$FF` reads as RDRF+TDRE+READY. Test
  `((stat >> 3) & 7) == 1` before believing any other bit; on a mismatch,
  discard output at once rather than waiting for TDRE.
- **Poll TDRE before EVERY command byte**, `GPLoad` payload included. A byte
  written into a full FIFO (2 KB) is dropped, and because the stream is framed
  by fixed parameter counts, one lost byte shifts every parameter after it.
- **`!IRQ`**: while Ctl RIE is set, `!IRQ` is asserted whenever RDRF is.
  RIE is off after reset.
- **VID.Mouse** snapshot, big-endian: buttons (b0 left, b1 right, b2 middle),
  buttons pressed since the last pass, X hi, X lo, Y hi, Y lo, wheel (signed).
  Presses and wheel accumulate between passes and clear when a pass starts, so
  a slow poll misses no click. Write `$FF12`, then read seven bytes: each pass
  is then self-framing. Coordinates are raw panel pixels (1024×480). The guest
  owns click counting, timers and hit-testing.
- **VID.Info**: width hi/lo, height hi/lo (pixels), text columns, text rows —
  of the selected window's working area (see *Window lifecycle*).
- **A monitor that dumps the window consumes input** by reading `$FF10` and
  steps the mouse index by reading `$FF12`.

## Wire format

Two streams share the link:

1. **Text/control bytes** — any byte `< $1B` or `>= $20` that is not part of an
   escape. Forwarded raw; the Pico's text layer interprets them (see the last
   section).
2. **Graphics commands** — `$1B` (ESC) + a **sub-code** (`$20`–`$55`) + a fixed
   number of parameter bytes. The sub-code is the message opcode: it is unique
   per command (unlike the grfdrv function code, which several commands share).
   The parameter count is fixed per opcode (below) and the Pico frames each
   message by that count alone — **there is no length byte**, and sending one
   would be read as the first parameter and desynchronise everything after it.
   Every sub-code in `$20`–`$55`, implemented or not, is framed by its count,
   so an unimplemented command is consumed cleanly.

**Coordinates are 16-bit, big-endian, X before Y** (verified from `SetDPtr`:
`ldq ,x` → X hi, X lo, Y hi, Y lo). A "point" parameter is therefore 4 bytes.

**Drawing uses a current draw pointer.** Most primitives take only a
*destination* point and operate from the pointer set by the last `SetDPtr`,
`LineM`, etc. Relative (`R…`) variants treat their point as a signed delta from
the pointer.

**Colours are palette-register indices** (0–15 on CoCo3; widen for the Pico).
`Palette` maps a register to an actual colour value. Each window (and each
overlay) has its own foreground and background register, as on a CoCo 3: set by
`DWSet`/`OWSet`, changed by `FColor`/`BColor` while it is the `Select` target,
and used both for drawing and for its text (see *B*).

---

## A. Window lifecycle

| ESC | Name | Params (bytes) | Video-Pico action |
|-----|------|----------------|--------------------|
| `1B 20` | DWSet | 8: id, type, colStart, rowStart, width, height, foreClr, backClr | Create/redefine device window `id` of `type` (screen mode) at the char-grid position/size, in colours `foreClr` on `backClr` (palette registers). `type` is framed and ignored. A window that will not fit the panel is **clamped, not rejected**; the guest reads the actual geometry back (see below). Redefining a window forgets its overlays. |
| `1B 21` | Select | 1: id | Make window `id` the **output target** — where text and graphics go. It does NOT change what is on screen. `id 0` = root = the physical panel. |
| `1B 26` | DWShow | 1: id | **Pico-Thing addition:** make window `id` the one **on screen**. |
| `1B 22` | OWSet | 7: saveSw, colStart, rowStart, width, height, foreClr, backClr | Open an overlay inside the target window; it takes the window's output until closed. See *Overlay windows* below. |
| `1B 23` | OWEnd | 0 | Close the target window's innermost overlay, restoring what it covered if `saveSw` was on. |
| `1B 24` | DWEnd | 0 | Close the target window and forget its overlays; if it was on screen, the root is shown. |
| `1B 25` | CWArea | 4: colStart, rowStart, width, height | Set the working area inside the window (reversible: `DWSet` restores the whole window). `VID.Info` reports it. |

`type` selects the screen mode. The CoCo3 values (CoWin's table at `L07F9`)
are:

| `type` | CoCo3 screen |
|--------|--------------|
| `$00`, `$FF` | the current screen |
| `$01` | 40-column text |
| `$02` | 80-column text |
| `$03`, `$04` | invalid (*Illegal Window Definition*) |
| `$05` | 640×200, 2 colours |
| `$06` | 320×200, 4 colours |
| `$07` | 640×200, 4 colours |
| `$08` | 320×200, 16 colours |

The firmware frames `type` but does not act on it yet: every window is a
rectangle of the one text grid, over the one graphics plane. Define your own
mode numbers for the Pico's richer modes; keep the CoCo values working for
compatibility.

**A program cannot send a CoCo3-format `DWSet`.** VConW sends the id-first form
itself, from the window's descriptor, the first time `/W1`–`/W7` is written
(`/W0`, the root, is predefined and never gets one). A
CoCo3 `DWSet` written by a program (for example through GFX2) is passed through
unchanged and misread: the firmware takes its `type` byte as the window id. The
CoCo3 form is 7 bytes, plus an 8th, the border colour, that CoWin reads only
when the window opens on a new screen. Without the border byte the firmware
also swallows the byte that follows the command; with it the stream stays in
step but every field is shifted by one.

**`OWSet`'s first byte is a save switch**, not a style: non-zero asks CoWin to
save the area under the overlay so that `OWEnd` can restore it. Unlike `DWSet`
there is no screen type and no border; the overlay shares its parent's screen.

### Overlay windows (`OWSet` / `OWEnd`)

As CoCo 3 GrfDrv has them (`grfdrv.asm` `L046A`, `L053A`), which is what
DynaStar's menus and help panels need:

- An overlay opens **inside the `Select` target** and becomes where that
  window's output goes: cursor addressing (`$02`), clear (`$0C`), the erases,
  scrolling, `CWArea`, `VID.Info` and the `ESC [ 18 t` size query are all
  relative to it. Its cursor starts at home; closing it returns the window's
  output, and cursor, to what was beneath.
- **Overlays nest**; `OWEnd` closes the innermost. Each window keeps its own
  stack: `Select`ing another window and back finds the overlay still current.
  `DWSet` and `DWEnd` forget a window's overlays.
- `colStart`/`rowStart` are measured from the **window's** corner (not the
  overlay beneath, and ignoring `CWArea`), as GrfDrv does. An overlay that does
  not fit is **clamped** to the window, as `DWSet` is to the panel (GrfDrv
  refuses with an error; this link has no error channel); read `VID.Info` to
  see what was built.
- **`saveSw` non-zero**: the cells under the overlay are saved, the overlay is
  cleared in its own colours, and `OWEnd` puts the saved cells back exactly.
  **`saveSw` zero**: neither, as on a CoCo 3 — the overlay opens on what is
  there and its text stays after `OWEnd`.
- `foreClr`/`backClr` are the overlay's colours. It inherits graphics
  protection and inverse from its window. **Its text is always opaque**
  (whatever `TCharSw` says for the window): an overlay is there to cover. It
  may be switched with `TCharSw` once open.
- **Text is saved, not pixels.** The graphics plane belongs to no window; the
  overlay's opaque text covers a drawing without changing it, so closing the
  overlay brings the drawing back. Graphics drawn *while* an overlay is open
  stay after it closes (on a CoCo 3 the save would remove them).
- Limits: 12 overlays open at once across all windows; the saves use spare
  window-store slots in PSRAM (9). A 13th `OWSet` is refused and its `OWEnd`
  closes nothing (the pair stays balanced). With no slot to save into (or no
  PSRAM) the overlay still opens and works, and `OWEnd` clears its area in the
  colours beneath instead of restoring it. `status` on the Pico counts both.

**Window identity — Pico-Thing divergence from CoCo3 (deliberate).** On CoCo3
window identity rides on the device path (`/w1`…`/w7`) and never reaches the byte
stream. The Pico-Thing link is a single stateless pipe with no per-path window
state, so identity is carried *in* the stream instead: `DWSet` and `Select` each
take a leading `id` byte (guest-chosen id space, no allocation protocol; `DWSet`
is re-definable — same id, new geometry). `id 0` is the root = the physical panel,
so `Select 0` returns to it. This lets a guest switch between long-lived *sibling*
windows (multiple text screens / shells), which a pure nesting stack cannot
express. Overlays (`OWSet`/`OWEnd`) nest on the current window and carry no
id. The extra `id` byte and the divergence are
noted in the firmware framing table.

**`Select` and `DWShow` are separate on purpose.** A driver selects a window
before every write burst; if that also switched the display, a background shell
would steal the panel once per line. Text written to a window that is not shown
goes into its parked screen and appears when it is shown. A window is a
rectangle of the one text grid, parked in PSRAM while not shown. **Graphics is
one plane, belonging to no window**: the window only sets where coordinates
start and where pixels are clipped (`DWProtSw` lifts the clip for graphics;
text always stays inside its window).

**Read-back keeps the guest's model truthful.** Because `DWSet` clamps rather than
rejects, the guest must read the *actual* built geometry rather than assume its
request stood. After `Select`, the `VID.Info` register (`$FF13`) reports the
current window's working area in the same 6-byte block used for the panel (width
hi/lo, height hi/lo, text cols, text rows, big-endian, pixels first;
write-homes-the-index). The driver answers `SS.ScSiz` straight from that, so a
program's screen size *is* its window; `Select 0` reports the panel. *(The
shipped `vcon` does not do this yet: it answers `SS.ScSiz` from the window's
descriptor, 128×30 for every window, so a `CWArea` is not reflected.)* This one
read-back is the whole window read-back channel — no error channel and no
allocated-id read-back are needed, and the guest's window rectangle can never
silently diverge from what the firmware built (which is what keeps guest-side
mouse hit-testing correct).

## B. Colour & palette

| ESC | Name | Params | Action |
|-----|------|--------|--------|
| `1B 30` | DefPal | 0 | Reset the palette registers to CoWin's defaults: white, blue, black, green, red, yellow, magenta, cyan (`$3F $09 $00 $12 $24 $36 $2D $1B`), the same in 8–15. Windows' `FColor`/`BColor` are left alone. The root starts white on black: `FColor 0`, `BColor 2`. |
| `1B 31` | Palette | 2: register(0–15), colourValue | Load one palette register. **`colourValue` = CoCo3 GIME 6-bit RGB** (`RGBRGB`: bit5=R1 bit4=G1 bit3=B1 bit2=R0 bit1=G0 bit0=B0, value 0–63) — keeps GFX2/CoCo palette programming compatible; the video Pico LUT-expands each 2-bit channel to its RGB332 plane (e.g. `{0,2,5,7}`). Deeper/direct colour would be a future free opcode. |
| `1B 32` | FColor | 1: register | Set the target window's foreground register: the colour it draws in and writes text in from now on. |
| `1B 33` | BColor | 1: register | Set the target window's background register: its text background and erase colour (and what a clear of the root fills the graphics plane with). |
| `1B 34` | Border | 1: register | Set border palette register. **Accepted but inert** (the panel is active edge to edge). |

**Text colours follow the palette, as CoCo 3 hardware text does.** A text cell
keeps three bits of each colour register, and is shown with the **foreground
from registers 8–15** and the **background from 0–7**, as the GIME draws
hardware text: `FColor 1` and `FColor 9` write the same text colour (register
9) but draw in different colours (registers 1 and 9). Loading a palette register
**recolours text already on screen**; changing `FColor`/`BColor` affects only
what is written afterwards.

## C. Get/Put buffers (off-screen bitmaps, all Pico-side)

| ESC | Name | Params | Action |
|-----|------|--------|--------|
| `1B 29` | DefGPB | 4: group, buffer, lenHi, lenLo | Allocate a get/put buffer of `len` bytes. (verified: `ldq ,x` = group/buffer/length) |
| `1B 2A` | KillBuf | 2: group, buffer | Free a get/put buffer. Killing one currently selected as the font or cursor **drops that selection back to the built-in default** — never a dangling pointer or a crash (see the note in section F). |
| `1B 2B` | GPLoad | 9: group, buffer, screenType, Xsize(2), Ysize(2), bufSize(2) — **then `bufSize` bytes of image data follow in the stream** | Load an image into a buffer. The 9 bytes are a header; the pixel payload streams after it (the one variable-length message — see notes). `screenType 1` = RGB332 (`0` reserved/invalid). |
| `1B 2C` | GetBlk | 10: group, buffer, X, Y, Xsize, Ysize | Copy a screen rectangle **into** the buffer. |
| `1B 2D` | PutBlk | 6: group, buffer, X, Y | Blit the buffer **to** the screen at X,Y. |

Note: `GetBlk` reads screen→buffer *on the Pico*; the data does not return over
the link. Program-visible read-back (pixel value, mouse, window info) is a
separate GetStat channel, not one of these messages.

**Buffer storage, identity and pixel format (agreed):**

- **Identity** — a `(group, buffer)` byte pair. `group` lets a caller allocate a
  whole set and free it in one `KillBuf`.
- **Storage** — Pico-side, in a **2 MB PSRAM pool**, not the scarce SRAM.
  Allocation is a bump pointer: a freed buffer's bytes are reused only once
  **every** buffer has been freed, when the pool starts again (a deliberate
  refusal to write an allocator that can fragment). A guest that cycles buffers
  forever should free them all now and then. Up to 32 buffers at once; a
  `DefGPB` that does not fit is ignored. `GetBlk`/`PutBlk` are guest-initiated
  block moves, not per-frame work.
- **Pixel format** — **raw RGB332, row-major, `Xsize*Ysize` bytes, no padding**:
  the framebuffer's own format, so `GetBlk`/`PutBlk` are row `memcpy`s with no
  conversion on either path. This is the only pixel layout on the wire, and it
  is carried only by `GPLoad` (`screenType 1`; `0` is reserved so an all-zero /
  truncated header is rejected rather than rendered as garbage).

## D. Fill pattern & draw logic

| ESC | Name | Params | Action |
|-----|------|--------|--------|
| `1B 2E` | PSet | 2: group, buffer | **Pattern Set** — use this get/put buffer as the pattern for every subsequent pixel-plotting primitive, `PutBlk` included (`buffer 0` = disable → solid). *(this is pattern-set, NOT plot-point — verified.)* |
| `1B 2F` | LSet | 1: logicType | Set the pixel mix mode for all subsequent drawing: **`0` normal (default), `1` AND, `2` OR, `3` XOR**. |

**Pattern rule (agreed; matches CoCo3 GrfDrv except where marked):**

- **Scope** — the pattern applies to every pixel-plotting primitive: `Point`,
  `Line`, `Box`, `Bar`, `Circle`/`Ellipse`/`Arc` outlines, `FCircle`/`FEllipse`,
  `FFill` and `PutBlk`. The graphics cursor and mouse pointer are exempt (they
  are overlays, as GrfDrv exempts its graphics cursor).
- **Combine** — each pixel is written as `colour AND pattern pixel`, then mixed
  by the `LSet` mode. The colour is `FColor` for drawing primitives and the
  source pixel for `PutBlk`, so a stamp is `image AND pattern`. GrfDrv ANDs
  palette indices; the Pico ANDs RGB332 bytes. With a white foreground the
  pattern shows verbatim; a `0` in the pattern writes `0` (not transparent).
- **Anchor** — the tile is indexed from the **window** origin and follows each
  pixel as it is plotted (not the primitive's start point), so abutting fills
  line up.
- **Pico extensions** — the tile is whatever size its buffer is (GrfDrv fixes
  it at 32×8), and `PutBlk` tiles per pixel like every other primitive (GrfDrv's
  slow PUT freezes one pattern byte at the destination, an apparent oversight).

**Mix modes combine with the graphics plane, not the screen.** An XOR across a
window of text combines with the drawing underneath, not the glyphs; `GetBlk`
reads the graphics plane too. `logicType 0` (normal/replace) is the default and
the cheapest.

**Performance (measured on the board, full 1024×480 panel):** patterned `Bar`
12.5 ms, plain `FFill` 13.2 ms, patterned `FFill` 16.0 ms — patterns and mix
modes are drawn a span at a time, not per pixel. About 10 ms of each is the
Pico writing its PSRAM copy of the graphics plane, a floor. A guest never waits
on a command directly; it waits on TDRE while the Pico catches up.

## E. Draw pointer & drawing primitives (coordinates 2 bytes each)

| ESC | Name | Params | Action |
|-----|------|--------|--------|
| `1B 40` | SetDPtr | 4: X, Y | Move draw pointer (absolute). |
| `1B 41` | RSetDPtr | 4: dX, dY | Move draw pointer (relative). |
| `1B 42` | Point | 4: X, Y | Plot one point at X,Y (absolute); pointer follows. |
| `1B 43` | RPoint | 4: dX, dY | Plot one point (relative). |
| `1B 44` | Line | 4: X, Y | Line from pointer to X,Y (absolute). |
| `1B 45` | RLine | 4: dX, dY | Line, relative. |
| `1B 46` | LineM | 4: X, Y | Line to X,Y and move pointer to the endpoint. |
| `1B 47` | RLineM | 4: dX, dY | Line-and-move, relative. |
| `1B 48` | Box | 4: X, Y | Rectangle outline, pointer→X,Y (absolute). |
| `1B 49` | RBox | 4: dX, dY | Box, relative. |
| `1B 4A` | Bar | 4: X, Y | Filled rectangle, pointer→X,Y (absolute). |
| `1B 4B` | RBar | 4: dX, dY | Bar, relative. |
| `1B 4E` | PutGC | 4: X, Y | **Put Graphics Cursor**: move the graphics (mouse-sprite) cursor to X,Y — erase it from the old spot and redraw it there using the `GCSet` pattern. |
| `1B 4F` | FFill | 0 | Flood-fill the area at the draw pointer (4-connected, bounded by any colour other than the one under the pointer). A large fill is spread over several render passes, and **no later byte is interpreted until it finishes**, so what the guest sends next cannot land in its path. |
| `1B 50` | Circle | 2: radius | Circle centred at the pointer. |
| `1B 51` | Ellipse | 4: Xradius, Yradius | Ellipse centred at the pointer. |
| `1B 52` | Arc | 12: Xradius(2), Yradius(2), clipStartX(2), clipStartY(2), clipEndX(2), clipEndY(2) | Ellipse outline centred at the draw pointer, keeping only the points on one side of the clip line, as GrfDrv does. The clip line's ends are **signed offsets from the centre**, not screen positions. See the Arc clip rule below. |
| `1B 53` | FCircle | 2: radius | Filled circle. |
| `1B 54` | FEllipse | 4: Xradius, Yradius | Filled ellipse. |

**Arc clip rule** (from GrfDrv, `level2/cmds/grfdrv.asm`): with clip line
ends (x1,y1) and (x2,y2), a point at offset (dx,dy) from the centre is kept
when:

- **Vertical line** (x1 = x2, and a single-point line counts as vertical):
  if y1 < y2, dx ≥ x1; otherwise dx ≤ x1. GrfDrv's comments on these two
  cases say the opposite of its code; the firmware follows the code.
- **Horizontal line** (y1 = y2): if x1 < x2, dy ≤ y1; otherwise dy ≥ y1.
- **Otherwise**: (dx − x2)(y1 − y2) ≤ (dy − y2)(x1 − x2).

The clip region, pattern and `LSet` mix mode apply as for any outline. Each
point of a circle, ellipse or arc is plotted once, so XOR drawing keeps the
extreme pixels at the top, bottom, left and right.

## F. Text attributes, fonts, cursor

| ESC | Name | Params | Action |
|-----|------|--------|--------|
| `1B 35` | ScaleSw | 1: on/off | Coordinate scaling on/off. **Accepted but inert:** coordinates are raw panel pixels. |
| `1B 36` | DWProtSw | 1: on/off | Window protect on/off. **Graphics only:** off lets drawing leave the window (coordinates still measure from its corner); text always stays inside, since wrap and scroll are defined by the window. |
| `1B 39` | GCSet | 2: group, buffer | Set the graphics (mouse) cursor sprite from a buffer. |
| `1B 3A` | Font | 2: group, buffer | Select the text font from a buffer (a **loadable** face, not a firmware index). |
| `1B 3C` | TCharSw | 1: on/off | Transparent characters on/off, **per window**: on, a cell's background shows the graphics plane instead of `BColor`. Windows start transparent (a Pico-Thing default; a CoCo 3 starts opaque); overlays start opaque. |
| `1B 3D` | Bold | 1: on/off | Bold text on/off. |
| `1B 3F` | PropSw | 1: on/off | Proportional spacing on/off. **Accepted but inert:** proportional text is a separate text layer, not a flag on this cell grid (cursor, wrap, scroll, the dirty map and the parked window screens are all column-indexed, and a variable-width glyph has no column). A guest that needs it is a design conversation, not a missing case. |

**Font buffer layout (agreed):** 256 glyphs, **16 bytes each, one byte per row
(8×16 cell), glyph N at offset `N*16`, 4096 bytes total** — byte-for-byte the
face the firmware already carries, so a loaded font drops into the same blitter
with no repacking. A **short** buffer (fewer than `16*(N+1)` bytes) cannot
address glyph N; such a glyph renders **blank** rather than reading past the end.

**Graphics-cursor sprite (GCSet, agreed):** RGB332 pixels, dimensions taken from
the buffer's own `Xsize`/`Ysize` (nothing to add to GCSet — `GPLoad` already
carried them), **capped at 16×16** (larger uses the top-left). Transparency is a
**key colour `$E3`** (bright magenta, `RRRGGGBB` = `111 000 11`) — no separate
mask plane. The **hotspot is `(0,0)` by definition** (GCSet carries no hotspot
field): a guest must draw its sprite so the point pixel is top-left, as the
current arrow does.

**Selection is a resolved pointer (guest-visible):** selecting a face (`Font`)
or sprite (`GCSet`) resolves the buffer to a pointer **once**, at selection time
— a full-screen refresh asks for 3840 cells, so a per-glyph buffer-table lookup
would be felt. The consequence a guest must know: `KillBuf` on the buffer a face
or sprite is currently using **reverts that selection to the built-in default**
(not a dangling pointer, not garbage). Reselect after reloading if you kill and
rebuild a face in place.

## Free opcodes (extension slots)

Unused in the CoCo3 set, free for Pico-native commands (deep palette, big
modes, blits, etc.) without breaking GFX2. Each is framed with **zero**
parameters today; giving one parameters is additive, since no existing count
moves.

`1B 28  1B 3B  1B 3E  1B 4C  1B 4D  1B 55`

(`1B 26` was on this list; it is now `DWShow`. `1B 27` is now `Tone`, and
`1B 37`/`1B 38` are save/restore cursor, below.)
Allocate new commands from the low end, `1B 28` next.

## Sound

| ESC | Name | Params (bytes) | Video-Pico action |
|-----|------|----------------|--------------------|
| `1B 27` | Tone | 4: pitch(2), duration, volume | **Pico-Thing addition:** play a square-wave note on the speaker output (GP40, the same one the `07` bell uses). The parameters are the CoCo 3 `SS.Tone` values: `pitch` 1–4095 is CoCo 3 relative pitch, big-endian, sounding at 1789772.5 / (16 × (4096 − pitch)) Hz as on a 1.79 MHz CoCo 3 (4000 ≈ 1165 Hz); `duration` is in 1/60 s ticks, and 0 stops any note now; `volume` is 0–63 (0 silent, higher values clamped). A pitch outside 1–4095, or one above 20 kHz, is silent. The note starts at once, replaces any note or bell already sounding, and does not hold up the byte stream: there is one voice and no queue. |

The window driver answers `SS.Tone` with this command, refusing a pitch
outside 1–4095 and doing nothing at volume 0 as the CoCo 3 sound driver does,
and returns when the note has finished, so a BASIC09 program's notes
(`RUN GFX2("Tone",pitch,duration,volume)`) play one after another.

---

## Text / control-code layer (raw bytes, not `1B` escapes)

Forwarded verbatim; the Pico's text renderer must react to the CoCo3/OS-9 text
control codes. The common set (match grfdrv/vtio exactly when implementing):

| Byte | Action |
|------|--------|
| `01` | Home cursor |
| `02` x y | Position cursor (x = col+$20, y = row+$20, one byte each) |
| `03` | Erase line |
| `04` | Erase to end of line |
| `05` `20`/`21` | Cursor off / on |
| `06` | Cursor right |
| `07` | Bell: a 1 kHz tone for 120 ms, a PWM square wave on GP40 (test point TP613), which needs a low-pass filter, amplifier and speaker fitted there. A `07` that is a parameter byte (a cursor position or coordinate) is part of its command and does not ring |
| `08` | Cursor left (backspace) |
| `09` | Cursor up |
| `0A` | Cursor down (line feed) |
| `0B` | Erase to end of window |
| `0C` | Clear window / home |
| `0D` | Carriage return |
| `0E`–`1A`, `1C`–`1E` | Ignored |
| `1F` s | Attribute / line code (sub-code `s`, below) |
| `20`–`FF` | Printable glyph (CP437 font) |

*(`$02`, `$05` and `$1F` carry a fixed number of following bytes; the rest are
single bytes. `$05 $20` turns the cursor off, `$05 $21` on. `minted`/`ded` rely
on `$02`, `$0C`, `$01`; `ded` also uses `$1F $20`/`$21`, and `minted` uses
`$1F $30`/`$31` when it finds a CoCo3 window.)*

**The `$1F` family** (CoCo3 GrfDrv semantics, `L1483`; firmware `d032fdb`).
Always exactly two bytes; an unknown sub-code is consumed and does nothing.

| Code | Action |
|------|--------|
| `1F 20` / `1F 21` | Inverse video on / off, per window (follows the `Select` target; cleared by `DWSet` and link reset). True reverse video - the glyph mask is inverted, so the cell shows the foreground colour and the glyph the background (over graphics, the glyph shows the drawing). It also applies to erases (`$03 $04 $0B $0C`) and to the blank line left by insert/delete, as GrfDrv's default attribute does. |
| `1F 22` / `1F 23` | Underline on / off - **accepted and ignored** (see below) |
| `1F 24` / `1F 25` | Blink on / off - **accepted and ignored** |
| `1F 30` | Insert line: a blank line at the cursor row; the rows below move down and the window's bottom row is lost |
| `1F 31` | Delete line: the cursor row is removed; the rows below move up and the bottom row is cleared |

Insert and delete act on the current window's working area only (after any
`CWArea`), leave the cursor where it is, clear the row when the cursor is on the
bottom row, and work on a window that is not on screen. Underline and blink are
ignored because the text cell's attribute byte had one free bit, now used by
inverse; a second attribute plane would cost 3,840 bytes of SRAM the device
build does not have.

**Terminal queries: `1B 5B` (CSI, ANSI/VT100).** A guest on a serial console
(`sc6850`, `/term`) has no register window, so `SS.ScSiz` can only report the
descriptor's `IT.COL`/`IT.ROW`. To learn the real size it asks the terminal, as
xterm's `resize` does, and the console answers the same queries a VT100-class
terminal would. `5B` (`[`) is outside the `$20`–`$55` sub-code range, so it
cannot collide with the CoCo3 set.

`1B 5B` starts a control sequence in the ECMA-48 shape: parameter bytes
`30`–`3F` (digits, `;`), then intermediate bytes `20`–`2F`, then one final byte
`40`–`7E`. The whole sequence is consumed and nothing is printed. A byte below
`20` or above `7E` ends the sequence early and is then acted on as usual, so a
`1B` inside one starts a new escape. Parameters are decimal; an omitted or
zero parameter means the default, values above 9999 read as 9999, and
parameters after the fourth are consumed and ignored.

| Sequence | Action |
|----------|--------|
| `1B [` *row* `;` *col* `H` (or `f`) | Move the cursor to *row*, *col*: 1-based, within the current window's working area, defaulting to 1, clamped to the area |
| `1B [ 6 n` | Reply `1B [` *row* `;` *col* `R`: the cursor, 1-based, in the same terms |
| `1B [ 18 t` | Reply `1B [ 8 ;` *rows* `;` *cols* `t`: the working area's size, the text rows and columns `VID.Info` reports |
| anything else | Consumed and ignored, including private sequences (`1B [ ?` ...) and ones with intermediate bytes |

"The current window" is the `Select` target, as for all text. A reply is
queued in the input FIFO and read like keystrokes, after anything already
typed; it is queued whole or not at all, so a guest never sees half a reply.
The query that works on any VT100-class terminal is

`1B 37  1B [ 999;999 H  1B [ 6 n  1B 38`  →  `1B [` *rows* `;` *cols* `R`

and the direct one, which xterm, VTE, iTerm2 and Windows Terminal answer but
minicom and older emulators do not, is `1B [ 18 t`. The same queries work
unchanged through a foreign terminal, which answers them itself.

**Save and restore the cursor: `1B 37` / `1B 38`** (`ESC 7` / `ESC 8`, DECSC
and DECRC; no parameters). `1B 37` saves the cursor position in the current
window and `1B 38` moves the cursor back to it, so the portable query above
leaves the cursor where it was. Each window has its own saved position, so a
save in one window is not disturbed by another window's. Only the position is
saved, not inverse video. A restore is clamped to the working area if `CWArea`
has narrowed it since the save, and before any save, or after the window is
(re)defined by `DWSet`, a restore homes the cursor.

---

## Keyboard input (`$FF10` VID.Data, read side)

What the keys do for a user — window switching, signals, line editing, Shell+
history, minted — is in [picothing-keys.md](picothing-keys.md). This section
is the bytes.

The Pico cooks each USB key-down into **one plain byte** — no tags, no key-up.
The special keys (function, arrow and editing keys) have **bit-7 codes of their
own** that nothing else produces, so Backspace, Tab, LF and FF only ever mean
themselves.
Auto-repeat happens on the Pico: after 500 ms, 20 per second, and **never queued
behind a byte the guest has not read**, so a busy guest gets a slower repeat,
never a backlog that keeps typing after release. Function keys and the lock keys
do not repeat; the arrows, the editing keys and Alt chords do. The input FIFO
holds 256 bytes.

| Key | Byte(s) | Notes |
|---|---|---|
| Letters, digits, punctuation | ASCII | UK layout; Caps Lock XOR Shift for letters |
| £ / ¬ | `$9C` / `$AA` | CP437, matching the display font |
| Ctrl + letter / `@[\]^_` | `$00`–`$1F` | C0 controls, as a terminal folds them |
| Enter, keypad Enter | `$0D` | CR — the OS-9 line terminator |
| Backspace / Tab / Esc | `$08` / `$09` / `$1B` | Backspace and Tab are no longer shared with the arrows |
| F1–F12 | `$80`–`$8B` | reserved for the guest; nothing else produces this range. VConW spends F1–F8 on window switching (`/W0`–`/W7`) and drops F9–F12 |
| Up / Down / Left / Right | plain `$8C` / `$8D` / `$8E` / `$8F`; Shift `$90` / `$91` / `$92` / `$93`; Ctrl `$94` / `$95` / `$96` / `$97` | Shift wins over Ctrl, as in VTIO. These replace the CoCo keyboard's VTIO `KeyTbl` bytes (`$0C`/`$0A`/`$08`/`$09` plain), which were control codes: Left was Backspace, Right Tab, Shift+Left SCF line-kill, Ctrl+Up XOFF |
| Home / End / Page Up / Page Down | `$98` / `$99` / `$9A` / `$9B` | Shift, Ctrl and Alt change nothing |
| Insert / Delete | `$9D` / `$9E` | Delete is the **forward** delete; `$7F` is never sent. `$9C` is £ |
| Keypad, Num Lock on (default) | `0`–`9` `.` `/` `*` `-` `+` | same bytes as the main keys |
| Keypad, Num Lock off | 8/2/4/6 → the arrows, Shift and Ctrl included | 7/1/9/3/0/. → Home, End, Page Up, Page Down, Insert, Delete, the same codes; 5 sends nothing |
| Alt + key (either Alt) | printable result `$20`–`$7E` → `$A0`–`$FE` | bit 7 set, the CoCo 3 Level 2 VTIO convention. No effect on control characters (CR, Esc, Backspace, Tab, Ctrl chords) or on results already high (the special keys, £ `$9C`, ¬ `$AA`), so the special codes stay distinguishable. Alt-`*` is `$AA` = ¬, the same CP437 character — the one deliberate overlap |
| Caps Lock, Num Lock | nothing | toggles only |
| Print Screen, Scroll Lock, Pause | nothing | |

**Distinguishable.** `$80`–`$9B`, `$9D` and `$9E` come only from the function,
arrow and editing keys, never from another key or an Alt chord. What they mean
is the guest's business.

---

## Notes for the copico side

- **Send the sub-code as the message opcode**, not the grfdrv function code —
  Line/RLine/LineM/RLineM share grf `$4A`; Box/RBox share `$4C`; Bar/RBar `$4E`;
  Point/RPoint `$48`; Circle/FCircle `$50`; Ellipse/FEllipse `$52`. Only the
  sub-code distinguishes them. (Adjust the skeleton's `V.CallCde` to hold the
  sub-code.)
- **All these messages are fire-and-forget.** No reply comes back over the Write
  link. A future GetStat (`SS.*`) request/response channel handles read-backs.
- **`GPLoad` is the one variable-length message.** Its 9 bytes are a header; a
  further `bufSize` bytes of image data follow. `copico`'s fixed-count framing
  covers only the 9 header bytes, so `GPLoad` needs special handling — read
  `bufSize` from the header, then stream that many trailing bytes to the Pico
  (the CoCo3 `cowin` handler does the same, pulling the payload from the path
  after the header).
- **Coordinate scaling**: decide whether coords arrive already scaled to pixels
  or normalized (with `ScaleSw` controlling it, as on CoCo3). Keeping the Pico
  the scaler lets GFX2's device-independent coords fill any Pico resolution.

---

# GetStat / SetStat read-back channel

The Write stream (above) is fire-and-forget. Status calls (`SS.*`) are the
*read-back* path. The CoCo3 window module (`cowin`) services these GetStat
codes: `SS.ScSiz`, `SS.ScTyp`, `SS.Palet`, `SS.DfPal`, `SS.FBRgs`, `SS.ScInf`,
`SS.MnSel` (plus `SS.Mouse`/`SS.Cursr`/`SS.Joy` on the input side). Reaching
`copico`, they arrive at `CoGetStt` ($06) / `CoSetStt` ($09).

## Design principle: three sources, round-trip only for pixels

Do **not** round-trip the Pico for most status calls. There are three sources,
in cost order:

1. **Local config shadow** — values `copico` itself set (it wrote them). Answered
   with zero link traffic.
2. **Input** — keyboard and mouse. Keystrokes arrive as bytes on `VID.Data`
   (RDRF, optionally `!IRQ`); the mouse is the polled `VID.Mouse` snapshot. No
   query and no tagged frames: the guest reads registers.
3. **Synchronous round-trip to the Pico** — only for reading *rendered pixels*
   (GFX2 `POINT`). The one thing neither shadow can know.

## Tier 1 — answered from copico's local shadow (no link traffic)

*(This tier describes the deferred `copico` co-module design, kept as reference.
The **shipped** standalone `vcon` driver holds no per-window shadow; it answers
`SS.ScSiz` from the window's descriptor and `SS.ScTyp` as type 2, and fails
the rest with `E$UnkSvc`. The rest of this tier applies only if the co-module
is ever revived. What a program can rely on today is in
[picothing-video-programming.md](picothing-video-programming.md).)*

| SS code | Returns | Shadow source |
|---------|---------|---------------|
| `SS.ScSiz` | window X/Y size | set at `DWSet`/`CWArea` |
| `SS.ScTyp` | screen type | `DWSet` |
| `SS.Palet` | 16 palette registers | `Palette`/`DefPal` |
| `SS.DfPal` | default palettes | constant table |
| `SS.FBRgs` | fore/back/border registers | `FColor`/`BColor`/`Border` |
| `SS.ScInf` | window geometry | see gotcha below |

Return values go into the caller's register stack (`R$X`/`R$Y`/`R$U`/`R$A`/`R$B`)
exactly as `cowin` fills them — `copico` just sources them from its shadow
instead of grfdrv's tables. So `copico` must **maintain a per-window shadow** of
everything it sends (type, size, palette, colours, scale flag, draw pointer).

**Gotcha — `SS.ScInf`:** on CoCo3 this returns the physical video-RAM offset and
8K-block count so a program can write the framebuffer *directly*. Pico-Thing has
no CPU-visible framebuffer (the Pico owns it), so that contract cannot be
honoured. Return an error (or a "no direct video" marker) so callers fall back
to the display-code path instead of poking nonexistent video RAM.

## Tier 2 — input, read from the register window

*(This replaces the earlier plan of tagged input frames over a UART, which was
never built.)*

| SS code | Returns | Source |
|---------|---------|--------|
| `SS.Mouse` | mouse packet (x, y, buttons) | the `VID.Mouse` snapshot; the driver keeps click counts and timers |
| `SS.Cursr` | cursor info | driver state |
| `SS.Joy` | joystick value | **none** — no joystick on this device |
| `SS.MnSel` | next menu event | not implemented |
| `SS.KySns` | keys held | **none** — the link carries characters, not key state (see below) |

Keyboard characters come through `Read`, from `VID.Data`.

**No key-state channel.** CoCo3 `vtio` and the Wildbits driver keep held-key
bits (arrows, Shift, Ctrl, Alt) for `SS.KySns` — games and the keyboard mouse
use them. This link sends a byte per key-down and nothing on release, so a
program polling `SS.KySns` sees no keys. Adding it would be a snapshot register
in the style of `VID.Mouse`; not planned yet.

## Tier 3 — the synchronous round-trip (the real read-back channel)

Needed only to read a rendered pixel back.

**`QGetPix`** — read the pixel colour at X,Y.
- Request (copico → Pico): query opcode + X(2) + Y(2).
- Reply (Pico → copico): the colour byte.

Transport for the return path (the command link is write-only), two options:

- **(a) Mailbox registers** — a reply-data register + a "reply-ready" status bit.
  `copico` writes the query, polls the ready bit with a **bounded** wait (mirror
  `clock2_ds12885`'s `ldx #$1000` UIP timeout — never hang the OS on a missing
  reply), reads the byte, and times out to a safe default (colour 0) on silence.
- **(b) Tagged reply over the input UART** — the Pico returns the reply as an
  input frame with a "query-reply" tag; the ISR drops it in a reply slot and
  sets a flag; the query waits (bounded) on that flag. One physical return wire,
  shared with input, but reply latency is tied to ISR servicing.

Use (a) for `POINT` (it wants a prompt synchronous answer); (b) if you prefer a
single return channel. Either way: **bounded wait + safe default**, and mask
IRQs / hold a link lock across request+reply so a concurrent draw or query from
another process cannot interleave and hand you the wrong reply.

**Framing the query:** flag it as reply-generating by reserving one of the free
display sub-codes (e.g. `$1B $27` = `QGetPix`) so it rides the same command
stream but the Pico knows to answer, or by using a dedicated query register
(writing it implies "reply expected") separate from the command register. *(Not
built. Option (b) no longer applies: there is no input UART, only
`VID.Data`.)*

## SetStat (`CoSetStt`)

Writable status — `SS.GIP` (global input parameters: key-repeat, mouse
resolution), cursor setup, etc. These are fire-and-forget config: forward them
to the Pico as ordinary command frames. No reply needed. *(Not built: the key
repeat is fixed at 500 ms / 20 per second in the Pico. Making it settable needs
a free `$1B` sub-code for `SS.GIP` to carry, agreed on both sides.)*
