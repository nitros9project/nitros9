# ===================================================================
# l2win - Level 2 disk recipe for Windows / cygwin64 / toolshed 2.6
# build hosts. Identical to ../l2 except for the two overrides below,
# which wildbits.mak picks up via its "-include recipe.mak" hook.
# The `override` directives win over wildbits.mak's own definitions,
# so wildbits.mak needs no changes and l2 stays stock.
# ===================================================================

# 0) GnuWin32 make 3.81 cannot parse drive-letter paths in rules
#    (broken $(abspath) + the ":" read as a target separator ->
#    "multiple target patterns" at the $(MODDIR)/basic09 rule when
#    NITROS9DIR comes from the Windows env as e:/...). Force
#    colon-free drive-relative paths; native tools resolve them
#    against the current drive (E:) and the E:\cygwin64\cygwin64
#    junction makes them work for cygwin coreutils too.
override NITROS9DIR := /cygwin64/home/taylo/nitros9
override LANGUAGES := /cygwin64/home/taylo/nitros9-languages
# export so recursive sub-makes (sys-assets/fonts/backgrounds) see the
# corrected paths instead of re-reading e:/... from the environment
export NITROS9DIR LANGUAGES

# 0a0) ALWAYS format with -e (extend to full image size): rules.mak's
#      OS9FORMAT_SD is the one variant defined WITHOUT -e, and only
#      the disk rule's own command line has been adding it. Pin it
#      here so every branch's build gets a full-size image even if
#      that rule changes. (A duplicated -e is harmless.)
OS9FORMAT_CMD = $(OS9FORMAT_SD) -e

# 0a) The bootfile padder (2026-10-04): smartpad256 pads at the BEGINNING
#     to whole pages like padup256, then past the page counts the kernel
#     cannot reserve (31-32, 63-64, 95-96, 127-128 pages: Krn's F$SRqMem
#     reservation sits two pages above the bootfile and, when the bootfile
#     starts in the last two pages of an 8K block, F$AllImg maps every slot
#     above one block low). Ceiling 40,448 bytes ($6000-$FDFF; slot 2 is the
#     drivers' reserved window). Bootfiles over 32,768 also need the
#     unsigned copy loop in bootos9/os9boot (same date). Both are now
#     wildbits.mak's defaults; smartpad256 moved to recipes/wildbits.
#     Kept here only to run it through bash -o igncr (CRLF-safe).
PADUP = bash -o igncr ../smartpad256 bootfile

# 0b) BASIC09 binaries build from the sibling nitros9-languages repo
#     (LANGUAGES above). Its build invokes python3, which on this box
#     needs the /usr/local/bin/python3 shim (else the bare name hits
#     the Windows Store alias stub) - installed 2026-08-29, spare
#     copy: wildbits-buildkit\pyshim-python3. runb is integrity-pinned
#     by RUNB_SHA256 in wildbits.mak.
#
# Windows may resolve python3 to the Store alias. Honor an explicit PYTHON
# for both the utilpak size check and the recursive BASIC09 build.
PYTHON ?= python
export PYTHON

# Native Windows Make cannot launch the Cygwin os9.lnk shortcut directly.
ifneq ($(wildcard /cygwin64/usr/local/bin/ToolShed/os9.exe),)
OS9 := /cygwin64/usr/local/bin/ToolShed/os9.exe
OS9ATTR := $(subst os9 attr,$(OS9) attr,$(OS9ATTR))
OS9FORMAT_SD := $(subst os9 format,$(OS9) format,$(OS9FORMAT_SD))
endif

# GnuWin32 make drops empty environment values. Restore only missing
# Git config values for metadata reads, keeping all populated entries.
BUILDINFO_ENV = $(foreach key,$(filter GIT_CONFIG_KEY_%,$(.VARIABLES)),$(if $($(subst _KEY_,_VALUE_,$(key))),,$(subst _KEY_,_VALUE_,$(key))=))

# 1) DriveWire in the boot: dwio_serial + pipes + rbdw/x0-x3.
#    sc16550/t0 deliberately NOT included: OS9Boot had to stay under
#    32,256 bytes (the booter loads it at $FE00-minus-size; below
#    $8000 it wedged at "Loading sector." - the copy loop's signed
#    BGT, fixed 2026-10-04; see 0a for the new limits) and /t0 shares
#    the DW UART at $FE60 anyway.
# 1a) With the 40,448-byte ceiling (0a) the Level 2 bootfile also carries
#     the MIDI and RP2040 drivers (2026-10-04), so none needs a load:
#       midrv mi     MIDI DIN input: interrupt driver + /mi descriptor
#       scdwv dwm    DriveWire virtual channel driver + /dwm (channel 14,
#                    the DriveWire 4 server's MIDI out)
#       rpdrv rp     RP2040 supervisor mailbox (K2 only; the Jr2 has no
#                    supervisor). wildbits.mak keeps their module rules.
#     L2BOOT_EXTRA is its own list (not SCF_EXTRA) so a recipe read later
#     can empty it.
ifeq ($(LEVEL),2)
L2BOOT_EXTRA = midrv mi scdwv dwm
ifeq ($(PLATFORM),k2)
# only when $(SCF) does not already list them (main's wildbits.mak does)
L2BOOT_EXTRA += $(filter-out $(SCF),rpdrv rp)
endif
override BOOTMODS = krnp2 ioman init \
	$(SCF) \
	$(L2BOOT_EXTRA) \
	$(RBF) \
	dwio_serial $(PIPE) $(DRIVEWIRE_RBF) \
	$(CLOCK) \
	$(BOOTMODS_EXTRA) \
	krn
else
override BOOTMODS = krn krnp2 ioman init \
	$(SCF) \
	$(RBF) \
	dwio_serial $(PIPE) $(DRIVEWIRE_RBF) \
	$(CLOCK) \
	sysgo shell_21 \
	$(BOOTMODS_EXTRA)
endif

# 1b) "make clean" here also cleans the font/background outputs that
#     wildbits-sys-assets generates INTO the source tree
#     (level1/wildbits/sys/{fonts,backgrounds}) - the stock recipe
#     never recurses there, leaving them behind as untracked files.
#     Added as a prerequisite of clean, so wildbits.mak's own clean
#     recipe is untouched. "-" keeps clean going if a sub-clean fails.
#     NOTE: this file is included before wildbits.mak's "all" target,
#     and make's default goal is the FIRST target seen - declare all
#     first (bare; wildbits.mak adds its prerequisites later) so a
#     plain "make" still builds instead of cleaning.
all:
clean: clean-sys-assets
.PHONY: clean-sys-assets
clean-sys-assets:
	-$(MAKE) -C $(FONT_DIR) -f $(NITROS9DIR)/recipes/support/wildbits-fonts.mak clean
	-$(MAKE) -C $(BACKGROUND_DIR) -f $(NITROS9DIR)/recipes/support/wildbits-backgrounds.mak clean
