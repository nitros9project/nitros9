# The Interbank Incident

This recipe boots NitrOS-9 Level 1 on a 64K CoCo 2. It requires the
game sources in the sibling `nitros9-games/interbank` directory, including support for
`InterbankHandoff`. Set `NITROS9_GAMES_DIR` to use a different checkout.

From the NitrOS-9 repository root, with LWTOOLS and ToolShed on PATH, run

```sh
make -C recipes/coco/interbank
make -C recipes/coco/interbank run
```

Set `MAME_ROM_PATH` to your MAME ROM directory if needed. The launcher
boots `coco2b` with a 40-track double-sided disk and types `DOS`.
Use the right joystick and its button. In MAME's Tab menu, map Right
Joystick X, Right Joystick Y and Right Button. Choose NO for the speech
cartridge, select the sky color, then click a character and SELECT.

**Back up l1_coco_interbank.dsk before rebuilding or cleaning.** Saved games
live on that image. The run target reuses it and builds it only if missing.

## Memory and disk layout

A compact SysGo launches BANK directly to leave enough memory for IBI.
The game accesses the VDG directly. The disk contains the hard marker
without the floppy marker, so the game reads all cities from the same
volume. The original floppy installer is unnecessary.

Level 1 loads the next program before releasing its predecessor during
F$Chain. CHOOSE and IBI cannot both fit alongside their shared data on a
64K CoCo. The recipe assembles private variants that chain through RUN
and REPLAY in OS9Boot. Each keeps the same $5185-byte data area while
the kernel releases the previous program. The default game build still
produces the original modules.

To test both transitions, select Karl, enter the Seattle bookstore scene,
then click the disk icon, QUIT GAME and RESTART. Character selection
should return without a disk prompt.
