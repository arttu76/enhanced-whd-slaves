; RoboCop 3 WHDLoad slave 1.3, 14.07.1999, Mr.Larmer / Wanted Team
; - protection removed
; - two access faults removed
; - save highscore for registered users only
; - support PAL and NTSC version
;
; The original slave has no public source. This source is made from the slave file.

	INCDIR	Include:
	INCLUDE	whdload.i

ENGINE	= $79000		; load address of the 3D engine (file "DISK.INFO")
ENGLEN	= $5770			; its length, with the work areas at its end
APILO	= $79004		; the part of the engine that other code reaches by address:
APIHI	= $7909a		; the call table and the variables after it
FILLS	= $9f64			; the 60 fill routines of the common code, with their tables
FILLEND	= $100c0
FILLTAB	= $9e72			; the table of the fill routines
ENGSIZE	= $5800			; ExpMem: the 3D engine
FILLSIZE = $6800		; then the fill routines
POOLSIZE = $24000		; then copies of routines of the loaded program
FASTSIZE = ENGSIZE+FILLSIZE+POOLSIZE

BOOT	= $864			; the boot block and then the loader of the game
DIR	= $3078			; the directory of the disk
HEAD	= $8a78			; buffer for the first 512 bytes of a file
CODE	= $8cb8			; load address of the file "CODE"

HEADER	SLAVE_HEADER		; ws_Security+ws_ID
	dc.w	17		; ws_Version
	dc.w	WHDLF_Disk|WHDLF_NoError|WHDLF_EmulTrap|WHDLF_NoDivZero	; ws_Flags
	dc.l	$100000		; ws_BaseMemSize
	dc.l	0		; ws_ExecInstall
	dc.w	Start-HEADER	; ws_GameLoader
	dc.w	0		; ws_CurrentDir
	dc.w	0		; ws_DontCache
	dc.b	0		; ws_keydebug
	dc.b	$59		; ws_keyexit = F10
	IFD	DIFFTEST		; s2fly: test build, memory for the copies (flying.s)
expmem	dc.l	-(FASTSIZE+$a0000)
	ELSE
expmem	dc.l	-FASTSIZE	; ws_ExpMem, optional
	ENDC
	dc.w	.name-HEADER	; ws_name
	dc.w	.copy-HEADER	; ws_copy
	dc.w	.info-HEADER	; ws_info
	dc.w	0		; ws_kickname
	dc.l	0		; ws_kicksize
	dc.w	0		; ws_kickcrc
	dc.w	0		; ws_config

.name	dc.b	"RoboCop 3",0
.copy	dc.b	"1992 Ocean",0
.info	dc.b	"installed & fixed by Mr.Larmer",10
	dc.b	"Version 1.3 (14.07.1999)",10
	dc.b	"Custom enhanced slave",10
	dc.b	"https://github.com/arttu76/enhanced-whd-slaves",10
	dc.b	"Version 2.0 "
	INCBIN	".date"
	dc.b	0
	CNOP	0,2

Start	lea	resload(pc),a1
	move.l	a0,(a1)
	moveq	#CACRF_EnableI,d0
	move.l	d0,d1
	jsr	resload_SetCACR(a0)

	lea	Tags(pc),a0
	move.l	resload(pc),a2
	jsr	resload_Control(a2)

	move.l	expmem(pc),d0		; enhanced: fast memory and a 68020 or better
	beq.s	.plain
	move.l	Attn(pc),d0
	btst	#AFB_68020,d0
	beq.s	.plain
	IFND	PLAIN			; test: PLAIN = the enhanced features stay off
	lea	enh(pc),a0
	st	(a0)
	ENDC
.plain	move.l	Monitor(pc),d0
	cmp.l	#NTSC_MONITOR_ID,d0
	bne.s	.pal0
	lea	lastline(pc),a0
	move.w	#240,(a0)
.pal0
	lea	BOOT.w,a0		; the boot block
	moveq	#0,d0
	move.l	#$400,d1
	moveq	#1,d2
	bsr.w	DiskLoad

	move.w	#$8280,$dff096

	cmpi.l	#$ebfb2b61,4(a0)	; PAL version
	bne.s	.other
	jsr	$122(a0)		; decode the boot block
	bra.s	.boot
.other	cmpi.l	#$bda4850b,4(a0)	; NTSC version
	bne.w	.wrong
	lea	enh(pc),a1		; the enhanced slave knows only the PAL version
	clr.b	(a1)
	jsr	$d6(a0)

