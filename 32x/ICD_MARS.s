|	DIAGNSTC\SOURCE\MD\SOURCE
|****************************************************************
|	MARS Initial & Security ( Cartridge Mode Only )
|
|	Copyright SEGA ENTERPRISES,LTD. 1994
|
|		SEGA ENTERPRISES,LTD.
|		CS Hardware R&D Dept.
|			T.Okawa
|
|---------------------------------------------------------------*
|	Version 0.5	3/31/94	Version 0.0 Board
|	Version 1.0	4/12/94	Version 1.0 Board
|	Version 1.1	4/19/94	Custom IC
|	Version 1.1a	5/12/94	Custom IC Bug Fix
|	Version 1.1b	6/02/94	a4 register clear miss
|	Version 1.1c	7/13/94	Check SUM compare miss
|****************************************************************

.equ BankSet, 0xc0
.equ AllBankSet, 0xd4

|	      Normal Mode	Mars Mode
| StartMarsInit	000400H	 880400H
| CopyrightData 	000510H	 880510H
| VdpRegInit	0005AAH	 8805AAH
| VramClear	0005D2H	 8805D2H
| FrameClear	000658H	 880658H
| PaletteClear	000696H	 880696H
| RestartPrg	0006BEH	 8806BEH
| Hot_Start	0007ECH	 8807ECH
| MarsError	0007FCH	 8807FCH
| IcdAllEnd	000800H	 880800H

|---------------------------------------------------------------------------------------------------
|		ＶｅｃｔｏｒＲＯＭ内ルーチン
|
|		Routine située dans la Vector ROM
|
|---------------------------------------------------------------------------------------------------
|
|                                	;-----------------------------------------------------------
|                                	;	Bank Set
|                                	;
|                                	; IN	a1.l	Bank Register Address ($a130f1-$a130ff)
|                                	;	d0.b	Bank Data ($00-$3f)
|                                	;-----------------------------------------------------------
| 000000C0                       	BankSet:
| 000000C0   08F9 0000 00A1 5107 		bset.b	#0,$a15107	; RV = 1
| 000000C8   1280                		move.b	d0,(a1)
| 000000CA   08B9 0000 00A1 5107 		bclr.b	#0,$a15107	; RV = 0
| 000000D2   4E75                		rts
|
|                                	;-----------------------------------------------------------
|                                	;	All Bank Set
|                                	;
|                                	; IN	a0.l	Bank Register Data Table Address
|                                	;-----------------------------------------------------------
| 000000D4                       	AllBankSet:
| 000000D4   48E7 0140           		movem.l	d7/a1,-(sp)
| 000000D8   08F9 0000 00A1 5107 		bset.b	#0,$a15107	; RV = 1
| 000000E0   43F9 00A1 30F1      		lea	$a130f1,a1
| 000000E6   7E07                		moveq	#8-1,d7
| 000000E8                       	l0:
| 000000E8   1298                		move.b	(a0)+,(a1)
| 000000EA   D0FC 0002           		adda	#2,a1
| 000000EE   51CF FFF8           		dbra	d7,l0
| 000000F2   08B9 0000 00A1 5107 		bclr.b	#0,$a15107	; RV = 0
| 000000FA   4CDF 0280           		movem.l	(sp)+,d7/a1
| 000000FE   4E75                		rts
|---------------------------------------------------------------------------------------------------

