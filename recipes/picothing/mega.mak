# Pico-Thing "mega" payload (shared by the l1*_mega and l2*_mega recipes).
#
# Expands the standard image onto a whole partitioned drive and adds
# the maintained language toolchains from the sibling nitros9-languages
# checkout: Microware BASIC09 (interpreter + RunB runtime + the GFX2
# graphics package + sample programs), the OS-9 C compiler, and c3
# (C-Cubed) and the ed line editor, plus the sources of the ar archiver, of
# Carl Kreider's KLibc C library and of MicroEMACS.  On Level 2 the standard
# commands cputype and reboot round out the utility set (neither is in the
# base Level 2 command list).
#
# Unlike the CoCo 3 and Wildbits mega images this recipe deliberately leaves
# out Forth, the Level 2 BBS, and the Infocom interpreter/stories.

# Mark this as a mega build so the base recipe adds every DriveWire virtual
# channel: in the bootfile on Level 2, in /Modules on Level 1.
MEGA = 1

# $(call files,patterns): the files matching the shell patterns, as
# $(wildcard) gives, less any name containing a space.  Such names are the
# "name 2.c" copies a synced folder (iCloud Drive, for one) leaves beside the
# real file.  make would split one into words that name no file and stop with
# "No rule to make target", and the install loops would copy it to the disk.
files = $(shell for f in $(1); do \
          case "$$f" in (*' '*) ;; (*) test -e "$$f" && echo "$$f" ;; esac; \
        done)

# The image is a whole drive, with one 512 MiB partition for each master
# descriptor /I0, /I1 and so on in IDE_PARTS: 4 GiB for the eight on
# Level 2, 1 GiB for the two on Level 1.  The system goes on partition 0,
# which replaces the base recipe's 720K DS80 floppy geometry, and the others
# are formatted empty by MEGA_PARTITIONS.
# Without -e, format writes only the sectors in use, so the image is sparse.
PART_SECTORS   = 2097152
PART_MB        = 512
PARTITIONS     = $(words $(filter i%_pt.dd,$(IDE_PARTS)))
OS9FORMAT_PART = os9 format -l$(PART_SECTORS) -q
OS9FORMAT_CMD  = $(OS9FORMAT_PART)

# Format partitions 1 up on image $(1), then write its last megabyte to
# bring the file to the full size of the drive.
define MEGA_PARTITIONS
	@set -e; n=1; while [ $$n -lt $(PARTITIONS) ]; do \
		$(RM) partition.tmp; \
		$(OS9FORMAT_PART) partition.tmp -n"Partition $$n"; \
		dd if=partition.tmp of=$(1) bs=1048576 seek=$$((n * $(PART_MB))) conv=notrunc 2>/dev/null; \
		n=$$((n + 1)); \
	done; $(RM) partition.tmp
	@dd if=/dev/zero of=$(1) bs=1048576 count=1 conv=notrunc \
		seek=$$(($(PARTITIONS) * $(PART_MB) - 1)) 2>/dev/null
endef

# ---- BASIC09 (from nitros9-languages) ------------------------------------

BASIC09_CPU := $(if $(filter 6309,$(CPU)),6309,6809)
BASIC09_DIR := $(LANGUAGES)/basic09
# The samples that run here.  Most of the rest call wild, the Wildbits
# subroutine module; randomReal and dumpReal stop with a
# parameter error.
BASIC09_NOT_HERE = bigetest circle clock dumpReal filebrowser fontchar \
                   fontload gdate gdow gfxdemo gtime Invaders joyprta line \
                   mandelbrot mapblk mouse paint pokewpeekw randomReal sid \
                   spaceInvader sprites
