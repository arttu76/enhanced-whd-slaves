; RoboCop 3 enhanced slave: the program FIGHTING.3D (the duel in the hall)

FGT_STEP equ 9			; fields of one step = Amiga 500 fields per frame in the fight, original
				; slave (-DPLAIN), 1200 fields with inputs: median 9, mean 9.06,
				; spread 8 (10%), 9 (74%), 10 (16%) of 132 frames
H_FIGHTING = $0b442182		; directory hash of the name "FIGHTING.3D"

FGT_DRAW = $c0			; long: the screen that the game draws
FGT_PICPTR = $60020		; long: address of the background picture (32000 bytes)
FGT_PICMODE = $1785f		; byte, not 0: the background is the picture
FGT_LINE = $8d32		; blitter line routine of the common code
FGT_ROWS = 200
FGT_STACK = $2000		; stack in fast memory for the 3D drawing
FGT_STUB = 20			; length of the stub of a fill routine
FGT_TAB = 4+FGT_ROWS*4		; table of a screen: first row, last row, then for each
				; row the first and last changed pixel column

; Slot of a screen: address, table, "copy the whole picture" flag
SL_BUF	= 0
SL_TAB	= 4
SL_FULL	= 8
SL_SIZE	= 10

; The program is in memory at $17000. Patch it if it is the known version.
;
; The game copies the whole background picture to the draw screen in each frame, with
; the blitter, and waits for it. The slave keeps a copy of the picture in fast memory
; and records for each screen which pixels the frame changed (the polygons through the
; fill routines, the lines, the texts). It then puts back only those pixels.
Fighting
	cmp.l	#$4eb90001,$172f8
	bne.w	.rts
	cmp.l	#$862e4eb9,$172fc
	bne.w	.rts
	cmp.l	#$00019212,$17300
	bne.w	.rts
	cmp.l	#$4eb90001,$17320
	bne.w	.rts
	cmp.w	#$91b0,$17324
	bne.w	.rts
	cmp.l	#$4eb90001,$1732a
	bne.w	.rts
	cmp.w	#$c9dc,$1732e
	bne.w	.rts
	cmp.l	#$4eb90001,$17370
	bne.w	.rts
	cmp.w	#$d436,$17374
	bne.w	.rts
	cmp.l	#$4eb90001,$17382
	bne.w	.rts
	cmp.w	#$9078,$17386
	bne.w	.rts
	cmp.l	#$4a780800,$18554
	bne.w	.rts
	cmp.l	#$66000028,$18558
	bne.w	.rts
	cmp.l	#$52390004,$4f0b2
	bne.w	.rts
	cmp.l	#$4a390005,$5f61e
	bne.w	.rts
	cmp.l	#$67000004,$5f624
	bne.w	.rts
	cmp.l	#$4a780862,$5f7a4
	bne.w	.rts
	cmp.l	#$67000026,$5f7a8
	bne.w	.rts
	cmp.l	#$48e7fffc,$5f842
	bne.w	.rts
	cmp.l	#$2a7800c0,$5f846
	bne.w	.rts
	cmp.l	#$4a790002,$4f110	; tst.w $21660: the interrupt draws a frame
	bne.w	.rts
	cmp.l	#$4a390001,$211a4	; tst.b $1d4e7: the interrupt draws a line
	bne.w	.rts
	bsr.w	LineOn			; the line routine of the CPU (line.s)
	lea	FgtLOrig(pc),a0		; the line routine of the game,
	cmp.l	#$e64833c0,FGT_LINE
	bne.s	.lcpu
	cmp.l	#$00008d26,FGT_LINE+4
	beq.s	.lok
.lcpu	cmp.w	#$4ef9,FGT_LINE		; or LineCPU
	bne.w	.rts
	lea	LineCPU(pc),a0
	cmp.l	FGT_LINE+2,a0
	bne.w	.rts
.lok	lea	fgtltgt(pc),a1
	move.l	a0,(a1)
	move.l	FGT_LINE,4(a1)		; fgtlsave: what FgtExit puts back
	move.l	FGT_LINE+4,8(a1)

	move.l	pool(pc),d0		; fast memory: the picture and two tables
	move.l	d0,a1
	add.l	#32000+2*FGT_TAB+60*FGT_STUB+FGT_STACK,d0
	move.l	expmem(pc),d1
	add.l	#FASTSIZE,d1
	cmp.l	d1,d0
	bhi.w	.rts
	lea	pool(pc),a0
	move.l	d0,(a0)
	lea	fgtpic(pc),a0
	move.l	a1,(a0)
	lea	32000(a1),a1
	lea	fgtslot(pc),a0
	clr.l	SL_BUF(a0)
	move.l	a1,SL_TAB(a0)
	st	SL_FULL(a0)
	bsr.w	FgtClrTab
	lea	FGT_TAB(a1),a1
	clr.l	SL_SIZE+SL_BUF(a0)
	move.l	a1,SL_SIZE+SL_TAB(a0)
	st	SL_SIZE+SL_FULL(a0)
	bsr.w	FgtClrTab
	lea	FGT_TAB(a1),a1
	lea	fgtstub(pc),a0
	move.l	a1,(a0)
	lea	60*FGT_STUB+FGT_STACK(a1),a1
	lea	fgtstack(pc),a0
	move.l	a1,(a0)
	lea	fgtcur(pc),a0
	clr.l	(a0)
	lea	fgthave(pc),a0
	clr.w	(a0)			; fgthave and fgtnext

	; stage 2: the engine calls that draw an object or set the camera. The
	; operands are the engine in fast memory: take them before the patch.
	lea	FgtSites(pc),a0
	move.l	$1d4cc+2,d1		; draw an object ($79018)
	move.l	$1d4ae+2,d2		; draw an object ($7adfc)
