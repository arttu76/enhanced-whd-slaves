; RoboCop 3 enhanced slave: the program SHOOTOUT.3D (movie only, the shoot-out in the street)

H_SHOOTOUT = $0b814937		; directory hash of the name "SHOOTOUT.3D"

SHO_BGPIC = $2af9a		; long: the background picture (header, then 4 bitplanes)
SHO_LCOL = $1ceba		; word: color of the line routine $1cece
SHO_LPLANE = $1cebc		; long: bytes between bitplanes, for $1cece
SHO_LROW = $1cec0		; long: bytes in a line, for $1cece
SHO_LNUM = $1cec4		; word: bitplanes, for $1cece (4 or 5)
SHO_STEP = 10			; fields of a step = fields of a frame on the Amiga 500 with the
				; original slave (PLAIN), SHOOTTEST play with mouse moves and fire:
				; 66 frames in 670 fields, median 10, spread 9 (3x), 10 (51x),
				; 11 (11x), 12 (1x). The scenario ends (efficiency 0) after about
				; 900 fields without hits, so not more could be measured in one go.
SHO_FTIME = 1			; $20ca6 in a step: on the Amiga 500 (original slave) the enemy
				; fire timers read 1 there in 60 of 60 frames (see ShoFire)
SHO_MAXFL = 15			; flashes of enemy shots in one step (15 enemies fire)
SHO_SHOW = $1cea2		; long: the screen in the copper list
SHO_DRAW = $1cea6		; long: the screen that the game draws
SHO_SPARE = $f0000		; third screen: chip memory that SHOOTOUT.3D does not use (in a
				; dump after 1200 fields, $80000-$ffeff still has the fill pattern
				; of WHDLoad; the stack is at $fff00)

; Flags of shostep (not 0: this pass does a step). Keeps all registers.
SHOTST	MACRO
	move.l	a0,-(sp)
	lea	shostep(pc),a0
	tst.b	(a0)
	move.l	(sp)+,a0		; (does not change the flags)
	ENDM

; The program is in memory at $17000. Patch it if it is the known version.
Shootout
	cmp.l	#$22575d89,$1723a	; the jsr that removes itself
	bne.s	.rts
	cmp.l	#$20790002,$18356	; the copy of the background
	bne.s	.rts
	cmp.l	#$4eb90001,$183aa
	bne.s	.rts
	cmp.l	#$c81400df,$183a4
	bne.s	.rts
	cmp.l	#$4a790001,$1fb32	; tst.w $18010
	bne.s	.rts
	cmp.l	#$287800c0,$20624	; movea.l $c0.w,a4
	bne.s	.rts
	cmp.l	#$3228000a,$20628	; move.w 10(a0),d1
	bne.s	.rts
	cmp.l	#$247800c0,$1cece	; the line routine
	bne.s	.rts
	cmp.l	#$3e390001,$1ced2
	bne.s	.rts
	cmp.l	#$4eb90001,$17164	; jsr $18356 in the main loop
	bne.s	.rts
	cmp.w	#$8356,$17168
	bne.s	.rts
	cmp.l	#$33fc0020,$20a5a	; the frame interrupt: move.w #$20,$dff09c
	bne.s	.rts
	cmp.l	#$00dff09c,$20a5e
	bne.s	.rts
	cmp.l	#$4eb90001,$17152	; jsr $18108 (swap), jsr $18478 (wait)
	bne.s	.rts
	cmp.l	#$81084eb9,$17156
	bne.s	.rts
	cmp.l	#$00018478,$1715a
	bne.s	.rts
	cmp.l	#$22390001,$18108
	bne.s	.rts
	lea	shospare(pc),a0
	move.l	#SHO_SPARE,(a0)
	cmp.l	#$4eb90001,$1ffce	; jsr $183b2: a picture into the background
	bne.s	.rts
	cmp.l	#$83b24e75,$1ffd2
	bne.s	.rts
	cmp.l	#$4eb90001,$20ff8	; jsr $1836c: the background again
	bne.s	.rts
	cmp.w	#$836c,$20ffc
	bne.s	.rts
	move.l	pool(pc),d0		; the copy of the background in fast memory
	lea	shobg(pc),a0
	move.l	d0,(a0)+
	clr.l	(a0)+			; shosrc: no copy yet
	add.l	#32000,d0
	lea	pool(pc),a0
	move.l	d0,(a0)
	cmp.l	#$4eb90002,$1715e	; stage 2: jsr $20e70 (keys)
	bne.s	.rts
	cmp.l	#$0e704eb9,$17162
	bne.s	.rts
	cmp.l	#$4eb90002,$1716a	; jsr $20504 (enemy fire)
	bne.s	.rts
	cmp.l	#$05044eb9,$1716e
	bne.s	.rts
	cmp.l	#$10390002,$20564	; move.b $20ca6,d0 (enemy fire timers)
	bne.s	.rts
	cmp.w	#$0ca6,$20568
	bne.s	.rts
	cmp.l	#$4eb90001,$17188	; jsr $1fdf0 (hit test and fire)
	bne.s	.rts
	cmp.w	#$fdf0,$1718c
	bne.s	.rts
	cmp.l	#$53790001,$171fc	; subq.w #1,$1724c (countdown of a text)
	bne.s	.rts
	cmp.l	#$724c6700,$17200
	bne.s	.rts
	lea	shonext(pc),a0		; the first pass does a step
	move.l	ticks(pc),(a0)
	lea	shonfl(pc),a0
	clr.w	(a0)
	IFD	FRAMECOUNT
	clr.l	$f0.w
	clr.l	$f4.w
	clr.l	$f8.w
	ENDC
	bsr.w	LineOn			; the line routine of the CPU (line.s)
	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)
	IFND	NOTEXT
	cmp.l	#$48e7fffc,$214cc	; the text routines, to fast memory
	bne.s	.rts
	cmp.l	#$4a390002,$21390
	bne.s	.rts
	cmp.l	#$48e7fffc,$21542
	bne.s	.rts
	lea	$21390,a0
	lea	$217f0,a1
	bsr.w	Shadow
	lea	$21390,a0		; text with pauses (scrolling lines)
	bsr.w	ShadowEntry
	lea	$214cc,a0		; a string
	bsr.w	ShadowEntry
	lea	$21542,a0		; one character
	bsr.w	ShadowEntry
	ENDC
