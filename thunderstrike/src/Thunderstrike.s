; Thunderstrike WHDLoad v1.1, 27.10.2017, StingRay
; - copperlist problem fixed
; - manual protection completely disabled
; - patches converted to patch list, WHDLoad v10+ required
; - version check added
; - 68000 quitkey support
; - default quitkey changed to Del
; - blitter wait patches are only installed on 68010+ machines
; - button wait code simplified, resload_Delay is used now
; - WHDLoad v17+ features used (config), so v17+ is now required
;
; Enhanced slave version 2.0, 04.12.2026
; - the game program and its stack are in fast memory (ExpMem) on a 68020 or better
; - the main loop draws the 3D window in a buffer in fast memory, with the CPU only
; - fixed step rate: a step of the game world each 6 fields (8.33 each second)
; - frames between the steps show positions between the last two steps
; - a fast machine that is late does steps without a drawn frame
; - the step takes the same time on PAL and NTSC
; - the craft selection screen has a lowest time for a pass
; - the next frame starts at once after a screen swap, and each frame is drawn for
;   the field in which the display shows it
; - a new object does not move from the place of the object that had its slot
; - the text in the 3D window goes to the draw buffer
; - the frame interrupt handler ignores an interrupt without a request

	INCDIR	Include:
	INCLUDE	whdload.i

GAME	= $400			; load address of the game program in chip memory
GAMELEN	= $26800		; length of the game program on the disk
TEXT	= $1c			; the program has a 28-byte header, then the text
; The copper lists of the game, as offsets in the text. The copper reads them from chip
; memory.
COPLO	= $456-GAME-TEXT
COPHI	= $732-GAME-TEXT
PROGSIZE = $28000		; ExpMem: the game program
BUFSIZE	= $8000			; then the draw buffer (ExpMem is a multiple of $1000)
STKSIZE	= $2000			; then the stack of the game
FASTSIZE = PROGSIZE+BUFSIZE+STKSIZE

HEADER	SLAVE_HEADER		; ws_Security+ws_ID
	dc.w	17		; ws_Version
	dc.w	7		; ws_Flags
	dc.l	$80000		; ws_BaseMemSize
	dc.l	0		; ws_ExecInstall
	dc.w	Patch-HEADER	; ws_GameLoader
	dc.w	0		; ws_CurrentDir
	dc.w	0		; ws_DontCache
	dc.b	0		; ws_keydebug
	dc.b	$46		; ws_keyexit
_expmem	dc.l	-FASTSIZE	; ws_ExpMem, optional
	dc.w	.name-HEADER	; ws_name
	dc.w	.copy-HEADER	; ws_info
	dc.w	.info-HEADER	; ws_copy

; v16
	dc.w	0		; ws_kickname
	dc.l	0		; ws_kicksize
	dc.w	0		; ws_kickcrc

; v17
	dc.w	.config-HEADER	; ws_config


.config	dc.b	"BW"
	dc.b	0

.name	dc.b	"Thunderstrike",0
.copy	dc.b	"1990 Millennium",0
.info	dc.b	"installed by Dark Angel & StingRay",10
	dc.b	"V1.1 (27.10.2017)",10
	dc.b	"Custom enhanced slave",10
	dc.b	"https://github.com/arttu76/enhanced-whd-slaves",10
	dc.b	"Version 2.0 "
	INCBIN	".date"
	dc.b	0
	CNOP	0,4


Patch
	lea	resload(pc),a1
	move.l	a0,(a1)
	move.l	a0,a6

	move.l	#1,d0
	move.l	d0,d1
	jsr	resload_SetCACR(a6)

	lea	TAGLIST(pc),a0
	jsr	resload_Control(a6)

	lea	$300.w,a0
	move.l	#-2,(a0)
	move.l	a0,$dff080

	bsr.w	FieldRate
	IFD	FRAMECOUNT
	lea	$d0.w,a0		; test build: the counters start at 0
	moveq	#12-1,d0
.clr	clr.l	(a0)+
	dbf	d0,.clr
	ENDC

; load game
	move.l	#$2C00,d0
	move.l	#GAMELEN,d1
	moveq	#1,d2
	lea	GAME.W,a0
	move.l	a0,a5
	move.l	d1,d5
	jsr	resload_DiskLoad(a6)
	move.l	d5,d0
	move.l	a5,a0
	jsr	resload_CRC16(a6)
	cmp.w	#$f77a,d0			; SPS 406
	beq.b	.ok
	pea	(TDREASON_WRONGVER).w
	bra.w	EXIT
.ok

; Enhanced slave version: run the game program from ExpMem.
; a5 = base of the program that runs
	IFND	NOFAST
	move.l	CPUFLAGS(pc),d0
	btst	#1,d0			; AFB_68020
	beq.b	.nofast			; a 68000 has no gain from this
	move.l	_expmem(pc),d0
	beq.b	.nofast
	; Only real fast memory has a gain. Chip memory ends at $200000 at most, and
	; the memory from $c00000 to $dfffff is on the chip memory bus.
	cmp.l	#$200000,d0
	blo.b	.nofast
	cmp.l	#$c00000,d0
	blo.b	.isfast
	cmp.l	#$e00000,d0
	blo.b	.nofast
.isfast	move.l	d0,a1
	lea	GAME.w,a0
	move.w	#GAMELEN/4-1,d1
.copy	move.l	(a0)+,(a1)+
	dbf	d1,.copy
	move.l	d0,a5
	sub.l	#GAME,d0
	lea	_delta(pc),a0
	move.l	d0,(a0)
	IFD	ILLFILL
	; Test build: fill the code and the variables of the chip memory copy with
	; ILLEGAL. Only the copper lists and the sound data stay. Code that still
	; uses the copy then fails at once.
	lea	GAME.w,a0
	moveq	#(TEXT+COPLO)/2-1,d1
.ill1	move.w	#$4afc,(a0)+
	dbf	d1,.ill1
	lea	(GAME+TEXT+COPHI).w,a0
	move.w	#($13000-GAME-TEXT-COPHI)/2-1,d1
.ill2	move.w	#$4afc,(a0)+
	dbf	d1,.ill2
	ENDC
	IFND	NOBUF
	move.l	_expmem(pc),d0
	add.l	#PROGSIZE,d0
	lea	_buf(pc),a0
	move.l	d0,(a0)
	lea	_catch(pc),a0
	st	(a0)
	ENDC
	IFND	NOSTACK
	; the game sets its stack with "lea $41000,sp": give it the end of ExpMem
	move.l	_expmem(pc),d0
	add.l	#FASTSIZE,d0
	cmp.l	#$41000,$7b6-GAME(a5)
	bne.b	.nofast
	move.l	d0,$7b6-GAME(a5)
	ENDC
.nofast
	ENDC

; Relocate the program. The game has the relocation table of an Atari ST program after
; its text: the offset of the first long word, then one byte for each next one (the
; distance, 1 = 254 bytes and no long word, 0 = end). Some of the long words are not
; addresses but copper instructions that set the low word of COP1LC ($0082xxxx). They
; get the chip memory address, because the copper lists run from chip memory.
	lea	TEXT(a5),a0
	move.l	a0,d2			; base for the program that runs
	move.l	#GAME+TEXT,d3		; base for the copper instructions
	move.l	a0,a1
	add.l	2(a5),a1		; relocation table
	moveq	#0,d0			; offset in the text
	add.l	(a1)+,d0
.rel	move.l	d2,d4
	cmp.l	#$00800000,(a0,d0.l)
	blo.b	.r1
	move.l	d3,d4
.r1	add.l	d4,(a0,d0.l)
.rnext	moveq	#0,d1
	move.b	(a1)+,d1
	beq.b	.rdone
	cmp.b	#1,d1
	bne.b	.r2
	add.l	#254,d0
	bra.b	.rnext
.r2	add.l	d1,d0
	bra.b	.rel
.rdone
	bsr.w	CopCopy			; the first copy of the copper lists

; install blitter wait patches (68010+ only)
	move.l	CPUFLAGS(pc),d0
	lsr.l	#1,d0			; carry: AFB_68010 bit
	bcc.b	.done


	move.l	a5,a0
	lea	(a5),a2
	add.l	#GAMELEN-8,a2
.loop	addq.l	#2,a0
	cmp.l	a2,a0
	bge.b	.done
	cmp.l	#$584E71,2(a0)
	bne.b	.loop
	lea	WaitBlitD3(pc),a1
	cmp.w	#$3D43,(a0)
	beq.b	.patchblit
	lea	WaitBlitD2(pc),a1
	cmp.w	#$3D42,(a0)
	beq.b	.patchblit
	lea	WaitBlitD0_A0(pc),a1
	cmp.w	#$3140,(a0)
	beq.b	.patchblit
	lea	WaitBlitD0(pc),a1
.patchblit
	move.w	#$4EB9,(a0)+
	move.l	a1,(a0)+
	bra.b	.loop

.done

; set default DMA
	move.w	#$83c0,$dff096

	lea	PLGAME(pc),a0
	lea	TEXT(a5),a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)

; enhanced slave version: fill plain polygons with the CPU. The draw buffer needs
; this, because the blitter cannot write to it. Without the buffer it is faster on
; a 68020 or better.
	move.l	_buf(pc),d0
	bne.b	.fill
	move.l	CPUFLAGS(pc),d0
	btst	#1,d0			; AFB_68020
	beq.b	.nofill
.fill	lea	PLFILL(pc),a0
	lea	TEXT(a5),a1
	move.l	resload(pc),a2
	jsr	resload_Patch(a2)
.nofill
	move.l	resload(pc),a2
	jsr	resload_FlushCache(a2)

	jmp	$7aa-GAME(a5)		; after the relocation code of the game


PLGAME	PL_START