.site	move.l	(a0)+,d0
	beq.s	.sok
	move.l	d0,a1
	cmp.w	#$4eb9,(a1)+
	bne.w	.rts
	cmp.l	#1,(a0)+		; 1 = $79018, 2 = $7adfc
	bne.s	.s2
	cmp.l	(a1),d1
	bne.w	.rts
	bra.s	.site
.s2	cmp.l	(a1),d2
	bne.w	.rts
	bra.s	.site
.sok	cmp.l	#$41f90001,$1d58a	; lea $1847a,a0 / jsr camera / rts
	bne.w	.rts
	cmp.l	#$847a4eb9,$1d58e
	bne.w	.rts
	cmp.w	#$4e75,$1d596
	bne.w	.rts
	cmp.l	#$4eb90004,$17310	; jsr $4f42c (keys)
	bne.w	.rts
	cmp.l	#$4eb90001,$17330	; jsr $1e41e (first logic call)
	bne.w	.rts
	cmp.w	#$e41e,$17334
	bne.w	.rts
	cmp.l	#$23f800c0,$17354	; where a pass without a step goes on
	bne.w	.rts
	lea	fgteng(pc),a0
	move.l	d1,(a0)+		; fgteng: $79018
	move.l	d2,(a0)+		; $7adfc
	move.l	$1d590+2,(a0)		; the camera routine
	lea	fgtst(pc),a0		; clear the state of stage 2
	move.w	#ST_SIZE/2-1,d0
.clst	clr.w	(a0)+
	dbf	d0,.clst
	lea	fgtst(pc),a0
	move.w	#256,ST_F(a0)
	lea	fgttab(pc),a1
	move.l	a1,ST_CUR(a0)
	lea	FMAXE*E_SIZE(a1),a1
	move.l	a1,ST_OLD(a0)
	st	ST_FRESH(a0)
	move.l	#-1000,ST_LAST(a0)	; the first pass does a step

	lea	.pl(pc),a0
	sub.l	a1,a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)
	lea	FgtSites(pc),a0		; the draw calls: jsr FgtObjA or FgtObjB
.ps	move.l	(a0)+,d0
	beq.s	.psok
	move.l	d0,a1
	addq.l	#2,a1
	lea	FgtObjA(pc),a2
	cmp.l	#1,(a0)+
	beq.s	.psa
	lea	FgtObjB(pc),a2
.psa	move.l	a2,(a1)
	bra.s	.ps
.psok

	lea	FILLTAB,a0		; the fill routines: through stubs to FgtFill
	lea	FgtReal(pc),a1
	move.l	fgtstub(pc),a2
	move.l	a2,a3
	moveq	#0,d2
	moveq	#60-1,d0
.tab	move.l	(a0),d1
	sub.l	a3,d1
	cmp.l	#60*FGT_STUB,d1
	blo.s	.have			; is one of the stubs already
	move.l	(a0),(a1)
.have	move.l	a2,(a0)+
	addq.l	#4,a1
	move.w	#$23c8,(a2)+		; move.l a0,fgtsave
	pea	fgtsave(pc)
	move.l	(sp)+,(a2)+
	move.w	#$33fc,(a2)+		; move.w #number*4,fgtidx
	move.w	d2,(a2)+
	pea	fgtidx(pc)
	move.l	(sp)+,(a2)+
	move.w	#$4ef9,(a2)+		; jmp FgtFill
	pea	FgtFill(pc)
	move.l	(sp)+,(a2)+
	addq.w	#4,d2
	dbf	d0,.tab
	lea	FGT_LINE,a0		; the line routine: through FgtLine
	move.w	#$4ef9,(a0)+
	pea	FgtLine(pc)
	move.l	(sp)+,(a0)
.rts	rts

.pl	PL_START
	PL_PS	$172f8,FgtSwap
	PL_PS	$172fe,FgtWait
	PL_PS	$17320,FgtNoCopy
	PL_PS	$1732a,FgtView
	PL_PS	$17370,FgtRender
	PL_PS	$17382,FgtClear
	PL_PS	$18554,FgtExit
	PL_W	$1855a,$4e71
	PL_PS	$4f0b2,FgtTick
	PL_P	$5f61e,FgtText1
	PL_P	$5f7a4,FgtText2
	PL_P	$5f842,FgtText3
	PL_PS	$17310,FgtKeys		; stage 2: a step or not
	PL_PS	$17330,FgtLogic
	PL_PS	$1d590,FgtCam
	PL_END

; The calls of the engine that draw an object: address, kind
FgtSites
	dc.l	$1d458,1, $1d4cc,1, $1d51e,1, $20f3e,1, $20f94,1, $20ff8,1
	dc.l	$4e6e0,1, $4e882,1, $1d4ae,2, $2016a,2
	dc.l	0


; a1 = table: no row has changed pixels. Keeps the registers.
FgtClrTab
	movem.l	d0/a1,-(sp)
	move.w	#FGT_ROWS,(a1)+
	move.w	#-1,(a1)+
	move.w	#FGT_ROWS-1,d0
.row	move.l	#$7fff8000,(a1)+
	dbf	d0,.row
	movem.l	(sp)+,d0/a1
	rts

; Frame interrupt: count the field. After this the interrupt can draw with the CPU,
; which the slave does not follow: the box of $214de into the draw screen (while
; $21660 is not 0), and the cross hair line of $211a4 with save and restore on the
; shown screen (while $1d4e7 is 0). Then copy the whole picture to both screens.
FgtTick	addq.b	#1,$4f1f5
	move.l	a0,-(sp)
	lea	ticks(pc),a0
	addq.l	#1,(a0)
	move.l	(sp)+,a0
	tst.w	$21660
	bne.s	.all
	tst.b	$1d4e7
	bne.s	.rts
.all	bsr.w	FgtAll
.rts	rts

; The screen swap of the main loop.
FgtSwap	bsr.w	SafeBeam
	jmp	$1862e

