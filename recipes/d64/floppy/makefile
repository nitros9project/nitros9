# NitrOS-9 Level 1 for the Dragon 64, booting from a DragonDOS floppy.
#
#   make                      40-track double-sided disk, 51x24 console
#   make TRACKS=80            80-track double-sided disk
#   make CONSOLE=vdg|42|hr    32x16 VDG, 42x24 or 51x24 hi-res console
#   make run                  boot the disk in XRoar
#
# The Dragon 64 6551 ACIA ($FF04) is /T1 (driver sc6551) and /P1 (acia51
# name kept for the Dragon Data descriptor).
PORT = d64
CPU = 6809
LEVEL = 1
MACHINE = Dragon 64
include ../../rules.mak
RECIPE ?= d64
-include recipe.mak

TRACKS ?= 40
CONSOLE ?= hr
PwrLnFrq ?= 50
STEP ?= 2
UPGRADED32 ?= 0

DSKIMAGE ?= l$(LEVEL)_$(RECIPE)_$(CONSOLE)_$(TRACKS)d.dsk
ifeq ($(TRACKS),40)
OS9FORMAT_CMD ?= $(OS9FORMAT_DS40) -dr
else ifeq ($(TRACKS),80)
# DragonDOS's boot area occupies track 0 sectors 3-18 (LSN 2-17), leaving
# only LSN 1 for the allocation bitmap.  In the 2880-sector 80-track
# double-sided format, a one-sector-cluster bitmap spans LSN 1 and 2, while
# LSN 2 is also the first sector of the stage-0 boot track; depending on
# the tooling, either can overwrite the other.  Two-sector clusters keep the
# bitmap to 180 bytes in LSN 1 only.
OS9FORMAT_CMD ?= $(OS9FORMAT_DS80) -c2 -dr
else
$(error Unsupported TRACKS "$(TRACKS)"; use TRACKS=40 or TRACKS=80)
endif

ifeq ($(CONSOLE),vdg)
CONMODS = covdg term_vdg
else ifeq ($(CONSOLE),42)
CONMODS = co42 term_42
else ifeq ($(CONSOLE),hr)
CONMODS = cohr term_hr
else
$(error Unsupported CONSOLE "$(CONSOLE)"; use vdg, 42 or hr)
endif

STARTUP ?= $(NITROS9DIR)/level1/$(PORT)/startup

AFLAGS += -I. -I$(L1PD)
AFLAGS += -I$(L1MD)/kernel -I$(L1PMD) -I$(L1D)/coco1/modules
AFLAGS += -I$(L1MD)
AFLAGS += $(AFLAGS_EXTRA)
LFLAGS += -L $(LIBDIR) -lcoco -lnet -lalib
LFLAGS += $(LFLAGS_EXTRA)

# Dragon 64 sources first, then the shared CoCo 1/2 console modules
vpath %.asm $(L1PMD) $(L1D)/coco1/modules

DGDS40 = -DCyls=40 -DSides=2 -DSectTrk=18 -DSectTrk0=18 -DInterlv=2 -DSAS=8 -DDensity=1 -DSTEP=$(STEP)
DGDS80 = -DCyls=80 -DSides=2 -DSectTrk=18 -DSectTrk0=18 -DInterlv=2 -DSAS=8 -DDensity=1 -DD35 -DSTEP=$(STEP)

RBF ?= rbf ddisk ddd0_$(TRACKS)d d0_$(TRACKS)d d1_$(TRACKS)d d2_$(TRACKS)d d3_$(TRACKS)d
SCF ?= scf vtio $(CONMODS) scdpp p_dpp sc6551 t1 p1
PIPE ?= pipeman piper pipe
CLOCK ?= clock_$(PwrLnFrq)hz clock2_soft
KERNEL_TRACK ?= rel krn krnp2 init boot_d64
KERNELFILE = kerneltrack

BOOTMODS ?= ioman \
	$(RBF) \
	$(SCF) \
	$(PIPE) \
	$(CLOCK) \
	sysgo_dd shell_21 \
	$(BOOTMODS_EXTRA)

CMDS_BASE ?= $(STDCMDS)
CMDS += $(CMDS_BASE) dterm \
	$(CMDS_EXTRA)

