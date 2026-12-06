; RoboCop 3 enhanced slave: the program CORRIDOR.3D (the scenes on foot)

H_CORRIDOR = $0b0e9d02		; directory hash of the name "CORRIDOR.3D"

; Stage 2: fields of one step of the game logic = fields of one frame on the Amiga 500
; with the original slave (median in play, see the measurements below).
; Measured on the Amiga 500 (68000, 1 MB chip) with the original slave (-DPLAIN), the
; field counter of the last frame ($17886) read each 7 fields over 1400 fields of play
; (walk, turn, fire), the median weighted for frames:
; scenario 1: 8 (spread 6-10; samples 6:1 7:16 8:100 9:77 10:6)
; scenario 2: 10 (spread 7-13; samples 7:27 8:8 9:44 10:21 11:66 12:30 13:4)
COR_STEP1 equ 8			; arcade scenario 1 (OCP tower), and other levels
COR_STEP2 equ 10		; arcade scenario 2 (alley)
COR_LEVEL2 = $000953e2		; long at $8dde8 in the level file of scenario 2

COR_FIELDS = $1794e		; word: fields in this frame, the frame interrupt adds 1
COR_DRAW = $171e0		; long: the screen that the game draws
COR_SHOW = $171dc		; long: the screen in the copper list
CORSTACK = $3000		; bytes of stack in fast memory
COR_SPARE = $6c000		; third screen: free chip memory after the music ($6bf12-$78fff)

; The program is in memory at $17000. Patch it if it is the known version.
Corridor
	cmp.l	#$30390001,$1761c
	bne.s	.rts
	cmp.l	#$52790001,$1792c
	bne.s	.rts
	cmp.l	#$08390006,$26866
	bne.s	.rts
	cmp.l	#$20390001,$26ad0
	bne.s	.rts
	cmp.l	#$bcbcffff,$2b0be
	bne.s	.rts
	cmp.l	#$23cf0001,$1734a
	bne.s	.rts
	bsr.w	CorKnown		; stage 2 can run?
	move.l	pool(pc),d0		; a stack in fast memory
	add.l	#CORSTACK,d0
	lea	pool(pc),a0
	move.l	d0,(a0)
	lea	corstack(pc),a0
	move.l	d0,(a0)
	bsr.w	LineOn			; the line routine of the CPU (line.s)
	lea	COR_SPARE+32000,a0	; the third screen
	moveq	#0,d6
	move.w	#32000,d7
	bsr.w	FillDown
	lea	corspare(pc),a1
	move.l	a0,(a1)
	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)

	lea	$2b2c2,a0		; a copy of the font in fast memory
	lea	$2b54a,a1
	bsr.w	Shadow
	lea	corfont(pc),a0
	move.l	d0,(a0)
	lea	corpend(pc),a0
	clr.l	(a0)
	lea	.shadow(pc),a2		; parts of the program, to fast memory
.part	move.l	(a2)+,d0
	beq.w	CorStage2		; then stage 2: a fixed game speed
	move.l	d0,a0
	move.l	(a2)+,a1
	bsr.w	Shadow
.entry	move.l	(a2)+,d0
	beq.s	.part
	bclr	#0,d0
	move.l	d0,a0
	bne.s	.call
	bsr.w	ShadowEntry
	bra.s	.entry
.call	move.l	shdelta(pc),d0		; change the address in a jsr
	add.l	d0,2(a0)
	bra.s	.entry
.rts	rts

; start, end, then the places where other code enters the part, 0. A place + 1 is a
; jsr to a routine that starts with the sequence that must stay as it is.
.shadow	dc.l	$2acd4,$2b1f6		; text
	dc.l	$2acd4,$2ae5a,$2aefc,0
	dc.l	$1789a,$17a20		; frame interrupt
	dc.l	$1789a,0
	dc.l	$261e2,$26866		; input, cross hair
	dc.l	$261e2,$26324,$263c4,$26810,0
	dc.l	$33570,$335da		; ground colors
	dc.l	$33570,0
	dc.l	$2b1f6,$2b2b0		; text timer
	dc.l	$2b1f6,0
	dc.l	$26ffe,$2708a		; read a pixel
	dc.l	$26ffe,0
	dc.l	$2aa8e,$2ac8a		; blitter objects
	dc.l	$2aa8e,0
	dc.l	$27ff8,$28064		; objects of a place
	dc.l	$27ff8,0
	dc.l	$26dac,$26dc2		; object to the 3D engine
	dc.l	$26dac,0
	dc.l	$25e58,$25fa8		; efficiency and score
	dc.l	$25e58,$25f26,0
	dc.l	$25ff0,$261e2		; player
	dc.l	$176f8+1,$175ce+1,0
	dc.l	$29140,$2aa8e		; enemies, shots
	dc.l	$29140,$29d4e,$299da,$29aac,$29eea,$2a112,$294aa,$29e1c
	dc.l	$17730+1,$17742+1,0
	dc.l	0

.pl	PL_START
	PL_P	$1761c,CorWait
	PL_PS	$1792c,CorTick
	PL_P	$26866,CorClear
	PL_P	$26ad0,CorSwap
	PL_P	$2b0be,CorGlyph
	IFND	NOSTACK
	PL_PS	$1734a,CorStack
	ENDC
	PL_END