.boot	lea	BOOT.w,a0		; the loader
	move.l	#$3800,d0
	move.l	#$2000,d1
	moveq	#1,d2
	bsr.w	DiskLoad

	lea	DIR.w,a0
	move.l	#$2c00,d0
	move.l	#$800,d1
	moveq	#1,d2
	bsr.w	DiskLoad

	move.w	#$4e75,d0
	move.w	d0,$abc.w		; drive off
	move.w	d0,$ac8.w		; drive on

	move.w	#$4ef9,d0
	move.w	d0,$8ba.w
	pea	ReadTracks(pc)
	move.l	(sp)+,$8bc.w
	move.w	d0,$ad4.w
	pea	WriteTracks(pc)
	move.l	(sp)+,$ad6.w
	move.w	d0,$b42.w
	pea	LoadFile(pc)
	move.l	(sp)+,$b44.w
	move.w	d0,$11a2.w
	pea	ChangeDisk(pc)
	move.l	(sp)+,$11a4.w
	move.w	d0,$1228.w
	pea	ReadHead(pc)
	move.l	(sp)+,$122a.w

	move.w	#$6004,$1b84.w

	lea	$1dd6.w,a0		; the cache routines of the loader
	bsr.w	CachePatch

	jsr	$86c.w			; start the loader

	lea	CodeName(pc),a0
	move.l	a0,d1
	move.l	#CODE,d2
	bsr.w	LoadFile

	cmp.l	#FILLTAB-$14,CODE+$14	; the known common code?
	beq.s	.known
	lea	enh(pc),a0
	clr.b	(a0)
.known	pea	FillFix(pc)		; after the game made the fill table
	move.l	(sp)+,CODE+$14
	move.b	enh(pc),d0
	beq.s	.noline
	bsr.w	LinePatch		; the line routine $8d32 (line.s)
.noline


	move.w	#$6002,$149c6		; no manual protection
	move.l	#$4e714eb9,$152e0
	pea	Fix(pc)
	move.l	(sp)+,$152e4

	move.l	Monitor(pc),d0
	move.b	$10e54,d1
	cmpi.b	#'l',d1
	beq.s	.pal
	cmpi.b	#'o',d1
	beq.s	.ntsc

.wrong
	subq.l	#8,sp
	pea	TDREASON_WRONGVER.w
.abort	move.l	resload(pc),-(sp)
	addq.l	#resload_Abort,(sp)
	rts

.pal	cmpi.l	#PAL_MONITOR_ID,d0
	beq.s	.run
	clr.l	-(sp)
	clr.l	-(sp)
	pea	TDREASON_MUSTPAL.w
	bra.s	.abort

.ntsc	cmpi.l	#NTSC_MONITOR_ID,d0
	beq.s	.run
	clr.l	-(sp)
	clr.l	-(sp)
	pea	TDREASON_MUSTNTSC.w
	bra.s	.abort

.run	jmp	CODE

Tags	dc.l	WHDLTAG_ATTNFLAGS_GET
Attn	dc.l	0
	dc.l	WHDLTAG_Private3
Reg	dc.l	0			; not 0: the WHDLoad is registered
	dc.l	WHDLTAG_MONITOR_GET
Monitor	dc.l	0
	dc.l	0

Fix	sub.l	d0,$30(a0)
	sub.l	d0,$40(a0)
	rts

; The game changes the CPU caches with three exception handlers. These replace them.
CacheOn	movem.l	d0-d1/a0-a1,-(sp)
	move.l	#CACRF_EnableI|CACRF_EnableD,d0
	move.l	d0,d1
SetCACR	move.l	resload(pc),a0
	jsr	resload_SetCACR(a0)
	movem.l	(sp)+,d0-d1/a0-a1
	rte

CacheOff
	movem.l	d0-d1/a0-a1,-(sp)
	IFND	ORIGCACHE		; test: the caches go off as in version 1.3
	move.b	enh(pc),d0		; enhanced: the caches stay on
	bne.s	.keep
	ENDC
	moveq	#0,d0
	move.l	#CACRF_EnableI|CACRF_EnableD,d1
	bra.s	SetCACR
.keep	movem.l	(sp)+,d0-d1/a0-a1
	rte

CacheFlush
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	resload(pc),a0
	jsr	resload_FlushCache(a0)
	movem.l	(sp)+,d0-d1/a0-a1
	rte

; Load and unpack a file. d1 = name, d2 = address. Then patch the loaded code.
LoadFile
	movem.l	d0-a6,-(sp)
	move.l	d1,a0
	move.l	d2,d6

	moveq	#-1,d0			; length of the name