; The field wait of the main loop, after the swap ($19212): the slave waits later,
; before the first write to the screen that was visible (FgtRender or FgtView), so
; that the keyboard and the game logic run before the wait.
; The picture copy of the main loop ($191b0): FgtRender does it. The call to this
; routine at $17320 also shows FgtFill and FgtLine that this program is in memory.
FgtWait
	IFD	FGTSTEP1		; test build: the wait is at its old place
	bsr.w	WaitFlip
	ENDC
FgtNoCopy
	rts

; The 3D views (function keys): the game clears the draw screen ($1c9dc) here.
FgtView	bsr.w	WaitFlip
	bsr.s	FgtAll
	jmp	$1c9dc

; The call of the 3D drawing ($1d436) in the main loop. Before it, the first write to
; the screen that was visible: wait for the swap, then put the background back.
FgtRender
	tst.b	FGT_PICMODE
	beq.s	.draw
	bsr.w	WaitFlip
	bsr.w	FgtRestore
.draw
	IFND	FGTSTEP2
	lea	fgtst(pc),a0		; stage 2: the counters of the drawing part
	clr.w	ST_IDX(a0)
	st	ST_INR(a0)
	tst.b	ST_STEP(a0)
	beq.s	.nost
	move.l	$2100c,ST_PRE(a0)	; a step: the values before its frame
	move.l	$21010,ST_PRE+4(a0)
	bra.s	.go
.nost	move.l	$2100c,ST_POST(a0)	; no step: draw what the frame of the step
	move.l	$21010,ST_POST+4(a0)	; drew
	move.l	ST_PRE(a0),$2100c
	move.l	ST_PRE+4(a0),$21010
.go	lea	fgtsp(pc),a0		; the drawing runs with its stack in fast memory:
	move.l	sp,(a0)			; the engine makes its lists on the stack
	move.l	fgtstack(pc),sp
	jsr	$1d436
	move.l	fgtsp(pc),sp
	lea	fgtst(pc),a0
	sf	ST_INR(a0)
	tst.b	ST_STEP(a0)
	beq.s	.post
	sf	ST_FRESH(a0)		; the step has an old state from now on
	rts
.post
	move.l	ST_POST(a0),$2100c
	move.l	ST_POST+4(a0),$21010
.rts	rts
	ELSE
	jmp	$1d436
	ENDC

; The game clears the draw screen ($19078).
FgtClear
	bsr.s	FgtAll
	jmp	$19078

; Something that the slave does not follow changes a screen: copy the whole picture
; to each screen the next time. Keeps the registers and the flags.
FgtAll	movem.l	a0,-(sp)
	lea	fgtslot(pc),a0
	st	SL_FULL(a0)
	st	SL_SIZE+SL_FULL(a0)
	movem.l	(sp)+,a0
	rts

; The three text routines of the program.
FgtText1
	bsr.s	FgtAll
	tst.b	$5fbd8
	beq.s	.go
	rts
.go	jmp	$5f62a

FgtText2
	bsr.s	FgtAll
	tst.w	$862.w
	beq.s	.zero
	jmp	$5f7ac			; with the flags of the test
.zero	jmp	$5f7d0

FgtText3
	bsr.s	FgtAll
	movem.l	d0-d7/a0-a5,-(sp)
	move.l	FGT_DRAW.w,a5
	jmp	$5f84a

; The program ends ($18554): the fill table and the line routine are as before.
FgtExit	bsr.s	FgtUndo
	tst.w	$800.w			; the two instructions that the patch replaced
	beq.s	.rts
	add.l	#$18582-$1855a,(sp)
.rts	rts

; Undo the changes of the fill table and of the line routine, if they are there.
; FgtExit, and Loaded before each program file at $17000 (in case the fight ended
; another way). Keeps the registers.
FgtUndo	movem.l	d0-d1/a0-a2,-(sp)
	lea	fgtcur(pc),a0
	clr.l	(a0)
	lea	FILLTAB,a0
	lea	FgtReal(pc),a1
	move.l	fgtstub(pc),a2
	moveq	#60-1,d0
.tab	move.l	(a0),d1
	sub.l	a2,d1
	cmp.l	#60*FGT_STUB,d1
	bhs.s	.other
	divu.w	#FGT_STUB,d1
	lsl.w	#2,d1
	move.l	(a1,d1.w),(a0)
.other	addq.l	#4,a0
	dbf	d0,.tab
	lea	FgtLine(pc),a1
	cmp.w	#$4ef9,FGT_LINE
	bne.s	.noline
	cmp.l	FGT_LINE+2,a1
	bne.s	.noline
	lea	fgtlsave(pc),a1		; the routine that was there before
	move.l	(a1)+,FGT_LINE
	move.l	(a1),FGT_LINE+4
.noline	move.l	resload(pc),a2
	jsr	resload_FlushCache(a2)
	movem.l	(sp)+,d0-d1/a0-a2
	rts

; The table of fill routines points to 60 stubs in fast memory, which the patch routine
; makes: move.l a0,fgtsave / move.w #number*4,fgtidx / jmp FgtFill
;
; A fill routine starts. a1 = address of the saved stack pointer and of the list:
; row * 2, then first and last column of each row, to a pair with first > last.
; Records the columns of each row, then goes on in the fill routine. It does not use
; the stack (chip memory is slow).
FgtFill	lea	fgtsave(pc),a0
	movem.l	d0-d3/a2-a3,4(a0)
	move.w	fgtidx(pc),d2
	lea	FgtReal(pc),a2
	move.l	(a2,d2.w),28(a0)	; fgtjump
	move.l	fgtcur(pc),d0
	beq.s	.out
	move.l	d0,a2
	lea	FgtNoCopy(pc),a0
	cmp.l	$17322,a0		; is the program in memory?
	bne.s	.out
	move.l	4(a1),a0
	move.w	(a0)+,d2
	cmp.w	#FGT_ROWS*2-2,d2
	bhi.s	.out
	move.w	d2,d3
	lsr.w	#1,d3			; row
	cmp.w	(a2),d3
	bge.s	.r0
	move.w	d3,(a2)
