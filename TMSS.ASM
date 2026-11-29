ROM_SIZE	equ	$800
GFX_CTRL	equ	$C00004
GFX_DATA	equ	$C00000
CR_LF		equ	$FF
NUL		equ	0

_PAD:	macro
	rept	\1
	DC.B	\2
	endr
	endm

	DC.L	$FFFF00
	DC.L	START
	DC.L	        INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.L	INT,INT,INT,INT,INT,INT,INT,INT
	DC.B	'SEGA GENESIS    '
	DC.B	'(C)SEGA 1990.MAY'
	DC.B	'GENESIS OS      '
	DC.B	'                '
	DC.B	'                '
	DC.B	'GENESIS OS      '
	DC.B	'                '
	DC.B	'                '
	DC.B	'OS 00000000-00'
	DC.W	$5B74
	DC.B	'                '
	DC.L	0,ROM_SIZE-1
	DC.L	$FF0000, $FFFFFF
	DC.B	'                '
	DC.B	'                '
	DC.B	'                '
	DC.B	'                '
	DC.B	'U               '

INT:
	BRA.S	INT

START:
	LEA	registers0(PC),A5
	MOVEM.L	(A5)+,D5-D7/A0-A4

	MOVE.B	-$10FF(A1),D0		; Read Version Number
	AND.B	#$F,D0
	BEQ.B	!skipSecurity
	MOVE.L	#'SEGA',$2F00(A1)	; Write Security code
!skipSecurity:
	MOVE.W	(A4),D0			; Dummy SR Read

	MOVEQ	#0,D0
	MOVEA.L	D0,A6
	MOVE.L	A6,USP

	MOVEQ	#23,D1
!loopVDP:
	MOVE.B	(A5)+,D5		; D5 = $80__ | VDP[reg].B
	MOVE.W	D5,(A4)			; A4 = GFX_CTRL
	ADD.W	D7,D5			; D5 += $0100	go to next Register
	DBRA	D1,!loopVDP

	MOVE.L	#$40000080,(A4)		; DMA Fill, clear VRAM ...
	MOVE.W	D0,(A3)			; ... with #0. (A3 = GFX_DATA)
!waitDMACleared:
	MOVE.W	(A4),D4
	BTST	#1,D4
	BNE.B	!waitDMACleared

	MOVE.L #$81048F02,(A4)		; Disable DMA, Auto increment 2

	MOVE.L	#$C0000000,(A4)
	MOVEQ	#31,D3
!loopCRAM:
	MOVE.L	D0,(A3)
	DBRA	D3,!loopCRAM

	MOVE.L	#$40000010,(A4)		; Clear VSRAM
	MOVEQ	#19,D4
!loopVSRAM:
	MOVE.L	D0,(A3)
	DBRA	D4,!loopVSRAM

	MOVEQ	#3,D5			; Init PSG
!loopPSG:
	MOVE.B	(A5)+,$0011(A3)
	DBRA	D5,!loopPSG

	BRA.S	skipData

registers0:
	DC.L	$00008000	; Write Register Command $80__
	DC.L	$00003FFF	; Dummy
	DC.L	$00000100	; Next Register
	DC.L	$A00000		; Z80 Address Space start - Not used by code
	DC.L	$A11100		; Z80 Reset reg
	DC.L	$A11200		; Z80 Bus Request reg - Not used by code
	DC.L	GFX_DATA
	DC.L	GFX_CTRL

	DC.B	$04	; 0 0 0 H_INT 0 1 M3 0
	DC.B	$14	; 0 DISP V_INT DMA V30 1 0 0
	DC.B	$30	; A Plane = $C000
	DC.B	$3C	; Window = $F000
	DC.B	$07	; B Plane = $E000
	DC.B	$6C	; Sprites = $D800
	DC.B	0
	DC.B	0	; Backdrop color
	DC.B	0
	DC.B	0
	DC.B	$FF	; H Interrupt Register
	DC.B	0	; Full screen scroll
	DC.B	$81	; H320
	DC.B	$37	; H Scroll = $DC00
	DC.B	0
	DC.B	1	; Auto increment
	DC.B	1	; 64 x 32
	DC.B	0	; Window width
	DC.B	0	; Window height
	DC.B	$FF	; DMA Length L
	DC.B	$FF	; DMA Length H. 65 535 bytes
	DC.B	0	; DMA Source L
	DC.B	0	; DMA Source M
	DC.B	$80	; DMA Source H. VRAM Fill

	DC.B	$9F,$BF,$DF,$FF		 ; Mute PSG channels