; Frame interrupt: count the field. Stage 2 also keeps the beam line of this moment.
CorTick	addq.w	#1,COR_FIELDS
	movem.l	d0/a0,-(sp)
	lea	ticks(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f4.w		; test build: fields
	ENDC
	move.l	$dff004,d0
	lsr.l	#8,d0
	and.w	#$1ff,d0
	lea	corv+CV_IRQ(pc),a0
	move.w	d0,(a0)
	movem.l	(sp)+,d0/a0
	rts

; The field wait of the game ($175f0), from its last part. The main loop calls it two
; times in each frame: at the start of a frame and before the screen swap. With three
; screens the game never draws on a screen that is visible, so both do not wait.
; The new swap routine (CorSwap) does the only wait.
CorWait	cmp.l	#$177f0,(sp)
	beq.s	.out
	cmp.l	#$175ce,(sp)
	bne.s	.game
	move.b	corfirst(pc),d0		; the first frame after the start of the program:
	beq.s	.out			; wait as the game does. The frame interrupt then
	move.l	a0,-(sp)		; has read the mouse after the game placed the
	lea	corfirst(pc),a0		; cross hair, and the first step of the game logic
	clr.b	(a0)			; sees that and not an older state
	move.l	(sp)+,a0
.game	move.w	COR_FIELDS,d0		; the wait of the game
.wait	cmp.w	COR_FIELDS,d0
	beq.s	.wait
.out	move.w	COR_FIELDS,$17886
	rts

; The screen swap ($26ad0) with three screens: the screen in the copper list (COR_SHOW,
; the game draws its cross hair line there in the frame interrupt), the draw screen,
; and a spare one. The finished draw screen goes to the copper list and is visible from
; the next field. The spare screen becomes the draw screen: it left the display at the
; swap before, because the routine first waits until that swap took effect. The screen
; that is visible now becomes the spare one.
CorSwap	move.b	corv+CV_HIDE(pc),d0	; stage 2: a step pass shows no frame
	bne.w	CorTextFlush
	move.w	sr,d0
	and.w	#$0700,d0
	cmp.w	#$0300,d0		; frame interrupt off (start of the program): no wait
	blo.s	.wait
	lea	corfirst(pc),a0
	st	(a0)
	bra.s	.now
.wait	bsr.w	WaitFlip
.now	bsr.w	CorTextFlush
	move.w	sr,-(sp)		; as SafeBeam, but then the frame interrupt must
.beam	move.w	(sp),sr			; not run before all is changed: it draws into
	move.w	#$2700,sr		; COR_SHOW and reads $265d6. The beam test is
	move.l	$dff004,d0		; made with the interrupts off, so no field can
	lsr.l	#8,d0			; start (and wait) between it and the swap
	and.w	#$1ff,d0
	cmp.w	#8,d0
	blo.s	.beam
	cmp.w	lastline(pc),d0
	bhi.s	.beam
	lea	flipat(pc),a0
	move.l	ticks(pc),(a0)
	move.l	COR_SHOW,d0
	move.l	COR_DRAW,a0
	move.l	a0,COR_SHOW
	lea	corspare(pc),a1
	move.l	(a1),COR_DRAW
	move.l	d0,(a1)
	lea	$35856,a1		; as the game: the copper list
	moveq	#4,d0
	move.w	#8000,d1
	jsr	$17442
	move.l	COR_DRAW,d0
	add.l	#1000,d0
	move.l	d0,$c0.w		; the address of the 3D window for all draw routines
	move.w	#-1,$265d6		; no cross hair line to remove
	move.w	(sp)+,sr
	IFD	FRAMECOUNT
	addq.l	#1,$f0.w		; test build: frames on the display
	ENDC
	rts

corspare dc.l	0			; the spare screen
corstack dc.l	0			; top of the stack in fast memory
corfirst dc.b	0,0			; not 0: the first frame of the program comes

; The program keeps its stack pointer for the way out ($1734a: move.l sp,$174dc), then
; it calls its main part, which never returns: it leaves through $1736a, which loads
; the kept stack pointer. From here the program gets a stack in fast memory. The stack
; of the game is in chip memory, and the 3D engine keeps the lines of each polygon on
; the stack, so each call and each line of a polygon costs chip memory accesses.
CorStack
	move.l	a0,-(sp)
	lea	8(sp),a0
	move.l	a0,$174dc
	move.l	corstack(pc),a0
	move.l	4(sp),-(a0)		; return address
	move.l	(sp),-(a0)
	move.l	a0,sp
	move.l	(sp)+,a0
	rts

; Clear the draw screen ($26866): color 1 in the 3D window, color 0 above and below it.
; The game does this with 12 blits and waits for each one. Here the blitter clears
; bitplanes 2 and 3 with one blit, and at the same time the CPU clears bitplanes 0
; and 1. The routine returns when both are ready.
CorClear
	movem.l	d0-d7/a0-a6,-(sp)
	bsr.w	BlitWait
	move.l	COR_DRAW,a0
	lea	16000(a0),a0
	IFND	NOBLIT
	move.l	a0,$dff054
	clr.w	$dff066
	move.l	#$01000000,$dff040
	move.w	#400*64+20,$dff058
	ELSE
	lea	16000(a0),a0
	moveq	#0,d6
	move.w	#16000,d7
	bsr.w	FillDown
	ENDC
	moveq	#0,d6
	move.w	#8000+1000,d7		; plane 1, and plane 0 below the window
	bsr.w	FillDown
	moveq	#-1,d6
	move.w	#150*40,d7		; plane 0 in the window
	bsr.w	FillDown
	moveq	#0,d6
	move.w	#1000,d7		; plane 0 above the window
	bsr.w	FillDown
	bsr.w	BlitWait
	movem.l	(sp)+,d0-d7/a0-a6
	rts

; Draw one character ($2b0be): a1 = 6 words of the character, a0 = byte on the screen,
; d1 = shift, d6 = 0: color 10, -1: color 9, -2: color 0, d5 = character, a4 = widths.
; The game writes each row as two bytes in each bitplane, and it draws most characters
; two times: first in color 0 one pixel to the right and one line down (the shadow),
; then in its color. Here the shadow waits until the character itself comes, and both
; are written together, as words at even addresses, or as longs if the row is wider.
; The result is the same: where the shadow is, all bitplanes are cleared, and then the
; character is drawn over that. A shadow that gets no character after it is drawn alone
; (CorTextFlush), at the latest before the screen swap.
CorGlyph
	movem.l	d3-d6/a2,-(sp)
	lea	corfont(pc),a2
	add.l	(a2),a1			; the character in the copy of the font
	lea	corpend(pc),a2
	cmp.l	#-2,d6
	bne.s	.face
	bsr.w	CorTextFlush		; (never needed, as the game calls)
	move.l	a1,(a2)
	move.l	a0,4(a2)
	move.w	d1,8(a2)
	bra.s	.end
.face	move.l	#8000,d7		; d6/d7 = the bitplane that is set / cleared, the
	tst.l	d6			; other two are 24000 (set) and 16000 (cleared)
	bmi.s	.col9
	moveq	#0,d6
	exg	d6,d7
	bra.s	.col
.col9	moveq	#0,d6
.col	cmp.l	(a2),a1			; is the waiting shadow the one of this character?
	bne.s	.alone
	move.l	a0,d0
	moveq	#40,d2
	add.l	d2,d0
	move.w	d1,d2
	addq.w	#1,d2
	cmp.w	#8,d2
	bne.s	.same
	moveq	#0,d2
	addq.l	#1,d0
.same	cmp.l	4(a2),d0
	bne.s	.alone
	cmp.w	8(a2),d2
	bne.s	.alone
	clr.l	(a2)
	bsr.s	GlyphEven
	sub.l	a2,a2			; a2 = the row before
	moveq	#6,d5
.both	moveq	#0,d2
	tst.w	d5
	beq.s	.last
	move.w	(a1)+,d2
.last	move.w	a2,d3
	move.w	d2,a2
	swap	d2
	lsr.l	d1,d2			; d2 = the character in this row
	swap	d3
	clr.w	d3
	lsr.l	d1,d3
	lsr.l	#1,d3			; d3 = the shadow in this row
	bsr.s	GlyphRow
	dbf	d5,.both
	bra.s	.end
.alone	bsr.w	CorTextFlush
	bsr.s	GlyphEven
	moveq	#5,d5
.only	moveq	#0,d2
	move.w	(a1)+,d2
	swap	d2
	lsr.l	d1,d2
	moveq	#0,d3
	bsr.s	GlyphRow
	dbf	d5,.only
.end	movem.l	(sp)+,d3-d6/a2
	add.w	d5,d5
	move.w	(a4,d5.w),d5
	add.w	d5,$2b186
	rts

; a0 = byte, d1 = shift. Returns a0 = even address, d1 = shift from there.
GlyphEven
	move.l	a0,d0
	btst	#0,d0
	beq.s	.rts
	subq.l	#1,a0
	addq.w	#8,d1
.rts	rts

; One row. a0 = even address in bitplane 0, d2 = pixels to draw, d3 = pixels to clear
; (32 bits, the left pixel is bit 31), d6/d7 = the bitplane that is set / cleared.
; Returns a0 = the next row. Changes d0, d2, d4.
GlyphRow
	move.l	d2,d4
	or.l	d3,d4
	beq.s	.next
	not.l	d4
	move.w	d4,d0
	addq.w	#1,d0
	bne.s	.long
	swap	d4
	swap	d2
	and.w	d4,(a0,d7.l)
	and.w	d4,16000(a0)
	move.w	(a0,d6.l),d0
	and.w	d4,d0
	or.w	d2,d0
	move.w	d0,(a0,d6.l)
	move.w	24000(a0),d0
	and.w	d4,d0
	or.w	d2,d0
	move.w	d0,24000(a0)
.next	lea	40(a0),a0
	rts
.long	and.l	d4,(a0,d7.l)
	and.l	d4,16000(a0)
	move.l	(a0,d6.l),d0
	and.l	d4,d0
	or.l	d2,d0
	move.l	d0,(a0,d6.l)
	move.l	24000(a0),d0
	and.l	d4,d0
	or.l	d2,d0
	move.l	d0,24000(a0)
	lea	40(a0),a0
	rts

; Draw the shadow that waits, if there is one.
CorTextFlush
	movem.l	d0-d7/a0-a2,-(sp)
	lea	corpend(pc),a2
	move.l	(a2),d0
	beq.s	.rts
	move.l	d0,a1
	clr.l	(a2)
	move.l	4(a2),a0
	move.w	8(a2),d1
	bsr.s	GlyphEven
	moveq	#0,d6
	move.l	#8000,d7
	moveq	#5,d5
.row	moveq	#0,d3
	move.w	(a1)+,d3
	swap	d3
	lsr.l	d1,d3
	moveq	#0,d2
	bsr.s	GlyphRow
	dbf	d5,.row
.rts	movem.l	(sp)+,d0-d7/a0-a2
	rts

corfont	dc.l	0			; copy of the font - font of the game ($2b2c2)
corpend	dc.l	0,0			; the shadow that waits: character (0 = none), byte
	dc.w	0			; on the screen, shift
	CNOP	0,4

;---------------------------------------------------------------------------
; Stage 2: a fixed game speed, and frames between the steps.
;
; The main loop of the game ($175ca) does one step of the game logic and draws one
; frame in each pass: the walk of the player ($26138, it multiplies with the fields
; of the last frame, COR_FIELDS), then the frame routine $17636, which mixes logic
; and drawing: the collision and the doors of the level run inside the object list
; ($275c8), the enemies move and are put in the list in one loop ($29140), and the
; hit test of the shots reads the pixels that the 3D engine draws under the cross
; hair (the draw hook $294aa, and $26ffe after the frame).
;
; So a step pass runs the frame routine of the game as it is, with the true state,
; but its frame is not shown (CorSwap does not swap): the logic reads the pixels of
; a frame of its own state, as in the game. A step is due each COR_STEP fields, and the
; walk gets COR_FIELDS = COR_STEP. While the step runs, the slave records each call of
; the animation routine $17ad0 (enemies and the gun of the player: object, animation
; node before the call, position, angles), the grenade, the lock box and the 2D
; effect lists before they are drawn.
;
; A draw pass (CorDraw) draws the frame of the last step again, without logic: the
; level objects without the collision and door routines (CorBox), the recorded
; calls of $17ad0 with the animation node from before the step (so the same node is
; drawn), the 3D engine with a draw hook that only draws (CorHit), the lock box and
; the effects from their recorded state, and the texts. The camera (player
; position) and each recorded object are placed between the last two steps, in
; proportion to the time at which the display shows the frame. Then all values are
; put back. The turn of the player stays as it is: the frame interrupt does it in
; each field.

CLINES	= 313			; lines of a PAL field
CMAXREC	= 80			; recorded calls of $17ad0 in one step
CRECSZ	= 40			; bytes for each: 0 object, 4 a0, 8 node, 12 a3, 16 a4,
				; 20 angles (28,30,32), 26 lock state (46), 28 x, 32 y, 36 z
CRSTSZ	= 44			; restore entry: object, then its bytes 8-47
	IFND	CJUMP
CJUMP	= $200			; a larger move in one step is not interpolated
	ENDC
CTURN	= $2000			; a larger turn in one step is not interpolated
CMAXSKIP = 3			; steps in a row without a drawn frame

COR_GUN	= $2610a		; the object of the gun of the player
COR_GREN = $29f42		; the object of the grenade

	RSRESET
CV_REC	rs.b	1		; record the calls of this step
CV_DRAW	rs.b	1		; a draw pass runs
CV_HIDE	rs.b	1		; the step pass shows no frame
CV_IN	rs.b	1		; a step pass runs
CV_FRESH rs.b	1		; no interpolation from the step before
CV_FORCE rs.b	1		; a step is due at once
CV_SLOW	rs.b	1		; a step takes more than COR_STEP fields
CV_OVER	rs.b	1		; more calls than the table holds
CV_GREN	rs.b	1		; the grenade was drawn in the last step
CV_GRENP rs.b	1		; ... in the step before
CV_LOCK	rs.b	1		; the lock box was drawn in the last step
CV_ON	rs.b	1		; stage 2 is active
CV_OK	rs.b	1		; the known code for stage 2
CV_PAD	rs.b	1
CV_FX	rs.b	4		; the effect lists are recorded
CV_FXJ	rs.l	4		; the old targets of the jsr to the effect routines
CV_NCUR	rs.w	1		; calls recorded in the last step
CV_NPRV	rs.w	1		; ... in the step before
CV_IRQ	rs.w	1		; beam line of the last frame interrupt
CV_DUR	rs.w	1		; lines of a draw pass (mean)
CV_K	rs.w	1		; the blend of this frame: 0 = the step before, 256 = the last step
CV_LKZ	rs.w	1		; lock box: zoom ($29984) and state of the enemy (46, 66)
CV_LK46	rs.w	1
CV_LK66	rs.w	1
CV_LAST	rs.l	1		; ticks of the last step
CV_STEP	rs.l	1		; fields of a step in this scenario (COR_STEP1/2)
CV_STLN	rs.l	1		; ... in lines
CV_CUR	rs.l	1		; recorded calls of the last step
CV_PRV	rs.l	1		; ... of the step before
CV_RSTB	rs.l	1		; restore stack: base and pointer
CV_RST	rs.l	1
CV_T0	rs.l	1		; time of the start of a pass
CV_POS	rs.l	3		; player position after the last step
CV_POSP	rs.l	3		; ... after the step before
CV_BPOS	rs.l	3		; the position for the camera in a draw pass
CV_GPOS	rs.l	3		; grenade position of the last step
CV_GPOSP rs.l	3		; ... of the step before
CV_LKA1	rs.l	1		; lock box: the object
CV_E84	rs.l	1		; the engine: the two object lists, the render routine
CV_E88	rs.l	1
CV_WALK	rs.l	1		; the walk routine ($26138)
CV_HITC	rs.l	1		; addresses in the code that runs: $294b0, $29546, $2953a,
CV_HITT	rs.l	1		; $2975c
CV_HITE	rs.l	1
CV_LOCKC rs.l	1
CV_GRENJ rs.l	1		; the old target of the jsr that the slave changed
CV_FX1	rs.b	98		; recorded effect lists: $29a4a-$29aab, $29c4a-$29cab,
CV_FX2	rs.b	98		; $29ee6-$29ee9, $2a10a-$2a10d
CV_FX3	rs.b	4
CV_FX4	rs.b	4
CV_TMP	rs.b	100
CV_LOG	rs.l	1		; test build BLENDLOG: buffer
CV_SP	rs.l	1		; stack pointer at the top of the main loop
CV_LOGP	rs.l	1		; test build BLENDLOG: entry of this frame
CV_DBG	rs.w	1		; debug: progress
CV_NSTEP rs.w	1		; steps since the start of the program
CV_TWALK rs.w	1		; test build TAPE: the input of this step
CV_TFIRE rs.w	1
CV_TX	rs.w	1
CV_TY	rs.w	1
CV_SIZE	rs.b	0

CPOOL	= 2*CMAXREC*CRECSZ+(CMAXREC+4)*CRSTSZ

; The code that stage 2 changes or relies on: address, word.
CorCheck2
	dc.l	$175ca
	dc.w	$6100
	dc.l	$175d8
	dc.w	$4a39
	dc.l	$17ad0
	dc.w	$4850
	dc.l	$17ad2
	dc.w	$2c4b
	dc.l	$17ad4
	dc.w	$264a
	dc.l	$176c4
	dc.w	$4279
	dc.l	$17754
	dc.w	$33fc
	dc.l	$177ce
	dc.w	$33f9
	dc.l	$280b4
	dc.w	$2668
	dc.l	$280b8
	dc.w	$4ed3
	dc.l	$2777e
	dc.w	$4eb9
	dc.l	$277b4
	dc.w	$4eb9
	dc.l	$277b8
	dc.w	$6baa
	dc.l	$27782
	dc.w	$6baa
	dc.l	$294aa
	dc.w	$23c9
	dc.l	$29752
	dc.w	$48e7
	dc.l	$29756
	dc.w	$23c9
	dc.l	$29d86
	dc.w	$4eb9
	dc.l	$29d88
	dc.w	$0002
	dc.l	$29d8a
	dc.w	$6dac
	dc.l	$17736
	dc.w	$4eb9
	dc.l	$17742
	dc.w	$4eb9
	dc.l	$17748
	dc.w	$4eb9
	dc.l	$1774e
	dc.w	$4eb9
	dc.l	$176a2
	dc.w	$42b9
	dc.l	$176a8
	dc.w	$42b9
	dc.l	$176e6
	dc.w	$4eb9
	dc.l	0

; Before the patches of stage 1: is this the known code for stage 2? Sets CV_OK.
CorKnown
	movem.l	d0/a0-a1/a5,-(sp)
	lea	corv(pc),a5
	move.w	#CV_SIZE-1,d0
.clr	clr.b	(a5,d0.w)
	dbf	d0,.clr
	lea	CorCheck2(pc),a0
.chk	move.l	(a0)+,d0
	beq.s	.ok
	move.l	d0,a1
	move.w	(a0)+,d0
	cmp.w	(a1),d0
	beq.s	.chk
	bra.s	.rts
.ok	st	CV_OK(a5)
.rts	movem.l	(sp)+,d0/a0-a1/a5
	rts

; After the patches of stage 1. Called from Corridor.
CorStage2
	lea	corv(pc),a5
	tst.b	CV_OK(a5)
	beq.w	.rts
	move.l	pool(pc),d0		; tables in fast memory
	addq.l	#3,d0
	and.w	#$fffc,d0
	move.l	d0,CV_CUR(a5)
	add.l	#CMAXREC*CRECSZ,d0
	move.l	d0,CV_PRV(a5)
	add.l	#CMAXREC*CRECSZ,d0
	move.l	d0,CV_RSTB(a5)
	move.l	d0,CV_RST(a5)
	add.l	#(CMAXREC+4)*CRSTSZ,d0
	IFD	BLENDLOG
	move.l	d0,CV_LOG(a5)
	add.l	#BLENDLOG*16,d0
	clr.l	$e0.w
	ENDC
	move.l	expmem(pc),d1
	add.l	#FASTSIZE,d1
	cmp.l	d1,d0
	bhi.w	.rts			; no room: stage 1 only
	lea	pool(pc),a0
	move.l	d0,(a0)
	st	CV_ON(a5)
	st	CV_FRESH(a5)
	st	CV_FORCE(a5)
	move.w	#CLINES,CV_DUR(a5)
	move.l	$176a4,CV_E84(a5)	; the engine in fast memory
	move.l	$176aa,CV_E88(a5)
	move.l	$175d0,CV_WALK(a5)	; the walk (its copy in fast memory)
	lea	$29140,a1		; addresses in the copy of $29140-$2aa8e
	lea	$294b0,a0
	bsr.w	CorShd
	move.l	a0,CV_HITC(a5)
	lea	$29546,a0
	bsr.w	CorShd
	move.l	a0,CV_HITT(a5)
	lea	$2953a,a0
	bsr.w	CorShd
	move.l	a0,CV_HITE(a5)
	lea	$2975c,a0
	bsr.w	CorShd
	move.l	a0,CV_LOCKC(a5)
	lea	$294aa,a0		; the draw hook of the enemies
	bsr.w	CorShd
	move.w	#$4ef9,(a0)+
	lea	CorHit(pc),a2
	move.l	a2,(a0)
	lea	$29752,a0		; the lock box
	bsr.w	CorShd
	move.w	#$4ef9,(a0)+
	lea	CorLock(pc),a2
	move.l	a2,(a0)
	lea	$29d86,a0		; the grenade: jsr $26dac
	bsr.w	CorShd
	lea	CorGren(pc),a1
	lea	CV_GRENJ(a5),a2
	bsr.w	CorJsr
	lea	.fx(pc),a3		; the effect lists in the frame routine
	lea	CV_FXJ(a5),a2
	moveq	#4-1,d1
.fxh	move.l	(a3)+,a0
	move.w	(a3)+,d0
	lea	-2(a3,d0.w),a1
	bsr.w	CorJsr
	addq.l	#4,a2
	dbf	d1,.fxh
	IFD	TAPE
	lea	$261e2,a0		; test build: no input in the frame interrupt
	move.w	#$4ef9,(a0)+
	lea	CorTapeIn(pc),a1
	move.l	a1,(a0)
	ENDC
	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)