.r0	lea	4(a2),a3
	add.w	d2,a3
	add.w	d2,a3
.row	move.w	(a0)+,d0
	move.w	(a0)+,d1
	cmp.w	d0,d1
	blt.s	.end
	cmp.w	#FGT_ROWS-1,d3
	bhi.s	.end
	cmp.w	(a3),d0
	bge.s	.r1
	move.w	d0,(a3)
.r1	cmp.w	2(a3),d1
	ble.s	.r2
	move.w	d1,2(a3)
.r2	addq.l	#4,a3
	addq.w	#1,d3
	bra.s	.row
.end	subq.w	#1,d3
	cmp.w	2(a2),d3
	ble.s	.out
	move.w	d3,2(a2)
.out	lea	fgtsave(pc),a0
	movem.l	4(a0),d0-d3/a2-a3
	move.l	(a0),a0
	dc.w	$4efb			; jmp ([fgtjump,pc]) (68020)
.ext	dc.w	$0161,fgtjump-.ext

; The line routine starts. d1,d2 = first point, d3,d4 = last point (column, row).
; Records the rectangle of the line, then goes on in the routine that was at $8d32
; when the program started (the one of the game or LineCPU).
FgtLine	movem.l	d0-d4/a0/a2,-(sp)
	move.l	fgtcur(pc),d0
	beq.s	.out
	move.l	d0,a2
	lea	FgtNoCopy(pc),a0
	cmp.l	$17322,a0
	bne.s	.out
	cmp.w	d1,d3
	bge.s	.x
	exg	d1,d3
.x	cmp.w	d2,d4
	bge.s	.y
	exg	d2,d4
.y	tst.w	d2
	bpl.s	.y1
	moveq	#0,d2
.y1	cmp.w	#FGT_ROWS-1,d4
	ble.s	.y2
	move.w	#FGT_ROWS-1,d4
.y2	cmp.w	d2,d4
	blt.s	.out
	cmp.w	(a2),d2
	bge.s	.y3
	move.w	d2,(a2)
.y3	cmp.w	2(a2),d4
	ble.s	.y4
	move.w	d4,2(a2)
.y4	sub.w	d2,d4
	lsl.w	#2,d2
	lea	4(a2,d2.w),a2
.row	cmp.w	(a2),d1
	bge.s	.r1
	move.w	d1,(a2)
.r1	cmp.w	2(a2),d3
	ble.s	.r2
	move.w	d3,2(a2)
.r2	addq.l	#4,a2
	dbf	d4,.row
.out	movem.l	(sp)+,d0-d4/a0/a2
	move.l	fgtltgt(pc),-(sp)
	rts

; The routine of the game, from its third instruction.
FgtLOrig
	lsr.w	#3,d0			; the two instructions that the patch replaced
	move.w	d0,$8d26
	jmp	FGT_LINE+8

; Put the background picture back on the draw screen: all of it, or what the last
; frame on this screen changed.
FgtRestore
	movem.l	d0-d7/a0-a6,-(sp)
	bsr.w	BlitWait
	move.l	FGT_DRAW.w,d0
	lea	fgtslot(pc),a3
	cmp.l	SL_BUF(a3),d0
	beq.s	.slot
	lea	SL_SIZE(a3),a3
	cmp.l	SL_BUF(a3),d0
	beq.s	.slot
	lea	fgtnext(pc),a0		; a new screen
	not.b	(a0)
	bne.s	.new
	lea	fgtslot(pc),a3
.new	move.l	d0,SL_BUF(a3)
	st	SL_FULL(a3)
.slot	move.l	SL_TAB(a3),a2
	lea	fgtcur(pc),a0
	move.l	a2,(a0)
	bclr	#7,SL_FULL(a3)		; one instruction: the interrupt can set it
	beq.s	.part
					; the whole picture
	move.l	a2,a1
	bsr.w	FgtClrTab
	move.l	fgtpic(pc),a1
	lea	fgthave(pc),a0
	tst.b	(a0)
	bne.s	.have
	st	(a0)
	move.l	FGT_PICPTR,a0		; the copy in fast memory
	move.w	#32000/4-1,d0
.pic	move.l	(a0)+,(a1)+
	dbf	d0,.pic
	move.l	fgtpic(pc),a1
.have	move.l	FGT_DRAW.w,a0
	move.w	#32000/40-1,d7
.full	movem.l	(a1)+,d0-d6/a2-a4
	movem.l	d0-d6/a2-a4,(a0)
	lea	40(a0),a0
	dbf	d7,.full
	bra.w	.done

.part	move.w	(a2),d6			; first and last changed row
	move.w	2(a2),d7
	move.w	#FGT_ROWS,(a2)+
	move.w	#-1,(a2)+
	tst.w	d6
	bpl.s	.p1
	moveq	#0,d6
.p1	cmp.w	#FGT_ROWS-1,d7
	ble.s	.p2
	move.w	#FGT_ROWS-1,d7
.p2	sub.w	d6,d7
	bmi.s	.done
	move.w	d6,d0
	lsl.w	#2,d0
	add.w	d0,a2			; the row in the table
	mulu.w	#40,d6
	move.l	fgtpic(pc),a0
	add.l	d6,a0
	move.l	FGT_DRAW.w,a1
	add.l	d6,a1
.row	move.w	(a2),d0
	move.w	2(a2),d1
	move.l	#$7fff8000,(a2)+
	tst.w	d0
	bpl.s	.c1
	moveq	#0,d0
.c1	cmp.w	#319,d1
	ble.s	.c2
	move.w	#319,d1
.c2	cmp.w	d0,d1
	blt.s	.next
	lsr.w	#5,d0
	lsr.w	#5,d1
	sub.w	d0,d1			; longs - 1
	lsl.w	#2,d0
	lea	(a0,d0.w),a5
	lea	(a1,d0.w),a6
	moveq	#4-1,d2