; v1.0 patches by Dark Angel
	PL_P	$316,SetCop
	PL_P	$22e0,RANDOM
	PL_PS	$fb4,CheckButtonWait
	PL_P	$562,Loader


; v1.1 patches by StingRay
	PL_R	$3a02		; completely disable manual protection 
	PL_PSS	$9d80,FixKbd,2	; fix delay in keyboard interrupt
	PL_PS	$9d0a,.checkquit
	PL_S	$9d16,4

; enhanced slave version
	PL_PS	$a27a-GAME-TEXT,CopSync
	PL_PS	$12f2e-GAME-TEXT,AudPtr
	IFND	NOBUF
	PL_PS	$2768-GAME-TEXT,SetWin
	PL_PSS	$2746-GAME-TEXT,ShowBuf,2
	PL_P	$25cc-GAME-TEXT,Clear0
	PL_P	$25d4-GAME-TEXT,Clear1
	PL_P	$2676-GAME-TEXT,CopyF2B
	PL_P	$268a-GAME-TEXT,CopyB2F
	PL_PS	$c970-GAME-TEXT,TextA
	PL_PS	$c99a-GAME-TEXT,TextB
	PL_PS	$ca5e-GAME-TEXT,TextA
	PL_PS	$ca8a-GAME-TEXT,TextB
	PL_PS	$cb84-GAME-TEXT,TextA
	PL_PS	$cb92-GAME-TEXT,TextB
	PL_PS	$cc3e-GAME-TEXT,TextA
	PL_PS	$cc4c-GAME-TEXT,TextB
	ENDC
	IFND	NOSTEP
	PL_PSS	$1d66-GAME-TEXT,LoopTop,4
	PL_PSS	$1ed4-GAME-TEXT,PreRender,2
	PL_PSS	$1ee0-GAME-TEXT,PolyGate,2
	PL_PS	$1f8a-GAME-TEXT,PostRender
	PL_PS	$1fac-GAME-TEXT,CountStep
	PL_PS	$1f68-GAME-TEXT,Every16
	PL_PS	$12924-GAME-TEXT,Sfx
	PL_P	$2790-GAME-TEXT,SwapPace
	IFD	CLIPTEST
	PL_PS	$9a1c-GAME-TEXT,ClipChk
	ENDC
	PL_PS	$4b96-GAME-TEXT,BornBang
	PL_PS	$531c-GAME-TEXT,BornShot
	PL_PS	$584e-GAME-TEXT,BornFire
	PL_PS	$58f0-GAME-TEXT,BornFire
	PL_P	$6f46-GAME-TEXT,BornNew
	ENDC
	PL_END

.checkquit
	clr.w	d0
	move.b	$c00(a1),d0
	ror.b	d0
	not.b	d0
	
	cmp.b	HEADER+ws_keyexit(pc),d0
	bne.b	.noquit
	pea	(TDREASON_OK).w
	bra.w	EXIT

.noquit	rts



PLFILL	PL_START
	IFND	NOCPUFILL
	PL_PS	$e178-GAME-TEXT,SolidPoly
	ENDC
	PL_END

FixKbd	movem.l	d0/d1,-(a7)
	moveq	#3-1,d1
.loop	move.b	$dff006,d0
.wait	cmp.b	$dFF006,d0
	beq.b	.wait
	dbf	d1,.loop
	movem.l	(a7)+,d0/d1
	rts



; a1 = copper list in the program that runs. The copper gets the list in chip memory.
SetCop	lea	$dff000,a0
.loop	move.l	4(a0),d0
	and.l	#$1FF00,d0
	cmp.l	#16<<8,d0
	bne.b	.loop
	move.l	a1,d0
	sub.l	_delta(pc),d0
	cmp.l	#GAME+GAMELEN,d0	; a list in the program that runs?
	bhs.b	.set
	move.l	d0,a1			; yes, use its copy in chip memory
.set	move.l	a1,$80(a0)
	move.l	a1,$84(a0)
	rts

; Enhanced slave version. The sound routine of the game starts a sample: d1 = length,
; a5 = sample in the program that runs, a4 = audio channel registers. The sound
; hardware reads chip memory only, so give it the same sample in the chip memory copy
; of the program. The samples are fixed data.
AudPtr	move.w	d1,4(a4)
	move.l	d0,-(sp)
	move.l	a5,d0
	sub.l	_delta(pc),d0
	cmp.l	#GAME+GAMELEN,d0
	blo.b	.chip
	move.l	a5,d0
.chip	move.l	d0,(a4)
	move.l	(sp)+,d0
	rts

; Enhanced slave version. The frame interrupt of the game calls this. The game changes
; colors and pointers in the copper lists of the program that runs (ExpMem). Copy the
; copper lists to chip memory, where the copper reads them.
CopSync	move.w	$dff01e,d0
	and.w	#5,d0			; the requests that this handler serves
	bne.b	.real
	; No request. On a fast CPU the handler can start a second time, because the
	; chipset has not yet cleared the request when the handler returns. Leave, so
	; that the counters and the sound of the game run once for each field.
	addq.l	#4,sp
	movem.l	(sp)+,d0-d7/a0-a6
	rte
.real	btst	#0,d0
	beq.b	.nf
	IFD	FLIPTEST
	bsr.w	ShownChk
	ENDC
	lea	_fields(pc),a0
	move.l	$dff004,d0		; the line of this interrupt
	lsr.l	#8,d0
	and.w	#$1ff,d0
	move.w	d0,_irqline-_fields(a0)
	moveq	#0,d0
	move.w	_lines(pc),d0
	add.l	d0,_tl-_fields(a0)
	move.l	_inc(pc),d0
	add.l	d0,(a0)
	IFD	FRAMECOUNT
	lea	_rawfields(pc),a0
	addq.l	#1,(a0)
	move.l	(a0),$fc.w
	ENDC
	IFD	LATLOG
	; Test build: the time from a change of the mouse x to the field that shows
	; the first frame of the step that read it. $e0 = number of changes
	; measured, $e4 = sum of the times, $e8 = longest time, in units of 1/6
	; PAL field. The interrupt sees a change one field after it happened.
	lea	(V_MOUSEX).l,a0
	add.l	_delta(pc),a0
	move.w	(a0),d0
	lea	_lastmx(pc),a0
	cmp.w	(a0),d0
	beq.b	.nomx
	move.w	d0,(a0)
	tst.b	_latst-_lastmx(a0)
	bne.b	.nomx
	move.l	_fields(pc),_latat-_lastmx(a0)
	move.b	#1,_latst-_lastmx(a0)
.nomx
	ENDC
.nf
CopCopy	move.l	_delta(pc),d0
	beq.b	.no
	lea	(GAME+TEXT+COPLO).w,a1
	lea	(a1,d0.l),a0
	move.w	#(COPHI-COPLO)/4-1,d0
.cp	move.l	(a0)+,(a1)+
	dbf	d0,.cp
.no
	IFD	FLIPTEST
	bsr.w	ShownNew
	ENDC
	lea	$dff000,a0
	rts

;---------------------------------------------------------------------------
; Enhanced slave version: fixed step rate.
;
; The main loop of the game does one step of the game world and then draws one
; frame. So the step rate follows the frame rate. These hooks do a step
; of the world only each STEP fields. The frames between two steps show the
; camera and the objects at positions between the last two steps.
;
; STEP = 6 gives 8.33 steps each second. That is the speed of the original slave
; on an accelerated Amiga (8.3 to 8.8). An Amiga 500 does 5.5 steps each second
; in the opening scene of a round (STEP = 9), which feels slow next to that.

	IFND	STEP
STEP	= 6			; PAL fields for one step of the game world
	ENDC
; The slave counts time in units: a PAL field is 6 units and an NTSC field is 5
; units. So a step takes the same time on both.
PALINC	= 6
NTSCINC	= 5
TICK	= STEP*PALINC		; units for one step
DEBT	= 4*TICK		; later than this: do not catch up, continue from now
MAXSKIP	= 3			; steps in a row without a drawn frame
MAXOBJ	= 32
	IFND	JUMP
JUMP	= $1000			; a larger move in one step is not interpolated
	ENDC
TURNMAX	= 48			; a larger turn in one step is not interpolated

; game addresses
G_INPUT	= $45be			; first call of the main loop
G_CLEAR	= $25d4			; clear the draw screen
G_CELLS	= $5268			; d4/d5 = position of the player: set the map cell variables
G_VIEW1	= $9286
G_VIEW2	= $92b6
G_FLIP	= $2746			; swap the screens
G_WAIT	= $273a			; wait for the next field
G_GROUND1 = $8066		; polygons of the ground, two calls
G_GROUND2 = $8150
G_HUD	= $1efe			; the instruments, after the polygons are drawn
G_VISIBLE = $ae90		; count the enemies in the list of visible objects
G_SWAP	= $2778			; show the drawn screen, wait for the next field
G_RENDER = $1ed4		; main loop: start of the part that draws
V_SFXOFF = $3e18		; not 0: no sound effects
V_FLAG	= $3e16
V_COUNT	= $3dfa			; counter of the main loop
V_MOUSEX = $a434		; mouse position, x and y
V_MOUSEY = $a436
V_THRUST = $a42a		; left mouse button is down
V_FIRE	= $a42d			; right mouse button was pressed
V_ENERGY = $611c		; energy of the player, 31 at the start. Negative: the player dies
V_END	= $3e00			; not 0: the round is complete, counts the steps since then
V_LABELS = $a5e2		; end of the list of pods that get a name in the view
V_HEAD	= $5374			; camera heading, an angle in the low byte
V_HEIGHT = $537e		; camera height
V_POSX	= $538a			; position of the player
V_POSZ	= $538c
V_NOBJ	= $9284			; number of object slots
V_OBJ	= $e99a			; objects, 64 bytes each: 0 x, 2 y, 4 z, 18/20/22 angles, 30 kind
OBJSIZE	= 64

