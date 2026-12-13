// LUNAR / Apple Silicon panel keys. No locale or text libraries required.
#include "keys.inc"

.macro slot reg, name
    adrp    \reg, \name@PAGE
    add     \reg, \reg, \name@PAGEOFF
.endm

.p2align 2
.globl _startFlight
_startFlight:
    slot    x1, _entry
    str     xzr, [x1]
    slot    x1, _moves
    str     wzr, [x1]
    slot    x1, _result
    str     wzr, [x1]
    slot    x1, _issue
    str     wzr, [x1]
    slot    x1, Lavailable
    str     wzr, [x1]
    slot    x0, _ship
    b       _reset

// _key(w0 = one character). x1 input pointer, x2 message pointer,
// x3 result pointer. Unrecognized keystrokes leave everything alone.
.globl _key
_key:
    slot    x1, _entry
    slot    x2, _issue
    slot    x3, _result
    orr     w4, w0, #32
    cmp     w4, #114            // R
    b.eq    _startFlight
    cmp     w4, #117            // U
    b.eq    Lundo
    ldr     w4, [x3]
    cmp     w0, #13
    b.eq    Lreturn
    cmp     w0, #10
    b.eq    Lreturn
    cmp     w0, #3
    b.eq    Lreturn
    cbnz    w4, Lignore
    cmp     w0, #27
    b.eq    Lclear

    // Count the current digits and remember any previous decimal point.
    mov     w5, #0
    mov     w6, #0
Lscan:
    ldrb    w7, [x1, x5]
    cbz     w7, Ledit
    cmp     w7, #46
    cinc    w6, w6, eq
    add     w5, w5, #1
    b       Lscan
Ledit:
    cmp     w0, #8
    b.eq    Lerase
    cmp     w0, #127
    b.eq    Lerase
    cmp     w0, #44             // accept decimal comma
    b.eq    Ldecimal
    cmp     w0, #46
    b.eq    Ldecimal
    sub     w7, w0, #48
    cmp     w7, #9
    b.hi    Lignore
    b       Lappend
Ldecimal:
    cbnz    w6, Linvalid
    mov     w0, #46
Lappend:
    cmp     w5, #7
    b.hs    Linvalid
    strb    w0, [x1, x5]
    add     w5, w5, #1
    strb    wzr, [x1, x5]
    str     wzr, [x2]
    ret
Lerase:
    str     wzr, [x2]
    cbz     w5, Lignore
    sub     w5, w5, #1
    strb    wzr, [x1, x5]
Lignore:
    ret

Lreturn:
    cbnz    w4, _startFlight
    // Convert a bounded decimal to an integer fraction with one final
    // binary64 division. At seven characters each operand fits in 32 bits.
    mov     x4, x1
    mov     w5, #0              // numerator
    mov     w6, #1              // denominator
    mov     w7, #1              // scale factor, becomes ten after decimal
    mov     w8, #10
    mov     w9, #0              // number of digits, excluding separator
Lparse:
    ldrb    w10, [x4], #1
    cbz     w10, Lvalidate
    cmp     w10, #46
    b.ne    Ldigit
    mov     w7, #10
    b       Lparse
Ldigit:
    sub     w10, w10, #48
    madd    w5, w5, w8, w10
    mul     w6, w6, w7
    add     w9, w9, #1
    b       Lparse
Lvalidate:
    cbz     w9, Linvalid
    cbz     w5, Lsave_turn
    cmp     w5, w6, lsl #3      // at least 8 lb/s if nonzero
    b.lo    Linvalid
    mov     w10, #200
    mul     w10, w10, w6
    cmp     w5, w10
    b.hi    Linvalid
Lsave_turn:
    ucvtf   d0, w5
    ucvtf   d1, w6
    fdiv    d0, d0, d1
    slot    x0, _ship
    slot    x4, _moves
    ldr     w5, [x4]
    and     w6, w5, #255
    slot    x7, Lhistory
    add     x7, x7, x6, lsl #6
    ldp     q2, q3, [x0]
    ldp     q4, q5, [x0, #32]
    stp     q2, q3, [x7]
    stp     q4, q5, [x7, #32]
    add     w5, w5, #1
    str     w5, [x4]
    slot    x4, Lavailable
    ldr     w5, [x4]
    cmp     w5, #256
    cinc    w5, w5, lo
    str     w5, [x4]
    str     xzr, [x1]
    str     wzr, [x2]
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    bl      _burn
    slot    x3, _result
    str     w0, [x3]
    ldp     x29, x30, [sp], #16
    ret

Lundo:
    slot    x4, Lavailable
    ldr     w5, [x4]
    cbz     w5, Lempty_ring
    sub     w5, w5, #1
    str     w5, [x4]
    slot    x4, _moves
    ldr     w5, [x4]
    sub     w5, w5, #1
    str     w5, [x4]
    and     w6, w5, #255
    slot    x7, Lhistory
    add     x7, x7, x6, lsl #6
    slot    x0, _ship
    ldp     q2, q3, [x7]
    ldp     q4, q5, [x7, #32]
    stp     q2, q3, [x0]
    stp     q4, q5, [x0, #32]
    str     wzr, [x3]
Lclear:
    str     xzr, [x1]
    str     wzr, [x2]
    ret
Lempty_ring:
    mov     w4, #2
    b       Lreport
Linvalid:
    mov     w4, #1
Lreport:
    str     xzr, [x1]
    str     w4, [x2]
    ret