skipData:
	DC.W	$41F8,$C000		; LEA	$C000.W,A0
	DC.W	$43FA,$0016		; LEA	registers1,A1
	MOVEM.L (A1)+,D4-D7/A2-A6

	MOVE.W	#63,D0
!copyCodeLoop:
	MOVE.W	(A1)+,(A0)+
	DBRA	D0,!copyCodeLoop

	DC.W	$4EB8,$C000		; JSR	 $C000.w

!end:
	BRA.S	!end

registers1:
	DC.L	$20534547		; D4	' SEG'
	DC.L	$45940003		; D5	Write VRAM $C592
	DC.L	31*8-1			; D6	31 characters x (8 32bits longwords) - 1 (DBRA)
	DC.L	$53454741		; D7	'SEGA'
	DC.L	$00A14000		; A2	Security Register
	DC.L	$00A14101		; A3	CART_CE Control Reg: 0 = CART_CE; 1 = ROM_CE
	DC.L	$00C00004		; A4	GFX_CTRL
	DC.L	$00C00000		; A5	GFX_DATA
	DC.L	$00A10001		; A6	Version Number

; =============================================================================
; Code in RAM
; =============================================================================
	BSET	#0,(A3)			; Set CART_CE, reset ROM_CE
	CMP.L	($0100).W,D7
	BEQ.B	SEGA
	CMP.L	($0100).W,D4
	BNE.B	notSEGAnor_SEG
	CMP.B	#$41,($0104).W
	BEQ.B	_SEGA

notSEGAnor_SEG:
	BCLR	#0,(A3)			; Reset CART_CE, set ROM_CE

	MOVE.B	(A6),D0			; A6 = Version number
	AND.B	#$F,D0
	BEQ.B	!dontDisableVDP
	MOVE.L	#0,(A2)			; Disable VDP, A2 = Security Register
!dontDisableVDP:

	RTS

SEGA:
_SEGA:
	BCLR	#0,(A3)			; Reset CART_CE, Set ROM_CE

	JSR	loadPalette

	MOVE.L	#($40000000|(97*32)<<16),(A4)	; 'a' (97), 32B / char
!loadCharsetLoop:
	MOVE.L	(A1)+,(A5)		; A5 = GFX_DATA
	DBRA	D6,!loadCharsetLoop	; D6 = char counter

	JSR	displayMessage

	MOVE.W	#$8144,(A4)		; Enable display

	MOVE.W	#60,D0
	BSR.B 	delay

	MOVE.W	#$8104,(A4) 		; Disable display

	MOVE.B	(A6),D0
	AND.B	#$F,D0
	BEQ.B	!dontDisableVDP
	MOVE.L	#0,(A2)			; User has to write 'SEGA' to Security
					; Register before using VDP
!dontDisableVDP:

	BSET	#0,(A3)			; Set CART_CE, Reset ROM_CE
	MOVEQ	#0,D0
	MOVE.L	D0,A0
	MOVE.L	(A0)+,A7
	MOVE.L	(A0)+,A0
	JMP	(A0)

delay:
	MOVE.W	#$95CE,D1
!loop:
	DBRA	D1,!loop
	DBRA	D0,delay
	RTS