; a0 = address \1 of the program that runs
GADR	MACRO
	lea	(\1).l,\2
	add.l	_delta(pc),\2
	ENDM

; Main loop, top. Do a step of the world when STEP fields have passed, else go
; to the part that draws.
LoopTop	movem.l	d0-d1/a0-a1,-(sp)
	IFND	NOBUF
	bsr.w	UseBuf
	ENDC
	lea	_fields(pc),a1
	move.l	(a1),d0
	; A pause since the last swap: another part of the game can have drawn on
	; the screens.
	move.l	d0,d1
	sub.l	_flipat-_fields(a1),d1
	cmp.l	#4*PALINC,d1
	bls.b	.own
	bsr.w	RowsOff
.own
	move.l	d0,d1
	sub.l	_lasttop-_fields(a1),d1		; duration of the last frame
	move.l	d0,_lasttop-_fields(a1)
	cmp.l	#TICK,d1
	shs	_slow-_fields(a1)		; the machine draws slower than the step rate
	tst.b	_catch-_fields(a1)
	beq.b	.act
	; With the draw buffer the time that counts is the time at which the display
	; shows the frame of this pass. If the next step is due by then, do it now.
	bsr.w	TNow
	move.l	d0,_ttop-_fields(a1)
	moveq	#0,d0
	move.w	_dur(pc),d0
	add.w	_pre(pc),d0
	bsr.w	ShowTime
.act	move.l	d0,d1
	sub.l	_laststep-_fields(a1),d1
	IFD	ALLSTEP
	st	_slow-_fields(a1)		; test build: a step in each pass
	bra.w	.plain
	ELSE
	cmp.l	#TICK,d1
	blt.w	.nostep
	ENDC
	move.b	_catch-_fields(a1),d0
	beq.b	.plain
	; With catch-up: each step is due TICK after the one before. A machine that
	; is late does steps without drawn frames (PreRender). After a long pause the
	; time that is left over is dropped.
	sf	_slow-_fields(a1)
	cmp.l	#DEBT,d1
	sge	_fresh-_fields(a1)
	blt.b	.add
	IFD	FRAMECOUNT
	sub.l	#TICK,d1
	add.l	d1,_dropped-_fields(a1)
	move.l	_dropped-_fields(a1),$ec.w
	ENDC
	bra.b	.rebase
	; Without catch-up (68000, or no fast memory): a machine that is slower than
	; the step rate does one step for each pass, as the original game does.
.plain	cmp.l	#2*TICK,d1
	shs	_fresh-_fields(a1)		; the first step after a pause
	tst.b	_slow-_fields(a1)
	bne.b	.rebase
	cmp.l	#2*TICK,d1
	bhs.b	.rebase
.add	move.l	_laststep-_fields(a1),d0
	add.l	#TICK,d0
	bra.b	.now
.rebase	move.l	(a1),d0
.now	move.l	d0,_laststep-_fields(a1)
	st	_stepped-_fields(a1)
	IFD	LATLOG
	cmp.b	#1,_latst-_fields(a1)
	bne.b	.nolat
	move.b	#2,_latst-_fields(a1)
.nolat
	ENDC
	IFND	NOSTEPWAIT
	bsr.w	WaitFlip		; the step can write to the hidden screen
	ENDC
	; the last step becomes the old state
	lea	_cur(pc),a0
	lea	_old(pc),a1
	move.w	#(SNAPLEN/2)-1,d0
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
	; The step reads values that the drawing part left: the view position of
	; each object and the number of enemies in view. The last frame made them
	; from a state between two steps. Make them again from the state of the
	; last step, as the original game has them here.
	lea	_blended(pc),a0
	tst.b	(a0)
	beq.b	.trueview
	sf	(a0)
	movem.l	d2-d7/a2-a6,-(sp)
	GADR	G_VIEW1,a0
	jsr	(a0)
	GADR	G_VIEW2,a0
	jsr	(a0)
	GADR	G_VISIBLE,a0
	jsr	(a0)
	movem.l	(sp)+,d2-d7/a2-a6
.trueview
	IFD	TAPE
	; Test build: input from the step number, the same in each run: steering,
	; height, thrust and fire.
	GADR	V_COUNT,a0
	move.w	(a0),d0
	moveq	#63,d1
	and.w	d0,d1
	cmp.w	#32,d1
	blo.b	.t1
	eor.w	#63,d1
.t1	sub.w	#16,d1
	muls.w	#5,d1
	add.w	#128,d1
	GADR	V_MOUSEX,a0
	move.w	d1,(a0)
	moveq	#31,d1
	and.w	d0,d1
	cmp.w	#16,d1
	blo.b	.t2
	eor.w	#31,d1
.t2	lsl.w	#2,d1
	add.w	#40,d1
	move.w	d1,V_MOUSEY-V_MOUSEX(a0)
	btst	#5,d0
	sne	V_THRUST-V_MOUSEX(a0)
	moveq	#3,d1
	and.w	d0,d1
	seq	V_FIRE-V_MOUSEX(a0)
	ENDC
	IFD	FREEZE
	; Test build: stop before step FREEZE+1, with the interrupts off, so that a
	; debugger can read the state after FREEZE steps.
	GADR	V_COUNT,a0
	cmp.w	#FREEZE,(a0)
	bne.b	.nofrz
	move.w	#$7fff,$dff09a
	move.l	#$46524f5a,$f0.w		; "FROZ"
.frz	bra.b	.frz
.nofrz
	ENDC
	IFD	PODTEST
	; Test build: make object 2 a pod in front of the player.
	GADR	$e99a+2*64,a0
	move.w	#PODTEST,30(a0)
	GADR	V_POSX,a1
	move.w	(a1),(a0)
	move.w	2(a1),d0
	add.w	#$300,d0
	move.w	d0,4(a0)
	ENDC
	IFD	DIETEST
	; Test build: the player dies after DIETEST steps.
	GADR	V_COUNT,a0
	cmp.w	#DIETEST,(a0)
	bne.b	.nodie
	GADR	V_ENERGY,a0
	move.w	#-1,(a0)
.nodie
	ENDC
	IFD	ENDTEST
	; Test build: start the end of the round after ENDTEST steps.
	GADR	V_COUNT,a0
	cmp.w	#ENDTEST,(a0)
	blo.b	.noend
	GADR	V_END,a0
	addq.w	#1,(a0)
.noend
	ENDC
	movem.l	(sp)+,d0-d1/a0-a1
	GADR	V_FLAG,a0
	clr.b	(a0)
	GADR	G_INPUT,a0
	jmp	(a0)				; returns into the main loop

.nostep	sf	_stepped-_fields(a1)
	IFD	DIFFTEST
	IFND	DIFFSTEP
	bsr.w	DiffSave
	ENDC
	ENDC
	movem.l	(sp)+,d0-d1/a0-a1
	GADR	G_RENDER,a0
	move.l	a0,(sp)				; continue at the part that draws
	GADR	G_CLEAR,a0
	jmp	(a0)

; Main loop, before the part that draws. After a step, take the new state. Then
; give the game the state for this frame.
PreRender
	lea	_stepped(pc),a0
	tst.b	(a0)
	beq.b	.nost
	lea	_hudpre(pc),a1			; the counters before this step's frame
	bsr.w	HudGet
	lea	_quiet(pc),a0
	sf	(a0)
	GADR	V_LABELS,a0			; the pods that this step gave a label
	lea	_labels(pc),a1
	move.l	(a0),(a1)
	lea	_cur(pc),a1
	bsr.w	Snap
	IFD	IDTEST
	bsr.w	IdLog
	ENDC
	bsr.w	Births
	move.b	_fresh(pc),d0
	beq.b	.dec
	lea	_cur(pc),a0			; no old state: no movement
	lea	_old(pc),a1
	move.w	#(SNAPLEN/2)-1,d0
.cp	move.w	(a0)+,(a1)+
	dbf	d0,.cp
	; Catch-up: when the next step is due already, this pass draws no frame.
	; It still does all parts of the pass that are not drawing.
.dec	lea	_skip(pc),a0
	sf	(a0)
	IFD	SKIPTEST
	GADR	V_COUNT,a1
	moveq	#3,d0
	and.w	(a1),d0
	beq.b	.draw			; test build: a frame for each 4th step only
	bra.b	.noframe
	ENDC
	move.b	_catch(pc),d0
	beq.b	.draw
	move.l	_fields(pc),d0
	sub.l	_laststep(pc),d0
	cmp.l	#TICK,d0
	blt.b	.draw
	cmp.b	#MAXSKIP,_skipped-_skip(a0)
	bhs.b	.draw
.noframe
	st	(a0)
	addq.b	#1,_skipped-_skip(a0)
	bra.w	.go			; the view lists from the state of the step
.draw	clr.b	_skipped-_skip(a0)
	bra.b	.old
	; A frame without a step draws the same as the frame of the step: give the
	; drawing part its counters from before that frame, and no sound effects.
.nost	lea	_hudpost(pc),a1
	bsr.w	HudGet
	lea	_hudpre(pc),a1
	bsr.w	HudPut
	; The step puts each pod on a list, and the drawing part takes the list
	; empty when it prints the names of the pods. Give it the list again.
	move.l	_labels(pc),d0
	beq.b	.nolab
	GADR	V_LABELS,a0
	move.l	d0,(a0)
.nolab
	; The drawing part reads the counter of the passes: the scanner blinks with
	; it. Give it the value that the frame of the step had.
	GADR	V_COUNT,a0
	subq.w	#1,(a0)
	lea	_quiet(pc),a0
	st	(a0)
	sf	_skip-_quiet(a0)
