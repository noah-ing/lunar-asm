/*
 * Quartz and AppKit drawing for a flipped view. Each call receives
 * (context, 0xRRGGBB, x, y, width, height), with the final pair
 * replaced by an endpoint for lines or (signed size, UTF-8) for text.
 */
.text
.macro ADDRESS reg, label
    adrp \reg, \label@PAGE
    add  \reg, \reg, \label@PAGEOFF
.endm

/* Normalized sRGB components in d0..d3. The integer arguments are preserved. */
.macro COLOR rgb
    ubfx w10, \rgb, #16, #8
    ubfx w11, \rgb, #8, #8
    and  w12, \rgb, #255
    mov  w13, #255
    ucvtf d0, w10
    ucvtf d1, w11
    ucvtf d2, w12
    ucvtf d4, w13
    fdiv d0, d0, d4
    fdiv d1, d1, d4
    fdiv d2, d2, d4
    fmov d3, #1.0
.endm

.p2align 2
.globl _box
_box:
    mov w6, #0
    b LpFill
.globl _disc
_disc:
    mov w6, #1
LpFill:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #32
    stp x0, x6, [sp]
    stp w2, w3, [sp, #16]
    stp w4, w5, [sp, #24]
    COLOR w1
    bl _CGContextSetRGBFillColor
    ldp x0, x6, [sp]
    ldp w2, w3, [sp, #16]
    ldp w4, w5, [sp, #24]
    /* CGRect is a homogeneous aggregate of four doubles on arm64. */
    scvtf d0, w2
    scvtf d1, w3
    scvtf d2, w4
    scvtf d3, w5
    add sp, sp, #32
    ldp x29, x30, [sp], #16
    cbnz w6, LpEllipse
    b _CGContextFillRect
LpEllipse:
    b _CGContextFillEllipseInRect

.p2align 2
.globl _line
_line:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #32
    str x0, [sp]
    stp w2, w3, [sp, #16]
    stp w4, w5, [sp, #24]
    COLOR w1
    bl _CGContextSetRGBStrokeColor
    ldr x0, [sp]
    fmov d0, #1.0
    bl _CGContextSetLineWidth
    ldr x0, [sp]
    bl _CGContextBeginPath
    ldr x0, [sp]
    ldp w2, w3, [sp, #16]
    scvtf d0, w2
    scvtf d1, w3
    fmov d2, #0.5
    fadd d0, d0, d2
    fadd d1, d1, d2
    bl _CGContextMoveToPoint
    ldr x0, [sp]
    ldp w4, w5, [sp, #24]
    scvtf d0, w4
    scvtf d1, w5
    fmov d2, #0.5
    fadd d0, d0, d2
    fadd d1, d1, d2
    bl _CGContextAddLineToPoint
    ldr x0, [sp]
    add sp, sp, #32
    ldp x29, x30, [sp], #16
    b _CGContextStrokePath

/* Prepare a class method. Preserve the receiver across selector lookup. */
.macro CLASSSEL cls, sel
    ADDRESS x0, \cls
    bl _objc_getClass
    mov x20, x0
    ADDRESS x0, \sel
    bl _sel_registerName
    mov x1, x0
    mov x0, x20
.endm

/* Internal helper. Caller saves x20. */
LpMakeString:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    str x0, [sp, #-16]!
    CLASSSEL LpString, LpUTF8
    ldr x2, [sp], #16
    ldp x29, x30, [sp], #16
    b _objc_msgSend

.p2align 2
.globl _text
_text:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    sub sp, sp, #80
    stp x19, x20, [sp]
    /* Values at 16 and 24, keys at 32 and 40. */
    stp w1, w2, [sp, #48]
    stp w3, w4, [sp, #56]
    mov x0, x5
    bl LpMakeString
    cbz x0, LpDone
    mov x19, x0

    /* Positive size selects the monospaced face. Negative selects sans. */
    ldr w8, [sp, #60]
    ADDRESS x0, LpMono
    ADDRESS x9, LpSans
    cmp w8, #0
    csel x0, x0, x9, ge
    cneg w8, w8, lt
    scvtf d0, w8
    str d0, [sp, #64]
    bl LpMakeString
    str x0, [sp, #72]
    CLASSSEL LpFont, LpNamed
    ldr x2, [sp, #72]
    ldr d0, [sp, #64]
    bl _objc_msgSend
    cbnz x0, LpHaveFont
    CLASSSEL LpFont, LpSystem
    ldr d0, [sp, #64]
    bl _objc_msgSend
    cbz x0, LpDone
LpHaveFont:
    str x0, [sp, #16]
    CLASSSEL LpColor, LpSRGB
    ldr w8, [sp, #48]
    COLOR w8
    bl _objc_msgSend
    cbz x0, LpDone
    str x0, [sp, #24]

    /* Read the NSString constants exported by AppKit, via their GOT entries. */
    adrp x8, _NSFontAttributeName@GOTPAGE
    ldr x8, [x8, _NSFontAttributeName@GOTPAGEOFF]
    ldr x8, [x8]
    adrp x9, _NSForegroundColorAttributeName@GOTPAGE
    ldr x9, [x9, _NSForegroundColorAttributeName@GOTPAGEOFF]
    ldr x9, [x9]
    stp x8, x9, [sp, #32]
    CLASSSEL LpDictionary, LpCreate
    add x2, sp, #16
    add x3, sp, #32
    mov x4, #2
    bl _objc_msgSend
    mov x20, x0

    ADDRESS x0, LpDraw
    bl _sel_registerName
    mov x1, x0
    mov x0, x19
    mov x2, x20
    ldp w8, w9, [sp, #52]
    scvtf d0, w8
    scvtf d1, w9
    bl _objc_msgSend
LpDone:
    ldp x19, x20, [sp]
    add sp, sp, #80
    ldp x29, x30, [sp], #16
    ret

#include "pen_names.inc"