.rts	rts

.fx	dc.l	$17736
	dc.w	CorFx1-*
	dc.l	$17742
	dc.w	CorFx2-*
	dc.l	$17748
	dc.w	CorFx3-*
	dc.l	$1774e
	dc.w	CorFx4-*

.pl	PL_START
	PL_P	$175ca,CorLoop		; the main loop
	PL_P	$17ad0,CorAnim		; the animation routine: record each call
	PL_S	$176c4,6		; clr.w $17950: at the end of a step (CorStep)
	PL_P	$280b4,CorBox		; collision and doors of the level
	PL_PS	$2777e,CorCam		; the camera
	PL_PS	$277b4,CorCam
	PL_P	$17754,CorTxt		; the texts: not in a step without a frame
	PL_END

; a0 = address in the part $29140-$2aa8e (a1 = its start): a0 = where the code
; runs (the copy in fast memory, if Shadow made one).
CorShd	cmp.w	#$4ef9,(a1)
	bne.s	.rts
	move.l	2(a1),d0
	sub.l	a1,d0
	add.l	d0,a0
.rts	rts

; a0 = a jsr abs.l: its target to (a2), then the target is a1.
CorJsr	move.l	2(a0),(a2)
	move.l	a1,2(a0)
	rts

; d0 = the time now in lines: ticks * CLINES + lines since the frame interrupt.
CorTNow	movem.l	d1-d2,-(sp)
	bsr.s	CorBeam
	move.l	d2,d0
	lsl.l	#3,d2
	add.l	d2,d0
	add.l	d2,d2
	add.l	d2,d0
	add.l	d2,d2
	add.l	d2,d0
	lsl.l	#3,d2
	add.l	d2,d0			; 313 = 1 + 8 + 16 + 32 + 256
	add.l	d1,d0
	movem.l	(sp)+,d1-d2
	rts