.rts	rts

.pl	PL_START
	PL_P	$1723a,ShoUnjsr
	PL_PSS	$20a5a,ShoTick,2
	PL_PS	$17152,ShoSwap
	PL_NOPS	$17158,3
	PL_PS	$17164,ShoBack
	PL_PS	$1ffce,ShoBgMod
	PL_PS	$20ff8,ShoBgNew
	PL_PS	$1715e,ShoKeys		; stage 2: logic only in a pass with a step
	PL_PS	$1716a,ShoFire
	PL_L	$20564,$70004e71|(SHO_FTIME<<16)	; move.b $20ca6,d0 -> moveq #SHO_FTIME,d0
	PL_W	$20568,$4e71
	PL_PSS	$20624,ShoFlRec,2
	PL_PS	$17188,ShoHit
	PL_P	$171fc,ShoCount
	PL_P	$1cece,ShoLine
	PL_END

; Frame interrupt ($20a5a): count the field.
ShoTick	move.w	#$20,$dff09c		; the instruction that the patch replaced
	IFD	FRAMECOUNT
	addq.l	#1,$f4.w
	ENDC
	move.l	a0,-(sp)
	lea	ticks(pc),a0
	addq.l	#1,(a0)
	move.l	(sp)+,a0
	rts

; The screen swap of the main loop ($17152 jsr $18108, then $17158 jsr $18478). The game
; writes the finished draw screen into the copper list, then waits for line 255, and
; then draws into the screen that was visible up to there. Here with three screens:
; the finished draw screen goes into the copper list, the spare screen becomes the
; draw screen, the screen that was visible becomes the spare one. The spare screen left
; the display at the swap before; WaitFlip waits until that swap took effect (normally
; it did long ago). So there is no wait for the beam. Nothing of the program draws into
; the visible screen: all drawing goes to $c0, which is the draw screen.
ShoSwap	bsr.w	WaitFlip
	bsr.w	SafeBeam
	movem.l	d1-d2/a0,-(sp)
	move.l	SHO_SHOW,d1
	move.l	SHO_DRAW,SHO_SHOW
	lea	shospare(pc),a0
	move.l	(a0),d2
	move.l	d1,(a0)
	move.l	d2,SHO_DRAW
	move.l	d2,$c0.w
	bsr.s	ShoStep
	movem.l	(sp)+,d1-d2/a0
	jmp	$180da			; the copper list, as the game