# waveform draws through gfx2 on a video window, which Level 1 does not have.
ifneq ($(LEVEL),2)
BASIC09_NOT_HERE += waveform
endif
BASIC09_SAMPLES = $(filter-out $(addprefix $(BASIC09_DIR)/samples/,$(BASIC09_NOT_HERE)), \
                  $(call files,$(BASIC09_DIR)/samples/*))

$(MODDIR)/basic09: $(BASIC09_DIR)/basic09_$(BASIC09_CPU) | $(MODDIR)
	$(CP) $< $@
$(MODDIR)/runb: $(BASIC09_DIR)/runb_$(BASIC09_CPU) | $(MODDIR)
	$(CP) $< $@

$(BASIC09_DIR)/basic09_$(BASIC09_CPU):
	$(MAKE) -C $(BASIC09_DIR) basic09_$(BASIC09_CPU)
$(BASIC09_DIR)/runb_$(BASIC09_CPU):
	$(MAKE) -C $(BASIC09_DIR) runb_$(BASIC09_CPU)

# GFX2, the CoCo 3 graphics subroutine package for BASIC09.  It turns
# RUN GFX2("Line",...) and friends into the CoCo 3 window escape codes,
# which the Pico-Thing video pico implements, so it works unchanged on
# the video windows.
$(MODDIR)/gfx2: $(BASIC09_DIR)/gfx2 | $(MODDIR)
	$(CP) $< $@
$(BASIC09_DIR)/gfx2:
	$(MAKE) -C $(BASIC09_DIR) gfx2

# ---- OS-9 C compiler (from nitros9-languages) ----------------------------

CCOMPILER_DIR ?= $(LANGUAGES)/ccompiler
CCOMPILER_DSK = $(CCOMPILER_DIR)/CCompiler.dsk
CCOMPILER_INPUTS = $(CCOMPILER_DIR)/Makefile $(CCOMPILER_DIR)/defsfile \
                   $(call files,$(CCOMPILER_DIR)/*.asm) \
                   $(call files,$(CCOMPILER_DIR)/defs/*) \
                   $(call files,$(CCOMPILER_DIR)/lib/*) \
                   $(call files,$(CCOMPILER_DIR)/sources/*)

$(CCOMPILER_DSK): $(CCOMPILER_INPUTS)
	$(MAKE) -C $(CCOMPILER_DIR) --no-print-directory \
		NITROS9DIR=$(NITROS9DIR) CCompiler.dsk

# ---- c3, the C-Cubed compiler (from nitros9-languages) -------------------

# c3 builds its own distribution disk.  Its on-target driver runs the
# Microware r-utils (rma rlink mold rdump), which come from a CoCo C
# checkout, fetched here at a pinned commit.  NFP09 may name an nfp09
# checkout to add the MC6839 floating-point module.
EXTERNAL_DIR ?= ../.external
COCOC_REPO ?= https://github.com/DrPitre/CoCoC.git
COCOC_REF ?= c2102e1ca02a0ad881ad104f1617a0de1b2da2e4
COCOC_SRC = $(abspath $(EXTERNAL_DIR)/CoCoC)
COCOC_CHECKOUT = $(COCOC_SRC)/.checkout-$(COCOC_REF)
NFP09 ?=

C3_DIR ?= $(LANGUAGES)/c3
C3_DSK = $(C3_DIR)/c3.dsk
# Names containing spaces (such as macOS "file 2.a" copies) are skipped, as make
# would split them into separate words and try to build each one.
C3_INPUTS = $(shell find $(C3_DIR) -type f \( -name '*.[ach]' -o -name '*.sh' \
              -o -name mklibs -o -name '[Mm]akefile' -o -name '*.mak' \) \
              -not -path '*/.diststage/*' -not -name '* *')

$(COCOC_CHECKOUT):
	@mkdir -p $(EXTERNAL_DIR)
	@if test ! -d $(COCOC_SRC)/.git; then git clone $(COCOC_REPO) $(COCOC_SRC); fi
	git -C $(COCOC_SRC) fetch --depth 1 origin $(COCOC_REF)
	git -C $(COCOC_SRC) checkout --detach $(COCOC_REF)
	@touch $@

$(C3_DSK): $(COCOC_CHECKOUT) $(C3_INPUTS)
	$(MAKE) -C $(C3_DIR) --no-print-directory \
		NITROS9DIR=$(NITROS9DIR) COCOC=$(COCOC_SRC) NFP09=$(NFP09) dsk

# ---- extra commands and disk install -------------------------------------

# basic09, runb and gfx2 are copied through the normal $(MODDIR) command path;
# cputype (level1/cmds) and reboot (level2/cmds) resolve via the shared
# vpath in rules.mak.  Level 1 already has cputype and has no video console
# for gfx2 to draw on, and reboot is a Level 2 command.
CMDS_EXTRA += basic09 runb
ifeq ($(LEVEL),2)
CMDS_EXTRA += gfx2 cputype reboot
endif

# Carl Kreider's KLibc, a Microware-compatible C library, also ships as source.
KLIBC_SRC = $(CCOMPILER_DIR)/klibc

# KLibc's makefiles need Tim Kientzle's make (source in the C compiler's
# make_src), not the Tandy make the C compiler installs as make.  It goes in
# as kmake, with its default rules in SYS/make.default (which Tandy make
# never reads), switched from cc to cc1 since there is no cc command and cc2
# does not work.  cc1 takes -r alone, with no directory, so the rule for
# compiling a .c into a .r drops the -r=$(RDIR) form, which cc1 rejects.
KMAKE = $(CCOMPILER_DIR)/make_src/CMDS/make
KMAKE_DEFAULT = $(CCOMPILER_DIR)/make_src/SYS/make.default
KLIBC_INPUTS = $(shell find $(KLIBC_SRC) -type f -not -name '* *')

RECIPE_DEPS += $(CCOMPILER_DSK) $(C3_DSK) $(COCOC_CHECKOUT) $(KLIBC_INPUTS) \
               $(KMAKE) $(KMAKE_DEFAULT) $(UEMACS_INPUTS) ../uemacs.mak \
               ../ar.mak

# Carl Kreider's ar archiver, from the CoCoC checkout, ships as source only.
AR_SRC = $(COCOC_SRC)/Source/Archiver/AR

# ed, the line editor from the nitros9-apps checkout, is cross-built here with
# c3 and goes in CMDS ready to run.  Its source goes in SRC/ED too, to be
# built on the target with cc1, by its os9.mak (installed as the makefile) or
# its compile, makelib and makeed scripts.  Only the sources, scripts and
# README go, not the objects a host build leaves beside them.
ED_DIR = $(NITROS9_APPS_DIR)/ed
ED = $(ED_DIR)/ed
ED_INPUTS = $(call files,$(ED_DIR)/*.[ch]) $(ED_DIR)/Makefile
ED_SRC_INPUTS = $(call files,$(ED_DIR)/*.[ch]) $(ED_DIR)/README.md \
                $(ED_DIR)/compile $(ED_DIR)/makelib $(ED_DIR)/makeed

$(ED): $(ED_INPUTS)
	$(MAKE) -C $(ED_DIR) --no-print-directory NITROS9DIR=$(NITROS9DIR) ed

RECIPE_DEPS += $(ED) $(ED_SRC_INPUTS) $(ED_DIR)/os9.mak

# Carl Kreider's public-domain C tools, from the nitros9-apps checkout, are
# cross-built with c3 and go in CMDS ready to run.  Each one's source goes in
# SRC/<TOOL>, with its os9.mak as the makefile that builds it on the target
# with cc1, but not the objects a host build leaves beside it.
KREIDER_DIR = $(NITROS9_APPS_DIR)/kreider
KREIDER_TOOLS = uniq cb ppc dgrep lb
KREIDER_CMDS = $(foreach t,$(KREIDER_TOOLS),$(KREIDER_DIR)/$(t)/$(t))
KREIDER_INPUTS = $(call files,$(KREIDER_DIR)/*/*.[ch] $(KREIDER_DIR)/*/*.doc \
                 $(KREIDER_DIR)/*/*.hlp $(KREIDER_DIR)/*/Makefile \
                 $(KREIDER_DIR)/*/os9.mak)

$(KREIDER_CMDS): $(KREIDER_INPUTS)
	$(MAKE) -C $(KREIDER_DIR) --no-print-directory NITROS9DIR=$(NITROS9DIR)

RECIPE_DEPS += $(KREIDER_CMDS) $(KREIDER_INPUTS)

# Mark Griffith's mroff text formatter and man page reader, with his manual
# pages for KLibc, from the nitros9-apps checkout.  mroff and man are
# cross-built with c3 and go in CMDS, their sources in SRC/MROFF and SRC/MAN.
# The page sources go in TEXT/CLIB, with the index and keyword files man
# reads in TEXT/CLIB/MAN, where make.mans writes the formatted pages, and
# mroff's own manual in TEXT/DOCS.
MROFF_DIR = $(NITROS9_APPS_DIR)/mroff
MROFF_CMDS = $(MROFF_DIR)/mroff/mroff $(MROFF_DIR)/man/man
MROFF_INPUTS = $(call files,$(MROFF_DIR)/*/*.[ch] $(MROFF_DIR)/*/Makefile \
               $(MROFF_DIR)/*/os9.mak)
MROFF_PAGES = $(filter-out %/man.index %/man.help,$(call files,$(MROFF_DIR)/clib/*))

$(MROFF_CMDS): $(MROFF_INPUTS)
	$(MAKE) -C $(MROFF_DIR) --no-print-directory NITROS9DIR=$(NITROS9DIR)

RECIPE_DEPS += $(MROFF_CMDS) $(MROFF_INPUTS) $(MROFF_PAGES) \
               $(MROFF_DIR)/clib/man.index $(MROFF_DIR)/clib/man.help \
               $(MROFF_DIR)/mroff/mroff.mdoc

# OS-9 Kermit, from the nitros9-apps checkout, is cross-built with c3 and goes
# in CMDS.  Its source goes in SRC/KERMIT with its documentation and release
# notes, which ask that they travel together, and its os9.mak as the makefile
# that builds it on the target against KLibc.  Its manual also goes in
# TEXT/DOCS as kermit.docs, where man finds it.
KERMIT_DIR = $(NITROS9_APPS_DIR)/kermit
KERMIT = $(KERMIT_DIR)/kermit
KERMIT_INPUTS = $(call files,$(KERMIT_DIR)/*.[ch]) $(KERMIT_DIR)/Makefile \
                $(KERMIT_DIR)/os9.mak $(KERMIT_DIR)/kermit.doc \
                $(KERMIT_DIR)/ARCHIVE-NOTES.md

$(KERMIT): $(KERMIT_INPUTS)
	$(MAKE) -C $(KERMIT_DIR) --no-print-directory NITROS9DIR=$(NITROS9DIR) kermit

RECIPE_DEPS += $(KERMIT) $(KERMIT_INPUTS)

# sort, from the nitros9-apps checkout, is cross-built with c3 and goes in
# CMDS, with its source in SRC/SORT and its os9.mak as the makefile that
# builds it on the target with cc1.
SORT_DIR = $(NITROS9_APPS_DIR)/sort
SORT = $(SORT_DIR)/sort
SORT_INPUTS = $(call files,$(SORT_DIR)/*.[ch]) $(SORT_DIR)/Makefile \
              $(SORT_DIR)/os9.mak $(SORT_DIR)/README.md

$(SORT): $(SORT_INPUTS)
	$(MAKE) -C $(SORT_DIR) --no-print-directory NITROS9DIR=$(NITROS9DIR) sort

RECIPE_DEPS += $(SORT) $(SORT_INPUTS)

# MicroEMACS, from the nitros9-apps checkout, ships as source too, to be built on
# the target with uemacs.mak (its own makefiles are for a host and for cc).  That
# builds it for two terminals, so both back ends are sized here: CoCo control
# codes for the 25x80 Pico-Thing consoles rather than the VDG screen, and ANSI
# for a 24x80 terminal.
UEMACS_SRC = $(NITROS9_APPS_DIR)/uemacs
# Only the sources and documents: a host build of the checkout leaves objects
# named .r, which the target's make would take as up to date and then fail to
# link.
UEMACS_INPUTS = $(call files,$(UEMACS_SRC)/*.[ch]) $(UEMACS_SRC)/README.md \
                $(UEMACS_SRC)/uemacs.doc $(UEMACS_SRC)/uemacs.hlp

# The C compiler ships as its own OS-9 disk; dsave its CMDS, LIB, DEFS and
# SOURCES trees onto the mega image.
#
# c3 ships as its own disk too.  Its commands join CMDS, except its make,
# which would replace the C compiler's; its headers, libraries and sources
# live under C3, apart from the C compiler's DEFS and LIB, which hold files
# of the same names for a different ABI.  C3/LIB is empty until the
# libraries are built on the target with C3/SRC/mklibs.
#
# The ar sources go in SRC/AR, with ar.mak as their makefile in place of CoCo
# C's, which is for dcc; it builds ar with kmake against KLibc.  The KLibc
# sources go in SRC/KLIBC, with its headers added to DEFS, where cc1 looks
# for them.  Its time.h is a superset of the Microware one and replaces it; no
# other clashes.  Its lib.a/RELS objects are binary, so they are copied without
# line-ending conversion.
# Programs linked against it need LIB/sys.l for the OS-9 symbols.
define RECIPE_INSTALL
	$(OS9) dsave -e -r $(CCOMPILER_DSK),CMDS $(1),CMDS
	@for cmd in $$($(OS9) dir $(CCOMPILER_DSK),CMDS | tail -n +3); do \
		$(OS9ATTR_EXEC) "$(1),CMDS/$$cmd"; \
	done
	$(MAKDIR) $(1),LIB
	$(OS9) dsave -e -r $(CCOMPILER_DSK),LIB $(1),LIB
	$(MAKDIR) $(1),DEFS
	$(OS9) dsave -e -r $(CCOMPILER_DSK),DEFS $(1),DEFS
	$(MAKDIR) $(1),SOURCES
	$(OS9) dsave -e -r $(CCOMPILER_DSK),SOURCES $(1),SOURCES
	@for cmd in $$($(OS9) dir $(C3_DSK),CMDS | tail -n +3); do \
		test "$$cmd" = make && continue; \
		$(OS9) copy -r "$(C3_DSK),CMDS/$$cmd" "$(1),CMDS/$$cmd" && \
		$(OS9ATTR_EXEC) "$(1),CMDS/$$cmd"; \
	done
	$(MAKDIR) $(1),C3
	$(OS9) dsave -e -r $(C3_DSK),C3 $(1),C3
	@for mod in $$($(OS9) dir $(C3_DSK),Modules | tail -n +3); do \
		$(OS9) copy -r "$(C3_DSK),Modules/$$mod" "$(1),Modules/$$mod" && \
		$(OS9ATTR_EXEC) "$(1),Modules/$$mod"; \
	done
	$(MAKDIR) $(1),SRC
	$(MAKDIR) $(1),SRC/AR
	@for f in $(call files,$(AR_SRC)/*); do \
		test "$$(basename "$$f")" = Makefile && continue; \
		$(CPL) "$$f" "$(1),SRC/AR/$$(basename "$$f")" && \
		$(OS9ATTR_TEXT) "$(1),SRC/AR/$$(basename "$$f")"; \
	done
	$(CPL) ../ar.mak $(1),SRC/AR/makefile
	$(OS9ATTR_TEXT) $(1),SRC/AR/makefile
	$(MAKDIR) $(1),SRC/KLIBC
	@for d in $$(cd $(KLIBC_SRC) && find . -mindepth 1 -type d | sed 's|^\./||' | sort); do \
		$(MAKDIR) "$(1),SRC/KLIBC/$$d" || exit 1; \
	done
	@for f in $$(cd $(KLIBC_SRC) && find . -type f -not -name '* *' | sed 's|^\./||'); do \
		case "$$f" in \
		lib.a/RELS/*) $(OS9COPY) "$(KLIBC_SRC)/$$f" "$(1),SRC/KLIBC/$$f" ;; \
		*) $(CPL) "$(KLIBC_SRC)/$$f" "$(1),SRC/KLIBC/$$f" ;; \
		esac && $(OS9ATTR_TEXT) "$(1),SRC/KLIBC/$$f" || exit 1; \
	done
	$(OS9COPY) $(COCOC_SRC)/Lib/sys.l $(1),LIB/sys.l
	$(OS9COPY) $(KMAKE) $(1),CMDS/kmake
	$(OS9ATTR_EXEC) $(1),CMDS/kmake
	$(OS9COPY) $(ED) $(1),CMDS/ed
	$(OS9ATTR_EXEC) $(1),CMDS/ed
	$(MAKDIR) $(1),SRC/ED
	@for f in $(ED_SRC_INPUTS); do \
		$(CPL) "$$f" "$(1),SRC/ED/$$(basename "$$f")" && \
		$(OS9ATTR_TEXT) "$(1),SRC/ED/$$(basename "$$f")" || exit 1; \
	done
	$(CPL) $(ED_DIR)/os9.mak $(1),SRC/ED/makefile
	$(OS9ATTR_TEXT) $(1),SRC/ED/makefile
	@for t in $(KREIDER_TOOLS); do \
		d=$(KREIDER_DIR)/$$t; s="$(1),SRC/$$(echo $$t | tr a-z A-Z)"; \
		$(OS9COPY) "$$d/$$t" "$(1),CMDS/$$t" && \
		$(OS9ATTR_EXEC) "$(1),CMDS/$$t" && \
		$(MAKDIR) "$$s" || exit 1; \
		for f in "$$d"/*.c "$$d"/*.h "$$d"/*.doc "$$d"/*.hlp; do \
			test -f "$$f" || continue; \
			case "$$f" in *' '*) continue ;; esac; \
			$(CPL) "$$f" "$$s/$$(basename "$$f")" && \
			$(OS9ATTR_TEXT) "$$s/$$(basename "$$f")" || exit 1; \
		done; \
		$(CPL) "$$d/os9.mak" "$$s/makefile" && \
		$(OS9ATTR_TEXT) "$$s/makefile" || exit 1; \
	done
	@for t in mroff man; do \
		d=$(MROFF_DIR)/$$t; s="$(1),SRC/$$(echo $$t | tr a-z A-Z)"; \
		$(OS9COPY) "$$d/$$t" "$(1),CMDS/$$t" && \
		$(OS9ATTR_EXEC) "$(1),CMDS/$$t" && \
		$(MAKDIR) "$$s" || exit 1; \
		for f in "$$d"/*.c "$$d"/*.h; do \
			test -f "$$f" || continue; \
			case "$$f" in *' '*) continue ;; esac; \
			$(CPL) "$$f" "$$s/$$(basename "$$f")" && \
			$(OS9ATTR_TEXT) "$$s/$$(basename "$$f")" || exit 1; \
		done; \
		$(CPL) "$$d/os9.mak" "$$s/makefile" && \
		$(OS9ATTR_TEXT) "$$s/makefile" || exit 1; \
	done
	$(MAKDIR) $(1),TEXT
	$(MAKDIR) $(1),TEXT/DOCS
	$(CPL) $(MROFF_DIR)/mroff/mroff.mdoc $(1),TEXT/DOCS/mroff.mdoc
	$(OS9ATTR_TEXT) $(1),TEXT/DOCS/mroff.mdoc
	$(MAKDIR) $(1),TEXT/CLIB
	$(MAKDIR) $(1),TEXT/CLIB/MAN
	@for f in $(MROFF_PAGES); do \
		$(CPL) "$$f" "$(1),TEXT/CLIB/$$(basename "$$f")" && \
		$(OS9ATTR_TEXT) "$(1),TEXT/CLIB/$$(basename "$$f")" || exit 1; \
	done
	@for f in man.index man.help; do \
		$(CPL) "$(MROFF_DIR)/clib/$$f" "$(1),TEXT/CLIB/MAN/$$f" && \
		$(OS9ATTR_TEXT) "$(1),TEXT/CLIB/MAN/$$f" || exit 1; \
	done
	$(OS9COPY) $(KERMIT) $(1),CMDS/kermit
	$(OS9ATTR_EXEC) $(1),CMDS/kermit
	$(MAKDIR) $(1),SRC/KERMIT
	@for f in $(call files,$(KERMIT_DIR)/*.[ch]) $(KERMIT_DIR)/kermit.doc \
		  $(KERMIT_DIR)/ARCHIVE-NOTES.md; do \
		$(CPL) "$$f" "$(1),SRC/KERMIT/$$(basename "$$f")" && \
		$(OS9ATTR_TEXT) "$(1),SRC/KERMIT/$$(basename "$$f")" || exit 1; \
	done
	$(CPL) $(KERMIT_DIR)/os9.mak $(1),SRC/KERMIT/makefile
	$(OS9ATTR_TEXT) $(1),SRC/KERMIT/makefile
	$(CPL) $(KERMIT_DIR)/kermit.doc $(1),TEXT/DOCS/kermit.docs
	$(OS9ATTR_TEXT) $(1),TEXT/DOCS/kermit.docs
	$(OS9COPY) $(SORT) $(1),CMDS/sort
	$(OS9ATTR_EXEC) $(1),CMDS/sort
	$(MAKDIR) $(1),SRC/SORT
	@for f in $(call files,$(SORT_DIR)/*.[ch]) $(SORT_DIR)/README.md; do \
		$(CPL) "$$f" "$(1),SRC/SORT/$$(basename "$$f")" && \
		$(OS9ATTR_TEXT) "$(1),SRC/SORT/$$(basename "$$f")" || exit 1; \
	done
	$(CPL) $(SORT_DIR)/os9.mak $(1),SRC/SORT/makefile
	$(OS9ATTR_TEXT) $(1),SRC/SORT/makefile
	tr '\r' '\n' <$(KMAKE_DEFAULT) | \
		sed -e 's/^CC = cc$$/CC = cc1/' -e 's/^LINK = cc$$/LINK = cc1/' \
		    -e 's/ -r=$$(RDIR) / -r /' \
		>$(1).make.default
	$(CPL) $(1).make.default $(1),SYS/make.default
	$(OS9ATTR_TEXT) $(1),SYS/make.default
	$(RM) $(1).make.default
	@for h in $(call files,$(KLIBC_SRC)/defs/*.h); do \
		$(CPL) -r "$$h" "$(1),DEFS/$$(basename "$$h")" && \
		$(OS9ATTR_TEXT) "$(1),DEFS/$$(basename "$$h")" || exit 1; \
	done
	$(MAKDIR) $(1),SRC/UEMACS
	@for f in $(call files,$(UEMACS_SRC)/*.[ch]) $(UEMACS_SRC)/README.md $(UEMACS_SRC)/uemacs.doc \
		$(UEMACS_SRC)/uemacs.hlp; do \
		n=$$(basename "$$f"); \
		case "$$n" in ueansi.c|uecoco.c) continue ;; esac; \
		$(CPL) "$$f" "$(1),SRC/UEMACS/$$n" && \
		$(OS9ATTR_TEXT) "$(1),SRC/UEMACS/$$n" || exit 1; \
	done
	$(CPL) ../uemacs.mak $(1),SRC/UEMACS/makefile
	$(OS9ATTR_TEXT) $(1),SRC/UEMACS/makefile
	sed -e 's/^#define NROW .*/#define NROW    25/' \
		-e 's/^#define NCOL .*/#define NCOL    80/' \
		$(UEMACS_SRC)/uecoco.c >$(1).uecoco.c
	$(CPL) $(1).uecoco.c $(1),SRC/UEMACS/uecoco.c
	$(OS9ATTR_TEXT) $(1),SRC/UEMACS/uecoco.c
	$(RM) $(1).uecoco.c
	sed -e 's/^#define NROW .*/#define NROW    24/' \
		-e 's/^#define NCOL .*/#define NCOL    80/' \
		$(UEMACS_SRC)/ueansi.c >$(1).ueansi.c
	$(CPL) $(1).ueansi.c $(1),SRC/UEMACS/ueansi.c
	$(OS9ATTR_TEXT) $(1),SRC/UEMACS/ueansi.c
	$(RM) $(1).ueansi.c
	$(call MEGA_PARTITIONS,$(1))
endef