; d1 = lines since the frame interrupt, d2 = ticks at that moment.
CorBeam
.again	move.l	ticks(pc),d2
	move.l	$dff004,d1
	cmp.l	ticks(pc),d2
	bne.s	.again
	lsr.l	#8,d1
	and.l	#$1ff,d1
	sub.w	corv+CV_IRQ(pc),d1
	bpl.s	.p
	add.w	#CLINES,d1
	bpl.s	.p
	moveq	#0,d1
.p	rts

; d0 = lines of work until a screen swap. Returns d0 = the ticks value of the field in
; which the display shows the frame of that swap (the next field after the swap).
CorShow	movem.l	d1-d3,-(sp)
	bsr.s	CorBeam
	add.l	d1,d0
	addq.l	#1,d2
	moveq	#16-1,d3
.n	cmp.l	#CLINES,d0
	blo.s	.d
	sub.l	#CLINES,d0
	addq.l	#1,d2
	dbf	d3,.n
.d	move.l	d2,d0
	movem.l	(sp)+,d1-d3
	rts

; The main loop of the game ($175ca), replaced. Each pass does a step pass, if a step
; is due, and then a draw pass. At most CMAXSKIP steps come in a row without a frame
; (catch-up), and a machine that is later than 4 steps continues from now.
CorLoop	lea	corv(pc),a5
	tst.b	CV_IN(a5)
	beq.s	.in
	move.l	CV_SP(a5),sp		; (the frame routine left values on the stack)
	sf	CV_IN(a5)		; the last step left the frame routine: the lift
	sf	CV_REC(a5)		; changed the floor ($8e35a: jmp $175b6)
	sf	CV_HIDE(a5)
	st	CV_FRESH(a5)
	st	CV_FORCE(a5)
.in	move.l	sp,CV_SP(a5)
	lea	corfirst(pc),a0
	tst.b	(a0)
	beq.s	.go
	clr.b	(a0)			; the first frame of the program: wait for a field
	move.l	ticks(pc),d0		; as the game does (see CorWait)
.w1	cmp.l	ticks(pc),d0
	beq.s	.w1
	st	CV_FRESH(a5)
	st	CV_FORCE(a5)
.go	moveq	#COR_STEP1,d0		; the step of the scenario: by its level file
	cmp.l	#COR_LEVEL2,$8dde8
	bne.s	.s1
	moveq	#COR_STEP2,d0
.s1	move.l	d0,CV_STEP(a5)
	mulu	#CLINES,d0
	move.l	d0,CV_STLN(a5)
	IFD	ALLSTEP
	bra.w	.shown			; test build: a step in each pass
	ENDC
	tst.b	CV_SLOW(a5)
	bne.w	.shown
	tst.b	CV_FORCE(a5)
	bne.s	.step
	moveq	#0,d0			; the frame of a draw pass now: is it after the
	move.w	CV_DUR(a5),d0		; time of the next step?
	bsr.s	CorShow
	sub.l	CV_LAST(a5),d0
	cmp.l	CV_STEP(a5),d0
	ble.s	.draw
.step	moveq	#0,d6			; steps in a row
.next	move.l	ticks(pc),d0
	move.l	d0,d1
	sub.l	CV_LAST(a5),d1
	tst.b	CV_FORCE(a5)
	bne.s	.rebase
	move.l	CV_STEP(a5),d0
	lsl.l	#2,d0
	cmp.l	d0,d1
	bgt.s	.rebase
	move.l	CV_LAST(a5),d0		; the step is due COR_STEP fields after the last one
	add.l	CV_STEP(a5),d0
	bra.s	.set
