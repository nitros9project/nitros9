# Wildbits Level 2 "next" recipe: the l2 disk plus the WDK, the Wild
# Development Kit (native assembler, linker, C compiler and make, so
# programs can be built on the machine itself).
#
# Everything else is l2's. What proves itself here is meant to move to
# every wildbits/l2* disk later.
#
# The WDK lives in nitros9-languages (wildbits/wdk), found beside this
# tree as for basic09 (LANGUAGES, rules.mak); its C library comes from the
# nitros9-c-libs checkout beside nitros9 (or NITROS9_C_LIBS_DIR=). Its
# install builds the WDK (with the host's C compiler: make, cc, awk and
# ToolShed's os9, no Python, nothing downloaded), assembles this tree's
# alib, net and wildbitsl2 libraries for it, and writes it onto the disk
# just made: CMDS, LIB, DEFS, SYS (helpmsg entries added) and DEV/WDK,
# whose TEST/selftest checks the WDK on the machine.

RECIPE = wildbits_next

# The WDK is the disk's only assembler and C compiler: no Microware asm
# (it is in every recipe's STDCMDS, recipes/rules.mak, read before this
# file). NitrOS9's other tools stay; disasm is a disassembler.
STDCMDS := $(filter-out asm,$(STDCMDS))
WDK_DIR ?= $(LANGUAGES)/wildbits/wdk

# If the WDK isn't there or its install fails, the disk is removed, so a
# disk without the WDK is never left looking finished. LANGUAGES= (or
# WDK_DIR=) names another nitros9-languages checkout.
define RECIPE_INSTALL
	@test -f $(WDK_DIR)/GNUmakefile || { rm -f $(1); \
		echo "l2_next: no WDK at $(WDK_DIR): nitros9-languages with wildbits/wdk is needed (LANGUAGES=DIR names it)" >&2; \
		exit 1; }
	$(MAKE) -C $(WDK_DIR) install DSK=$(abspath $(1)) \
		NITROS9DIR=$(abspath $(NITROS9DIR)) PLATFORM=$(PLATFORM) \
		NOS9VER=$(NOS9VER) NOS9MAJ=$(NOS9MAJ) NOS9MIN=$(NOS9MIN) NOS9RC=$(NOS9RC) \
		|| { rm -f $(1); echo "l2_next: the WDK install failed; $(1) removed" >&2; exit 1; }
endef