|
|	Mega Drive / Genesis Initialize
|	MARS System Register Initialize
|	MARS VDP Register Initialize
|	MARS Frame Buffer Clear
|	SH2 SDRAM Clear & Program Loading
|	Check TV Mode
|	Check SUM Compare
|
|
|
| OUT	cc/cs	"MARS ID" and "Self Check" Complete / Error
|
|	d0.w	Error status
|	 bit 0	MARS ID Error
|	 bit 1	TV Mode Error
|	 bit 2	Not used
|	 bit 3	Not used
|	 bit 4	Not used
|	 bit 5	Check Sum Error
|	 bit 6	Security Error
|	 bit 7	SDRAM Self Check Error
|	   |
|	 bit 15	0: Cold Start / 1: Hot Start
|
|	d1.w	TV Mode Status
|	|    bit 15   | bit 14-8 |  bit 7  |   bit 6   | bit 5 |   bit 4  | bit 3-0 |
|	| MARS TVmode | Not used | Country | MD TVmode |  DISK | Not used | Version |
|
|	d2.w	Check Sum Data
|
|
|	$A15120.l	"SQER"	: Security Error
|	$A15120.l	"SDER"	: SDRAM Self Check Error
|
|	$A15120.l	"M_OK"	: SH Master Setup OK
|	$A15124.l	"S_OK"	: SH Slave Setup OK
|
|	※注意事項※
|
|	○�?ＳＨ２がセットアップ終了したことを必ず確認してください。
|	○�?このプログラムが正常終了しない場合は、ユーザーに接続等を
|	�?確認するようメッセージを表示してください。
|	○�?６８ＫとＳＨ２の速度差がかなりあるため同期を必ずとるように
|	�?してください。
|
|	* Assurez-vous impérativement que le SH-2 a terminé son initialisation.
| 	* Si ce programme ne se termine pas normalement, affichez un message
|	  demandant à l'utilisateur de vérifier notamment les connexions.
|	* Le 68000 et le SH-2 ayant des vitesses d'exécution très différentes,
|	  veillez impérativement à assurer leur synchronisation.
|
|
|---------------------------------------------------------------------------------------------------

|program start
| Link with -Ttext=0x3f0 to preserve the ROM image's absolute addresses.

	move.l	#-64,%a4 | a4 = $FFFFC0
	move.l	#0,0xa15128 | Clear CommPort

StartMarsInit:
	move.w	#0x2700,%sr | Interrupt disenable

	lea	0xa10000,%a5 | a5 = $A10000

	moveq	#1,%d0
	cmp.l	#0x4d415253,0x30ec(%a5) | check MARS ID
	bne.w	MarsError

.LwaitForRENSet:
	btst.b	#7,0x5101(%a5) | REN initial value = 1
	beq.b	.LwaitForRENSet

| ----	Check Cold Start / Hot Start
	tst.l	0x8(%a5) | power on check cntl_A,cntl_B
	beq.b	cold_start | reset hot_start
	tst.w	0xc(%a5) | power on check cntl_C
	beq.b	cold_start | reset hot_start
	btst.b	#0,0x5101(%a5) | check adapter mode
	bne	Hot_Start
| power on (cold_start)
cold_start:

| ----	Security
	move.b	1(%a5),%d0 | read Version No.
	andi.b	#0x000f,%d0 | Ver.No check
	beq.b	.Ljapan
	move.l	0x55a:w,0x4000(%a5) |security part move "SEGA"
.Ljapan:
	moveq	#0,%d1 | D1 set   0
	move.l	%d1,%a6 | A6 $00000000
	move.l	%a6,%usp | User Stack Pointer

	lea vreg_dt:l,%a0
	bsr	VdpRegInit | VDP Register Initial
	bsr	VramClear | VRAM,VSRAM,CRAM Clear

	lea z80_prg:l,%a3
	lea	0xa00000,%a1
	lea	0xc00011,%a2
	move.w	#0x100,%d7
	moveq	#0,%d0

| Z80 self_initial
z80_clr:
	move.w	%d7,0x1100(%a5) | Z80_BUSREQ ON
	move.w	%d7,0x1200(%a5) | Z80_RESET  OFF
.LwaitForBgAck:
	btst	%d0,0x1100(%a5) | Z80_BGACK  CHECK ?
	bne.b	.LwaitForBgAck
	moveq	#37,%d2 | D2 is Z80_program's size
