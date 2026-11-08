*  makefile for MicroEMACS on the Pico-Thing, built with cc1
*
*  The line that links every object is too long for c.link, so all but
*  uemain1.r go in a library.  c.link reads a library once, in order, so
*  each member must follow one that refers to it.  uebuffer1.c is empty when
*  OS9 is defined, so it is not linked.
*
*  Only the terminal back end differs between the two programs: umacs is for
*  an ANSI terminal and umacsc for the Pico-Thing's own consoles, which take
*  CoCo control codes.
CC = cc1
CFLAGS = -DOS9 -DANSI

MAINR  = uemain1.r uemain2.r uemain3.r uemain4.r uemaintable.r
DISPR  = uedisplay1.r uedisplay2.r uedisplay3.r
RESTR  = uebasic.r uebuffer2.r uefile1.r uefile2.r uefileio.r \
  ueline1.r ueline2.r uerandom1.r uerandom2.r ueregion.r uesearch.r uespawn.r \
  uetermio.r ueansi.r uecoco.r uewindow.r ueword.r
RFILES = $(MAINR) $(DISPR) $(RESTR)

umacs: $(RFILES)
  -del ue1.l
  -del ue2.l
  -del ue3.l
  -del uea.l
  -del uec.l
  merge uemain3.r uemain4.r uemain2.r uemaintable.r uefile1.r uedisplay2.r uedisplay3.r uedisplay1.r >ue1.l
  merge uebuffer2.r uefile2.r uerandom1.r ueline1.r ueword.r uebasic.r uerandom2.r >ue2.l
  merge uesearch.r ueregion.r uewindow.r uespawn.r uefileio.r uetermio.r ueline2.r >ue3.l
  merge ue1.l ueansi.r ue2.l ue3.l >uea.l
  merge ue1.l uecoco.r ue2.l ue3.l >uec.l
  cc1 uemain1.r -l=uea.l -f=umacs
  cc1 uemain1.r -l=uec.l -f=umacsc

$(MAINR): ueed.h uemain.h
$(DISPR): ueed.h uedisplay.h
$(RESTR): ueed.h
