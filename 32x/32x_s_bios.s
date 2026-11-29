	.equ	INITIAL_SP,	0x0603F800

! =============================================================================
! SH2 Master Boot ROM
! =============================================================================
	.long	start
	.long	INITIAL_SP
	.long	start
	.long	INITIAL_SP

	.long	fail
	.long	0
	.long	fail
	.long	0x20100400

	.long	0x20100420
	.long	fail
	.long	fail
	.long	fail

	.long	fail
	.long	0,0,0
	.long	0,0,0,0
	.long	0,0,0,0
	.long	0,0,0,0
	.long	0,0,0,0

	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail,fail
	.long	fail,fail,fail

fail:
	BRA	fail
	NOP

start:
	MOV.L	maskAllInterrupts,R0
	LDC	R0,SR

	MOV	#0,R0
	MOV	#0,R1
	MOV	#0,R2
	MOV	#0,R3
	MOV	#0,R4
	MOV	#0,R5
	MOV	#0,R6
	MOV	#0,R7
	MOV	#0,R8
	MOV	#0,R9
	MOV	#0,R10
	MOV	#0,R11
	MOV	#0,R12
	MOV	#0,R13
	MOV	#0,R14

	MOV.L	registerValuesPointer,R8
	MOV.L	registers,R9		! $FFFFFE00
	MOV.L	@R8+,R0
	MOV.L	R0,@(0,R9)		! BCR1
	MOV.L	@R8+,R0
	MOV.L	R0,@(4,R9)		! BCR2
	MOV.L	@R8+,R0
	MOV.L	R0,@(8,R9)		! WCR
	MOV.L	@R8+,R0
	MOV.L	R0,@(0xC,R9)		! MCR
	MOV.L	@R8+,R0
	MOV.L	R0,@(0x10,R9)		! RTCSR
	MOV.L	@R8+,R0
	MOV.L	R0,@(0x14,R9)		! RTCNT
	MOV.L	@R8+,R0
	MOV.L	R0,@(0x18,R9)		! RTCOR
	MOV.L	GBR_value,R14
	LDC	R14,GBR
	MOV.B	@(0,GBR),R0		! Read IMR
	TST	#2,R0			! T <=> IMR & 2 == 0 <=> /ADEN
	BF	adenIsTrue
	SLEEP
adenIsFalse:
	BRA	adenIsFalse
	NOP

	.balign	4,0
maskAllInterrupts:
	.long	0x000000F0

adenIsTrue:
	MOV.L	SBYCR,R8
	MOV	#0,R0
	MOV.B	R0,@R8
	MOV.L	CCR,R9
	MOV	#0x11,R0		! W1 W0 -- CP TW OD ID CE
	MOV.B	R0,@R9		! Four-way mode cache
	MOV.B	@(0,GBR),R0	! Read IMR
	TST	#1,R0		! T <=> IMR & 1 == 0 <=> /CART <=> a cart in inserted!
	BF	segaCD32X
	BSR	waitForM_OK
	NOP
	MOV.L	startAddressInCart,R13
	MOV.L	@(8,R13),R0	! Load Slave VBR
	LDC	R0,VBR
	MOV.L	@R13,R8		! R8 = startAddress
	MOV.L	S_OK,R0
	MOV.L	R0,@(0x24,GBR)
	JMP	@R8
	NOP

waitForM_OK:
	MOV.L	M_OK,R2
loop:
	MOV	#0x28,R0
	MOV	#1,R1
waitAWhile:
	SUB	R1,R0
	CMP/EQ	#0,R0
	BF	waitAWhile
	MOV.L	@(0x20,GBR),R0	! Read CommPort0
	CMP/EQ	R0,R2
	BF	loop
	RTS
	NOP

M_OK:	.ascii	"M_OK"

segaCD32X:
	MOV.L	_CD_,R1
waitForCD:
	MOV.L	@(0x20,GBR),R0
	CMP/EQ	R0,R1
	BF	waitForCD
	BSR	waitForM_OK
	NOP

	MOV.L	frameBuffer,R8		! In case of Sega CD 32X, ...
					! ... the Sega CD writes stuff in the frame buffer
	MOV.L	@(0xC,R8),R10		! R10 = startAddress
	MOV.L	@(0x14,R8),R11		! R11 = VBR
	MOV.L	S_OK,R0
	MOV.L	R0,@(0x24,GBR)
	LDC	R11,VBR
	JMP	@R10
	NOP

GBR_value:
	.long	0x20004000

registerValuesPointer:
	.long	registerValues

registers:
	.long	0xFFFFFFE0

CCR:	.long	0xFFFFFE92

SBYCR:	.long	0xFFFFFE91

startAddressInCart:
	.long	0x220003E4

frameBuffer:
	.long	0x24000018
	.long	0x00020000
	.long	0x26000000
	.long	0x26040000

registerValues:
	.long	0xA55A0001	! BCR1
	.long	0xA55A00A8	! BCR2
	.long	0xA55A0055	! WCR
	.long	0xA55A0AB8	! MCR
	.long	0xA55A0008	! RTCSR
	.long	0xA55A0000	! RTCNT
	.long	0xA55A0059	! RTCOR

_CD_:	.ascii	"_CD_"

S_OK:	.ascii	"S_OK"


	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
	.long	0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF,0xFFFFFFFF