; Stage 2: is a step of the game logic due in this pass? One step each SHO_STEP fields
; (ticks), so the game speed depends only on the field counter. A late machine (a pass
; longer than a step) does a step in each pass until it is in time again, at most
; 2 steps behind; more is dropped (as the original game, which only gets slower).
ShoStep	movem.l	d0/a0,-(sp)
	IFD	FRAMECOUNT
	addq.l	#1,$f0.w
	ENDC
	lea	shostep(pc),a0
	IFD	ALLSTEP
	st	(a0)
	ELSE
	sf	(a0)
	move.l	ticks(pc),d0
	sub.l	shonext(pc),d0
	bmi.s	.no
	st	(a0)
	lea	shonext(pc),a0
	add.l	#SHO_STEP,(a0)
	cmp.l	#2*SHO_STEP,d0
	blo.s	.no
	move.l	ticks(pc),(a0)		; too late: start again from now
	ENDC
.no	move.b	shostep(pc),d0
	IFD	FRAMECOUNT
	beq.s	.out
	addq.l	#1,$f8.w
	IFD	FREEZE			; test: stop before the logic of step FREEZE
	cmp.l	#FREEZE,$f8.w
	bne.s	.out
.frz	bra.s	.frz
	ENDC
	ENDC
.out	movem.l	(sp)+,d0/a0
	rts

; The logic calls of the main loop run only in a pass with a step. The drawing calls
; ($18356 background, $1fb60/$1fab0 3D, $1fd2c cross hair, $1ffd6, the texts) run in
; each pass. Nothing that is drawn moves between two steps except the cross hair, which
; the frame interrupt moves in each field, so there is nothing to interpolate.

; $1715e jsr $20e70: keys (Esc, J). The key stays in $20e6e until the next step.
ShoKeys	SHOTST
	beq.s	.rts
	jmp	$20e70
.rts	rts

; $1716a jsr $20504: the fire timers of the enemies. They add $20ca6, which the frame
; interrupt counts up and $171c8 clears at the end of each pass. So the game sees only
; the fields between the end of the last pass and this call (the wait for line 255),
; not the fields of the frame: 1 on the Amiga 500. Here the read at $20564 is replaced
; by SHO_FTIME, the value there. It is read once for each enemy, and the frame interrupt
; could add 1 between two reads; now each step gives the same result. An enemy that fires draws its flash into the draw screen in this
; call ($20624, ShoFlRec keeps a list). In a pass without a step the flashes of the last
; step are drawn again in the same way, so a flash is visible for one step, as before.
ShoFire	SHOTST
	beq.s	.draw
	move.l	a0,-(sp)
	lea	shonfl(pc),a0
	clr.w	(a0)
	move.l	(sp)+,a0
	jmp	$20504
.draw	movem.l	d0-d7/a0-a6,-(sp)
	lea	shonfl(pc),a1
	move.w	(a1)+,d7
	bra.s	.next
.one	move.l	(a1)+,a0
	move.l	a1,-(sp)
	move.w	d7,-(sp)
	move.l	$c0.w,a4		; as $20624-$20640
	move.w	10(a0),d1
	move.w	8(a0),d0
	move.l	$2afa2,a3
	move.w	12(a0),d6
	moveq	#24,d4
	jsr	$1ef3c
	move.w	(sp)+,d7
	move.l	(sp)+,a1
.next	dbf	d7,.one
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; $20624 (in $2060e, an enemy fires): keep the enemy for ShoFire.
ShoFlRec
	movem.l	d0/a1,-(sp)
	lea	shonfl(pc),a1
	move.w	(a1),d0
	cmp.w	#SHO_MAXFL,d0
	bhs.s	.full
	addq.w	#1,(a1)+
	lsl.w	#2,d0
	move.l	a0,(a1,d0.w)
.full	movem.l	(sp)+,d0/a1
	move.l	$c0.w,a4		; the instructions that the patch replaced
	move.w	10(a0),d1
	rts

; $17188 jsr $1fdf0: the hit test and the fire button (read once for each step, as in
; the original game once for each frame). It tests the cross hair against the boxes of
; the enemy table, not pixels of the screen.
ShoHit	SHOTST
	beq.s	.rts
	jmp	$1fdf0
.rts	rts

; $171fc: a text that is shown for 42 frames: the countdown $1724c goes on only in a
; step, the text is drawn in each pass ($17206).
ShoCount
	SHOTST
	beq.s	.draw
	subq.w	#1,$1724c		; the instruction that the patch replaced
	beq.w	ShoUnjsr		; the end ($1723a), the return address is still on sp
.draw	jmp	$17206

