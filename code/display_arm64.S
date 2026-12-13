/* LM-69 • Quartz display driver for Apple Silicon.
 * Records have the same format as the Intel display driver. Darwin arm64
 * variadic calls pass arguments following the last fixed one on the stack.
 */
.text
.macro address reg, sym
    adrp \reg,\sym@PAGE
    add \reg,\reg,\sym@PAGEOFF
.endm
.macro constant reg, sym
    address x9,\sym
    ldr \reg,[x9]
.endm
.macro measure dest, fmt
    str d0,[sp]
    address x0,\dest
    mov w1,#48
    address x2,\fmt
    bl _snprintf
.endm
.macro panel label
    address x1,\label
    mov w2,#0
    mov w3,#0
    bl Lpaint
.endm
.globl _draw
.p2align 2
_draw:
    stp x29,x30,[sp,#-64]!
    mov x29,sp
    stp x19,x20,[sp,#16]
    stp x21,x22,[sp,#32]
    stp x23,x24,[sp,#48]
    sub sp,sp,#16
    mov x19,x0
    address x20,_ship
    ldr d0,[x20]
    constant d1,Lceiling
    fdiv d0,d0,d1
    fsqrt d0,d0
    fsqrt d0,d0
    constant d1,Ltravel
    fmul d0,d0,d1
    fcvtns w8,d0
    mov w9,#200
    cmp w8,w9
    csel w8,w8,w9,lo
    mov w21,#397
    sub w21,w21,w8
    ldr d0,[x20,#24]
    measure Ltimer,LtimeFmt
    ldr d0,[x20]
    frintz d0,d0
    measure Lmiles,LmiFmt
    ldr d0,[x20]
    frintz d1,d0
    fsub d0,d0,d1
    constant d1,Lft
    fmul d0,d0,d1
    measure Lfeet,LftFmt
    ldr d0,[x20,#8]
    constant d1,Lmph
    fmul d0,d0,d1
    measure Lspeed,LspeedFmt
    ldr d0,[x20,#16]
    constant d1,Ldry
    fsub d0,d0,d1
    constant d1,Lgauge
    fmul d1,d0,d1
    fcvtns w8,d1
    address x9,Lfill
    strh w8,[x9,#8]
    measure Lfuel,LfuelFmt
    ldr d0,[x20,#40]
    measure Llast,LlastFmt
    ldr d0,[x20,#32]
    bl _cutoffDisplay
    measure Lout,LoutFmt
    address x8,_entry
    str x8,[sp]
    address x0,Linput
    mov w1,#48
    address x2,LkFmt
    bl _snprintf
    panel Lface
    constant w8,_moves
    cbz w8,Lbefore
    panel Lprevious
    b Lchoose
Lbefore:
    panel Linitial
Lchoose:
    constant w8,_result
    cbnz w8,Lfinished
    panel Lactive
    constant w8,_issue
    cmp w8,#1
    b.eq Lerror
    cmp w8,#2
    b.eq Lempty
    panel Lhint
    b Lengines
Lerror:
    panel Linvalid
    b Lengines
Lempty:
    panel Lnoundo
Lengines:
    ldr d0,[x20,#40]
    fcmp d0,#0.0
    b.le Lcraft
    cmp w21,#358
    b.hi Lcraft
    address x1,Lflame
    mov w2,#317
    mov w3,w21
    bl Lpaint
    b Lcraft
Lfinished:
    panel Lend
    constant w8,_result
    cmp w8,#2
    b.ne Lgrade
    panel Lcut
Lgrade:
    ldr d0,[x20,#8]
    constant d1,Lmph
    fmul d0,d0,d1
    bl _grade
    str w0,[sp,#8]
    address x1,Lratings
    add x1,x1,x0,lsl #5
    mov w2,#0
    mov w3,#0
    bl Lpaint
    ldr w8,[sp,#8]
    cmp w8,#4
    b.lo Lcraft
    b.hi Lpit
    panel Lair
    b Lcraft
Lpit:
    ldr d0,[x20,#8]
    constant d1,Lmph
    fmul d0,d0,d1
    constant d1,Lfactor
    fmul d0,d0,d1
    measure Lcrater,LpitFmt
    panel Lwreck
    b Lpainted
Lcraft:
    address x1,LlittleShip
    mov w2,#317
    mov w3,w21
    bl Lpaint
Lpainted:
    add sp,sp,#16
    ldp x23,x24,[sp,#48]
    ldp x21,x22,[sp,#32]
    ldp x19,x20,[sp,#16]
    ldp x29,x30,[sp],#64
    ret

/* x19 = CGContext, x1 = table, w2/w3 = translation. */
Lpaint:
    stp x29,x30,[sp,#-16]!
    mov x29,sp
    mov x22,x1
    mov w23,w2
    mov w24,w3
Lrecord:
    ldr w1,[x22]
    cbz w1,Ldone
    lsr w8,w1,#24
    and w1,w1,#0xffffff
    mov x0,x19
    ldrsh w2,[x22,#4]
    ldrsh w3,[x22,#6]
    ldrsh w4,[x22,#8]
    ldrsh w5,[x22,#10]
    add w2,w2,w23
    add w3,w3,w24
    add x22,x22,#16
    cmp w8,#1
    b.eq Lbox
    cmp w8,#2
    b.eq Ldisc
    cmp w8,#3
    b.eq Lline
    ldursw x5,[x22,#-4]
    address x8,Lbase
    add x5,x5,x8
    bl _text
    b Lrecord
Lbox:
    bl _box
    b Lrecord
Ldisc:
    bl _disc
    b Lrecord
Lline:
    add w4,w4,w23
    add w5,w5,w24
    bl _line
    b Lrecord
Ldone:
    ldp x29,x30,[sp],#16
    ret
#include "panel.inc"
