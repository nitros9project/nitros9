LEVEL = 1
RECIPE = coco_interbank
TRACKS = 40
RBF = rbf rb1773 ddd0_40d
PIPE =
CMDS_BASE = shell_21
BOOTMODS = ioman $(RBF) $(SCF) $(CLOCK) ibisysgo shell_21 ibirun ibireplay
NITROS9_GAMES_DIR ?= $(NITROS9DIR)/../nitros9-games
GAME = $(NITROS9_GAMES_DIR)/interbank
STARTUP = $(GAME)/startup
BASE = base.dsk
DSKIMAGE = $(BASE)
IMAGE = l1_$(RECIPE).dsk
.DEFAULT_GOAL := all

include ../coco.mak

# F$Chain loads the new module before releasing the old one. Keep two
# small intermediate programs resident so CHOOSE and IBI never overlap.
$(MODDIR)/ibirun $(MODDIR)/ibireplay: handoff.asm defsfile | $(MODDIR)
	$(AS) $(AFLAGS) -DReplay=$(if $(filter %/ibireplay,$@),1,0) $< $(ASOUT)$@

$(MODDIR)/choose $(MODDIR)/ibi: $(MODDIR)/%: $(GAME)/source/%.asm $(wildcard $(GAME)/source/*.d) Makefile | $(MODDIR)
	$(AS) $(AFLAGS) -DInterbankHandoff=1 $< $(ASOUT)$@

$(MODDIR)/ibi: $(wildcard $(GAME)/source/ibi/*.asm)

# With only the hard marker present the game uses one volume.
FILES = hard misc clues helpbin objmsg read0 read1 look0 look1
PROGRAMS = $(GAME)/bank $(MODDIR)/choose $(MODDIR)/ibi

.PHONY: game run
# coco.mak defines the base image rule at include time. Its recursive
# all target should build the finished game disk.
DSKIMAGE = $(IMAGE)

game:
	$(MAKE) -C $(GAME) NITROS9DIR=$(NITROS9DIR) all

$(STARTUP): game

$(IMAGE): $(BASE) game $(MODDIR)/choose $(MODDIR)/ibi
	$(OS9COPY) $(PROGRAMS) $<,CMDS
	$(OS9ATTR_EXEC) $(foreach cmd,$(notdir $(PROGRAMS)),$<,CMDS/$(cmd))
	$(OS9COPY) $(addprefix $(GAME)/,$(FILES)) $(GAME)/data/* $<,.
	mv $< $@

MAME_BINARY ?= mame
MAME_MACHINE ?= coco2b
MAME_ROM_PATH ?= $(MAME_ROMPATH)
MAME_FLAGS ?= -window -skip_gameinfo -autoboot_delay 5 -autoboot_command "DOS\n" -ext fdc -ext:fdc:wd17xx:0 525qd

# Reuse an existing disk so launching again preserves saved games.
run:
	@test -f $(IMAGE) || $(MAKE) all
	$(MAME_BINARY) $(MAME_MACHINE) $(if $(MAME_ROM_PATH),-rompath "$(MAME_ROM_PATH)") $(MAME_FLAGS) -flop1 $(IMAGE)