.rebase	st	CV_FRESH(a5)		; after a pause: from now, no interpolation
.set	move.l	d0,CV_LAST(a5)
	sf	CV_FORCE(a5)
	st	CV_HIDE(a5)
	move.w	d6,-(sp)
	move.l	CV_STEP(a5),d0
	bsr.w	CorStep
	move.w	(sp)+,d6
	lea	corv(pc),a5
	sf	CV_HIDE(a5)
	tst.b	CV_SLOW(a5)
	bne.s	.draw
	addq.w	#1,d6
	cmp.w	#CMAXSKIP,d6
	bhs.s	.draw
	moveq	#0,d0			; catch-up: the next step is due already
	move.w	CV_DUR(a5),d0
	bsr.w	CorShow
	sub.l	CV_LAST(a5),d0
	cmp.l	CV_STEP(a5),d0
	bgt.s	.next
.draw	bsr.w	CorDraw
	jmp	$175d8			; the rest of the main loop of the game

; A step with its own frame, as in the game: a machine that is slower than the step
; rate. The walk gets the fields since the last step, as in the game.
.shown	move.l	ticks(pc),d0
	move.l	d0,d1
	sub.l	CV_LAST(a5),d1
	move.l	d0,CV_LAST(a5)
	st	CV_FRESH(a5)
	sf	CV_HIDE(a5)
	IFD	ALLSTEP
	move.l	CV_STEP(a5),d0
	ELSE
	moveq	#50,d0
	cmp.l	d0,d1
	bhi.s	.sd
	move.l	d1,d0
	bne.s	.sd
	moveq	#1,d0
.sd
	ENDC
	bsr.s	CorStep
	jmp	$175d8

; One step: the walk with d0 = fields, and the frame routine of the game. The step
; records what it draws (CV_REC). The frame is shown only if CV_HIDE is 0.
CorStep	lea	corv(pc),a5
	move.w	d0,-(sp)
	bsr.w	CorTNow
	move.l	d0,CV_T0(a5)
	move.l	CV_CUR(a5),d0		; the last step becomes the step before
	move.l	CV_PRV(a5),CV_CUR(a5)
	move.l	d0,CV_PRV(a5)
	move.w	CV_NCUR(a5),CV_NPRV(a5)
	clr.w	CV_NCUR(a5)
	sf	CV_OVER(a5)
	move.b	CV_GREN(a5),CV_GRENP(a5)
	sf	CV_GREN(a5)
	movem.l	CV_GPOS(a5),d0-d2
	movem.l	d0-d2,CV_GPOSP(a5)
	sf	CV_LOCK(a5)
	clr.l	CV_FX(a5)
	IFD	FREEZE
	bsr.w	CorFreeze
	ENDC
	addq.w	#1,CV_NSTEP(a5)
	IFD	TAPE
	bsr.w	CorTape
	ENDC
	st	CV_IN(a5)
	st	CV_REC(a5)
	move.w	(sp)+,d0
	move.l	CV_WALK(a5),a0
	move.w	sr,-(sp)		; the frame interrupt adds to COR_FIELDS
	or.w	#$0700,sr
	move.w	d0,COR_FIELDS
	jsr	(a0)
	move.w	(sp)+,sr
	jsr	$17636			; the frame routine of the game
	lea	corv(pc),a5
	sf	CV_REC(a5)
	sf	CV_IN(a5)
	clr.w	$17950			; fire was pressed (the frame interrupt sets it). The
					; game clears it at $176c4, before the logic reads it,
					; so it saw the fields of its frame. Here a step is
					; shorter than COR_STEP fields: clear it after the step.
	movem.l	CV_POS(a5),d0-d2	; the player position
	movem.l	d0-d2,CV_POSP(a5)
	movem.l	$26eec,d0-d2		; x, y, z
	movem.l	d0-d2,CV_POS(a5)
	tst.b	CV_FRESH(a5)
	beq.s	.old
	sf	CV_FRESH(a5)		; no interpolation from the step before
	clr.w	CV_NPRV(a5)
	sf	CV_GRENP(a5)
	movem.l	d0-d2,CV_POSP(a5)
.old	bsr.w	CorTNow			; a slow machine: show the steps
	sub.l	CV_T0(a5),d0
	cmp.l	CV_STLN(a5),d0
	blo.s	.fast
	st	CV_SLOW(a5)
	bra.s	.cnt
.fast	move.l	CV_STLN(a5),d1
	sub.l	#2*CLINES,d1
	cmp.l	d1,d0
	bhs.s	.cnt
	sf	CV_SLOW(a5)
.cnt
	IFD	FRAMECOUNT
	addq.l	#1,$f8.w		; test build: steps
	ENDC
	IFD	BLENDLOG
	bsr.w	CorLogStep
	ENDC
	rts

; The animation routine of the game ($17ad0): a0 = animation data, a1 = object, a2 =
; node, a3 = state words, a4 = shapes. It goes to the next node and puts the object
; (or its parts) in the list of the 3D engine. Returns a2 = the new node.
CorAnim	movem.l	d0/a5,-(sp)
	lea	corv(pc),a5
	tst.b	CV_REC(a5)
	beq.s	.go
	move.w	CV_NCUR(a5),d0
	cmp.w	#CMAXREC,d0
	bhs.s	.full
	addq.w	#1,CV_NCUR(a5)
	mulu	#CRECSZ,d0
	move.l	CV_CUR(a5),a5
	add.l	d0,a5
	move.l	a1,(a5)+
	move.l	a0,(a5)+
	move.l	a2,(a5)+
	move.l	a3,(a5)+
	move.l	a4,(a5)+
	move.w	28(a1),(a5)+
	move.w	30(a1),(a5)+
	move.w	32(a1),(a5)+
	move.w	46(a1),(a5)+
	move.l	34(a1),(a5)+
	move.l	38(a1),(a5)+
	move.l	42(a1),(a5)+
	bra.s	.go
.full	st	CV_OVER(a5)
.go	movem.l	(sp)+,d0/a5
CorAnimRaw
	pea	(a0)			; the instructions that the patch replaced
	movea.l	a3,a6
	movea.l	a2,a3
	jmp	$17ad6

; The grenade ($29d86: jsr $26dac, a1 = the grenade).
CorGren	move.l	a5,-(sp)
	lea	corv(pc),a5
	tst.b	CV_REC(a5)
	beq.s	.go
	st	CV_GREN(a5)
	move.l	34(a1),CV_GPOS(a5)
	move.l	38(a1),CV_GPOS+4(a5)
	move.l	42(a1),CV_GPOS+8(a5)
.go	move.l	CV_GRENJ(a5),-(sp)
	move.l	4(sp),a5
	move.l	(sp)+,(sp)
	rts

; The lock box around the enemy under the cross hair ($29752, a1 = the enemy). Its
; first instructions are replaced by a jump here.
CorLock	movem.l	d0/a5,-(sp)
	lea	corv(pc),a5
	tst.b	CV_REC(a5)
	beq.s	.go
	st	CV_LOCK(a5)
	move.l	a1,CV_LKA1(a5)
	move.w	66(a1),CV_LK66(a5)
	moveq	#0,d0			; another enemy than before: the game starts
	cmp.l	$2998e,a1		; with zoom 0 and state 0
	bne.s	.new
	move.w	$29984,d0
	move.w	d0,CV_LKZ(a5)
	move.w	46(a1),CV_LK46(a5)
	bra.s	.go
.new	move.w	d0,CV_LKZ(a5)
	move.w	d0,CV_LK46(a5)
.go	movem.l	(sp)+,d0/a5
CorLockRaw
	movem.l	d0-a6,-(sp)
	move.l	a1,$29980
	move.l	corv+CV_LOCKC(pc),-(sp)
	rts

; The effect lists in the frame routine: record them before the game draws them.
CorFx1	subq.l	#4,sp			; for the address of the routine of the game
	movem.l	d0-d1/a0-a2,-(sp)
	lea	$29a4a,a0		; index and 8 effects of 12 bytes
	moveq	#98/2-1,d0
	moveq	#0,d1
	bra.s	CorFxRec
CorFx2	subq.l	#4,sp
	movem.l	d0-d1/a0-a2,-(sp)
	lea	$29c4a,a0
	moveq	#98/2-1,d0
	moveq	#1,d1
	bra.s	CorFxRec
CorFx3	subq.l	#4,sp
	movem.l	d0-d1/a0-a2,-(sp)
	lea	$29ee6,a0		; the explosion of the grenade, drawn once
	moveq	#2-1,d0
	moveq	#2,d1
	bra.s	CorFxRec
CorFx4	subq.l	#4,sp
	movem.l	d0-d1/a0-a2,-(sp)
	lea	$2a10a,a0		; end of the list of hits, the routine empties it
	moveq	#2-1,d0
	moveq	#3,d1
