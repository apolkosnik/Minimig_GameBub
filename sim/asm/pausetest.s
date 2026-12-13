; Pause test ROM (256 KB at $FC0000) for the Game Bub Minimig: the Game Bub
; menu opened and closed over a running program (NotifyFocus 0, then 1: the
; CPU halted on the chip bus while the menu has the focus, then let go).
; The program goes on all the time on the chip bus, as a game does: it reads
; the beam counter (VHPOSR) and counts in chip RAM, and the vertical blank
; interrupt counts the frames. When the CPU runs again it must go on where
; it was: no bus error, no address error, no other exception, and the
; frames go on being counted. Any CPU (the 68000, the 68020 / 68030, the
; 68040: no instruction here needs more than the 68000).
;
;   $100  $600D once FRAMES frames have been counted
;   $102  0, or the vector number of an exception that should not have come
;         (2 bus error, 3 address error, ...)
;   $104  the frames counted (the level 3 interrupt)
;   $106  how many times the main loop went round, in units of 65536
; green: done. Red: an exception.
; SPDX-License-Identifier: GPL-3.0-or-later

FRAMES	equ	40			; 0.8 s of PAL frames

	org	$FC0000
	dc.l	$11114EF9
	dc.l	start

start:
	lea	$DFF000,a6
	move.w	#$7FFF,$9A(a6)		; INTENA off
	move.w	#$7FFF,$9C(a6)		; INTREQ cleared
	move.w	#$7FFF,$96(a6)		; DMACON off
	move.b	#3,$BFE201		; CIA-A DDRA: OVL and LED out
	move.b	#2,$BFE001		; OVL off: chip RAM at 0
	lea	$7FFF0,sp
	; every vector to the catch-all, then the level 3 interrupt to its own
	lea	8,a0
	lea	other(pc),a1
	move.w	#256-2-1,d0
.vec:	move.l	a1,(a0)+
	dbra	d0,.vec
	lea	buserr(pc),a1
	move.l	a1,8
	lea	adrerr(pc),a1
	move.l	a1,$C
	lea	vbl(pc),a1
	move.l	a1,$6C
	clr.w	$100
	clr.w	$102
	clr.w	$104
	clr.w	$106
	move.w	#$0005,$180(a6)		; running (dark blue)
	move.w	#$C020,$9A(a6)		; INTENA: master, VERTB
	move.w	#$2000,sr		; interrupts on

	moveq	#0,d1
loop:	move.w	$6(a6),d0		; VHPOSR: a chip bus read
	addq.w	#1,d1
	bne.s	.same
	addq.w	#1,$106			; a chip RAM write
.same:	cmp.w	#FRAMES,$104
	blo.s	loop

	move.w	#$2700,sr
	move.w	#$600D,$100
	move.w	#$00F0,$180(a6)		; green
.done:	bra.s	.done

vbl:	move.w	#$0020,$9C(a6)		; VERTB taken
	move.w	#$0020,$9C(a6)
	addq.w	#1,$104
	rte

buserr:	move.w	#2,$102
	bra.s	fail
adrerr:	move.w	#3,$102
	bra.s	fail
other:	move.w	#$FF,$102
fail:	move.w	#$2700,sr
	move.w	#$0F00,$DFF180		; red
.stop:	bra.s	.stop
