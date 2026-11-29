***********************************************************************
*
*
*	MEGA DRIVE hard initial program
*
*	        1990 6/6
*		R/D 5
*
*	++++++++++++++++++++++++++++++++++++++++++++++++++
*	+    status of MEGA_DRIVE on program_finished    +
*	++++++++++++++++++++++++++++++++++++++++++++++++++
*
*	****************** 68000 *******************
*	--------- CAUTION -----------
*	When program end
*	* 68000  set RESET to Z80 ($A11100=0,$A11200=$000)
*	* Z80 wait [ JP  (HL)  ] command ( HL=0000 )
*
*   *************************************************************
*   *								*
*   *	ICD_END is GAME_PROGRAM start_address			*
*   *  	ICD_END = START+$100					*
*   *	this program size is just 256 byte.			*
*   *								*
*   *************************************************************
***********************************************************************
; CRC32 73CE108F

Z80_BUSREQ	equ	$A11100
Z80_RESET	equ	$A11200
GFX_DATA	equ	$C00000
GFX_CTRL	equ	$C00004

START
	tst.l	$a10008
	bne.s	.ctrl1OrCtrl2AreAlreadySet
	tst.w	$a1000c		; Test if Ctrl3 is already set
.ctrl1OrCtrl2AreAlreadySet:
	bne.s	hotStart

	lea.l	data(pc),a5	; A5 = data
	movem.w (a5)+,d5-d7	; D5 = $FFFF8000
				; D6 = $3fff
				; D7 = $0100
	movem.l (a5)+,a0-a4	; A0 = $a00000
				; A1 = Z80_BUSREQ
				; A2 = Z80_RESET
				; A3 = GFX_DATA
				; A4 = GFX_CTRL
				; A5 = VDP Init Registers

; US Security Software
	move.b	-$10ff(a1),d0	; Read version number
	andi.b	#$000f,d0
	beq.s	.japan
	move.l	#'SEGA',$2f00(a1)
.japan:



; Init VDP Registers
	move.w	(a4),d0		; VDP STATUS dummy read
	moveq	#0,d0		; D0 = 0
	movea.l	d0,a6		; A6 = 00000000
	move.l	a6,usp		; Clear User Stack Pointer
	moveq	#23,d1
.initVDPRegs:
	move.b	(a5)+,d5
	move.w	d5,(a4)
	add.w	d7,d5
	dbra	d1,.initVDPRegs

; Clear VRAM
	move.l	(a5)+,(a4)	; Setup DMA Fill
	move.w	d0,(a3)
				; A5 = Z80 Program



; Init Z80
	move.w	d7,(a1)		; BUSREQ REQUEST
	move.w	d7,(a2)		; RESET CANCEL
.waitForZ80Cleared:
	btst	d0,(a1)		; BUSREQ Z80 = Z80 is active, 68k cannot access
	bne.s	.waitForZ80Cleared

	moveq	#38-1,d2
.copyZ80Prg:
	move.b	(a5)+,(a0)+
	dbra	d2,.copyZ80Prg

	move.w	d0,(a2)		; RESET REQUEST
	move.w	d0,(a1)		; BUSREQ CANCEL
	move.w	d7,(a2)		; RESET CANCEL
				; A5 = New registers data



.clearWorkRAM:	
	move.l	d0,-(a6)
	dbra 	d6,.clearWorkRAM
				; A6 = FFFF0000


; Clear CRAM
	move.l	(a5)+,(a4)	; Disable DMA, Auto-increment 2B
	move.l	(a5)+,(a4)	; Write to CRAM
	moveq	#$40/2-1,d3
.clearCRAM:
	move.l	d0,(a3)
	dbra	d3,.clearCRAM
				; A5 = Write to VSRAM



; Clear VScroll
	move.l	(a5)+,(a4)
	moveq	#20-1,d4
.clearVScroll:
	move.l	d0,(a3)
	dbra	d4,.clearVScroll
				; A5 = PSG program


; Clear PSG
	moveq	#4-1,d5