; a0 = list, d0 = words - 1, d1 = number of the list
CorFxRec
	lea	corv(pc),a2
	tst.b	CV_REC(a2)
	beq.s	.go
	st	CV_FX(a2,d1.w)
	move.w	d1,a1
	add.w	a1,a1
	move.w	CorFxArea(pc,a1.w),a1
	add.l	a2,a1
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
.go	add.w	d1,d1
	add.w	d1,d1
	move.l	CV_FXJ(a2,d1.w),20(sp)
	movem.l	(sp)+,d0-d1/a0-a2
	rts
CorFxArea
	dc.w	CV_FX1,CV_FX2,CV_FX3,CV_FX4
CorFxAdr
	dc.l	$29a4a,$29c4a,$29ee6,$2a10a
CorFxLen
	dc.w	98/2-1,98/2-1,2-1,2-1

; The areas of the level ($28064, in the object list $275c8): when the player is in
; the area of an entry, the game jumps to the routine of the entry ($280b4). These
; are the collision with a wall ($280ce), the doors and the lift (routines of the
; level file), the change to another place ($27654, $276ee), and the routines that
; draw the place ($2777e, $277b4, they return from $275c8). A draw pass runs only the
; last two kinds.
CorBox	movea.l	8(a0),a3		; the instruction that the patch replaced
	move.l	d2,-(sp)
	move.b	corv+CV_DRAW(pc),d2
	beq.s	.go
	cmp.l	#$2777e,a3
	beq.s	.go
	cmp.l	#$277b4,a3
	beq.s	.go
	cmp.l	#$27654,a3
	beq.s	.go
	cmp.l	#$276ee,a3
	beq.s	.go
	move.l	(sp)+,d2
	jmp	$280ba			; the next entry
.go	move.l	(sp)+,d2
	jmp	(a3)

; The texts at the end of the frame routine ($17754-$177c6) only draw (the text
; system advances in the frame interrupt; $25e58 starts the end of the round when
; the efficiency is 0, and the draw pass after the step does that as well).
CorTxt	move.l	d0,-(sp)
	move.b	corv+CV_HIDE(pc),d0
	bne.s	.skip
	move.l	(sp)+,d0
	move.w	#0,$2b186		; the instruction that the patch replaced
	jmp	$1775c
.skip	move.l	(sp)+,d0
	jmp	$177ce

; The camera ($26baa, called from $2777e and $277b4) takes the player position. In a
; draw pass it gets the position between the steps.
CorCam	move.b	corv+CV_DRAW(pc),d0
	bne.s	.draw
	jmp	$26baa
.draw	movem.l	d0-d2/a0,-(sp)
	lea	$26eec,a0
	movem.l	(a0),d0-d2
	move.l	corv+CV_BPOS(pc),(a0)+
	move.l	corv+CV_BPOS+4(pc),(a0)+
	move.l	corv+CV_BPOS+8(pc),(a0)
	jsr	$26baa
	movem.l	d0-d2,$26eec
	movem.l	(sp)+,d0-d2/a0
	rts

; The draw hook of the enemies ($294aa, a1 = the enemy), called by the 3D engine. In a
; step it tests if the enemy covers the pixel under the cross hair (the hit test).
; In a draw pass it only draws the enemy and its muzzle flash.
CorHit	move.l	a1,$2957e		; the instruction that the patch replaced
	move.b	corv+CV_DRAW(pc),d0
	IFD	DT2
	moveq	#0,d0
	ENDC
	bne.s	.draw
	move.l	corv+CV_HITC(pc),-(sp)	; $294b0
	rts
.draw	movem.w	$29586,d0-d1		; the registers as in the game
	move.l	$c0.w,a2
	move.w	46(a1),d0
	add.w	d0,d0
	add.w	d0,d0
	move.l	corv+CV_HITT(pc),a0	; $29546: draw (plain or flashing)
	jsr	(a0,d0.w)
	move.l	corv+CV_HITE(pc),-(sp)	; $2953a: the muzzle flash, rts
	rts

; d0 = prev, d1 = cur, d7 = blend (0-256): d0 = prev + (cur - prev) * blend / 256.
; The difference must be less than 32768.
CorMix	sub.l	d0,d1
	muls	d7,d1
	asr.l	#8,d1
	add.l	d1,d0
	rts

; a3 = position x, y, z of the step before, a2 = of the last step, d7 = blend, a6 =
; where to write the result. A jump is not interpolated: then d3 = -1, else 0.
; Changes d0-d3.
CorBl3	movem.l	a2-a3/a6,-(sp)
	moveq	#0,d3
	moveq	#3-1,d2
.j	move.l	(a2)+,d0
	sub.l	(a3)+,d0
	bpl.s	.jp
	neg.l	d0
.jp	cmp.l	#CJUMP,d0
	bhi.s	.jump
	dbf	d2,.j
	movem.l	(sp),a2-a3
	bra.s	.mix
.jump	movem.l	(sp),a2-a3
	move.l	a2,a3
	moveq	#-1,d3
.mix	moveq	#3-1,d2
.p	move.l	(a3)+,d0
	move.l	(a2)+,d1
	bsr.s	CorMix
	move.l	d0,(a6)+
	dbf	d2,.p
	movem.l	(sp)+,a2-a3/a6
	rts

; a1 = object: keep its bytes 8-47 on the restore stack (CorUndo).
CorKeep	move.l	CV_RST(a5),a0
	move.l	a1,(a0)+
	lea	8(a1),a2
	moveq	#10-1,d0
.k	move.l	(a2)+,(a0)+
	dbf	d0,.k
	move.l	a0,CV_RST(a5)
	rts

; Put back the objects of the restore stack, the last one first.
CorUndo	move.l	CV_RST(a5),a0
	move.l	CV_RSTB(a5),a2
.l	cmp.l	a2,a0
	bls.s	.d
	lea	-CRSTSZ(a0),a0
	move.l	(a0),a1
	lea	8(a1),a1
	lea	4(a0),a3
	moveq	#10-1,d0
.c	move.l	(a3)+,(a1)+
	dbf	d0,.c
	bra.s	.l
.d	move.l	a2,CV_RST(a5)
	rts

; Draw the recorded calls of $17ad0 again. d0 = 0: all except the gun, 1: the gun.
CorPlay	move.w	CV_NCUR(a5),d6
	beq.s	.rts
	move.l	CV_CUR(a5),a4
	subq.w	#1,d6
.l	moveq	#0,d1
	cmp.l	#COR_GUN,(a4)
	bne.s	.ng
	moveq	#1,d1
.ng	cmp.w	d0,d1
	bne.s	.s
	movem.l	d0/d6/a4-a5,-(sp)
	bsr.s	CorOne
	movem.l	(sp)+,d0/d6/a4-a5
.s	lea	CRECSZ(a4),a4
	dbf	d6,.l
.rts	rts

; a4 = a recorded call. The object gets the angles and the position between the
; step before and the last step, its lock state of the last step, and $17ad0 runs
; with the animation node from before the step, so it draws the same node again.
CorOne	move.l	(a4),a1
	bsr.s	CorKeep
	move.l	a4,a3			; the same object in the step before
	move.w	CV_NPRV(a5),d0
	beq.s	.mix
	move.l	CV_PRV(a5),a2
	subq.w	#1,d0
.f	cmp.l	(a2),a1
	beq.s	.found
	lea	CRECSZ(a2),a2
	dbf	d0,.f
	bra.s	.mix
.found	move.l	a2,a3
.mix	move.w	CV_K(a5),d7
	lea	28(a3),a3		; the position
	lea	28(a4),a2
	lea	34(a1),a6
	bsr.s	CorBl3
	lea	-8(a3),a0		; the angles, 16 bits
	tst.w	d3
	beq.s	.ang
	lea	20(a4),a0		; a jump: no interpolation
.ang	lea	20(a4),a2
	lea	28(a1),a6
	moveq	#3-1,d2
.a	move.w	(a0)+,d0
	move.w	(a2)+,d1
	sub.w	d0,d1
	move.w	d1,d3
	bpl.s	.ap
	neg.w	d3
.ap	cmp.w	#CTURN,d3
	bls.s	.am
	add.w	d1,d0			; a large turn: the new angle
	bra.s	.aw
.am	muls	d7,d1
	asr.l	#8,d1
	add.w	d1,d0