.LcopyZ80Prg:
	move.b	(%a3)+,(%a1)+ | move.B (z80_prg)+,($a00000)+
	dbra	%d2,.LcopyZ80Prg
	move	%d0,0x1200(%a5) | Z80_RESET  ON
	move	%d0,0x1100(%a5) | Z80_BUSREQ OFF
	move	%d7,0x1200(%a5) | Z80_RESET  OFF(Z80 start)

	move.b	(%a3)+,(%a2) | clear PSG
	move.b	(%a3)+,(%a2)
	move.b	(%a3)+,(%a2)
	move.b	(%a3)+,(%a2)

	lea switchMemoryMap:l,%a0 | copy Switch Memory Map routine into RAM
	lea	0xff0000,%a1
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+
	move.l	(%a0)+,(%a1)+

	lea	0xff0000,%a0
	jmp	(%a0)


switchMemoryMap:
	move.b	#1,0x5101(%a5) | Set ADEN
	lea RestartPrg:l,%a0
	adda.l	#0x880000,%a0
	jmp	(%a0)

vreg_dt:
	.byte 0x04,0x04,0x30,0x3c,0x07,0x6c,0x00,0x00 |VDP REG #0-7
	.byte 0x00,0x00,0xff,0x00,0x81,0x37,0x00,0x02 |VDP_REG #8-15
	.byte 0x01,0x00,0x00 |VDP REG #16-18
	.byte 0x00 | Rajout OB1.

z80_prg:
	.byte 0xAF |XOR	A
	.byte 0x01,0xD9,0x1F |LD	BC,1FD9H
	.byte 0x11,0x27,0x00 |LD	DE,0027H
	.byte 0x21,0x26,0x00 |LD	HL,0026H
	.byte 0xF9 |LD	SP,HL
	.byte 0x77 |LD	(HL),A
	.byte 0xED,0xB0 |LDIR
	.byte 0xDD,0xE1 |POP	IX
	.byte 0xFD,0xE1 |POP	IY
	.byte 0xED,0x47 |LD	I,A
	.byte 0xED,0x4F |LD	R,A
	.byte 0xD1 |POP	DE
	.byte 0xE1 |POP	HL
	.byte 0xF1 |POP	AF
	.byte 0x08 |EX	AF,AF'
	.byte 0xD9 |EXX
	.byte 0xC1 |POP	BC
	.byte 0xD1 |POP	DE
	.byte 0xE1 |POP	HL
	.byte 0xF1 |POP	AF
	.byte 0xF9 |LD	SP,HL
	.byte 0xF3 |DI
	.byte 0xED,0x56 |IM1
	.byte 0x36,0xE9 |LD	(HL),$E9='JP (HL)'
	.byte 0xE9 |JP	(HL)
psg_dat:
	.byte 0x9F,0xBF,0xDF,0xFF |PSG initial data

|-----------------------------------------------
|	Copyright
|-----------------------------------------------
CopyrightData:
	.ascii "MARS Initial & Security Program"
	.ascii "          Cartridge Version    "
	.ascii "Copyright SEGA ENTERPRISES,LTD."
	.ascii " 1994                    "
	.ascii "              ROM Version 1.0"
	.even


|-----------------------------------------------
|	VDP Register & VRAM Initial
|
| IN	a0.l	Register Data Table Address
|-----------------------------------------------

VdpRegInit:
	movem.l	%d0/%d1/%a1,-(%a7)

	lea	0xc00004,%a1
	move.w	(%a1),%d0 | VDP Dummy Read
	move.w	#0x8000,%d0 | Register No.
	move.w	#0x100,%d1 | Increment Value
	move.w	#19-1,%d7 | Register 0-18
l02:
	move.b	(%a0)+,%d0
	move.w	%d0,(%a1)
	add.w	%d1,%d0
	dbra	%d7,l02

	movem.l	(%a7)+,%d0/%d1/%a1
	rts


|-----------------------------------------------
|	VRAM,VSRAM,CRAM Clear
|-----------------------------------------------

VramClear:
	movem.l	%d0/%d7/%a0/%a1,-(%a7)

	lea fill_data:l,%a0
	lea	0xc00004,%a1

	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)
	move.l	(%a0)+,(%a1) |dma fill(VDP_VRAM CLEAR)
	move.w	%d1,-4(%a1) |fill data set $0