shonext	dc.l	0			; ticks of the next step
shostep	dc.b	0,0			; not 0: this pass does a step
shonfl	dc.w	0			; flashes in the list
	ds.l	SHO_MAXFL

shospare dc.l	0			; the spare screen

; $171fc counts down and then writes three nop over the jsr that called it ($171b8),
; without a flush. With the caches always on, the CPU can still run the old jsr from
; its instruction cache. Here the same, then the caches are flushed.
ShoUnjsr
	move.l	(sp),a1
	subq.l	#6,a1
	move.l	#$4e714e71,(a1)+
	move.w	#$4e71,(a1)
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	resload(pc),a0
	jsr	resload_FlushCache(a0)
	movem.l	(sp)+,d0-d1/a0-a1
	rts

; The copy of the background picture into the draw screen ($18356, called from the
; main loop at $17164).
; The game copies the 32000 bytes with one blit and waits until it ends. A blit that
; copies takes two chip memory accesses for each word. Here the CPU copies from a copy
; of the background in fast memory, one chip memory access for each word.
; The copy is made again from the picture when the picture changed: the program
; changes it only at $1ffce (a part of the picture of a dead enemy is blitted into it)
; and at $20ff8 (the background again from its original, $2af9e), and these calls
; set shosrc to 0 (ShoBgMod, ShoBgNew). No other code of the program uses SHO_BGPIC.
ShoBack	movem.l	d1-d7/a2-a6,-(sp)
	bsr.w	BlitWait
	move.l	SHO_BGPIC,a0
	addq.l	#4,a0
	moveq	#0,d0
	move.w	(a0),d0
	lea	(a0,d0.w),a0		; a0 = the bitplanes of the picture
	move.l	shobg(pc),a1
	cmp.l	shosrc(pc),a0
	beq.s	.copy
	lea	shosrc(pc),a2
	move.l	a0,(a2)
	move.w	#32000/40-1,d0
.get	movem.l	(a0)+,d1-d7/a2-a4
	movem.l	d1-d7/a2-a4,(a1)
	lea	40(a1),a1
	dbf	d0,.get
	move.l	shobg(pc),a1
.copy	move.l	$c0.w,a0
	move.w	#32000/40-1,d0
.put	movem.l	(a1)+,d1-d7/a2-a4
	movem.l	d1-d7/a2-a4,(a0)
	lea	40(a0),a0
	dbf	d0,.put
	move.l	shosrc(pc),a0		; registers as after the routine of the game
	move.l	$c0.w,a1
	moveq	#0,d0
	movem.l	(sp)+,d1-d7/a2-a6
	rts

; $1ffce: jsr $183b2, a picture into the background
ShoBgMod
	jsr	$183b2
	bsr.w	BlitWait
	bra.s	ShoBgOld

; $20ff8: jsr $1836c, the background from its original
ShoBgNew
	jsr	$1836c
ShoBgOld
	move.l	a0,-(sp)
	lea	shosrc(pc),a0
	clr.l	(a0)
	move.l	(sp)+,a0
	rts

shobg	dc.l	0			; the copy of the background in fast memory
shosrc	dc.l	0			; the picture of the copy, 0 = the copy is old


; The line routine of the program ($1cece): d1/d2 = first point, d3/d4 = last point,
; SHO_LCOL = color, screen at $c0. It draws one blitter line in each bitplane, the same
; as the line routine of the common code ($8d32) for that screen, and waits for each.
; LineCPU (line.s) sets the same pixels with the CPU. Only when both use the usual
; screen; else the routine of the game. It keeps d6, as the game.
ShoLine	move.b	lineok(pc),d0
	beq.s	.game
	cmp.l	#8000,SHO_LPLANE
	bne.s	.game
	cmp.l	#40,SHO_LROW
	bne.s	.game
	cmp.w	#4,SHO_LNUM
	bne.s	.game
	cmp.l	#8000,$8d28
	bne.s	.game
	cmp.w	#40,$8d2e
	bne.s	.game
	cmp.w	#4,$8d30
	bne.s	.game
	move.w	$8d26,-(sp)
	move.l	d6,-(sp)
	move.w	SHO_LCOL,d0
	lsl.w	#3,d0
	bsr.w	LineCPU
	move.l	(sp)+,d6
	move.w	(sp)+,$8d26
	rts
.game	move.l	$c0.w,a2		; the code that the patch replaced
	move.w	SHO_LCOL,d7
	jmp	$1ced8