.aw	move.w	d0,(a6)+
	dbf	d2,.a
	IFD	BLENDLOG
	bsr.w	CorLogObj
	ENDC
	move.w	26(a4),46(a1)		; plain or flashing
	move.l	4(a4),a0		; the call
	move.l	(a0),-(sp)
	move.l	a0,-(sp)
	move.l	8(a4),a2
	move.l	12(a4),a3
	move.l	16(a4),a4
	bsr.w	CorAnimRaw
	move.l	(sp)+,a0
	move.l	(sp)+,(a0)		; $17ad0 keeps the node there
	rts

; Draw the grenade of the last step again, between the two steps.
CorGrenPlay
	tst.b	CV_GREN(a5)
	beq.s	.rts
	lea	COR_GREN,a1
	bsr.s	CorKeep
	move.w	CV_K(a5),d7
	lea	CV_GPOS(a5),a2
	lea	CV_GPOSP(a5),a3
	tst.b	CV_GRENP(a5)
	bne.s	.mix
	move.l	a2,a3
.mix	lea	34(a1),a6
	bsr.w	CorBl3
	jsr	$26dac
	lea	corv(pc),a5
.rts	rts

; The lock box of the last step again, with its zoom and the state of the enemy at
; that call. Its logic (fire, the next zoom) is undone.
CorLockPlay
	tst.b	CV_LOCK(a5)
	beq.s	.rts
	move.l	CV_LKA1(a5),a1
	tst.w	18(a1)			; the lock routine divides by the view depth:
	ble.s	.rts			; not for an enemy behind the camera now
	move.l	$29980,-(sp)
	movem.l	$29984,d0-d3		; $29984-$29993
	movem.l	d0-d3,-(sp)
	move.w	46(a1),-(sp)
	move.w	66(a1),-(sp)
	move.w	$3561c,-(sp)
	lea	$29a4a,a0
	lea	CV_TMP(a5),a2
	moveq	#98/2-1,d0
.k	move.w	(a0)+,(a2)+
	dbf	d0,.k
	move.w	$17950,-(sp)
	clr.w	$17950			; no shot
	move.w	CV_LKZ(a5),$29984
	move.w	CV_LK46(a5),46(a1)
	move.w	CV_LK66(a5),66(a1)
	move.l	a1,$2998e		; the same enemy as before: no new zoom
	movem.l	a1/a5,-(sp)
	bsr.w	CorLockRaw
	movem.l	(sp)+,a1/a5
	move.w	(sp)+,d0
	or.w	d0,$17950		; (the frame interrupt can set it meanwhile)
	lea	$29a4a,a0
	lea	CV_TMP(a5),a2
	moveq	#98/2-1,d0
.r	move.w	(a2)+,(a0)+
	dbf	d0,.r
	move.w	(sp)+,$3561c
	move.w	(sp)+,66(a1)
	move.w	(sp)+,46(a1)
	movem.l	(sp)+,d0-d3
	movem.l	d0-d3,$29984
	move.l	(sp)+,$29980
.rts	rts

; d1 = number of an effect list: draw it as the game drew it in the last step, then
; put back its state.
CorFxPlay
	tst.b	CV_FX(a5,d1.w)
	beq.s	.rts
	add.w	d1,d1
	lea	CorFxLen(pc),a0
	move.w	(a0,d1.w),d0
	lea	CorFxArea(pc),a0
	move.w	(a0,d1.w),a2
	add.l	a5,a2			; the recorded state
	cmp.w	#3*2,d1			; the list of hits: the slave has only its end,
	bne.s	.l			; not its links, so only an empty list is
	cmp.l	#$2a10e,(a2)		; drawn again (the game has no code that adds
	bne.s	.rts			; to it, but a level file could)
.l	add.w	d1,d1
	lea	CorFxAdr(pc),a0
	move.l	(a0,d1.w),a1		; the list
	lea	CV_TMP(a5),a3
	movem.l	d0/a1/a3,-(sp)
.c	move.w	(a1),(a3)+
	move.w	(a2)+,(a1)+
	dbf	d0,.c
	move.l	CV_FXJ(a5,d1.w),a0
	jsr	(a0)
	lea	corv(pc),a5
	movem.l	(sp)+,d0/a1/a3
.r	move.w	(a3)+,(a1)+
	dbf	d0,.r
.rts	rts

; Call the engine routine a0. The engine writes the address of the routine into the
; long before the return address (the operand of the jsr abs.l of the game): here
; that long is not code.
CorEng	pea	.ret(pc)
	move.l	a0,-(sp)
	rts
	dc.l	0
.ret	rts

; A draw pass: the frame of the last step again, without logic, with the camera and
; the objects between the step before and the last step.
CorDraw	movem.l	d0-d7/a0-a6,-(sp)
	lea	corv(pc),a5
	bsr.w	CorTNow
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#1,(a0)
	move.l	(sp)+,a0
	ENDC
	move.l	d0,CV_T0(a5)
	moveq	#0,d0
	move.w	CV_DUR(a5),d0
	bsr.w	CorShow
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#2,(a0)
	move.l	(sp)+,a0
	ENDC
	sub.l	CV_LAST(a5),d0		; fields from the last step to the display
	IFD	NOBLEND
	move.l	CV_STEP(a5),d0		; test build: the state of the last step
	ENDC
	tst.l	d0
	bpl.s	.p
	moveq	#0,d0
.p	cmp.l	CV_STEP(a5),d0
	ble.s	.q
	move.l	CV_STEP(a5),d0
.q	lsl.w	#8,d0
	divu	CV_STEP+2(a5),d0
	move.w	d0,CV_K(a5)
	move.w	d0,d7
	st	CV_DRAW(a5)
	lea	CV_POSP(a5),a3		; the camera: the player position (CorCam)
	lea	CV_POS(a5),a2
	lea	CV_BPOS(a5),a6
	bsr.w	CorBl3
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#3,(a0)
	move.l	(sp)+,a0
	ENDC
	IFD	BLENDLOG
	bsr.w	CorLog
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#4,(a0)
	move.l	(sp)+,a0
	ENDC
	ENDC
	move.l	CV_BPOS(a5),$17892	; the frame routine of the game, without logic
	move.l	CV_BPOS+8(a5),$17896
	move.w	$17890,$26da8
	jsr	$26866			; clear (CorClear)
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#5,(a0)
	move.l	(sp)+,a0
	ENDC
	lea	corv(pc),a5
	move.l	CV_E84(a5),a0
	clr.l	(a0)
	move.l	CV_E88(a5),a0
	clr.l	(a0)
	move.l	#$28132,$275c4
	clr.w	$17884
	movem.l	$27648,d0-d2		; the place of the player (no change expected)
	movem.l	d0-d2,-(sp)
	jsr	$275c8			; the level (CorBox: no collision, no doors)
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#6,(a0)
	move.l	(sp)+,a0
	ENDC
	movem.l	(sp)+,d0-d2
	movem.l	d0-d2,$27648
	lea	corv(pc),a5
	moveq	#0,d0			; the enemies
	IFND	DT1
	bsr.w	CorPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#7,(a0)
	move.l	(sp)+,a0
	ENDC
	bsr.w	CorGrenPlay
	ENDC
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#8,(a0)
	move.l	(sp)+,a0
	ENDC
	move.l	$29582,-(sp)
	move.l	$29586,-(sp)
	clr.l	$29582
	move.l	$26294,$29586
	move.l	$176e8,a0		; the 3D engine draws (CorHit for the enemies)
	bsr.w	CorEng
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#9,(a0)
	move.l	(sp)+,a0
	ENDC
	lea	corv(pc),a5
	move.l	CV_E84(a5),a0
	clr.l	(a0)
	move.l	CV_E88(a5),a0
	clr.l	(a0)
	moveq	#1,d0			; the gun
	bsr.w	CorPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#10,(a0)
	move.l	(sp)+,a0
	ENDC
	move.l	$17700,a0
	bsr.w	CorEng
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#11,(a0)
	move.l	(sp)+,a0
	ENDC
	lea	corv(pc),a5
	bsr.w	CorLockPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#12,(a0)
	move.l	(sp)+,a0
	ENDC
	moveq	#0,d1			; the effects
	bsr.w	CorFxPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#13,(a0)
	move.l	(sp)+,a0
	ENDC
	moveq	#1,d1
	bsr.w	CorFxPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#14,(a0)
	move.l	(sp)+,a0
	ENDC
	moveq	#2,d1
	bsr.w	CorFxPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#15,(a0)
	move.l	(sp)+,a0
	ENDC
	moveq	#3,d1
	bsr.w	CorFxPlay
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#16,(a0)
	move.l	(sp)+,a0
	ENDC
	move.w	#0,$2b186		; the texts, as $17754-$177c6
	move.w	#2,$2b188
	movea.l	$26fea,a6
	moveq	#0,d6
	moveq	#0,d5
	subi.l	#1000,$c0.w
	jsr	$2acd4
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#17,(a0)
	move.l	(sp)+,a0
	ENDC
	jsr	$25e58
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#18,(a0)
	move.l	(sp)+,a0
	ENDC
	jsr	$25f26
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#19,(a0)
	move.l	(sp)+,a0
	ENDC
	moveq	#0,d6
	lea	$1783c,a6
	moveq	#-1,d5
	jsr	$2ae5a
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#20,(a0)
	move.l	(sp)+,a0
	ENDC
	move.w	$26ff4,d0
	ext.l	d0
	divu	#10,d0
	addi.b	#48,d0
	move.l	d0,-(sp)
	moveq	#0,d6
	moveq	#-1,d5
	jsr	$2aefc
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#21,(a0)
	move.l	(sp)+,a0
	ENDC
	move.l	(sp)+,d0
	swap	d0
	addi.b	#48,d0
	moveq	#0,d6
	moveq	#-1,d5
	jsr	$2aefc
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#22,(a0)
	move.l	(sp)+,a0
	ENDC
	addi.l	#1000,$c0.w
	move.w	$1788a,$335e0		; as $177ce-$177e8
	move.w	$1788c,$335e2
	move.w	$1788e,$26108
	move.l	(sp)+,$29586
	move.l	(sp)+,$29582
	lea	corv(pc),a5
	bsr.w	CorUndo			; the true state again
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#23,(a0)
	move.l	(sp)+,a0
	ENDC
	sf	CV_DRAW(a5)
	jsr	$26ad0			; the screen swap (CorSwap)
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#24,(a0)
	move.l	(sp)+,a0
	ENDC
	lea	corv(pc),a5
	bsr.w	CorTNow			; the time of a draw pass (mean of two)
	IFD	DBG
	move.l	a0,-(sp)
	lea	corv+CV_DBG(pc),a0
	move.w	#25,(a0)
	move.l	(sp)+,a0
	ENDC
	sub.l	CV_T0(a5),d0
	cmp.l	CV_STLN(a5),d0
	bls.s	.d
	move.l	CV_STLN(a5),d0