all:
	$(MAKE) libs
	$(MAKE) $(DSKIMAGE)

LIB_NAMES = libnos96809l1.a libnet.a libalib.a libcoco.a
include ../../libs.mak

kernelfile: $(addprefix $(MODDIR)/,$(KERNEL_TRACK))
	$(MERGE) $(addprefix $(MODDIR)/,$(KERNEL_TRACK))>$(KERNELFILE)

bootfile: $(addprefix $(MODDIR)/,$(BOOTMODS))
	$(MERGE) $(addprefix $(MODDIR)/,$(BOOTMODS))>$@

$(DSKIMAGE): libs kernelfile bootfile $(MODDIR)/stage0_d64 $(addprefix $(MODDIR)/,$(CMDS)) $(STARTUP)
	$(RM) $@
	$(OS9FORMAT_CMD) -q $@ -n"NitrOS-9/$(CPU) $(MACHINE)"
	$(OS9GEN) $@ -d -t=$(MODDIR)/stage0_d64
	$(OS9GEN) $@ -b=bootfile -t=$(KERNELFILE)
	$(MAKDIR) $@,CMDS
	$(MAKDIR) $@,SYS
	$(MAKDIR) $@,DEFS
	$(OS9COPY) $(addprefix $(MODDIR)/,$(CMDS)) $@,CMDS
	$(OS9ATTR_EXEC) $(foreach file,$(CMDS),$@,CMDS/$(file))
	$(CPL) $(STARTUP) $@,startup
	$(OS9ATTR_TEXT) $@,startup

XROAR ?= xroar
run: $(DSKIMAGE)
	$(XROAR) -m dragon64 -load-fd0 $(DSKIMAGE) -type 'BOOT\r'

# Command rules
$(MODDIR)/pwd: pd.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DPWD=1

$(MODDIR)/pxd: pd.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DPXD=1

$(MODDIR)/xmode: xmode.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DXMODE=1

$(MODDIR)/tmode: xmode.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DTMODE=1

# Dragon 64 system modules
# The kernel track (rel krn krnp2 init boot_d64) is more than the 4096-byte
# DragonDOS boot area (LSN 2-17), so it goes on track 34 as on the CoCo, and
# stage0_d64 in the boot area loads it.
# rel copies and krn validates Bt.Size bytes of the kernel track.
$(MODDIR)/rel $(MODDIR)/krn: AFLAGS += -DDgTrk34=1

$(MODDIR)/stage0_d64: $(LEVEL2)/immunity/modules/stage0_d64.asm | $(MODDIR)
	$(ASROM) $< $(ASOUT)$@

$(MODDIR)/boot_d64: boot_d64.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DDNum=0 -DSTEP=$(STEP)

$(MODDIR)/ddisk: ddisk.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DUPGRADED32=$(UPGRADED32)

$(MODDIR)/sc6551: sc6551dragon.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@

$(MODDIR)/t1: t1_sc6551dragon.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@

$(MODDIR)/p1: p1_sc6551dragon.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@

$(MODDIR)/sysgo_dd: sysgo.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DDD=1

$(MODDIR)/clock_60hz: clock.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DPwrLnFrq=60

$(MODDIR)/clock_50hz: clock.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ -DPwrLnFrq=50

# DragonDOS floppy descriptors
$(MODDIR)/ddd0_%d: ddiskdesc.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ $(DGDS$*) -DDNum=0 -DDD=1

$(MODDIR)/d0_%d: ddiskdesc.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ $(DGDS$*) -DDNum=0

$(MODDIR)/d1_%d: ddiskdesc.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ $(DGDS$*) -DDNum=1

$(MODDIR)/d2_%d: ddiskdesc.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ $(DGDS$*) -DDNum=2

$(MODDIR)/d3_%d: ddiskdesc.asm | $(MODDIR)
	$(AS) $(AFLAGS) $< $(ASOUT)$@ $(DGDS$*) -DDNum=3

clean:
	$(RM) *.list *.map bootfile $(KERNELFILE) *.dsk buildinfo $(CLEAN_EXTRA)
	-rm -rf $(OBJDIR) $(LIBDIR) $(MODDIR)

.PHONY: all clean libs run
