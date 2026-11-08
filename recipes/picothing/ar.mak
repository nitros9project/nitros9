*  makefile for Carl Kreider's ar on the Pico-Thing, built with kmake and cc1
*
*  ar calls patmatch, strucmp and the _gs and _ss status calls, which are in
*  KLibc rather than the Microware library, so build KLibc in ../KLIBC first.
*  cc1 always links the Microware library, so ar is linked with rlink, which
*  cuts a -l path at 15 characters.  cc1 -r leaves each .r here.
CC = cc1
CFLAGS = -dOS9
KLIBC = ../KLIBC

LZFILES = lz1.r delz1.r lz1glob.r lz1init.r
ARFILES = ar.r arsup.r dir.r

ar: $(LZFILES) $(ARFILES)
  rlink $(KLIBC)/sys.a/rels/cstart.r $(ARFILES) $(LZFILES) -l=../KLIBC/clib.l -l=/dd/lib/sys.l -M=2k -o=ar

$(LZFILES): lz1.h

$(ARFILES): ar.h

.c.r:
  $(CC) $(CFLAGS) -r $<