.d	add.w	CV_DUR(a5),d0
	lsr.w	#1,d0
	move.w	d0,CV_DUR(a5)
	movem.l	(sp)+,d0-d7/a0-a6
	rts

	CNOP	0,4
corv	ds.b	CV_SIZE			; the variables of stage 2
	CNOP	0,4

;---------------------------------------------------------------------------
; Test builds of stage 2.
;
; TAPE: the input comes from the number of the step, the same in each build: the walk,
; the cross hair and fire. The frame interrupt reads no input then, and the cross hair
; stays in the part of the screen where the interrupt does not turn the player; the
; player turns in the step instead. So the logic gets the same input in each step in
; all builds, also when the steps come at other fields.
; FREEZE=N: stop before step N+1, with the interrupts off; $fc = "FROZ".
; BLENDLOG=N: log N frames in fast memory, 16 bytes each: ticks, blend (-1: a step),
; camera x, z, then the first enemy: low word of its address, x, z. $e0 = frames
; logged, $e4 = address of the log.

	IFD	TAPE
CorTape	movem.l	d0-d1,-(sp)
	move.w	CV_NSTEP(a5),d0
	moveq	#63,d1			; walk 40 of 64 steps
	and.w	d0,d1
	cmp.w	#40,d1
	slo	d1
	ext.w	d1
	neg.w	d1
	move.w	d1,CV_TWALK(a5)
	moveq	#63,d1			; turn in the other 24, left and right in turn
	and.w	d0,d1
	cmp.w	#40,d1
	blo.s	.noturn
	move.w	#$180,d1
	btst	#6,d0
	beq.s	.left
	neg.w	d1
.left	add.w	d1,$26ee8
.noturn	moveq	#15,d1			; cross hair x 160-175: no turn in the interrupt
	and.w	d0,d1
	add.w	#160,d1
	move.w	d1,CV_TX(a5)
	move.w	d0,d1			; y 20-139
	mulu	#7,d1
	divu	#120,d1
	swap	d1
	add.w	#20,d1
	move.w	d1,CV_TY(a5)
	moveq	#7,d1			; fire 3 of 8 steps
	and.w	d0,d1
	cmp.w	#3,d1
	slo	d1
	ext.w	d1
	neg.w	d1
	move.w	d1,CV_TFIRE(a5)
	move.l	a0,-(sp)		; now, not only at the next frame interrupt
	move.l	a5,a0
	bsr.s	CorTapeSet
	move.l	(sp)+,a0
	movem.l	(sp)+,d0-d1
	rts

; The input routine of the frame interrupt ($261e2), test build TAPE.
CorTapeIn
	move.l	a0,-(sp)
	lea	corv(pc),a0
	bsr.s	CorTapeSet
	move.l	(sp)+,a0
	rts
CorTapeSet
	move.w	CV_TWALK(a0),$2629c
	move.w	CV_TFIRE(a0),$2629e
	move.w	CV_TX(a0),$26294
	move.w	CV_TY(a0),$26296
	rts
	ENDC

	IFD	FREEZE
CorFreeze
	cmp.w	#FREEZE,CV_NSTEP(a5)
	bne.s	.rts
	move.w	#$2700,sr
	move.w	#$7fff,$dff09a
	move.l	#$46524f5a,$fc.w	; "FROZ"
.stop	bra.s	.stop
.rts	rts
	ENDC

	IFD	BLENDLOG
; In a draw pass, after the camera position is set. d7 = blend.
CorLog	movem.l	d0/a0,-(sp)
	move.l	$e0.w,d0
	cmp.l	#BLENDLOG,d0
	bhs.s	.rts
	addq.l	#1,$e0.w
	lsl.l	#4,d0
	move.l	CV_LOG(a5),a0
	move.l	a0,$e4.w
	add.l	d0,a0
	move.l	a0,CV_LOGP(a5)
	move.l	ticks(pc),(a0)+
	move.w	d7,(a0)+
	move.w	CV_BPOS+2(a5),(a0)+
	move.w	CV_BPOS+8+2(a5),(a0)+
	clr.w	(a0)+
	clr.l	(a0)+
.rts	movem.l	(sp)+,d0/a0
	rts
; In CorOne, after the position of the object a1 is set.
CorLogObj
	movem.l	d0/a0,-(sp)
	move.l	CV_LOGP(a5),d0
	beq.s	.rts
	move.l	d0,a0
	tst.w	10(a0)
	bne.s	.rts
	cmp.l	#COR_GUN,a1
	beq.s	.rts
	move.w	a1,10(a0)
	move.w	34+2(a1),12(a0)
	move.w	42+2(a1),14(a0)
.rts	movem.l	(sp)+,d0/a0
	rts
; After a step: its true state.
CorLogStep
	movem.l	d0/a0-a1,-(sp)
	move.l	$e0.w,d0
	cmp.l	#BLENDLOG,d0
	bhs.s	.rts
	addq.l	#1,$e0.w
	lsl.l	#4,d0
	move.l	CV_LOG(a5),a0
	move.l	a0,$e4.w
	add.l	d0,a0
	clr.l	CV_LOGP(a5)
	move.l	ticks(pc),(a0)+
	move.w	#-1,(a0)+
	move.w	$26eec+2,(a0)+
	move.w	$26ef4+2,(a0)+
	clr.w	(a0)
	clr.l	2(a0)
	move.w	CV_NCUR(a5),d0
	beq.s	.rts
	move.l	CV_CUR(a5),a1
	subq.w	#1,d0
.f	cmp.l	#COR_GUN,(a1)
	bne.s	.got
	lea	CRECSZ(a1),a1
	dbf	d0,.f
	bra.s	.rts
.got	move.w	2(a1),(a0)+
	move.w	28+2(a1),(a0)+
	move.w	36+2(a1),(a0)+
.rts	movem.l	(sp)+,d0/a0-a1
	rts
	ENDC