.old	move.l	_fields(pc),d7
	move.b	_catch(pc),d0
	beq.b	.t
	; The frame shows the state of the time at which the display shows it:
	; the first field after the swap. _dur is the time from here to the swap
	; in the last frames.
	bsr.w	TNow
	lea	_t0(pc),a0
	move.l	d0,(a0)
	move.b	_stepped(pc),d1
	bne.b	.t0
	sub.l	_ttop(pc),d0			; the time from the top of the pass to here
	cmp.l	#1000,d0
	bhi.b	.t0
	move.w	d0,_pre-_t0(a0)
.t0	moveq	#0,d0
	move.w	_dur(pc),d0
	bsr.w	ShowTime
	move.l	d0,d7
	IFD	PACELOG
	move.l	d0,_pred-_t0(a0)
	ENDC
.t	move.b	_slow(pc),d0
	bne.b	.go				; slow machine: draw the new state
	sub.l	_laststep(pc),d7
	bpl.b	.t1
	moveq	#0,d7
.t1	cmp.l	#TICK,d7
	bge.b	.go
	IFND	NOBLEND
	bsr.w	Blend
	lea	_blended(pc),a0
	st	(a0)
	ELSE
	nop				; test build: the same length
	nop
	nop
	nop
	nop
	ENDC
.go
	IFD	BLENDLOG
	; Test build: record what each frame draws, 8 bytes for each frame at
	; BLENDLOG in chip memory: field, player z, roll of the player craft,
	; end of round counter. The long word at $f4 has the number of frames.
	GADR	V_END,a0
	tst.w	(a0)
	beq.b	.nolog
	lea	_logn(pc),a1
	move.l	(a1),d0
	cmp.l	#1024,d0
	bhs.b	.nolog
	addq.l	#1,(a1)
	move.l	(a1),$f4.w
	lsl.l	#3,d0
	lea	BLENDLOG,a1
	add.l	d0,a1
	move.l	_fields(pc),d0
	move.w	d0,(a1)+
	GADR	V_POSZ,a0
	move.w	(a0),(a1)+
	GADR	V_OBJ+22,a0
	move.w	(a0),(a1)+
	GADR	V_END,a0
	move.w	(a0),(a1)+
.nolog
	ENDC
	IFD	DIFFSTEP
	; Test build, with DIFFTEST: record what the drawing part changes in a pass
	; with a step.
	move.b	_stepped(pc),d0
	beq.b	.nods
	bsr.w	DiffSave
.nods
	ENDC
	IFD	CLIPTEST
	; Test build: each frame has a random position and heading of the camera.
	IFNE	CLIPTEST-1
	move.b	_skip(pc),d0
	bne.b	.nopose
	bsr.w	ClipPose
.nopose
	ENDC
	ENDC
	GADR	G_VIEW1,a0
	jsr	(a0)
	GADR	G_VIEW2,a0
	jmp	(a0)

; Main loop, after the part that draws. Give the game its real state back.
PostRender
	move.b	_skip(pc),d0
	bne.b	.noswap			; a step without a frame
	moveq	#TICK,d7
	bsr.w	Blend
	lea	_quiet(pc),a0
	tst.b	(a0)
	beq.b	.st
	sf	(a0)
	lea	_hudpost(pc),a1
	bsr.w	HudPut
	GADR	V_COUNT,a0
	addq.w	#1,(a0)
.st
	IFD	DIFFTEST
	bsr.w	DiffMark
	ENDC
	IFD	PIXTEST
	bsr.w	PixChk
	ENDC
	IFD	SLOWDRAW
	; Test build: each frame takes SLOWDRAW fields more.
	move.l	_fields(pc),d0
	add.l	#SLOWDRAW*PALINC,d0
.slow	cmp.l	_fields(pc),d0
	bhi.b	.slow
	ENDC
	IFND	FIELDWAIT
	move.l	_buf(pc),d0
	bne.b	.early
	ENDC
	GADR	G_SWAP,a0
	jsr	(a0)
	bra.b	.shown
	; With the draw buffer the next pass does not write to a screen at once. So
	; do not wait for the field here: WaitFlip waits before the first write.
.early	GADR	G_FLIP,a0
	jsr	(a0)
	lea	_flipat(pc),a0
	move.l	_fields(pc),(a0)
	bsr.w	TNow			; the time that this frame took
	sub.l	_t0(pc),d0
	cmp.l	#2000,d0
	bls.b	.dur
	move.l	#2000,d0
.dur	add.w	_dur(pc),d0
	lsr.w	#1,d0
	move.w	d0,_dur-_flipat(a0)
	IFD	PACELOG
	; Test build: was the frame shown in the field for which it was drawn?
	; $e0 = yes, $e4 = shown later, $e8 = shown sooner.
	move.l	(a0),d0
	add.l	_inc(pc),d0
	cmp.l	_pred(pc),d0
	beq.b	.hit
	bhi.b	.later
	addq.l	#1,$e8.w
	bra.b	.pl
.later	addq.l	#1,$e4.w
	bra.b	.pl
.hit	addq.l	#1,$e0.w
.pl
	ENDC
.shown
	IFD	LATLOG
	lea	_latst(pc),a0
	cmp.b	#2,(a0)
	bne.b	.nolat
	clr.b	(a0)
	move.l	_fields(pc),d0
	add.l	_inc(pc),d0
	sub.l	_latat(pc),d0
	cmp.l	#600,d0
	bhi.b	.nolat			; not in a round
	addq.l	#1,$e0.w
	add.l	d0,$e4.w
	cmp.l	$e8.w,d0
	bls.b	.nolat
	move.l	d0,$e8.w
.nolat
	ENDC
	lea	_frames(pc),a0
	addq.l	#1,(a0)
	IFD	FRAMECOUNT
	move.l	(a0),$f8.w
	ENDC
.noswap
	IFD	PIXTEST
	move.b	_skip(pc),d0
	beq.b	.pk
	lea	_pixok(pc),a0
	sf	(a0)
.pk
	ENDC
	moveq	#0,d0
	rts

; Wait until the display shows the screen of the last swap. The frame interrupt
; copies the copper lists after the last line of the display. From then on the
; other screen is hidden.
WaitFlip
	IFD	NOFLIPWAIT
	rts				; test build: no wait
	ENDC
	move.l	d0,-(sp)
.w	move.l	_fields(pc),d0
	cmp.l	_flipat(pc),d0
	beq.b	.w
	move.l	(sp)+,d0
	rts

; d0 = the time now, in display lines. The frame interrupt adds the lines of a
; field to _tl. The beam position gives the lines since the interrupt.
TNow	movem.l	d1-d2,-(sp)
.again	move.l	_fields(pc),d2
	move.l	_tl(pc),d0
	move.l	$dff004,d1
	cmp.l	_fields(pc),d2
	bne.b	.again
	bsr.b	SinceIrq
	add.l	d1,d0
	movem.l	(sp)+,d1-d2
	rts
; d1 = VPOSR and VHPOSR: d1 = lines since the frame interrupt
SinceIrq
	lsr.l	#8,d1
	and.l	#$1ff,d1
	sub.w	_irqline(pc),d1
	bpl.b	.p
	add.w	_lines(pc),d1
	bpl.b	.p
	moveq	#0,d1
.p	rts

; d0 = lines of work until the swap of a frame: d0 = the value of _fields when
; the display shows that frame. That is after the first frame interrupt that
; follows the swap.
ShowTime
	movem.l	d1-d3,-(sp)
	move.l	d0,d3
.again	move.l	_fields(pc),d2
	move.l	$dff004,d1
	cmp.l	_fields(pc),d2
	bne.b	.again
	bsr.b	SinceIrq
	add.l	d1,d3			; lines from the last interrupt to the swap
	moveq	#0,d1
	move.w	_lines(pc),d1
	add.l	_inc(pc),d2
	moveq	#8-1,d0
.n	cmp.l	d1,d3
	blo.b	.done
	sub.l	d1,d3
	add.l	_inc(pc),d2
	dbf	d0,.n
.done	move.l	d2,d0
	movem.l	(sp)+,d1-d3
	rts

; Replaces the routine that swaps the screens and waits for the next field. The
; craft selection screen uses it, and that screen moves and turns its objects
; by a fixed amount in each pass. So a pass takes PACE fields at least. An
; Amiga 500 needs about 5 fields for a pass and never waits here.
PACE	= 3
SwapPace
	bsr.w	RowsOff
	move.l	a0,-(sp)
	GADR	G_FLIP,a0
	jsr	(a0)
	GADR	G_WAIT,a0
	jsr	(a0)
	lea	_lastswap(pc),a0
.w	move.l	_fields(pc),d0
	sub.l	(a0),d0
	cmp.l	#PACE*PALINC,d0
	blo.b	.w
	move.l	_fields(pc),(a0)
	movea.l	(sp)+,a0
	rts

; Find the field rate: the highest line that the beam reaches in a field is 312
; on PAL and 262 on NTSC. Set the time units for one field.
FieldRate
	movem.l	d0-d3/a0,-(sp)
	lea	$dff004,a0
	moveq	#0,d2			; highest line
	moveq	#2,d3			; pass the start of a field two times
	moveq	#0,d1			; line of the read before
.rd	move.l	(a0),d0
	lsr.l	#8,d0
	and.w	#$1ff,d0
	move.w	d0,-(sp)
	move.l	(a0),d0			; read again: a read at the end of a line
	lsr.l	#8,d0			; can give a wrong line
	and.w	#$1ff,d0
	cmp.w	(sp)+,d0
	bne.b	.rd
	cmp.w	d1,d0
	bhs.b	.same
	subq.w	#1,d3
	beq.b	.done
	moveq	#0,d2			; the first start of a field: measure from here
.same	move.w	d0,d1
	cmp.w	d2,d0
	bls.b	.rd
	move.w	d0,d2
	bra.b	.rd