.len	addq.l	#1,d0
	tst.b	(a0)+
	bne.s	.len

	move.l	d0,d5			; hash of the name
	subq.l	#1,d0
	move.l	d1,a0
	moveq	#0,d1
	moveq	#0,d2
	moveq	#0,d3
	moveq	#0,d4
.hash	move.b	(a0)+,d4
	add.b	d4,d1
	ror.b	d4,d1
	eor.b	d4,d2
	rol.b	#1,d2
	mulu.w	d0,d4
	sub.l	d4,d3
	dbf	d0,.hash

	move.l	d5,d0
	lsl.l	#8,d0
	move.b	d1,d0
	lsl.l	#8,d0
	move.b	d2,d0
	lsl.l	#8,d0
	move.b	d3,d0

	lea	hash(pc),a1
	move.l	d0,(a1)
	lea	DIR.w,a1		; find the file, add the lengths before it
	move.l	#$5c00,d1
.find	cmp.l	(a1)+,d0
	beq.s	.found
	add.l	(a1)+,d1
	addq.l	#4,a1
	bra.s	.find

.found	move.l	d1,$1066.w		; position on the disk
	bsr.w	ReadHead
	addi.l	#$200,$1066.w
	lea	HEAD,a0
	move.l	d6,a1
	jsr	$de8.w			; unpack, a1 = end of the file

	lea	$4f250,a2
	cmpi.w	#$33c0,(a2)
	bne.s	.scan
	cmpi.l	#$00b00e00,2(a2)	; move.w d0,$b00e00
	bne.s	.scan
	move.w	#$6004,(a2)

.scan	exg	a0,a1
.next	cmpi.w	#$23fc,(a0)		; move.l #$12345678,$c00000
	bne.s	.n1
	cmpi.l	#$12345678,2(a0)
	bne.s	.n1
	cmpi.l	#$00c00000,6(a0)
	bne.s	.n1
	move.w	#$603e,(a0)

.n1	cmpi.w	#$41f9,(a0)		; lea $7f00000,a0
	bne.s	.n2
	cmpi.l	#$07f00000,2(a0)
	bne.s	.n2
	move.w	#$606a,(a0)
	move.l	#$00bfe001,$1fc(a0)

.n2	cmpi.l	#$2f00203c,(a0)		; move.l d0,-(sp), move.l #$1919,d0, movec d0,cacr
	bne.s	.n3
	cmpi.l	#$00001919,4(a0)
	bne.s	.n3
	cmpi.l	#$4e7b0002,8(a0)
	bne.s	.n3
	move.w	#$4ef9,d0
	bsr.s	CachePatch

.n3	addq.l	#2,a0
	cmp.l	a0,a1
	bhi.s	.next

	move.l	d6,a0
	bsr.w	Loaded

	movem.l	(sp)+,d0-a6
	rts

; Enhanced slave: a file is in memory. a0 = start, a1 = end
Loaded
	IFD	SHOOTTEST		; test: arcade scenario 1 starts SHOOTOUT.3D
	movem.l	a0-a3,-(sp)		; in each loaded file
	move.l	d6,a0			; find the script lines of arcade scenario 1
.st	addq.l	#1,a0
	cmp.l	a1,a0
	bhs.s	.stx
	move.l	a0,a2
	lea	.sttxt(pc),a3
.stc	move.b	(a3)+,d0
	beq.s	.stf
	cmp.b	(a2)+,d0
	beq.s	.stc
	bra.s	.st
.stf	move.b	#'B',23(a0)
	lea	32(a0),a0
	lea	.stnew(pc),a3
	moveq	#8-1,d0
.stw	move.b	(a3)+,(a0)+
	dbf	d0,.stw
.stx	movem.l	(sp)+,a0-a3
	bra.s	.nost
.sttxt	dc.b	"CORRIDOR",13,10,13,10,9,"FIND",9,"DISK_A",13,10,9,"MISS",9,"CORRIDOR.3D 00",0
.stnew	dc.b	"SHOOTOUT"
	EVEN
