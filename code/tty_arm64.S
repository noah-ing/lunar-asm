// LUNAR / Apple Silicon teletype. Darwin ARM64 calling convention.
#include "tty.inc"
.text
.p2align 2

.macro address reg, label
    adrp \reg, \label@PAGE
    add  \reg, \reg, \label@PAGEOFF
.endm

.macro number reg, label
    adrp x9, \label@PAGE
    ldr  \reg, [x9, \label@PAGEOFF]
.endm

.globl _main
_main:
    stp x29, x30, [sp, #-48]!
    mov x29, sp
    stp x19, x20, [sp, #16]
    stp x21, x22, [sp, #32]
    sub sp, sp, #1136               // Varargs/scratch (48), state (64), line (1024).
    add x19, sp, #48
    add x21, sp, #112
    mov w20, #0
    cmp w0, #2
    b.lt Lintro_print
    ldr x0, [x1, #8]
    address x1, Lecho_arg
    bl _strcmp
    cmp w0, #0
    cset w20, eq
Lintro_print:
    address x0, Lintro
    bl _printf
Lnew_game:
    mov x0, x19
    bl _reset
    address x0, Lheader
    bl _printf
Lturn:
    // Darwin ARM64 passes all variadic doubles on the stack.
    ldr d0, [x19, #24]
    ldr d2, [x19]
    frintz d1, d2
    fsub d2, d2, d1
    number d5, Lft_per_mi
    fmul d2, d2, d5
    ldr d3, [x19, #8]
    number d5, Lsec_per_hr
    fmul d3, d3, d5
    ldr d4, [x19, #16]
    number d5, Ldry_mass
    fsub d4, d4, d5
    stp d0, d1, [sp]
    stp d2, d3, [sp, #16]
    str d4, [sp, #32]
    address x0, Lrow
    bl _printf
    b Lask
Lbad:
    address x0, Linvalid
    bl _printf
Lask:
    address x0, Lprompt
    bl Lread_line
    cbz x0, Lend_input
    // Remove Zig-style separators in place, only between two digits.
    // strtod below handles signs, exponent syntax and the numeric value.
    mov x22, x0
    mov x10, x0
    address x11, Ldigits
    mov w12, #1
Lscan:
    ldrb w9, [x0]
    cbz w9, Lparse
    cmp w9, #32
    b.ls Lbad
    cmp w9, #95                     // underscore
    b.ne Lcopy
    cmp x0, x22
    b.eq Lbad
    ldurb w13, [x0, #-1]
    ldrb w14, [x0, #1]
    ldrb w13, [x11, x13]
    ldrb w14, [x11, x14]
    and w13, w13, w14
    tst w13, w12
    b.eq Lbad
    b Lnext
Lcopy:
    strb w9, [x10], #1
    orr w9, w9, #32
    cmp w9, #120                    // x indicates a hexadecimal literal
    b.ne Lnext
    mov w12, #2
Lnext:
    add x0, x0, #1
    b Lscan
Lparse:
    strb wzr, [x10]
    mov x0, x22
    add x1, sp, #40
    bl _strtod
    ldr x9, [sp, #40]
    cmp x9, x22                     // Require at least one converted byte.
    b.eq Lbad
    ldrb w9, [x9]                  // And no unconsumed suffix.
    cbnz w9, Lbad
    fcmp d0, #0.0
    b.lt Lbad                      // Negative or unordered (NaN).
    b.eq Lvalid
    number d1, Lmin_rate
    fcmp d0, d1
    b.lt Lbad
    number d1, Lmax_rate
    fcmp d0, d1
    b.gt Lbad                      // Includes positive infinity.
Lvalid:
    mov x0, x19
    bl _burn
    cbz w0, Lturn
    cmp w0, #2
    b.ne Llanded
    ldr d0, [x19, #32]
    bl _cutoffDisplay
    str d0, [sp]
    address x0, Lfuel_out
    bl _printf
Llanded:
    ldr d0, [x19, #24]
    ldr d1, [x19, #8]
    number d3, Lsec_per_hr
    fmul d1, d1, d3
    ldr d2, [x19, #16]
    number d3, Ldry_mass
    fsub d2, d2, d3
    stp d0, d1, [sp]
    str d2, [sp, #16]
    address x0, Ltouchdown
    bl _printf
    ldr d0, [x19, #8]
    number d1, Lsec_per_hr
    fmul d0, d0, d1
    bl _grade
    mov w9, w0
    address x0, Lperfect
    cbz w9, Lresult
    address x0, Lgood
    cmp w9, #1
    b.eq Lresult
    address x0, Lpoor
    cmp w9, #2
    b.eq Lresult
    address x0, Ldamaged
    cmp w9, #3
    b.eq Lresult
    address x0, Lcrash
    cmp w9, #4
    b.eq Lresult
    address x0, Lcrater
    ldr d0, [x19, #8]
    number d1, Lsec_per_hr
    fmul d0, d0, d1
    number d1, Lcrater_coeff
    fmul d0, d0, d1
    str d0, [sp]
Lresult:
    bl _printf
    address x0, Lretry
    bl _printf
Lanswer:
    address x0, Lyes_no
    bl Lread_line
    cbz x0, Lend_input
    ldrb w9, [x0]
    orr w9, w9, #32                 // ASCII case fold.
    cmp w9, #121                    // y
    b.eq Lnew_game
    cmp w9, #110                    // n
    b.ne Lanswer
    address x0, Lsignoff
    bl _printf
    mov w0, #0
    b Lreturn
Lend_input:
    mov w0, #2
    address x1, Leof
    mov x2, #14
    bl _write
    mov w0, #1
Lreturn:
    add sp, sp, #1136
    ldp x21, x22, [sp, #32]
    ldp x19, x20, [sp, #16]
    ldp x29, x30, [sp], #48
    ret

// X0 = prompt. W20 = echo flag. X21 = buffer. Return the trimmed
// string in X0, or NULL on EOF. NUL and overlong lines are drained
// through newline and yield an empty string, never a partial command.
Lread_line:
    stp x29, x30, [sp, #-32]!
    mov x29, sp
    str x22, [sp, #16]
    bl _printf
    mov x0, #0
    bl _fflush
    mov x22, #0
Lread_char:
    bl _getchar
    tbnz w0, #31, Leof_line
    cmp w0, #10
    b.eq Lread_done
    cmp w22, #1023
    b.hs Ldrain
    cbz w0, Ldrain
    strb w0, [x21, x22]
    add w22, w22, #1
    b Lread_char
Ldrain:
    mov w22, #1024
    b Lread_char
Leof_line:
    cbnz w22, Lread_done
    mov x0, #0
    b Lready
Lread_done:
    cmp w22, #1024
    csel w22, w22, wzr, lo
    strb wzr, [x21, x22]
    cbz w20, Ltrim_right
    mov x0, x21
    bl _puts
Ltrim_right:
    cbz w22, Lleft
    sub w22, w22, #1
    ldrb w9, [x21, x22]
    cmp w9, #32
    b.eq Lchop
    cmp w9, #9
    b.eq Lchop
    cmp w9, #13
    b.ne Lleft
Lchop:
    strb wzr, [x21, x22]
    b Ltrim_right
Lleft:
    mov x0, x21
Ltrim_left:
    ldrb w9, [x0]
    cmp w9, #32
    b.eq Lskip
    cmp w9, #9
    b.eq Lskip
    cmp w9, #13
    b.ne Lready
Lskip:
    add x0, x0, #1
    b Ltrim_left
Lready:
    ldr x22, [sp, #16]
    ldp x29, x30, [sp], #32
    ret