chk_vdp:
	move.w	(%a1),%d0
	btst	#1,%d0
	bne.b	chk_vdp | DMA end/H

	move.w	(%a0)+,(%a1)
	move.w	(%a0)+,(%a1)

	moveq	#0,%d0
	move.l	#0xc0000000,(%a1) | clear ColorRAM
	moveq	#0x80/2/4-1,%d7
cclr:
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	dbra	%d7,cclr

	move.l	#0x40000010,(%a1) | clear VscrollRAM
	moveq	#0x50/2/4-1,%d7
vsclr:
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	move.w	%d0,-4(%a1)
	dbra	%d7,vsclr

	movem.l	(%a7)+,%d0/%d7/%a0/%a1
	rts

fill_data:
	.word 0x8114,0x8f01
	.word 0x93ff,0x94ff,0x9500,0x9600,0x9780 |VDP_REG #19-23
	.long 0x40000080 |dma fill(VDP_VRAM clear)
	.word 0x8104,0x8f02


|-----------------------------------------------
|	Frame Buffer Clear
|-----------------------------------------------

FrameClear:
	movem.l	%d0/%d1/%d7/%a1,-(%a7)

	lea	0xa15180,%a1
.Lfm:
	bclr.b	#7,-0x80(%a1) | MD access
	bne.b	.Lfm

	move.w	#0x20000/0x200-1,%d7 | 128kB / 512B (line)
	moveq	#0,%d0
	moveq	#0,%d1
	move.w	#0xff,0x4(%a1) | Fill Length Reg.
.LforEachLine:
	move.w	%d1,0x6(%a1) | Fill Start Address Reg.
	move.w	%d0,0x8(%a1) | Fill Data Reg.
	nop
.LwaitForFENCleared:
	btst.b	#1,0xb(%a1) | FEN = 0 ?
	bne.b	.LwaitForFENCleared
	add.w	#0x100,%d1 | Address = +200H
	dbra	%d7,.LforEachLine

	movem.l	(%a7)+,%d0/%d1/%d7/%a1
	rts


|-----------------------------------------------
|	Palette RAM Clear
|-----------------------------------------------

PaletteClear:
	movem.l	%d0/%d7/%a0,-(%a7)

	lea	0xa15200,%a0
.LwaitForFMCleared:
	bclr.b	#7,-0x100(%a0) | MD access
	bne.b	.LwaitForFMCleared

	move.w	#256/2/4-1,%d7 | 256 entries, 1 long = 2 word entries each
| 4 unroll
.LforEachPaletteEntry:
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	dbra	%d7,.LforEachPaletteEntry

	movem.l	(%a7)+,%d0/%d7/%a0
	rts


|-----------------------------------------------
|	PC = +$880000
|-----------------------------------------------

RestartPrg:
	lea.l	0xff0000,%a0 | clear WorkRAM
	move.w	#0x10000/4/8-1,%d7 | 64kB, 4B, unroll 8
	moveq	#0,%d0
.Lwclr:
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	move.l	%d0,(%a0)+
	dbra	%d7,.Lwclr

	move.w	#0,0x1200(%a5) | Z80 RESET

	moveq	#10,%d7
.Lwait:
	dbra	%d7,.Lwait

| ----	Mars Register Initialize

	lea	0xa15100,%a1

| ----	Communication Reg. Clear
	moveq	#0,%d0
	move.l	%d0,0x20(%a1) | clear "M_OK"
	move.l	%d0,0x24(%a1) | clear "S_OK"

	move.b	#3,0x5101(%a5) | Set RES (Cancel reset), keeps ADEN set
	move.l	0x880000,%a7 | ???