.done	lea	_inc(pc),a0
	addq.w	#1,d2
	move.w	d2,_lines-_inc(a0)
	cmp.w	#288,d2
	bhs.b	.pal
	moveq	#NTSCINC,d0
	move.l	d0,(a0)
.pal	movem.l	(sp)+,d0-d3/a0
	rts

; Replaces the two calls that make the polygons of the ground. A step without a
; frame continues at the instruments: it makes and draws no polygons.
PolyGate
	move.b	_skip(pc),d0
	bne.b	.skip
	GADR	G_GROUND1,a0
	jsr	(a0)
	GADR	G_GROUND2,a0
	jmp	(a0)
.skip	GADR	G_HUD,a0
	move.l	a0,(sp)
	rts

; The drawing part of the main loop has counters that it changes in each pass:
; the blink phase and the timers of the messages, the timers of the bar gauges and
; of two displays. With several frames for one step they would run too fast. So a
; frame without a step gets the values from before the frame of the step, and the
; real values come back after it. Each entry: address, number of words.
HUDVARS	dc.l	$a450
	dc.w	13			; blink phase, 12 message timers
	dc.l	$ab9c
	dc.w	2			; bar gauges
	dc.l	$afe4
	dc.w	1
	dc.l	$a9e2
	dc.w	1
	dc.l	0
HUDLEN	= 2*(13+2+1+1)

; a1 = buffer: read the counters / write them
HudGet	movem.l	d0/a0/a2,-(sp)
	lea	HUDVARS(pc),a2
.v	move.l	(a2)+,d0
	beq.b	.x
	move.l	d0,a0
	add.l	_delta(pc),a0
	move.w	(a2)+,d0
	subq.w	#1,d0
.w	move.w	(a0)+,(a1)+
	dbf	d0,.w
	bra.b	.v
.x	movem.l	(sp)+,d0/a0/a2
	rts
HudPut	movem.l	d0/a0/a2,-(sp)
	lea	HUDVARS(pc),a2
.v	move.l	(a2)+,d0
	beq.b	.x
	move.l	d0,a0
	add.l	_delta(pc),a0
	move.w	(a2)+,d0
	subq.w	#1,d0
.w	move.w	(a1)+,(a0)+
	dbf	d0,.w
	bra.b	.v
.x	movem.l	(sp)+,d0/a0/a2
	rts

; Start of the game's sound effect routine: replaces "tst.b V_SFXOFF". The game
; returns when the result is not zero. No sound effects from a frame without a
; step, or each frame would start the same effect again.
Sfx	move.l	a0,-(sp)
	GADR	V_SFXOFF,a0
	tst.b	(a0)
	movea.l	(sp)+,a0
	bne.b	.r
	move.b	_quiet(pc),-(sp)
	tst.b	(sp)+
.r	rts

	IFD	CLIPTEST
; Test build: the clip routine of the game ($9A1C) takes the difference of the x
; and of the y of two corners of a polygon as 16-bit values. Is the true difference
; larger for an edge? a0 = polygon: type, flags, number of corners, corners (x, y).
; $e0 = polygons, $e4 = polygons with such an edge, $d8 = largest x difference,
; $dc = largest y difference. $3a000: 16 bytes for each of the first 64 polygons
; with such an edge: camera x, z, heading, height, and the two corners.
ClipChk	movem.l	d0-d6/a0/a2-a3,-(sp)
	addq.l	#1,$e0.w
	move.w	4(a0),d6
	lea	6(a0),a2
	move.w	d6,d0
	subq.w	#1,d0
	lsl.w	#2,d0
	lea	(a2,d0.w),a3		; the last corner, before the first
	subq.w	#1,d6
	bmi.b	.x
	moveq	#0,d5			; this polygon has an edge that is too long
.e	move.w	(a2),d0
	ext.l	d0
	move.w	(a3),d1
	ext.l	d1
	sub.l	d1,d0
	bpl.b	.p1
	neg.l	d0
.p1	cmp.l	$d8.w,d0
	bls.b	.n1
	move.l	d0,$d8.w
.n1	move.w	2(a2),d2
	ext.l	d2
	move.w	2(a3),d1
	ext.l	d1
	sub.l	d1,d2
	bpl.b	.p2
	neg.l	d2
.p2	cmp.l	$dc.w,d2
	bls.b	.n2
	move.l	d2,$dc.w
.n2	cmp.l	#32767,d0
	bhi.b	.bad
	cmp.l	#32767,d2
	bls.b	.ok
.bad	tst.w	d5
	bne.b	.ok
	moveq	#1,d5
	move.l	$e4.w,d0
	addq.l	#1,$e4.w
	cmp.l	#64,d0
	bhs.b	.ok
	lsl.l	#4,d0
	lea	$3a000,a0
	add.l	d0,a0
	movem.l	a1,-(sp)
	GADR	V_POSX,a1
	move.w	(a1),(a0)+
	move.w	V_POSZ-V_POSX(a1),(a0)+
	move.w	V_HEAD-V_POSX(a1),(a0)+
	move.w	V_HEIGHT-V_POSX(a1),(a0)+
	movem.l	(sp)+,a1
	move.l	(a3),(a0)+
	move.l	(a2),(a0)+
.ok	move.l	a2,a3
	addq.l	#4,a2
	dbf	d6,.e
.x	movem.l	(sp)+,d0-d6/a0/a2-a3
	lea	$63cfc,a1		; the instruction of the game
	rts

; A random position and heading for this frame. PostRender gives the game its
; real state back.
ClipPose
	lea	_seed(pc),a0
	move.l	(a0),d0
	move.l	d0,d1
	lsl.l	#8,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,d1
	swap	d1
	lsr.w	#1,d1
	and.l	#$7fff,d1
	eor.l	d1,d0
	move.l	d0,d1
	lsl.l	#5,d1
	eor.l	d1,d0
	move.l	d0,(a0)
	GADR	V_HEAD,a0
	move.b	d0,1(a0)
	lsr.l	#8,d0
	move.w	d0,d5
	move.w	d0,V_POSZ-V_HEAD(a0)
	swap	d0
	eor.w	d5,d0
	rol.w	#5,d0
	move.w	d0,d4
	move.w	d0,V_POSX-V_HEAD(a0)
	GADR	G_CELLS,a1
	jmp	(a1)
_seed	dc.l	$2545f491
	ENDC

	IFD	PIXTEST
; Test build, with NOBLEND: is the 3D window of a frame without a step the same
; as in the frame of the step? $e0 = frames compared, $e4 = different, $e8 = step
; of the first difference. The window of that step frame is then at $28000 and
; the different one at $30000, in the layout of the draw buffer.
PIXLEN	= 3*PLANE+WINROWS*40
PixChk	movem.l	d0-d2/a0-a1,-(sp)
	move.l	_buf(pc),d0
	beq.b	.x
	move.l	d0,a0
	moveq	#0,d0
	moveq	#4-1,d1
.pl	move.l	a0,a1
	move.w	#WINROWS-1,d2
.row	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	addq.l	#8,a1
	dbf	d2,.row
	lea	PLANE(a0),a0
	dbf	d1,.pl
	lea	_pixsum(pc),a1
	move.b	_stepped(pc),d1
	beq.b	.cmp
	move.l	d0,(a1)
	st	_pixok-_pixsum(a1)
	tst.l	$e4.w
	bne.b	.x
	lea	$28000,a1
	bsr.b	.copy
	bra.b	.x
.cmp	tst.b	_pixok-_pixsum(a1)
	beq.b	.x
	addq.l	#1,$e0.w
	cmp.l	(a1),d0
	beq.b	.x
	addq.l	#1,$e4.w
	cmp.l	#1,$e4.w
	bne.b	.x
	lea	$30000,a1
	bsr.b	.copy
	GADR	V_COUNT,a0
	move.w	(a0),$ea.w
.x	movem.l	(sp)+,d0-d2/a0-a1
	rts
.copy	move.l	_buf(pc),a0
	move.w	#PIXLEN/4-1,d1
.c	move.l	(a0)+,(a1)+
	dbf	d1,.c
	rts
_pixsum	dc.l	0
_pixok	dc.w	0
	ENDC

	IFD	FLIPTEST
; Test build: does anything write to the 3D window of the screen that the display
; shows? The frame interrupt makes a sum of that window after it has set the
; screen, and again one field later. $e0 = fields compared, $e4 = different.
; a0 = screen: d0 = sum of its 3D window
ShownSum
	movem.l	d1-d2/a1,-(sp)
	lea	644(a0),a0
	moveq	#0,d0
	moveq	#4-1,d1
.pl	move.l	a0,a1
	moveq	#WINROWS/8-1,d2		; each 8th line, so that the test is short
.row	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	add.l	(a1)+,d0
	rol.l	#1,d0
	lea	8*40-32(a1),a1
	dbf	d2,.row
	lea	PLANE(a0),a0
	dbf	d1,.pl
	movem.l	(sp)+,d1-d2/a1
	rts
; the screen in the copper list in chip memory
ShownScr
	move.w	$53a.w,d0
	swap	d0
	move.w	$536.w,d0
	move.l	d0,a0
	rts
; before the copper lists change: the field that ends
ShownChk
	bsr.b	ShownScr
	cmp.l	_shscr(pc),a0
	bne.b	.x
	bsr.b	ShownSum
	addq.l	#1,$e0.w
	cmp.l	_shsum(pc),d0
	beq.b	.x
	addq.l	#1,$e4.w
.x	rts
; after the copper lists changed: the field that starts
ShownNew
	bsr.b	ShownScr
	lea	_shscr(pc),a1
	clr.l	(a1)
	cmp.l	#$68000,a0
	beq.b	.ok
	cmp.l	#$74000,a0
	bne.b	.x