; =============================================================================
; End of code in RAM
; =============================================================================

	DC.W   1			; Number of palette entries
	DC.W   $0EEE,$0EE8		; White, Teal

	DC.L   $01111100,$11000110,$11000110,$11000110,$11111110,$11000110,$11000110,$00000000	; a
	DC.L   $11111100,$11000110,$11000110,$11111100,$11000110,$11000110,$11111100,$00000000	; b
	DC.L   $11111110,$11000110,$11000110,$11000000,$11000110,$11000110,$11111110,$00000000	; c
	DC.L   $11111100,$11000110,$11000110,$11000110,$11000110,$11000110,$11111100,$00000000	; d
	DC.L   $11111110,$11000000,$11000000,$11111100,$11000000,$11000000,$11111110,$00000000	; e
	DC.L   $11111110,$11000000,$11000000,$11111100,$11000000,$11000000,$11000000,$00000000	; f
	DC.L   $11111110,$11000110,$11000000,$11001110,$11000110,$11000110,$11111110,$00000000	; g
	DC.L   $11000110,$11000110,$11000110,$11111110,$11000110,$11000110,$11000110,$00000000	; h
	DC.L   $00111000,$00111000,$00111000,$00111000,$00111000,$00111000,$00111000,$00000000	; i
	DC.L   $00000110,$00000110,$00000110,$00000110,$00000110,$01100110,$01111110,$00000000	; j
	DC.L   $11000110,$11001100,$11111000,$11111000,$11001100,$11000110,$11000110,$00000000	; k
	DC.L   $01100000,$01100000,$01100000,$01100000,$01100000,$01100000,$01111110,$00000000	; l
	DC.L   $11000110,$11101110,$11111110,$11010110,$11000110,$11000110,$11000110,$00000000	; m
	DC.L   $11000110,$11100110,$11110110,$11011110,$11001110,$11000110,$11000110,$00000000	; n
	DC.L   $11111110,$11000110,$11000110,$11000110,$11000110,$11000110,$11111110,$00000000	; o
	DC.L   $11111110,$11000110,$11000110,$11111110,$11000000,$11000000,$11000000,$00000000	; p
	DC.L   $11111110,$11000110,$11000110,$11000110,$11001110,$11001110,$11111110,$00000000	; q
	DC.L   $11111110,$11000110,$11000110,$11111100,$11000110,$11000110,$11000110,$00000000	; r
	DC.L   $11111110,$11000110,$11000000,$11111110,$00000110,$11000110,$11111110,$00000000	; s
	DC.L   $11111110,$00111000,$00111000,$00111000,$00111000,$00111000,$00111000,$00000000	; t
	DC.L   $11000110,$11000110,$11000110,$11000110,$11000110,$11000110,$11111110,$00000000	; u
	DC.L   $11000110,$11000110,$11000110,$11000110,$01101100,$00111000,$00010000,$00000000	; v
	DC.L   $11000110,$11000110,$11000110,$11010110,$11111110,$11101110,$11000110,$00000000	; w
	DC.L   $11000110,$11000110,$11101110,$01111100,$11101110,$11000110,$11000110,$00000000	; x
	DC.L   $11000110,$11000110,$11000110,$01101100,$00111000,$00111000,$00111000,$00000000	; y
	DC.L   $11111110,$00001110,$00011100,$00111000,$01110000,$11100000,$11111110,$00000000	; z
	DC.L   $00000000,$00000000,$00000000,$00000000,$00000000,$01100000,$01100000,$00000000	; { / .
	DC.L   $02222200,$22000220,$22000000,$02222200,$00000220,$22000220,$02222200,$00000000	; -S-
	DC.L   $02222220,$22000000,$22000000,$22222200,$22000000,$22000000,$02222220,$00000000	; -E-
	DC.L   $02222200,$22000220,$22000000,$22002220,$22000220,$22000220,$02222220,$00000000	; -G-
	DC.L   $00022000,$00222200,$00222200,$02200220,$02200220,$22000022,$22022222,$00000000	; -A-

	DC.B	'   produced by or',CR_LF
	DC.B	' under license from',CR_LF
	DC.B	'sega,enterprises ltd{',NUL

loadPalette:
	MOVE.W	(A1)+,D0
	MOVE.L	#$C0020000,(A4)		; Write CRAM $02
!loop:
	MOVE.W	(A1)+,(A5)		; A5 = GFX_DATA
	DBRA	D0,!loop
	RTS

displayMessage:
	MOVE.L	D5,(A4)			; D5 = write VRAM $C592, A4 = GFX_CTRL
loopChars:
	MOVEQ	#0,D1
	MOVE.B	(A1)+,D1
	BMI.B	gotoNextLine
	BNE.B	printNextChar
	RTS

printNextChar:
	MOVE.W	D1,(A5)
	BRA.S	loopChars

gotoNextLine:
	ADDI.L	#$01000000,D5
	BRA.B	displayMessage

	_PAD	ROM_SIZE-*,$ff