.plane	move.l	a5,a3
	move.l	a6,a4
	move.w	d1,d5
.long	move.l	(a3)+,(a4)+
	dbf	d5,.long
	lea	8000(a5),a5
	lea	8000(a6),a6
	dbf	d2,.plane
.next	lea	40(a0),a0
	lea	40(a1),a1
	dbf	d7,.row
.done
	IFD	FGTDBG
	move.l	fgtpic(pc),a0		; test: the screen must be the picture now
	move.l	FGT_DRAW.w,a1
	move.w	#32000/4-1,d0
	moveq	#0,d1
.cmp	cmpm.l	(a0)+,(a1)+
	beq.s	.same
	addq.w	#1,d1
.same	dbf	d0,.cmp
	addq.w	#1,$17858		; frames tested
	tst.w	d1
	beq.s	.ok
	addq.w	#1,$17856		; frames with a difference
.ok
	ENDC
	movem.l	(sp)+,d0-d7/a0-a6
	rts

fgtpic	dc.l	0			; the picture in fast memory
fgtcur	dc.l	0			; table of the screen that the game draws, 0 = none
fgtstack dc.l	0			; top of the stack in fast memory
fgtsp	dc.l	0			; stack pointer of the game while the drawing runs
fgtstub	dc.l	0			; the 60 stubs in fast memory
fgtsave	ds.l	7			; FgtFill: a0, d0-d3/a2-a3
fgtjump	dc.l	0			; FgtFill: the fill routine (directly after fgtsave)
fgtidx	dc.w	0			; FgtFill: number of the fill routine * 4
fgtltgt	dc.l	0			; the line routine that FgtLine goes on in
fgtlsave dc.l	0,0			; the 8 bytes at $8d32 before the patch
fgtslot	ds.b	2*SL_SIZE		; the two screens
fgthave	dc.b	0			; not 0: the picture is in fast memory
fgtnext	dc.b	0			; chooses the slot of a new screen
	CNOP	0,4
FgtReal	ds.l	60			; the fill routines

; ---------------------------------------------------------------------------
; Stage 2: a fixed game speed, and frames between the steps.
;
; A step of the game logic is due each FSTEP fields. The pass of the main loop that
; does no step runs no logic call: no keys ($4f42c), no logic ($1e41e-$1f9a0), no
; view routine ($1d574). It only draws. Each object that the drawing part gives to
; the engine (FgtObjA, FgtObjB), and the camera (FgtCam), is drawn with angles and
; position between the last two steps. The frame of a step records the values that
; each draw call got, the next step makes them the old values. After each call the
; object has its true values again.

FSTEP	= FGT_STEP		; fields for one step
FLPF	= 313			; display lines of a PAL field
FMAXE	= 64			; draw calls recorded in the frame of a step
FTURN	= $2000			; a larger turn in one step: no blend
FJUMP	= 4000			; a larger move in one step: no blend

; a recorded draw call
E_ADDR	= 0			; object (camera: view mode + 1)
E_SHP	= 4			; shape of the object
E_NANG	= 8			; 3 angles of this step
E_OANG	= 14			; of the step before
E_NPOS	= 20			; 3 positions of this step
E_OPOS	= 32			; of the step before
E_OK	= 44			; not 0: blend
E_SIZE	= 46

; the state of stage 2
ST_CUR	= 0			; the table of this step
ST_OLD	= 4			; the table of the step before
ST_F	= 8			; the frame shows old + (new - old) * ST_F / 256
ST_IDX	= 10			; number of the next draw call in this frame
ST_N	= 12			; entries in ST_CUR
ST_NOLD	= 14			; entries in ST_OLD
ST_STEP	= 16			; this pass does a step
ST_INR	= 17			; the drawing ($1d436) runs
ST_FRESH = 18			; no old state (start, pause, late machine)
ST_SLOW	= 19			; the last pass took FSTEP fields or more
ST_SVON	= 20			; FgtObj changed the object
ST_CSV	= 21			; FgtCam changed the camera position
ST_PRE	= 22			; the counters of the drawing part before the frame of the step
ST_POST	= 30			; and the true values
ST_LAST	= 38			; field that showed the frame of the last step
ST_TOPF	= 42			; field and line of the top of the last pass
ST_TOPL	= 46
ST_DUR	= 48			; lines of a pass, mean
ST_STEPS = 50			; steps
ST_FRAMES = 54			; passes
ST_SVA1	= 58			; FgtObj: object, true angles, true positions
ST_SVANG = 62
ST_SVPOS = 68
ST_CA0	= 80			; FgtCam: camera, true position
ST_CPOS	= 84
ST_MIX	= 96			; FgtMix: 3 angles, 3 positions
ST_CAM	= 114			; the camera, as an entry
ST_SIZE	= ST_CAM+E_SIZE

; Main loop, before the keys: is a step due? The time that counts is the field in
; which the display shows the frame of this pass: the swap is at the top of the
; next pass, the display takes it in the next field.
FgtKeys	movem.l	d0-d4/a0,-(sp)
	lea	fgtst(pc),a0
	bsr.w	FgtNow			; d0 = field, d1 = line
	move.l	d0,d2
	sub.l	ST_TOPF(a0),d2		; fields since the top of the last pass
	move.l	d0,ST_TOPF(a0)
	move.w	d1,d3
	sub.w	ST_TOPL(a0),d3
	move.w	d1,ST_TOPL(a0)
	cmp.l	#20,d2
	blo.s	.d1
	st	ST_FRESH(a0)		; a pause: no old state
	moveq	#20,d2
.d1	mulu.w	#FLPF,d2
	ext.l	d3
	add.l	d3,d2			; lines of the last pass
	bpl.s	.d2
	moveq	#0,d2