.ok	move.l	a0,(a1)
	bsr.b	ShownSum
	move.l	d0,_shsum-_shscr(a1)
.x	rts
_shscr	dc.l	0
_shsum	dc.l	0
	ENDC


	IFD	DIFFTEST
; Test build: find the variables that the part of the main loop that draws
; changes. Before a pass without a step, copy the program from DIFFLO to DIFFHI
; to chip memory at DIFFCOPY. After the pass, set a bit at DIFFMAP for each word
; that is different.
DIFFLO	= $1300
DIFFHI	= $13000
DIFFCOPY = $28000
DIFFMAP	= $3a000
DiffSave
	lea	_diffinit(pc),a0
	tst.b	(a0)
	bne.b	.i
	st	(a0)
	lea	DIFFMAP,a0
	move.w	#(DIFFHI-DIFFLO)/64,d0
.z	clr.l	(a0)+
	dbf	d0,.z
.i	GADR	DIFFLO,a0
	lea	DIFFCOPY,a1
	move.w	#(DIFFHI-DIFFLO)/4-1,d0
.c	move.l	(a0)+,(a1)+
	dbf	d0,.c
	rts
DiffMark
	move.b	_stepped(pc),d0
	IFD	DIFFSTEP
	beq.b	.x
	ELSE
	bne.b	.x
	ENDC
	GADR	DIFFLO,a0
	lea	DIFFCOPY,a1
	lea	DIFFMAP,a2
	moveq	#0,d1
.l	cmpm.w	(a0)+,(a1)+
	beq.b	.s
	move.l	d1,d0
	lsr.l	#3,d0
	bset	d1,(a2,d0.l)
.s	addq.l	#1,d1
	cmp.l	#(DIFFHI-DIFFLO)/2,d1
	blo.b	.l
.x	rts
_diffinit	dc.w	0
	ENDC

; The routines of the game that make a new object in a free slot. The slave
; records the slot, so that the frames do not move the new object from the place
; of the object that had the slot before. _parent has a byte for each slot: $ff =
; not new, $80 = new, other = new, and made at the place of the object in that slot.
BornShot
	move.w	#16,30(a0)		; a shot of the player, who is object 0
	movem.l	d0-d1/a0,-(sp)
	moveq	#0,d1
	bra.b	Born
BornFire
	move.w	#32,30(a1)		; a shot of the object a0
	movem.l	d0-d1/a0,-(sp)
	bsr.b	Slot
	move.w	d0,d1
	cmp.w	#MAXOBJ,d1
	blo.b	.p
	moveq	#-128,d1
.p	move.l	a1,a0
	bra.b	Born
BornBang
	move.w	#8,30(a0)		; an explosion when the player dies
	bra.b	BornA0
BornNew	move.w	d0,30(a0)		; a new enemy or pod. Returns to the caller of the game routine
BornA0	movem.l	d0-d1/a0,-(sp)
	moveq	#-128,d1
Born	bsr.b	Slot
	cmp.w	#MAXOBJ,d0
	bhs.b	.x
	lea	_parent(pc),a0
	move.b	d1,(a0,d0.w)
.x	movem.l	(sp)+,d0-d1/a0
	rts
; a0 = object: d0 = number of its slot
Slot	move.l	a0,d0
	sub.l	_delta(pc),d0
	sub.l	#V_OBJ,d0
	lsr.l	#6,d0
	rts

; After a step: give each new object its state of the step before. An object
; with a parent starts at the place where the parent was then. So a shot leaves
; the craft that the frame shows. Other new objects do not move in this step.
Births	lea	_parent(pc),a0
	lea	_old+8(pc),a1
	lea	_cur+8(pc),a2
	moveq	#MAXOBJ-1,d0
.b	move.b	(a0),d1
	cmp.b	#$ff,d1
	beq.b	.next
	st	(a0)
	move.w	(a2),(a1)
	move.w	2(a2),2(a1)
	move.w	4(a2),4(a1)
	move.w	6(a2),6(a1)
	move.w	8(a2),8(a1)
	move.w	10(a2),10(a1)
	move.w	12(a2),12(a1)
	tst.b	d1
	bmi.b	.next
	ext.w	d1
	lea	_parent(pc),a3
	cmp.b	#$ff,(a3,d1.w)
	bne.b	.next			; the parent is new too, and comes later
	mulu.w	#OBJSNAP,d1
	lea	_old+8(pc),a3
	add.w	d1,a3
	lea	_cur+8(pc),a4
	move.w	(a4,d1.w),d1
	beq.b	.next
	cmp.w	(a3),d1
	bne.b	.next			; the parent changed its kind
	move.w	2(a3),2(a1)
	move.w	4(a3),4(a1)
	move.w	6(a3),6(a1)
.next	addq.l	#1,a0
	lea	OBJSNAP(a1),a1
	lea	OBJSNAP(a2),a2
	dbf	d0,.b
	rts

	IFD	IDTEST
; Test build: record each new object, and each object that is not new and moved
; more than IDTEST units in a step, or whose timer (byte 34) went up. 12 bytes at
; $3a000 for each: step, slot (bit 7 = new, bit 6 = with a parent), kind, x and z
; movement, timer before and after, kind before. The long word at $f4 has the number.
IdLog	movem.l	d2-d5/a4-a5,-(sp)
	lea	_parent(pc),a0
	lea	_old+8(pc),a1
	lea	_cur+8(pc),a2
	lea	_life(pc),a4
	GADR	V_OBJ+34,a5
	moveq	#0,d5
.l	move.b	(a0)+,d1
	move.w	2(a2),d2
	sub.w	2(a1),d2
	move.w	6(a2),d3
	sub.w	6(a1),d3
	move.b	(a5),d4
	cmp.b	#$ff,d1
	bne.b	.new
	move.w	(a2),d0
	beq.b	.nx
	cmp.w	(a1),d0
	bne.b	.nx
	cmp.b	(a4),d4
	bhi.b	.log
	move.w	d2,d0
	bpl.b	.p1
	neg.w	d0
.p1	cmp.w	#IDTEST,d0
	bhi.b	.log
	move.w	d3,d0
	bpl.b	.p2
	neg.w	d0
.p2	cmp.w	#IDTEST,d0
	bls.b	.nx
.log	move.b	d5,d1
	bra.b	.wr
.new	tst.b	d1
	smi	d0
	move.b	d5,d1
	or.b	#$c0,d1
	tst.b	d0
	beq.b	.wr
	and.b	#$bf,d1
.wr	lea	_logn(pc),a3
	move.l	(a3),d0
	cmp.l	#2000,d0
	bhs.b	.nx
	addq.l	#1,(a3)
	move.l	(a3),$f4.w
	mulu.w	#12,d0
	lea	$3a000,a3
	add.l	d0,a3
	move.l	a0,-(sp)
	GADR	V_COUNT,a0
	move.w	(a0),(a3)+
	move.l	(sp)+,a0
	move.b	d1,(a3)+
	move.b	1(a2),(a3)+
	move.w	d2,(a3)+
	move.w	d3,(a3)+
	move.b	(a4),(a3)+
	move.b	d4,(a3)+
	move.w	(a1),(a3)+
.nx	move.b	d4,(a4)+
	lea	OBJSNAP(a1),a1
	lea	OBJSNAP(a2),a2
	lea	OBJSIZE(a5),a5
	addq.w	#1,d5
	cmp.w	#MAXOBJ,d5
	blo.w	.l
	movem.l	(sp)+,d2-d5/a4-a5
	rts
_life	ds.b	MAXOBJ
	ENDC

; The game counts its steps here.
CountStep
	move.b	_stepped(pc),d0
	beq.b	.no
	GADR	V_COUNT,a0
	addq.w	#1,(a0)
.no	rts

; The game does two things each 16th step. Do them only in a frame with a step.
Every16	move.l	a0,-(sp)
	move.b	_stepped(pc),d0
	beq.b	.no
	GADR	V_COUNT,a0
	moveq	#15,d0
	and.w	(a0),d0
	bra.b	.x
.no	moveq	#1,d0
.x	movea.l	(sp)+,a0		; keeps the flags
	rts

; a1 = buffer: store the camera and the objects of the game
Snap	GADR	V_HEAD,a0
	move.w	(a0),(a1)+
	move.w	V_HEIGHT-V_HEAD(a0),(a1)+
	move.w	V_POSX-V_HEAD(a0),(a1)+
	move.w	V_POSZ-V_HEAD(a0),(a1)+
	GADR	V_OBJ,a0
	moveq	#MAXOBJ-1,d0
.o	move.w	30(a0),(a1)+		; kind
	move.w	(a0),(a1)+
	move.w	2(a0),(a1)+
	move.w	4(a0),(a1)+
	move.w	18(a0),(a1)+
	move.w	20(a0),(a1)+
	move.w	22(a0),(a1)+
	lea	OBJSIZE(a0),a0
	dbf	d0,.o
	rts
OBJSNAP	= 14

; d7 = fields since the last step, 0 to STEP. Write the state
; _old + (_cur - _old) * d7 / STEP to the game. STEP gives _cur.
Blend	lea	_old(pc),a2
	lea	_cur(pc),a3
	GADR	V_HEAD,a0
	bsr.w	.angle
	move.w	d0,(a0)
	bsr.w	.lin
	move.w	d0,V_HEIGHT-V_HEAD(a0)
	bsr.w	.pos
	move.w	d0,V_POSX-V_HEAD(a0)
	move.w	d0,d4
	bsr.w	.pos
	move.w	d0,V_POSZ-V_HEAD(a0)
	move.w	d0,d5
	GADR	G_CELLS,a1
	movem.l	d7/a2-a3,-(sp)
	jsr	(a1)
	movem.l	(sp)+,d7/a2-a3
	GADR	V_NOBJ,a0
	move.w	(a0),d6
	cmp.w	#MAXOBJ,d6
	bls.b	.n
	moveq	#MAXOBJ,d6