.nost
	ENDC
	IFD	KILLTEST		; dx: test only, a hook for -DPLAIN (driving.s)
	movem.l	d0/a1,-(sp)
	bsr.w	KillLoad
	movem.l	(sp)+,d0/a1
	ENDC
	move.b	enh(pc),d0
	beq.w	.rts
	cmp.l	#$17000,a0		; a program: undo what the last one changed in the
	bne.s	.notprg			; common code, which stays in memory
	bsr.w	FgtUndo
	bsr.w	LineOff
	move.l	a0,-(sp)		; and no wait for an old swap (WaitFlip)
	lea	flipat(pc),a0
	move.l	ticks(pc),(a0)
	subq.l	#1,(a0)
	move.l	(sp)+,a0
.notprg	move.l	expmem(pc),d7
	sub.l	#ENGINE,d7		; d7 = fast engine - chip engine
	cmp.l	#ENGINE,a0
	bne.s	.scan

	move.l	expmem(pc),a2		; the 3D engine: run it from fast memory
	move.w	#ENGLEN/4-1,d0
.copy	move.l	(a0)+,(a2)+
	dbf	d0,.copy
	bsr.w	EngCamPatch
	bra.s	.flush

; Each address of the call table and the variables of the engine now points to the
; engine in fast memory. An address counts only after an operation word that can have it.
.scan	subq.l	#4,a1
.next	cmp.l	a1,a0
	bhi.s	.flush
	move.l	(a0),d0
	sub.l	#APILO,d0
	cmp.l	#APIHI-APILO,d0
	bhi.s	.no
	btst	#0,d0
	bne.s	.no
	moveq	#3-1,d2
	lea	(a0),a2
.op	move.w	-(a2),d1
	move.w	d1,d3
	and.w	#$3f,d3
	cmp.w	#$39,d3			; source is an absolute long address
	beq.s	.yes
	move.w	d1,d3
	and.w	#$cfc0,d3
	cmp.w	#$03c0,d3		; move to an absolute long address
	beq.s	.yes
	dbf	d2,.op
	bra.s	.no
.yes	add.l	d7,(a0)
	addq.l	#2,a0
.no	addq.l	#2,a0
	bra.s	.next

.flush	move.l	hash(pc),d0
	lea	Programs(pc),a2
.prog	move.l	(a2)+,d1
	beq.s	.f1
	move.w	(a2)+,d2
	cmp.l	d1,d0
	bne.s	.prog
	bsr.w	PoolReset
	lea	Programs(pc),a2
	jsr	(a2,d2.w)
.f1	move.l	resload(pc),a2
	jsr	resload_FlushCache(a2)
.rts	rts

; Wait until the last screen swap took effect (a field started after it).
WaitFlip
	move.l	d0,-(sp)
	move.l	flipat(pc),d0
.wait	cmp.l	ticks(pc),d0
	beq.s	.wait
	move.l	(sp)+,d0
	rts

; Call this directly before a screen swap that writes bitplane pointers to a copper
; list. It waits if the beam is near the top of the frame, where the copper reads the
; pointers. Then it records the field of the swap.
SafeBeam
	movem.l	d0/a0,-(sp)
.wait	move.l	$dff004,d0
	lsr.l	#8,d0
	and.w	#$1ff,d0
	cmp.w	#8,d0
	blo.s	.wait
	cmp.w	lastline(pc),d0
	bhi.s	.wait
	lea	flipat(pc),a0
	move.l	ticks(pc),(a0)
	movem.l	(sp)+,d0/a0
	rts

BlitWait
	tst.b	$dff002
.wait	btst	#6,$dff002
	bne.s	.wait
	rts

; Fill memory downward. a0 = end, d6 = long value, d7.w = length in bytes (multiple of
; 4, less than 65536). Returns a0 = start. Changes d0-d7/a1-a6.
FillDown
	move.l	d6,d0
	move.l	d6,d1
	move.l	d6,d2
	move.l	d6,d3
	move.l	d6,d4
	move.l	d6,d5
	move.l	d6,a1
	move.l	d6,a2
	move.l	d6,a3
	move.l	d6,a4
	move.l	d6,a5
	move.l	d6,a6
	and.l	#$ffff,d7
	divu.w	#52,d7
	bra.s	.b1
.blk	movem.l	d0-d6/a1-a6,-(a0)
.b1	dbf	d7,.blk
	swap	d7
	lsr.w	#2,d7
	bra.s	.l1
.long	move.l	d6,-(a0)
.l1	dbf	d7,.long
	rts

; The programs that the slave knows: directory hash of the name, patch routine.
Programs
	dc.l	H_CORRIDOR
	dc.w	Corridor-Programs
	dc.l	H_DRIVING
	dc.w	Driving-Programs
	dc.l	H_FLYING
	dc.w	Flying-Programs
	dc.l	H_FIGHTING
	dc.w	Fighting-Programs
	dc.l	H_SHOOTOUT		; s2sho: SHOOTOUT.3D (shootout.s)
	dc.w	Shootout-Programs
	dc.l	0