.clearPSG:
	move.b	(a5)+,$11(a3)		; PSG = $C00011
	dbra	d5,.clearPSG


	move.w	d0,(a2)			; RESET Request
	movem.l	(a6),d0-d7/a0-a6	; Clear all registers
	move	#$2700,sr		; Set supervisor mode, disable all interrupts

hotStart:
	bra.s	skipData



; ======	DATA	=======================================================
data:
	dc.w	$8000,$3fff,$0100
	dc.l	$a00000,Z80_BUSREQ,Z80_RESET,GFX_DATA,GFX_CTRL

; VDP Init Registers
	dc.b	$04		; Reg #0	0 0 0 HINT 0 1 HVLATCH 0
	dc.b	$14		; Reg #1	0 DISP V_INT DMA V30 1 0 0
	dc.b	$30		; A-Plane	$C000
	dc.b	$3c		; Window	$F000
	dc.b	$07		; B-Plane	$E000
	dc.b	$6c		; Sprite	$D800
	dc.b	$00
	dc.b	$00		; Reg #7	Background Color
	dc.b	$00
	dc.b	$00
	dc.b	$ff		; Reg #10	H Interrupt Register
	dc.b	$00		; Reg #11	0 0 0 0 IE2 VSCR HSCR LSCR
	dc.b	$81		; Reg #12	H40
	dc.b	$37		; H-Scroll	$DC00
	dc.b	$00
	dc.b	$01		; Reg #15	Auto-increment 1B
	dc.b	$01		; Reg #16	64x32
	dc.b	$00		; Reg #17	Window H Position
	dc.b	$00		; Reg #18	Window V Position
	dc.b	$ff		; Reg #19	DMA Length Counter Low
	dc.b	$ff		; Reg #20	DMA Length Counter High
	dc.b	$00		; Reg #21	DMA Source Address Low
	dc.b	$00		; Reg #22	DMA Source Address Mid
	dc.b	$80		; Reg #23	DMA Source Address High | VRAM Fill
	dc.l	$40000080	; DMA Fill


; Clear Z80 Audio RAM
	DC.B	$AF		;XOR	A
	DC.B	$01,$D9,$1F	;LD	BC,($2000-$26-1)
	DC.B	$11,$27,$00	;LD	DE,$0027h
	DC.B	$21,$26,$00	;LD	HL,$0026h
	DC.B	$F9		;LD	SP,HL
	DC.B	$77		;LD	(HL),A
	DC.B	$ED,$B0		;LDIR	repeat {(DE)+ = (HL)+} while (BC-- != 0)

	DC.B	$DD,$E1		;POP	IX
	DC.B	$FD,$E1		;POP	IY
	DC.B	$ED,$47		;LD	I,A
	DC.B	$ED,$4F		;LD	R,A
	DC.B	$D1		;POP	DE
	DC.B	$E1		;POP	HL
	DC.B	$F1		;POP	AF
	DC.B	$08		;EX	AF,AF'
	DC.B	$D9		;EXX
	DC.B	$C1		;POP	BC
	DC.B	$D1		;POP	DE
	DC.B	$E1		;POP	HL		; Clear HL
	DC.B	$F1		;POP	AF
	DC.B	$F9		;LD	SP,HL		; Clear SP
	DC.B	$F3		;DI	Disable Interrupts
	DC.B	$ED,$56		;IM1	Interrupt Mode 1
	DC.B	$36,$E9		;LD	(HL),$E9	(HL) <- $E9 = 'JP (HL)'
	DC.B	$E9		;JP	(HL)

; New registers data
	dc.l	$81048f02	; Disable DMA, set auto-increment = 2B

; Write to CRAM
	dc.l	$c0000000

; Write to VSRAM
	dc.l	$40000010

; PSG data
	DC.B	$9F,$BF,$DF,$FF	; Mute PSG



skipData:
	tst.w	$c00004

ICD_END:
.waitForDMAClear
	move.w	$c00004,d0
	btst	#1,d0
	bne	.waitForDMAClear

***********************************************************************