.n	GADR	V_OBJ,a0
	bra.b	.onext
.obj	move.w	(a3),d0			; kind
	beq.b	.same
	cmp.w	(a2),d0
	bne.b	.same			; a new object in this slot: no blend
	move.w	2(a3),d0
	sub.w	2(a2),d0
	bsr.b	.far
	bhi.b	.same
	move.w	6(a3),d0
	sub.w	6(a2),d0
	bsr.b	.far
	bhi.b	.same
	addq.l	#2,a2
	addq.l	#2,a3
	bsr.b	.lin
	move.w	d0,(a0)
	bsr.b	.lin
	move.w	d0,2(a0)
	bsr.b	.lin
	move.w	d0,4(a0)
	bsr.b	.angle
	move.w	d0,18(a0)
	bsr.b	.angle
	move.w	d0,20(a0)
	bsr.b	.angle
	move.w	d0,22(a0)
	bra.b	.onx
.same	addq.l	#2,a3
	move.w	(a3)+,(a0)
	move.w	(a3)+,2(a0)
	move.w	(a3)+,4(a0)
	move.w	(a3)+,18(a0)
	move.w	(a3)+,20(a0)
	move.w	(a3)+,22(a0)
	lea	OBJSNAP(a2),a2
.onx	lea	OBJSIZE(a0),a0
.onext	dbf	d6,.obj
	rts

; d0 = difference: flags for "more than JUMP" (hi)
.far	tst.w	d0
	bpl.b	.f1
	neg.w	d0
.f1	cmp.w	#JUMP,d0
	rts

; next word of the state: d0 = old + (new-old)*d7/STEP
.pos	move.w	(a3),d0
	sub.w	(a2),d0
	bsr.b	.far
	bls.b	.lin
.jump	addq.l	#2,a2
	move.w	(a3)+,d0		; a jump: no blend
	rts
.lin	move.w	(a3)+,d0
	sub.w	(a2),d0
	muls.w	d7,d0
	divs.w	#TICK,d0
	add.w	(a2)+,d0
	rts
; the same for an angle in the low byte. A turn of more than TURNMAX in one step
; has no clear direction: no blend.
.angle	move.b	1(a3),d0
	sub.b	1(a2),d0
	ext.w	d0
	move.w	d0,d1
	bpl.b	.a1
	neg.w	d1
.a1	cmp.w	#TURNMAX,d1
	bhi.b	.jump
	muls.w	d7,d0
	divs.w	#TICK,d0
	add.b	1(a2),d0
	move.w	(a3)+,d1
	addq.l	#2,a2
	move.b	d0,d1
	move.w	d1,d0
	rts

;---------------------------------------------------------------------------
; Enhanced slave version: solid polygons without the blitter.
;
; The game fills a polygon in one of two ways. A polygon with a dither pattern
; goes to a scan line routine ($dd18) that calls a span routine for each line.
; A polygon with one of the 16 plain colors goes to the blitter: the game draws
; the outline in a buffer, fills it, and copies it to each bitplane, and it
; waits for the blitter each time. On a fast CPU this wait is most of the frame
; time. Here a plain polygon goes to the scan line routine too, with a span
; routine for its color.

G_SCAN	= $e18a			; "jsr $dd18", then the next polygon
PLANE	= 8000			; bytes from one bitplane to the next

; Replaces "cmp.b #16,d6 / bcs blitter path". d6 = fill type, below 16 = color
SolidPoly
	cmp.b	#16,d6
	bcc.b	.pat
	mulu.w	#6,d6
	lea	.stubs(pc,d6.w),a6
	GADR	G_SCAN,a1
	move.l	a1,(sp)
.pat	rts				; with carry clear: the game goes on

.stubs
.c	SET	0
	REPT	16
	moveq	#.c,d7
	dc.w	$6000,SolidSpan-*	; bra.w, always 4 bytes
.c	SET	.c+1
	ENDR

; Span routine. d0 = left x, d1 = right x (inclusive), a5 = start of the line in
; bitplane 0, d7 = color. Free: d3.w, d6, d7, a1, a3, a6.
SpLeft	dc.w	$ffff,$7fff,$3fff,$1fff,$0fff,$07ff,$03ff,$01ff
	dc.w	$00ff,$007f,$003f,$001f,$000f,$0007,$0003,$0001
SpRight	dc.w	$8000,$c000,$e000,$f000,$f800,$fc00,$fe00,$ff00
	dc.w	$ff80,$ffc0,$ffe0,$fff0,$fff8,$fffc,$fffe,$ffff
SolidSpan
	movem.l	d0-d1,-(sp)
	moveq	#-16,d6
	and.w	d0,d6
	move.w	d1,d3
	sub.w	d6,d3
	asr.w	#3,d6
	lea	(a5,d6.w),a3		; first word of the span
	lsr.w	#4,d3			; words - 1
	moveq	#15,d6
	and.w	d0,d6
	add.w	d6,d6
	move.w	SpLeft(pc,d6.w),d6
	swap	d6
	and.w	#15,d1
	add.w	d1,d1
	move.w	SpRight(pc,d1.w),d6	; d6 = left mask, right mask
	moveq	#-1,d1
	subq.w	#1,d3
	bmi.b	.one
	; d3 = words between the first and the last
SPLANE	MACRO
	lsr.w	#1,d7
	bcc.b	.clr\@
	move.l	a3,a1
	swap	d6
	or.w	d6,(a1)+
	swap	d6
	move.w	d3,d0
	beq.b	.sr\@
	lsr.w	#1,d0
	bcc.b	.se\@
	move.w	d1,(a1)+
	bra.b	.se\@
.sl\@	move.l	d1,(a1)+
.se\@	dbf	d0,.sl\@
.sr\@	or.w	d6,(a1)
	bra.b	.nx\@
.clr\@	move.l	a3,a1
	not.l	d6
	swap	d6
	and.w	d6,(a1)+
	swap	d6
	move.w	d3,d0
	beq.b	.cr\@
	lsr.w	#1,d0
	bcc.b	.ce\@
	clr.w	(a1)+
	bra.b	.ce\@
.cl\@	clr.l	(a1)+
.ce\@	dbf	d0,.cl\@
.cr\@	and.w	d6,(a1)
	not.l	d6
.nx\@
	ENDM
	SPLANE
	lea	PLANE(a3),a3
	SPLANE
	lea	PLANE(a3),a3
	SPLANE
	lea	PLANE(a3),a3
	SPLANE
	movem.l	(sp)+,d0-d1
	rts

	; the span is in one word
.one	move.w	d6,d3
	swap	d6
	and.w	d6,d3			; bits of the span
	move.w	d3,d6
	not.w	d6
	moveq	#3,d0
.o1	lsr.w	#1,d7
	bcc.b	.o2
	or.w	d3,(a3)
	bra.b	.o3
.o2	and.w	d6,(a3)
.o3	lea	PLANE(a3),a3
	dbf	d0,.o1
	movem.l	(sp)+,d0-d1
	rts

;---------------------------------------------------------------------------
; Enhanced slave version: draw buffer in fast memory.
;
; The game draws the 3D window (256 x 128 pixels, 4 bitplanes) on the hidden one
; of its two screens, and then swaps the screens. All routines that draw in the
; window take its address from one variable. With ExpMem the variable points to
; a buffer in ExpMem while the main loop of the game runs. The buffer has the layout of a screen: 40 bytes for each
; line, PLANE bytes from one bitplane to the next. Before the game swaps the
; screens, the slave copies the window from the buffer to the hidden screen.

V_FRONT	= $3dda			; screen that the display shows
V_BACK	= $3dde			; hidden screen
V_WIN	= $3de6			; address of the 3D window for the draw routines
WINROWS	= 128
WINLONGS = 8			; 256 pixels

; Replaces "move.l d1,V_WIN" in the screen swap. d1 = window on the hidden screen.
; The draw routines get the screen. Only the main loop of the game draws in the
; buffer (UseBuf): the other screens of the game also draw in the window with
; routines that do not use V_WIN.
SetWin	move.l	a0,-(sp)
	lea	_win(pc),a0
	move.l	d1,(a0)
	GADR	V_WIN,a0
	move.l	d1,(a0)
	move.l	(sp)+,a0
	rts

; Top of the main loop: the draw routines get the buffer for this frame.
UseBuf	move.l	_buf(pc),d0
	beq.b	.no
	GADR	V_WIN,a0
	move.l	d0,(a0)
.no	rts

; Start of the screen swap: replaces "move.l V_BACK,d0 / move.l V_FRONT,d1".
; If the game has drawn in the buffer, copy the window to the hidden screen.
ShowBuf	movem.l	d2/a0-a1,-(sp)
	bsr.b	BufCopy
	GADR	V_BACK,a0
	move.l	(a0),d0
	move.l	V_FRONT-V_BACK(a0),d1
	movem.l	(sp)+,d2/a0-a1
	rts

; Copy the window from the buffer to the hidden screen, if the game has drawn
; in the buffer. Changes d0-d2/a0-a1.
BufCopy	lea	_dirty(pc),a0
	tst.b	(a0)
	beq.b	.no
	sf	(a0)
	move.l	_buf(pc),d0
	beq.b	.no
	bsr.w	WaitFlip
	IFD	NOCOPY
	rts				; test build: the time of the frame without the copy
	ENDC
	move.l	d0,a0
	move.l	_win(pc),a1
	movem.l	d3/a2,-(sp)
	; Chip memory is slow. _rows knows which lines of each bitplane of each
	; screen have only 0 bits or only 1 bits. Such a line is not copied again
	; when the buffer has the same.
	lea	_rows(pc),a2
	cmp.l	#$70000,a1
	blo.b	.s0
	lea	4*WINROWS(a2),a2
