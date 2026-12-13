/*
 * Darwin arm64 AppKit bridge. NSView is flipped, so drawing uses logical
 * points from the top left and AppKit handles the Retina backing scale.
 */
#define APP     x19
#define OBJ     x20
#define CTL     x21
#define TMP     x22
#define AUX     x23
#define ARG0    x0
#define ARG1    x1
#define ARG2    x2
#define ARG3    x3
#define ARG4    x4
#define RESULT  x0
#define CALL    bl

.macro ADDR dest, name
    adrp \dest, \name@PAGE
    add  \dest, \dest, \name@PAGEOFF
.endm

.macro CLASS dest, name
    ADDR x0, \name
    bl _objc_getClass
    mov \dest, x0
.endm

.macro SELECT name
    ADDR x0, \name
    bl _sel_registerName
    mov x1, x0
.endm

.macro SEND obj, sel
    SELECT \sel
    mov x0, \obj
    bl _objc_msgSend
.endm

.macro SEND1 obj, sel, arg
    SELECT \sel
    mov x0, \obj
    mov x2, \arg
    bl _objc_msgSend
.endm

.macro STRING dest, value
    CLASS \dest, LstringClass
    SELECT LfromUTF8
    mov x0, \dest
    ADDR x2, \value
    bl _objc_msgSend
    mov \dest, x0
.endm

.macro IFZERO reg, target
    cbz \reg, \target
.endm

.macro METHOD sel, imp, types
    SELECT \sel
    mov x0, OBJ
    ADDR x2, \imp
    ADDR x3, \types
    bl _class_addMethod
    tbz w0, 0, LlaunchFailure
.endm

// CGRect is a homogeneous floating-point aggregate in registers d0..d3.
.macro RECT
    fmov d0, xzr
    fmov d1, xzr
    mov w8, 992
    ucvtf d2, w8
    mov w8, 640
    ucvtf d3, w8
.endm

.text
.globl _main
.p2align 2
_main:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x19, x20, [sp, #-16]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    bl _objc_autoreleasePoolPush
    mov x24, x0
#include "shell_launch.inc"
    mov w19, 0
    b Lcleanup
LlaunchFailure:
    bl _NSBeep
    mov w19, 1
Lcleanup:
    mov x0, x24
    bl _objc_autoreleasePoolPop
    mov w0, w19
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #16
    ldp x29, x30, [sp], #16
    ret

Lyes:
    mov w0, 1
    ret

// -[LNRDescentView drawRect:] redraws the entire panel on each request.
Lpaint:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x19, x20, [sp, #-16]!
    CLASS x19, Lgraphics
    SEND x19, Lcurrent
    mov x19, x0
    SEND x19, Lcontext
    cbz x0, LpaintDone
    bl _draw
LpaintDone:
    ldp x19, x20, [sp], #16
    ldp x29, x30, [sp], #16
    ret

// -[LNRDescentView keyDown:] receives self in x0, NSEvent in x2.
Lpress:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x19, x20, [sp, #-16]!
    mov x19, x0
    mov x20, x2
    SEND x20, Lcharacters
    mov x20, x0
    SEND x20, Llength
    cbz x0, LpressDone
    SEND1 x20, LcharAt, 0
    uxth w0, w0
    orr w8, w0, #32
    cmp w8, #113
    b.eq Lquit
Lforward:
    bl _key
    SEND1 x19, Lredisplay, 1
    b LpressDone
Lquit:
    CLASS x20, Lapplication
    SEND x20, Lshared
    mov x20, x0
    SEND1 x20, Lterminate, x19
LpressDone:
    ldp x19, x20, [sp], #16
    ldp x29, x30, [sp], #16
    ret

// Convert window coordinates using the view's own transform. Both the
// returned and the outgoing NSPoint travel in d0 and d1.
Lclick:
    stp x29, x30, [sp, #-16]!
    mov x29, sp
    stp x19, x20, [sp, #-16]!
    mov x19, x0
    mov x20, x2
    SEND x20, Llocation
    stp d0, d1, [sp, #-16]!
    SELECT Lconvert
    ldp d0, d1, [sp], #16
    mov x0, x19
    mov x2, 0
    bl _objc_msgSend
    fcvtms w8, d0
    fcvtms w9, d1
    ADDR x10, _result
    ldr w0, [x10]

.macro HIT left, top, width, height, target
    sub w10, w8, #\left
    cmp w10, #\width
    b.hs 1f
    sub w10, w9, #\top
    cmp w10, #\height
    b.lo \target
1:
.endm
#define GO b
#include "shell_hits.inc"
#include "shell_strings.inc"
