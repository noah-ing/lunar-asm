// LUNAR  /  Apple Silicon flight computer
// Hand-coded AArch64, following the CC0 lunar-zig model. Distances in
// miles, velocity positive downward in mi/s, mass in lb, time in seconds.
// Keep each binary64 rounding step separate to match the Intel engine.

.text
.p2align 2
.globl _reset
_reset:                         // x0 = address of 8 doubles
    ldr     d0, Lheight
    fmov    d1, #1.0
    ldr     d2, Lwet
    stp     d0, d1, [x0]
    str     d2, [x0, #16]
    str     xzr, [x0, #24]
    stp     xzr, xzr, [x0, #32]
    stp     xzr, xzr, [x0, #48]
    ret

// Match the original half-up cutoff readout to one hundredth of a
// second. The simulation keeps all its original fractional precision.
.globl _cutoffDisplay
_cutoffDisplay:
    ldr     d1, Lhundred
    fmul    d2, d0, d1
    fcvtzs  x8, d2
    add     x9, x8, x8, lsl #2
    lsl     x9, x9, #1
    add     x9, x9, #5
    scvtf   d2, x9
    ldr     d3, Lthousand
    fdiv    d2, d2, d3           // nearest binary64 to n.nn5
    fcmp    d0, d2
    cinc    x8, x8, ge
    scvtf   d0, x8
    fdiv    d0, d0, d1
    ret

.globl _grade
_grade:                         // d0 = impact speed in mph
    mov     w0, #0
    fmov    d1, #1.0
    fcmp    d0, d1
    b.vs    Lbad_grade
    b.le    Lgrade_done
    mov     w0, #1
    fmov    d1, #10.0
    fcmp    d0, d1
    b.le    Lgrade_done
    mov     w0, #2
    fmov    d1, #22.0
    fcmp    d0, d1
    b.le    Lgrade_done
    mov     w0, #3
    ldr     d1, Lforty
    fcmp    d0, d1
    b.le    Lgrade_done
    mov     w0, #4
    ldr     d1, Lsixty
    fcmp    d0, d1
    cinc    w0, w0, gt
Lgrade_done:
    ret
Lbad_grade:
    mov     w0, #5
    ret

// _burn(x0 = state, d0 = validated lb/s). Results in w0:
// 0 = next turn, 1 = contact, 2 = fuel exhausted then ballistic contact.
// Live flight registers: d1 height, d2 speed, d3 mass, d4 clock,
// d5 turn time left, d6 step, d7 dry mass, d16 gravity, d17 exhaust
// coefficient. Lpredict and Lcommit use a private register convention.
.globl _burn
_burn:
    stp     x29, x30, [sp, #-16]!
    mov     x29, sp
    ldp     d1, d2, [x0]
    ldp     d3, d4, [x0, #16]
    fmov    d5, #10.0
    ldr     d7, Ldry
    ldr     d16, Lgravity
    ldr     d17, Lthrust
    ldr     d18, Lresolution
    str     d0, [x0, #40]
Lturn:
    fsub    d22, d3, d7
    fcmp    d22, d16            // fuel < 0.001 lb
    b.lt    Lempty
    fcmp    d5, d16             // turn remainder < 0.001 s
    b.lt    Lnext
    fmov    d6, d5
    fmul    d23, d6, d0
    fadd    d23, d7, d23
    fcmp    d23, d3
    b.le    Ltrial
    fdiv    d6, d22, d0         // shorten final burn to use available fuel
Ltrial:
    bl      Lpredict
    fcmp    d30, #0.0
    b.le    Lsurface
    fcmp    d2, #0.0
    b.le    Ladvance
    fcmp    d31, #0.0
    b.ge    Ladvance

    // A change from descent to ascent may conceal a surface crossing.
    // Re-evaluate just past the minimum height, within this fuel window.
    fmul    d22, d17, d0
    fmul    d23, d3, d16
    fdiv    d23, d23, d22
    fmov    d24, #1.0
    fsub    d23, d24, d23
    fmov    d24, #0.5
    fmul    d23, d23, d24       // W
    fmul    d24, d23, d23
    fdiv    d25, d2, d17
    fadd    d24, d24, d25
    fsqrt   d24, d24
    fadd    d24, d23, d24
    fmul    d24, d22, d24
    fcmp    d24, #0.0
    b.le    Ladvance
    fmul    d25, d3, d2
    fdiv    d25, d25, d24
    ldr     d26, Lpadding
    fadd    d25, d25, d26
    // Preserve the 0.05 s reversal look-ahead across the turn boundary.
    // Only the remaining fuel limits this special step.
    fsub    d6, d3, d7
    fdiv    d6, d6, d0
    fmin    d6, d6, d25
    bl      Lpredict
    fcmp    d30, #0.0
    b.le    Lsurface
Ladvance:
    bl      Lcommit
    b       Lturn

Lsurface:
    fmov    d19, d6             // upper bound within this step
    mov     w9, #32
    fcmp    d6, d18
    b.lt    Lbisect
Lrefine:
    // dt = 2h / (v + sqrt(v*v + 2h*(g - Z*k/m))).
    fadd    d22, d1, d1
    fmul    d23, d17, d0
    fdiv    d23, d23, d3
    fsub    d23, d16, d23
    fmul    d23, d22, d23
    fmul    d24, d2, d2
    fadd    d23, d24, d23
    fcmp    d23, #0.0
    b.lt    Lbisect
    fsqrt   d23, d23
    fadd    d23, d2, d23
    fcmp    d23, #0.0
    b.le    Lbisect
    fdiv    d6, d22, d23
    fcmp    d6, #0.0
    b.le    Lbisect
    fmin    d6, d6, d19
    bl      Lpredict
    bl      Lcommit
    fcmp    d1, #0.0
    b.le    Lcontact
    fcmp    d6, d18
    b.lt    Lcontact
    fsub    d19, d19, d6
    fcmp    d19, #0.0
    b.le    Lcontact
    subs    w9, w9, #1
    b.ne    Lrefine

Lbisect:
    // Degenerate quadratic or a very short last step. Keep the bracket
    // inside the original time/fuel budget. Never iterate indefinitely.
    mov     w8, #48
    fmov    d20, xzr
    fmov    d21, d19
Lhalve:
    fadd    d6, d20, d21
    fmov    d22, #0.5
    fmul    d6, d6, d22
    bl      Lpredict
    fcmp    d30, #0.0
    fcsel   d20, d6, d20, gt
    fcsel   d21, d21, d6, gt
    subs    w8, w8, #1
    b.ne    Lhalve
    fmov    d6, d21
    bl      Lpredict
    bl      Lcommit
Lcontact:
    fmov    d1, xzr
    mov     w1, #1
    b       Lsave
Lempty:
    str     d4, [x0, #32]
    fmov    d3, d7
    fadd    d22, d1, d1
    fmul    d22, d22, d16
    fmul    d23, d2, d2
    fadd    d22, d23, d22
    fsqrt   d22, d22
    fsub    d22, d22, d2
    fdiv    d6, d22, d16
    fmul    d22, d16, d6
    fadd    d2, d2, d22
    fadd    d4, d4, d6
    fmov    d1, xzr
    mov     w1, #2
    b       Lsave
Lnext:
    mov     w1, #0
Lsave:
    stp     d1, d2, [x0]
    stp     d3, d4, [x0, #16]
    mov     w0, w1
    ldp     x29, x30, [sp], #16
    ret

// Predict the endpoint without changing flight state. d30 = h', d31 = v'.
// q = fraction of mass expelled. Retain the five terms of the original
// model, including its coefficients for the integrated height change.
Lpredict:
    fmul    d22, d6, d0
    fdiv    d22, d22, d3
    // NEON side-by-side sums, from low to high powers. Lane 0 has
    // q^n/n for speed, lane 1 has q^n/(n*(n+1)) for height.
    dup     v22.2d, v22.d[0]
    ldr     q25, Ldiv1
    fdiv    v24.2d, v22.2d, v25.2d
    fmul    v23.2d, v22.2d, v22.2d
    ldr     q25, Ldiv2
    fdiv    v26.2d, v23.2d, v25.2d
    fadd    v24.2d, v24.2d, v26.2d
    fmul    v23.2d, v23.2d, v22.2d
    ldr     q25, Ldiv3
    fdiv    v26.2d, v23.2d, v25.2d
    fadd    v24.2d, v24.2d, v26.2d
    fmul    v23.2d, v23.2d, v22.2d
    ldr     q25, Ldiv4
    fdiv    v26.2d, v23.2d, v25.2d
    fadd    v24.2d, v24.2d, v26.2d
    fmul    v23.2d, v23.2d, v22.2d
    ldr     q25, Ldiv5
    fdiv    v26.2d, v23.2d, v25.2d
    fadd    v24.2d, v24.2d, v26.2d

    fmul    d27, d16, d6
    fadd    d31, d2, d27
    fmul    d28, d17, d24
    fsub    d31, d31, d28
    fmul    d27, d27, d6
    fmov    d28, #0.5
    fmul    d27, d27, d28
    fsub    d30, d1, d27
    fmul    d27, d2, d6
    fsub    d30, d30, d27
    fmul    d28, d17, d6
    fmul    d27, d28, v24.d[1]
    fadd    d30, d30, d27
    ret

Lcommit:
    fadd    d4, d4, d6
    fsub    d5, d5, d6
    fmul    d22, d6, d0
    fsub    d3, d3, d22
    fmax    d3, d3, d7
    fmov    d1, d30
    fmov    d2, d31
    ret

.p2align 4
.data_region
Ldiv1:       .double 1.0, 2.0
Ldiv2:       .double 2.0, 6.0
Ldiv3:       .double 3.0, 12.0
Ldiv4:       .double 4.0, 20.0
Ldiv5:       .double 5.0, 30.0
Lhundred:    .double 100.0
Lthousand:   .double 1000.0
Lheight:     .double 120.0
Lwet:        .double 32500.0
Ldry:        .double 16500.0
Lgravity:    .double 0.001
Lthrust:     .double 1.8
Lpadding:    .double 0.05
Lresolution: .double 0.005
Lforty:      .double 40.0
Lsixty:      .double 60.0
.end_data_region
