.code16

.equ PORTA,  0x640     # Port A address (A1=0, A0=0) -> digit select
.equ PORTB,  0x642     # Port B address (A1=0, A0=1) -> segment data
.equ CTRL,   0x646     # Command register (A1=1, A0=1)

# Segment bytes: bit order x g f e d c b a
.equ SEG_E, 0x79       # segments a,f,g,e,d
.equ SEG_H, 0x76       # segments f,e,g,b,c
.equ SEG_S, 0x6D       # segments a,f,g,c,d

.section .text
.global _start

_start:
    mov $0b10000000,%al   # set bit command byte A
                          # Group B Mode 0,
                          # Port B output, Port C lower output
                          # Group A Mode 0,
                          # Port A output, Port C upper output
    mov $0x646,%dx        # program command register of device
    out %al,%dx           # I/O address 0x646 (base 0x640 + A1A0=11)

scan_loop:
    # ---- Digit 0: display E ----
    mov $0x00,%al         # blank digit select to prevent ghosting
    mov $PORTA,%dx
    out %al,%dx

    mov $SEG_E,%al        # E = 0111 1001: a=1,d=1,e=1,f=1,g=1
    mov $PORTB,%dx        # send segment pattern to Port B
    out %al,%dx

    mov $0x01,%al         # enable digit 0: bit 0 high
    mov $PORTA,%dx
    out %al,%dx
    call short_delay

    # ---- Digit 1: display H ----
    mov $0x00,%al         # blank digit select
    mov $PORTA,%dx
    out %al,%dx

    mov $SEG_H,%al        # H = 0111 0110: b=1,c=1,e=1,f=1,g=1
    mov $PORTB,%dx        # send segment pattern to Port B
    out %al,%dx

    mov $0x02,%al         # enable digit 1: bit 1 high
    mov $PORTA,%dx
    out %al,%dx
    call short_delay

    # ---- Digit 2: display S ----
    mov $0x00,%al         # blank digit select
    mov $PORTA,%dx
    out %al,%dx

    mov $SEG_S,%al        # S = 0110 1101: a=1,c=1,d=1,f=1,g=1
    mov $PORTB,%dx        # send segment pattern to Port B
    out %al,%dx

    mov $0x04,%al         # enable digit 2: bit 2 high
    mov $PORTA,%dx
    out %al,%dx
    call short_delay

    jmp scan_loop          # repeat forever to sustain display via multiplexing

short_delay:
    pushw %cx
    movw  $300,%cx
.delay_loop:
    loop  .delay_loop
    popw  %cx
    ret