.d2	cmp.l	#FSTEP*FLPF,d2
	shs	ST_SLOW(a0)
	cmp.l	#2*FSTEP*FLPF,d2
	bls.s	.d3
	move.l	#2*FSTEP*FLPF,d2
.d3	add.w	ST_DUR(a0),d2
	lsr.w	#1,d2
	move.w	d2,ST_DUR(a0)
	add.w	d1,d2
	and.l	#$ffff,d2
	divu.w	#FLPF,d2
	and.l	#$ffff,d2
	addq.l	#1,d2
	add.l	d0,d2			; d2 = the field that shows this frame
	move.l	d2,d3
	sub.l	ST_LAST(a0),d3		; fields since the last step
	IFND	ALLSTEP
	cmp.l	#FSTEP,d3
	blt.w	.nostep
	ENDC
	cmp.l	#2*FSTEP,d3
	bhs.s	.late
	tst.b	ST_SLOW(a0)
	bne.s	.rebase
	IFD	ALLSTEP
	bra.s	.rebase
	ENDC
	add.l	#FSTEP,ST_LAST(a0)
	bra.s	.st1
.late	st	ST_FRESH(a0)		; late by a step or more: start again from now
.rebase	move.l	d2,ST_LAST(a0)
.st1	st	ST_STEP(a0)
	move.l	ST_CUR(a0),d4		; the last step becomes the old state
	move.l	ST_OLD(a0),ST_CUR(a0)
	move.l	d4,ST_OLD(a0)
	move.w	ST_N(a0),ST_NOLD(a0)
	clr.w	ST_N(a0)
	addq.l	#1,ST_STEPS(a0)
	bsr.s	.frac
	IFD	TAPE
	; Test build: the keys from the number of the step, the same in each run.
	move.l	ST_STEPS(a0),d0
	moveq	#63,d1
	and.w	d0,d1
	lea	$4f32a,a0
	cmp.w	#16,d1
	slo	$4e(a0)			; right
	cmp.w	#24,d1
	shs	d2
	cmp.w	#40,d1
	slo	d3
	and.b	d3,d2
	move.b	d2,$4f(a0)		; left
	cmp.w	#40,d1
	shs	d2
	cmp.w	#48,d1
	slo	d3
	and.b	d3,d2
	move.b	d2,$4c(a0)		; up
	cmp.w	#48,d1
	shs	d2
	cmp.w	#56,d1
	slo	d3
	and.b	d3,d2
	move.b	d2,$4d(a0)		; down
	moveq	#6,d1
	and.w	d0,d1
	seq	$40(a0)			; space
	lea	fgtst(pc),a0
	ENDC
	IFD	FREEZE
	; Test build: stop before step FREEZE+1, interrupts off, "FROZ" at $fc.
	cmp.l	#FREEZE+1,ST_STEPS(a0)
	bne.s	.nofrz
	move.w	#$7fff,$dff09a
	move.l	#$46524f5a,$fc.w
.frz	bra.s	.frz
.nofrz
	ENDC
	movem.l	(sp)+,d0-d4/a0
	jmp	$4f42c

.nostep	sf	ST_STEP(a0)
	bsr.s	.frac
	movem.l	(sp)+,d0-d4/a0
	rts

; d2 = the field that shows this frame: ST_F, and the counters of the test.
.frac	sub.l	ST_LAST(a0),d2
	bpl.s	.f1
	moveq	#0,d2
.f1	cmp.l	#FSTEP,d2
	bls.s	.f2
	moveq	#FSTEP,d2
.f2	lsl.w	#8,d2
	divu.w	#FSTEP,d2
	tst.b	ST_SLOW(a0)		; a slow machine: the true state, as the game
	beq.s	.f3
	move.w	#256,d2
.f3
	IFD	NOBLEND
	move.w	#256,d2
	ENDC
	IFD	ALLSTEP
	move.w	#256,d2
	ENDC
	move.w	d2,ST_F(a0)
	addq.l	#1,ST_FRAMES(a0)
	IFD	FRAMECOUNT
	move.l	ST_FRAMES(a0),$f0.w
	move.l	ticks(pc),$f4.w
	move.l	ST_STEPS(a0),$f8.w
	ENDC
	rts

; d0 = field (ticks), d1 = line of the beam
FgtNow
.again	move.l	ticks(pc),d0
	move.l	$dff004,d1
	cmp.l	ticks(pc),d0
	bne.s	.again
	lsr.l	#8,d1
	and.w	#$1ff,d1
	rts

; Main loop, the first logic call ($1e41e). A pass without a step goes on after the
; view routine ($17354), and gives the engine the camera of this frame.
FgtLogic
	move.l	a0,-(sp)
	lea	fgtst(pc),a0
	tst.b	ST_STEP(a0)
	move.l	(sp)+,a0
	beq.s	.no
	jmp	$1e41e
.no	move.l	#$17354,(sp)
	movem.l	d0-d2/a0,-(sp)
	lea	fgtst+ST_CAM(pc),a0
	tst.l	E_ADDR(a0)
	beq.s	.none			; no camera yet
	movem.w	E_NANG(a0),d0-d2
	lea	$1847a,a0
	bsr.s	FgtCam
.none	movem.l	(sp)+,d0-d2/a0
	rts

; The camera ($1d590): a0 = position (3 longs), d0-d2 = angles.
FgtCam	movem.l	d0-d7/a0-a3,-(sp)
	lea	fgtst(pc),a3
	lea	ST_CAM(a3),a2
	sf	ST_CSV(a3)
	tst.b	ST_STEP(a3)
	beq.s	.use
	moveq	#0,d3			; a step: record
	move.w	$1d560,d3
	addq.l	#1,d3
	move.l	E_ADDR(a2),d4
	move.l	d3,E_ADDR(a2)
	move.l	E_NANG(a2),E_OANG(a2)
	move.w	E_NANG+4(a2),E_OANG+4(a2)
	movem.l	E_NPOS(a2),d5-d7
	movem.l	d5-d7,E_OPOS(a2)
	movem.w	d0-d2,E_NANG(a2)
	movem.l	(a0),d5-d7
	movem.l	d5-d7,E_NPOS(a2)
	clr.w	E_OK(a2)
	cmp.l	d3,d4			; the same view
	bne.s	.use
	tst.b	ST_FRESH(a3)
	bne.s	.use
	bsr.w	FgtLim