; A new program starts: the pool for copies of routines is empty again.
PoolReset
	movem.l	d0/a0,-(sp)
	move.l	expmem(pc),d0
	add.l	#ENGSIZE+FILLSIZE,d0
	lea	pool(pc),a0
	move.l	d0,(a0)
	movem.l	(sp)+,d0/a0
	rts

; Copy a part of the program to fast memory, to run it from there.
; a0 = start, a1 = end (chip memory, even). Returns d0 = address of the copy - start.
; In the copy, each jsr and jmp with an absolute long address in a0..a1 goes to the
; copy. The data of the part stays in use where it is, so the part must have no
; PC-relative reference to data that changes, no PC-relative branch out of the part,
; and no code that the program changes. tools/shadowchk.py of the test harness checks this.
; Then call ShadowEntry for each address where other code enters the part.
; If the pool is full, the routine returns d0 = 0 and ShadowEntry does nothing.
Shadow	movem.l	d1-d3/a0-a3,-(sp)
	lea	shdelta(pc),a3
	clr.l	(a3)
	move.l	pool(pc),a2
	move.l	a1,d1
	sub.l	a0,d1			; length
	move.l	a2,d0
	add.l	d1,d0
	addq.l	#3,d0
	and.w	#$fffc,d0		; new pool pointer
	move.l	expmem(pc),d2
	add.l	#FASTSIZE,d2
	cmp.l	d2,d0
	bhi.s	.full
	lea	pool(pc),a3
	move.l	d0,(a3)
	move.l	a2,d0
	sub.l	a0,d0			; d0 = copy - start
	lea	shdelta(pc),a3
	move.l	d0,(a3)
	move.l	a0,d2			; d2 = start
	move.l	a0,a3
.copy	move.w	(a3)+,(a2)+
	cmp.l	a1,a3
	blo.s	.copy
	move.l	a0,a3
	add.l	d0,a3			; a3 = scan pointer in the copy
	sub.l	a0,a1			; a1 = length (restored from the stack at the end)
	subq.l	#6,d1
	bmi.s	.done
.scan	move.w	(a3)+,d3
	cmp.w	#$4eb9,d3
	beq.s	.flow
	cmp.w	#$4ef9,d3
	bne.s	.next
.flow	move.l	(a3),d3
	sub.l	d2,d3
	bmi.s	.next
	cmp.l	a1,d3			; inside the copied part (a1 = its length, the end is outside)
	bhs.s	.next
	btst	#0,d3
	bne.s	.next
	add.l	d0,(a3)+
	subq.l	#4,d1
.next	subq.l	#2,d1
	bpl.s	.scan
.done	movem.l	(sp)+,d1-d3/a0-a3
	rts
.full	moveq	#0,d0
	bra.s	.done

; a0 = an entry address of the part that Shadow copied last. Puts a jump to the copy there.
ShadowEntry
	move.l	d0,-(sp)
	move.l	shdelta(pc),d0
	beq.s	.rts
	move.w	#$4ef9,(a0)
	add.l	a0,d0
	move.l	d0,2(a0)
.rts	move.l	(sp)+,d0
	rts

	INCLUDE	corridor.s
	INCLUDE	driving.s
	INCLUDE	flying.s
	INCLUDE	fighting.s
	INCLUDE	shootout.s		; s2sho: SHOOTOUT.3D
	INCLUDE	line.s

; The camera routine of the engine ($7a968) writes the camera position into the code
; of the point transform ($7a866) after its trap #6 ($7aa3e), at $7aa40-$7aa64. When
; the camera angles did not change, it jumps from $7a992 straight to $7aa40, past the
; flush, so the transform can run old instructions from the instruction cache (any
; CPU with caches), and a 68040 or 68060 keeps the writes in its copyback data cache.
; The last write and the rts at $7aa64 jump to EngCam, which flushes. Measured: no
; frame lost in scenarios 1-5. Called after the engine is copied to fast memory.
EngCamPatch
	movem.l	d0/a0,-(sp)
	move.l	Attn(pc),d0
	move.l	expmem(pc),a0
	add.l	#$7aa64-ENGINE,a0
	cmp.l	#$31421db0-$1db0+$18b0,(a0)	; move.w d2,$18b0(a0)
	bne.s	.rts
	cmp.w	#$4e75,4(a0)		; rts
	bne.s	.rts
	move.w	#$4ef9,(a0)+
	pea	EngCam(pc)
	move.l	(sp)+,(a0)