.s0	moveq	#4-1,d1
.pl	move.w	#WINROWS-1,d2
	movem.l	a0-a1,-(sp)
.row	move.l	(a0),d0
	beq.b	.u
	addq.l	#1,d0
	bne.b	.cp
	subq.l	#1,d0
.u	cmp.l	4(a0),d0
	bne.b	.cp
	cmp.l	8(a0),d0
	bne.b	.cp
	cmp.l	12(a0),d0
	bne.b	.cp
	cmp.l	16(a0),d0
	bne.b	.cp
	cmp.l	20(a0),d0
	bne.b	.cp
	cmp.l	24(a0),d0
	bne.b	.cp
	cmp.l	28(a0),d0
	bne.b	.cp
	moveq	#1,d3			; 1 = only 0 bits, 2 = only 1 bits
	sub.b	d0,d3
	IFD	ROWS
	cmp.b	(a2),d3
	beq.b	.skip
	ENDC
	move.b	d3,(a2)
	bra.b	.do
.cp	clr.b	(a2)
.do	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	addq.l	#8,a0
	addq.l	#8,a1
.nx	addq.l	#1,a2
	dbf	d2,.row
	movem.l	(sp)+,a0-a1
	lea	PLANE(a0),a0
	lea	PLANE(a1),a1
	dbf	d1,.pl
	movem.l	(sp)+,d3/a2
	rts
.skip
	IFD	ROWTEST
	; Test build: does the screen have what _rows says? $e0 = lines not
	; copied, $e4 = lines that were different.
	addq.l	#1,$e0.w
	move.l	a1,-(sp)
	moveq	#8-1,d3
.rt	cmp.l	(a1)+,d0
	beq.b	.rt1
	addq.l	#1,$e4.w
	moveq	#0,d3
.rt1	dbf	d3,.rt
	move.l	(sp)+,a1
	ENDC
	lea	40(a0),a0
	lea	40(a1),a1
	bra.b	.nx
.no	rts

; The game's routines that copy the visible screen to the hidden screen and back.
; The map of the arena uses the second one: it draws the map in the window and
; copies the hidden screen to the visible screen. First bring the buffer to the
; hidden screen. The draw routines get the screen for the rest of this pass.
CopyF2B	movem.l	d0/a0-a1,-(sp)
	bsr.b	Flush
	GADR	V_FRONT,a0
	move.l	V_BACK-V_FRONT(a0),a1
	move.l	(a0),a0
	bra.b	CopyScr
CopyB2F	movem.l	d0/a0-a1,-(sp)
	bsr.b	Flush
	GADR	V_FRONT,a0
	move.l	(a0),a1
	move.l	V_BACK-V_FRONT(a0),a0
CopyScr	move.w	#40000/16-1,d0
.cp	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	move.l	(a0)+,(a1)+
	dbf	d0,.cp
	movem.l	(sp)+,d0/a0-a1
	rts

; Something other than BufCopy writes to the 3D window of a screen: _rows is not
; valid.
RowsOff	movem.l	d0/a0,-(sp)
	lea	_rows(pc),a0
	move.w	#2*4*WINROWS/4-1,d0
.c	clr.l	(a0)+
	dbf	d0,.c
	movem.l	(sp)+,d0/a0
	rts

Flush	movem.l	d0-d2/a0-a1,-(sp)
	bsr.b	RowsOff
	bsr.w	WaitFlip
	bsr.w	BufCopy
	move.l	_win(pc),d0
	beq.b	.no
	GADR	V_WIN,a0
	move.l	d0,(a0)
.no	movem.l	(sp)+,d0-d2/a0-a1
	rts

; The game's routines that fill the window with color 0 and with color 15. The
; game does this with the blitter. The buffer is not in chip memory, so fill it
; with the CPU.
Clear0	moveq	#0,d1
	bra.b	Clear
Clear1	moveq	#-1,d1
Clear	movem.l	d0/d2/a0-a1,-(sp)
	GADR	V_WIN,a0
	move.l	(a0),a0
	cmp.l	_buf(pc),a0
	beq.b	.buf
	bsr.b	RowsOff
	bra.b	.scr
.buf	lea	_dirty(pc),a1
	st	(a1)
.scr
	move.w	#4*WINROWS-1,d0
	moveq	#4-1,d2
.pl	move.l	a0,a1
	move.w	#WINROWS-1,d0
.row	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	move.l	d1,(a1)+
	addq.l	#8,a1
	dbf	d0,.row
	lea	PLANE(a0),a0
	dbf	d2,.pl
	movem.l	(sp)+,d0/d2/a0-a1
	rts

; The text routines of the game print in the window of both screens, at fixed
; addresses: "lea $68284,a2" and "lea $74284,a2". While the main loop draws in the
; buffer, print there. The flags stay as they are.
TextA	lea	$68284,a2
	bra.b	TextBuf
TextB	lea	$74284,a2
TextBuf	move.w	sr,-(sp)
	movem.l	d0/a0,-(sp)
	move.l	_buf(pc),d0
	beq.b	.scr
	GADR	V_WIN,a0
	cmp.l	(a0),d0
	bne.b	.scr
	move.l	d0,a2
.scr	movem.l	(sp)+,d0/a0
	move.w	(sp)+,ccr
	rts

_rows		ds.b	2*4*WINROWS	; for each screen, bitplane and line of the 3D window, see BufCopy
_buf		dc.l	0	; draw buffer in ExpMem, 0 = none
_win		dc.l	0	; 3D window on the hidden screen
_dirty		dc.b	0	; the game has drawn in the buffer
		dc.b	0

SNAPLEN	= 8+MAXOBJ*OBJSNAP
_fields		dc.l	0	; time since the start, in units
_inc		dc.l	PALINC	; units for one field
_lastswap	dc.l	0	; time of the last pass of the craft selection screen
_flipat		dc.l	0	; time of the last swap of the main loop
_tl		dc.l	0	; time of the last frame interrupt, in display lines
_ttop		dc.l	0	; time of the top of this pass, in lines
_t0		dc.l	0	; time when the drawing of this frame started, in lines
	IFD	PACELOG
_pred		dc.l	0
	ENDC
_lines		dc.w	312	; display lines in one field
_irqline	dc.w	249	; line of the frame interrupt
_dur		dc.w	312	; lines from the start of the drawing to the swap
_pre		dc.w	0	; lines from the top of a pass to the start of the drawing
_laststep	dc.l	-TICK	; time of the last step of the world
_lasttop	dc.l	0	; field of the last pass of the main loop
_frames		dc.l	0	; drawn frames
_stepped	dc.b	0	; this pass of the main loop did a step
_slow		dc.b	0
_quiet		dc.b	0	; a frame without a step: no sound effects
_blended	dc.b	0	; the last frame showed a state between two steps
_catch		dc.b	0	; catch-up is on: fast memory and a draw buffer
_skip		dc.b	0	; this pass draws no frame
_skipped	dc.b	0	; passes without a frame, in a row
		dc.b	0
	IFD	FRAMECOUNT
_rawfields	dc.l	0
_dropped	dc.l	0	; time that the catch-up dropped, in units
	ENDC
_labels		dc.l	0	; V_LABELS after the last step
	IFD	BLENDLOG
_logn		dc.l	0
	ENDC
	IFD	IDTEST
_logn		dc.l	0
	ENDC
	IFD	LATLOG
_latat		dc.l	0
_lastmx		dc.w	0
_latst		dc.w	0
	ENDC
_parent		dcb.b	MAXOBJ,$ff	; new objects of this step, see Births
_hudpre		ds.b	HUDLEN
_hudpost	ds.b	HUDLEN
_fresh		dc.b	0
		dc.b	0
_old		ds.b	SNAPLEN
_cur		ds.b	SNAPLEN

CheckButtonWait
	lea	$42000,a1
	movem.l	d0-d7/a0-a7,-(sp)

	move.l	BUTTONWAIT(pc),d0
	beq.b	.nowait

	moveq	#5*10,d0		; show picture for 5 seconds
	move.l	resload(pc),a0
	jsr	resload_Delay(a0)


.nowait	movem.l	(sp)+,d0-d7/a0-a7
	rts


WaitBlitD3
	move.w	d3,$58(a6)
	bra.b	WaitBlit

WaitBlitD2
	move.w	d2,$58(a6)
	bra.b	WaitBlit

WaitBlitD0_A0
	move.w	d0,$58(a0)
	bra.b	WaitBlit

WaitBlitD0
	move.w	d0,$58(a6)
WaitBlit
	btst	#14,$DFF002
	bne.b	WaitBlit
	rts

RANDOM	lea	.seed(pc),a1
	move.l	(a1),d0
	add.l	d0,d0
	bcs.b	.exit
	eor.l	#$1D872B45,d0
.exit	move.l	d0,(a1)
	rts

.seed	dc.l	$89ABCDEF


; d0.l: destination
; d1.l: length (bytes)
; d2.w: start sector

Loader	movem.l	d0-a6,-(a7)
	move.l	d0,a0
	move.w	d2,d0
	mulu.w	#512,d0
	moveq	#1,d2
	move.l	resload(pc),a6
	jsr	resload_DiskLoad(a6)
	movem.l	(a7)+,d0-a6
	moveq	#0,d0
	rts


EXIT	move.l	resload(pc),-(a7)
	addq.l	#resload_Abort,(a7)
	rts

resload		dc.l	0
_delta		dc.l	0	; address of the program that runs, minus GAME

TAGLIST		dc.l	WHDLTAG_ATTNFLAGS_GET
CPUFLAGS	dc.l	0	
		dc.l	WHDLTAG_BUTTONWAIT_GET
BUTTONWAIT	dc.l	0

		dc.l	TAG_DONE
	END
