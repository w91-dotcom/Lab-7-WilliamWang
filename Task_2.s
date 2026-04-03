.code16

.equ PORTA,     0x640      # digit select (Port A, A1=0 A0=0)
.equ PORTB,     0x642      # segment data (Port B, A1=0 A0=1)
.equ CTRL,      0x646      # command register (A1=1 A0=1)

.equ SEG_E,     0x79       # 0111 1001: segments a,d,e,f,g
.equ SEG_H,     0x76       # 0111 0110: segments b,c,e,f,g
.equ SEG_S,     0x6D       # 0110 1101: segments a,c,d,f,g
.equ SEG_BLANK, 0x00       # all segments off

# Each scroll step, rotate this buffer left by one byte position
# The byte that falls off the left wraps around to the right
frame:
    .byte 0x00,0x00,0x00,0x00,0x00,0x6D,0x76,0x79

.section .text
.global _start

_start:
    mov $0b10000000,%al    # set bit command byte A
                           # Group B Mode 0,
                           # Port B output, Port C lower output
                           # Group A Mode 0,
                           # Port A output, Port C upper output
    mov $0x646,%dx         # program command register of device
    out %al,%dx            # I/O address 0x646 (base 0x640 + A1A0=11)

main_loop:
    movw $200,%cx          # refresh same frame ~200 times before scrolling
refresh:
    call scan_display
    loop refresh

    call rotate_frame      # circular shift frame buffer left by one byte
    jmp  main_loop


# Circularly shifts all 8 bytes in frame left by one position.
# frame[0] is saved, then each byte shifts one slot left,
# and the saved byte wraps around to frame[7].
rotate_frame:
    movb frame+0,%al       # save leftmost byte; it will wrap to right end
    movb frame+1,%bl       # shift each byte one position to the left
    movb %bl,frame+0
    movb frame+2,%bl
    movb %bl,frame+1
    movb frame+3,%bl
    movb %bl,frame+2
    movb frame+4,%bl
    movb %bl,frame+3
    movb frame+5,%bl
    movb %bl,frame+4
    movb frame+6,%bl
    movb %bl,frame+5
    movb frame+7,%bl
    movb %bl,frame+6

    movb %al,frame+7       # circular wrap: saved byte reappears on right
    ret


# scan_display:
# Cycles through all 8 digits once using multiplexing.
# Uses ROL to circularly shift the digit select mask one bit left
# each iteration, instead of a lookup table.
#
# CL starts as 0000 0001 (digit 0 active)
# After ROL:   0000 0010 (digit 1 active)
# After ROL:   0000 0100 (digit 2 active)
# ...
# After ROL:   1000 0000 (digit 7 active)
# After ROL:   0000 0001 (wraps back to digit 0)
scan_display:
    pushw %si
    pushw %cx
    pushw %ax
    pushw %dx

    movb $0x01,%cl         # start with bit 0 set: select digit 0
    xorw %si,%si           # SI = frame buffer index

next_digit:
    mov $0x00,%al          # blank digit select to prevent ghosting
    mov $PORTA,%dx
    out %al,%dx

    movb frame(%si),%al    # load segment byte for this digit from frame
    mov $PORTB,%dx         # send segment data to Port B
    out %al,%dx

    movb %cl,%al           # load current digit select mask from CL
    mov $PORTA,%dx         # send digit select to Port A
    out %al,%dx

    call short_delay

    rolb $1,%cl            # circular shift left: moves active bit to next digit
    incw %si
    cmpw $8,%si
    jne  next_digit

    mov $0x00,%al          # blank all digits after final scan
    mov $PORTA,%dx
    out %al,%dx

    popw %dx
    popw %ax
    popw %cx
    popw %si
    ret


# short_delay: gives each digit enough on-time to appear bright
short_delay:
    pushw %cx
    movw  $300,%cx
.delay_loop:
    loop  .delay_loop
    popw  %cx
    ret