.rts	movem.l	(sp)+,d0/a0
	rts

EngCam	move.w	d2,$18b0(a0)		; the instruction that the patch replaced
	trap	#6			; flush the caches (CacheFlush)
	rts

; The game made the addresses in its table of fill routines. Enhanced slave: copy the
; routines to fast memory and change the table.
FillFix	jsr	FILLTAB-$14		; the routine of the game
	move.b	enh(pc),d0
	beq.s	.rts
	movem.l	d0-d1/a0-a2,-(sp)
	move.l	expmem(pc),a1
	add.l	#ENGSIZE,a1
	move.l	a1,d1
	lea	FILLS,a0
	sub.l	a0,d1			; d1 = fast routines - chip routines
	move.w	#(FILLEND-FILLS)/4-1,d0
.copy	move.l	(a0)+,(a1)+
	dbf	d0,.copy
	lea	FILLTAB,a0
	moveq	#60-1,d0
.tab	add.l	d1,(a0)+
	dbf	d0,.tab
	move.l	resload(pc),a2
	jsr	resload_FlushCache(a2)
	movem.l	(sp)+,d0-d1/a0-a2
.rts	rts

; a0 = the three cache routines of the game, d0 = $4ef9
CachePatch
	move.w	d0,(a0)
	pea	CacheOn(pc)
	move.l	(sp)+,2(a0)
	move.w	d0,$10(a0)
	pea	CacheOff(pc)
	move.l	(sp)+,$12(a0)
	move.w	d0,$1c(a0)
	pea	CacheFlush(pc)
	move.l	(sp)+,$1e(a0)
	rts

; Read the first 512 bytes of the file at the disk position $1066.
ReadHead
	lea	HEAD,a0
	move.l	$1066.w,d0
	move.l	#$200,d1
	lea	Disk(pc),a1
	moveq	#0,d2
	move.b	(a1),d2
	bra.w	DiskLoad

; The game asks for a disk. d1 = name of the disk, its 6th character is "A" to "C".
ChangeDisk
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	d1,a0
	moveq	#0,d0
	move.b	5(a0),d0
	subi.b	#$40,d0
	lea	Disk(pc),a1
	move.b	d0,(a1)

	lea	DIR.w,a0
	move.l	#$2c00,d0
	move.l	#$800,d1
	moveq	#0,d2
	move.b	(a1),d2
	bsr.s	DiskLoad
	jsr	$f44.w
	move.l	d0,$106a.w

	movem.l	(sp)+,d0-d1/a0-a1
	moveq	#1,d0
	rts

; Read one track. d0 = track, a1 = address
ReadTracks
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	a1,a0
	andi.l	#15,d0
	mulu.w	#$1600,d0
	lea	Disk(pc),a1
	moveq	#0,d2
	move.b	(a1),d2
	bsr.s	DiskLoad
	movem.l	(sp)+,d0-d1/a0-a1
	moveq	#0,d0
	rts

; Write to the disk (the high scores).
WriteTracks
	movem.l	d0-d1/a0-a1,-(sp)
	move.l	Reg(pc),d2
	beq.s	.skip
	exg	d0,d1
	andi.l	#15,d1
	mulu.w	#$1600,d1
	lea	DiskName(pc),a0
	move.l	resload(pc),a2
	jsr	resload_SaveFileOffset(a2)
.skip	movem.l	(sp)+,d0-d1/a0-a1
	moveq	#0,d0
	rts

Disk	dc.b	1			; number of the disk in the drive
DiskName
	dc.b	"Disk.3",0
CodeName
	dc.b	"CODE",0
enh	dc.b	0			; not 0: the enhanced features are on
	CNOP	0,4
hash	dc.l	0			; directory hash of the last loaded file
ticks	dc.l	0			; fields, counted by the frame interrupt of a patched program
flipat	dc.l	0			; value of ticks at the last screen swap
pool	dc.l	0			; free fast memory for copies of routines
shdelta	dc.l	0			; address difference of the last copy
lastline dc.w	290			; the last beam line where a swap is safe
resload	dc.l	0

DiskLoad
	movem.l	d0-d1/a0-a2,-(sp)
	move.l	resload(pc),a2
	jsr	resload_DiskLoad(a2)
	movem.l	(sp)+,d0-d1/a0-a2
	rts