.use	tst.w	E_OK(a2)
	beq.s	.go
	move.w	ST_F(a3),d7
	cmp.w	#256,d7
	bhs.s	.go
	cmp.w	E_NANG(a2),d0		; still the state of the step?
	bne.s	.go
	cmp.w	E_NANG+2(a2),d1
	bne.s	.go
	cmp.w	E_NANG+4(a2),d2
	bne.s	.go
	movem.l	(a0),d3-d5
	cmp.l	E_NPOS(a2),d3
	bne.s	.go
	cmp.l	E_NPOS+4(a2),d4
	bne.s	.go
	cmp.l	E_NPOS+8(a2),d5
	bne.s	.go
	move.l	a0,ST_CA0(a3)
	movem.l	d3-d5,ST_CPOS(a3)
	st	ST_CSV(a3)
	bsr.w	FgtMix
	movem.l	ST_MIX+6(a3),d3-d5
	movem.l	d3-d5,(a0)
	movem.w	ST_MIX(a3),d3-d5	; the angles into the saved d0-d2
	movem.l	d3-d5,(sp)
.go	movem.l	(sp)+,d0-d7/a0-a3
	pea	.ret(pc)
	move.l	a2,-(sp)
	move.l	fgteng+8(pc),a2
	bsr.w	FgtRes
	move.l	a2,-(sp)		; the camera routine
	move.l	4(sp),a2
	move.l	(sp)+,(sp)
	rts
.ret	movem.l	d0/a0-a1,-(sp)
	lea	fgtst(pc),a0
	tst.b	ST_CSV(a0)
	beq.s	.r
	sf	ST_CSV(a0)
	move.l	ST_CA0(a0),a1
	move.l	ST_CPOS(a0),(a1)+
	move.l	ST_CPOS+4(a0),(a1)+
	move.l	ST_CPOS+8(a0),(a1)
.r	movem.l	(sp)+,d0/a0-a1
	rts

; The calls of the engine that draw an object: a1 = object (angles at 28, shape at
; 22), d0-d2 = position.
FgtObjA	move.l	a2,-(sp)
	move.l	fgteng(pc),a2
	bsr.s	FgtRes
	bra.s	FgtObj
FgtObjB	move.l	a2,-(sp)
	move.l	fgteng+4(pc),a2
	bsr.s	FgtRes
	bra.s	FgtObj

; The program calls the engine through its call table ($79004-$79048). An entry
; there is jmp to pea N / bra: that routine adds N to the operand of the jsr that
; called it, so that the next call goes direct. A call from the slave must go
; direct: a2 = entry, gives a2 = entry + N. Other addresses stay.
FgtRes	cmp.w	#$4efa,(a2)
	bne.s	.rts
	move.l	a1,-(sp)
	lea	2(a2),a1
	add.w	(a1),a1
	cmp.w	#$4878,(a1)
	bne.s	.no
	add.w	2(a1),a2
.no	move.l	(sp)+,a1
.rts	rts

FgtObj	movem.l	d0-d7/a0-a1/a3,-(sp)
	lea	fgtst(pc),a3
	lea	fgtcall(pc),a0
	move.l	a2,(a0)
	sf	ST_SVON(a3)
	tst.b	ST_INR(a3)
	beq.w	.go
	move.w	ST_IDX(a3),d3
	addq.w	#1,ST_IDX(a3)
	cmp.w	#FMAXE,d3
	bhs.w	.go
	mulu.w	#E_SIZE,d3
	move.l	ST_CUR(a3),a2
	add.l	d3,a2
	tst.b	ST_STEP(a3)
	beq.w	.use
	move.l	a1,E_ADDR(a2)		; a step: record
	move.l	22(a1),E_SHP(a2)
	movem.w	28(a1),d4-d6
	movem.w	d4-d6,E_NANG(a2)
	movem.l	d0-d2,E_NPOS(a2)
	addq.w	#1,ST_N(a3)
	clr.w	E_OK(a2)
	tst.b	ST_FRESH(a3)
	bne.s	.use
	moveq	#0,d4			; the object drawn d4 times before in this frame
	move.l	ST_CUR(a3),a0
.rk	cmp.l	a2,a0
	beq.s	.rkd
	cmp.l	E_ADDR(a0),a1
	bne.s	.rk1
	addq.w	#1,d4
.rk1	lea	E_SIZE(a0),a0
	bra.s	.rk
.rkd	move.l	ST_OLD(a3),a0		; the same call of the step before
	move.w	ST_NOLD(a3),d5
	subq.w	#1,d5
	bmi.s	.use
.fo	cmp.l	E_ADDR(a0),a1
	bne.s	.fo1
	tst.w	d4
	beq.s	.found
	subq.w	#1,d4
.fo1	lea	E_SIZE(a0),a0
	dbf	d5,.fo
	bra.s	.use
.found	move.l	E_SHP(a0),d6
	cmp.l	E_SHP(a2),d6
	bne.s	.use			; another shape: no blend
	move.l	E_NANG(a0),E_OANG(a2)
	move.w	E_NANG+4(a0),E_OANG+4(a2)
	movem.l	E_NPOS(a0),d4-d6
	movem.l	d4-d6,E_OPOS(a2)
	bsr.w	FgtLim