.LwaitForRENCleared:
	bclr.b	#7,(%a1) | MD access
	bne.b	.LwaitForRENCleared
	moveq	#0,%d0
	move.w	%d0,2(%a1) | Interrupt Reg.
	move.w	%d0,4(%a1) | Bank Reg.
	move.w	%d0,6(%a1) | DREQ Control Reg.
	move.l	%d0,8(%a1) | DREQ Source Address Reg.
	move.l	%d0,0xc(%a1) | DREQ Destination Address Reg.
	move.w	%d0,0x10(%a1) | DREQ Length Reg.
	move.w	%d0,0x30(%a1) | PWM Control
	move.w	%d0,0x32(%a1) | PWM fs Reg.
	move.w	%d0,0x38(%a1) | PWM Mono Reg.

	move.w	%d0,0x80(%a1) | Bitmap Mode Reg.
	move.w	%d0,0x82(%a1) | Shift Reg.

| ----	Mars Frame Buffer Clear
.LwaitForFSCleared:
	bclr.b	#0,0x8b(%a1)
	bne.b	.LwaitForFSCleared

	bsr	FrameClear

.LwaitForFSSet:
	bset.b	#0,0x8b(%a1) | FS = 1
	beq.b	.LwaitForFSSet

	bsr	FrameClear

	bclr.b	#0,0x8b(%a1) | Reset FS

| ----	Palette RAM Clear
	bsr	PaletteClear

| ----	SH2 Check
	move	#0x40,%d0
	move.l	0x20(%a1),%d1 | Security Check
	cmp.l	#0x53514552,%d1
	beq	MarsError

	move	#0x80,%d0
	move.l	0x20(%a1),%d1 | SDRAM Self Check
	cmp.l	#0x53444552,%d1
	beq	MarsError

	move.l	#0x8802A2,0x70:w | "A custom internal ROM is allocated to 68K Vector area ($000000 ~ $0000FF).
| All Jump destinations with this RAM are to FIX ROM. Image area cartridge
| ROM is allocated to this area only when ROM to VRAM DMA."
| "Only the H INT (Level 4) Vector becomes RAM."
| Sega 32X Overview p.29

| ----  TV Mode Check
	move	#2,%d0
	moveq	#0,%d1
	move.b	0x1(%a5),%d1 | Read Version Number MODE VMOD DISK RSV VER3-0
	move.b	0x80(%a1),%d2 | Read Bitmap Mode Register PAL - - - - - - -
	lsl.w	#8,%d2 | d2 = PAL - - - - - - - - - - - - - - -
	or.w	%d2,%d1 | d1 = PAL - - - - - - - MODE VMOD DISK RSV VER3-0
	btst	#15,%d1 | ne <=> d1.15 <> 0 <=> PAL set <=> NTSC
	bne.b	NTSC
PAL:
	btst	#6,%d1 | eq <=> d1.6 == 0 <=> VMOD cleared <=> NTSC clock
	beq	MarsError
	bra.b	tvmodeok
NTSC:
	btst	#6,%d1 | ne <=> d1.6 <>0 <=> VMOD set <=> PAL clock
	bne	MarsError
tvmodeok:

| ----  CheckSum Compare	; with the 32X
	moveq	#0x20,%d0
	lea	0x880000,%a0 | MARS Bank Image Address
	move.w	0x18e(%a0),%d6 | CheckSum Data
	tst.w	%d6
	beq	cksumend | if CheckSum = 0 then No check
.LwaitForCheckSumInCommPort:
	move.w	0x28(%a1),%d2
	cmp.w	#0,%d2
	beq.b	.LwaitForCheckSumInCommPort

	cmp.w	%d6,%d2 | CheckSum Compare
	bne.b	MarsError
cksumend:

complete:
| ----	Communication Reg. Clear
	moveq	#0,%d0
	move.l	%d0,0x28(%a1)
	move.l	%d0,0x2c(%a1)

	move.w	(%a4),%d7
	movea.l	#-64,%a6
	movem.l	(%a6),%d0/%d3-%d7/%a0-%a6
	move	#0,%ccr | Complete
	bra.b	IcdAllEnd
Hot_Start:
	lea	0xa15100,%a1
	move.w	%d0,6(%a1) | DREQ Control Reg.

	move.w	#0x8000,%d0
	bra.b	IcdAllEnd

MarsError:
	move	#1,%ccr | Error
IcdAllEnd:


|****************************************************************
|	end of file
|****************************************************************