.use	cmp.l	E_ADDR(a2),a1
	bne.s	.go
	tst.w	E_OK(a2)
	beq.s	.go
	move.w	ST_F(a3),d7
	cmp.w	#256,d7
	bhs.s	.go
	cmp.l	E_NPOS(a2),d0		; still the state of the step?
	bne.s	.go
	cmp.l	E_NPOS+4(a2),d1
	bne.s	.go
	cmp.l	E_NPOS+8(a2),d2
	bne.s	.go
	movem.w	28(a1),d4-d6
	cmp.w	E_NANG(a2),d4
	bne.s	.go
	cmp.w	E_NANG+2(a2),d5
	bne.s	.go
	cmp.w	E_NANG+4(a2),d6
	bne.s	.go
	move.l	a1,ST_SVA1(a3)		; keep the true values
	movem.w	d4-d6,ST_SVANG(a3)
	movem.l	34(a1),d4-d6
	movem.l	d4-d6,ST_SVPOS(a3)
	st	ST_SVON(a3)
	bsr.w	FgtMix
	movem.w	ST_MIX(a3),d4-d6
	movem.w	d4-d6,28(a1)
	movem.l	ST_MIX+6(a3),d4-d6
	movem.l	d4-d6,(sp)		; the saved d0-d2
	cmp.l	34(a1),d0		; the object has the position of the call
	bne.s	.go
	cmp.l	38(a1),d1
	bne.s	.go
	cmp.l	42(a1),d2
	bne.s	.go
	movem.l	d4-d6,34(a1)
.go
	IFD	BLENDLOG
	; Test build: for each draw of object BLENDLOG, 20 bytes in fgtlog: field,
	; ST_F, step, blend, angle y new, old, drawn, x new, old, drawn (low words).
	cmp.l	#BLENDLOG,a1
	bne.s	.nolog
	lea	fgtlogn(pc),a0
	move.l	(a0),d3
	addq.l	#1,(a0)
	move.l	(a0),$ec.w
	divu.w	#LOGMAX,d3		; a ring
	swap	d3
	mulu.w	#20,d3
	lea	fgtlog(pc),a0
	add.l	d3,a0
	move.l	ticks(pc),(a0)+
	move.w	ST_F(a3),(a0)+
	move.b	ST_STEP(a3),(a0)+
	move.b	ST_SVON(a3),(a0)+
	move.l	ST_CUR(a3),a2
	move.w	ST_IDX(a3),d3
	subq.w	#1,d3
	mulu.w	#E_SIZE,d3
	add.l	d3,a2
	move.w	E_NANG+2(a2),(a0)+
	move.w	E_OANG+2(a2),(a0)+
	move.w	30(a1),(a0)+
	move.w	E_NPOS+2(a2),(a0)+
	move.w	E_OPOS+2(a2),(a0)+
	move.w	2(sp),(a0)+
	move.l	a0,$e8.w
.nolog
	ENDC
	movem.l	(sp)+,d0-d7/a0-a1/a3
	move.l	(sp)+,a2
	pea	.ret(pc)
	move.l	fgtcall(pc),-(sp)
	rts
.ret	movem.l	d0/a0-a1,-(sp)
	lea	fgtst(pc),a0
	tst.b	ST_SVON(a0)
	beq.s	.r
	sf	ST_SVON(a0)
	move.l	ST_SVA1(a0),a1
	move.l	ST_SVANG(a0),28(a1)
	move.w	ST_SVANG+4(a0),32(a1)
	move.l	ST_SVPOS(a0),34(a1)
	move.l	ST_SVPOS+4(a0),38(a1)
	move.l	ST_SVPOS+8(a0),42(a1)
.r	movem.l	(sp)+,d0/a0-a1
	rts

; a2 = entry: E_OK = 1 if the turns and the moves of the step are small.
; Changes d4-d6.
FgtLim	moveq	#3-1,d4
	moveq	#0,d6
.a	move.w	E_NANG(a2,d6.w),d5
	sub.w	E_OANG(a2,d6.w),d5
	bpl.s	.a1
	neg.w	d5
.a1	cmp.w	#FTURN,d5
	bhi.s	.no
	addq.w	#2,d6
	dbf	d4,.a
	moveq	#3-1,d4
	moveq	#0,d6
.p	move.l	E_NPOS(a2,d6.w),d5
	sub.l	E_OPOS(a2,d6.w),d5
	bpl.s	.p1
	neg.l	d5
.p1	cmp.l	#FJUMP,d5
	bhi.s	.no
	addq.w	#4,d6
	dbf	d4,.p
	move.w	#1,E_OK(a2)
.no	rts

; a2 = entry, a3 = state, d7 = ST_F: ST_MIX = old + (new - old) * d7 / 256.
; Changes d4-d6.
FgtMix	moveq	#3-1,d4
	moveq	#0,d6
.a	move.w	E_NANG(a2,d6.w),d5
	sub.w	E_OANG(a2,d6.w),d5
	muls.w	d7,d5
	asr.l	#8,d5
	add.w	E_OANG(a2,d6.w),d5
	move.w	d5,ST_MIX(a3,d6.w)
	addq.w	#2,d6
	dbf	d4,.a
	moveq	#3-1,d4
	moveq	#0,d6
.p	move.l	E_NPOS(a2,d6.w),d5
	sub.l	E_OPOS(a2,d6.w),d5
	muls.w	d7,d5
	asr.l	#8,d5
	add.l	E_OPOS(a2,d6.w),d5
	move.l	d5,ST_MIX+6(a3,d6.w)
	addq.w	#4,d6
	dbf	d4,.p
	rts

fgteng	dc.l	0,0,0			; engine: draw ($79018, $7adfc), camera ($7a968)
fgtcall	dc.l	0			; FgtObj: the engine routine of this call
	CNOP	0,4
fgtst	ds.b	ST_SIZE			; the state of stage 2
	CNOP	0,4
fgttab	ds.b	2*FMAXE*E_SIZE		; the draw calls of the last two steps
	IFD	BLENDLOG
LOGMAX	= 600
fgtlogn	dc.l	0
fgtlog	ds.b	LOGMAX*20
	ENDC
