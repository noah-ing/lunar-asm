/*
 * LUNAR  /  Intel 64 flight computer
 *
 * Reference model: kristopherjohnson/lunar-zig, src/main.zig (CC0).
 * All calculations use IEEE binary64 and baseline SSE2. No external calls.
 * Both public and internal routines follow the SysV register convention
 * for preserved registers. Private helpers share the flight registers below.
 *
 * State, addressed by rdi, consists of eight consecutive doubles:
 *   0  altitude (mi)                8  velocity (mi/s), down positive
 *  16  mass (lb)                   24  elapsed time (s)
 *  32  engine cutoff time (s)      40  last commanded rate (lb/s)
 *  48  reserved                    56  reserved
 */
.intel_syntax noprefix
.text
.p2align 4
.globl _reset
_reset:
    movsd  xmm0, [rip + Linitial_alt]
    movsd  xmm1, [rip + Lone]
    movsd  xmm2, [rip + Linitial_mass]
    xorpd  xmm3, xmm3
    movsd  [rdi], xmm0
    movsd  [rdi + 8], xmm1
    movsd  [rdi + 16], xmm2
    movupd [rdi + 24], xmm3
    movupd [rdi + 40], xmm3
    movsd  [rdi + 56], xmm3
    ret

/* Format elapsed fuel-cutoff time to hundredths. Zig rounds a printed
 * halfway value up, while printf may choose the even hundredth. Only
 * round this copy. Ballistic flight still uses the full precision clock. */
.p2align 4
.globl _cutoffDisplay
_cutoffDisplay:
    movapd xmm1,xmm0
    mulsd xmm1,[rip + Lhundred]
    cvttsd2si rax,xmm1
    lea rcx,[rax + 4*rax]
    lea rcx,[rcx + rcx + 5]
    cvtsi2sd xmm1,rcx
    divsd xmm1,[rip + Lthousand]     /* nearest binary64 to n.nn5 */
    ucomisd xmm0,xmm1
    setae cl
    movzx ecx,cl
    add rax,rcx
    cvtsi2sd xmm0,rax
    divsd xmm0,[rip + Lhundred]
    ret

/* xmm0 = impact speed in mph. Grades 0 through 5, best first. */
.p2align 4
.globl _grade
_grade:
    xor    eax, eax
    ucomisd xmm0, [rip + Lone]
    jp     Lworst
    jbe    Lgraded
    inc    eax
    ucomisd xmm0, [rip + Lten]
    jbe    Lgraded
    inc    eax
    ucomisd xmm0, [rip + Lpoor]
    jbe    Lgraded
    inc    eax
    ucomisd xmm0, [rip + Ldamage]
    jbe    Lgraded
    inc    eax
    ucomisd xmm0, [rip + Lcrash]
    jbe    Lgraded
Lworst:
    mov    eax, 5
Lgraded:
    ret

/*
 * _burn(rdi = state, xmm0 = 0 or [8,200] lb/s)
 * eax = 0 for another turn, 1 for touchdown, 2 for fuel out + touchdown.
 *
 * xmm15 = zero   xmm14 = rate   xmm13 = seconds remaining   xmm12 = dt
 * xmm11 = mass   xmm10 = height xmm9  = speed
 * xmm8, xmm7 = predicted height and speed; xmm6, xmm5 = contact bracket.
 */
.p2align 4
.globl _burn
_burn:
    sub    rsp, 8
    xorpd  xmm15, xmm15
    movapd xmm14, xmm0
    movsd  [rdi + 40], xmm0
    movsd  xmm13, [rip + Lten]
    movsd  xmm11, [rdi + 16]
    movsd  xmm10, [rdi]
    movsd  xmm9, [rdi + 8]

/* Limit each step to the remaining fuel and turn duration. */
Lstep:
    movapd xmm0, xmm11
    subsd  xmm0, [rip + Ldry]
    ucomisd xmm0, [rip + Lepsilon]      /* fuel < 0.001 lb */
    jb     Lcoast
    xor    eax, eax
    ucomisd xmm13, [rip + Lepsilon]     /* time remaining < 0.001 s */
    jb     Lfinish
    movapd xmm12, xmm13
    movapd xmm1, xmm12
    mulsd  xmm1, xmm14
    addsd  xmm1, [rip + Ldry]
    ucomisd xmm1, xmm11
    jbe    Ltrial
    divsd  xmm0, xmm14
    movapd xmm12, xmm0
Ltrial:
    call   Lpredict
    ucomisd xmm8, xmm15
    jbe    Lcontact
    ucomisd xmm9, xmm15
    jbe    Ladvance
    ucomisd xmm7, xmm15
    jae    Ladvance

/*
 * Descent reverses within the trial. Check the low point separately:
 * a vehicle that is climbing at the end may have hit the ground earlier.
 * Keep the model's 0.05 s look-ahead even if a turn ends during it.
 * Cap the step only at actual fuel depletion.
 */
    movsd  xmm0, [rip + Lthrust]
    mulsd  xmm0, xmm14
    movapd xmm1, xmm11
    mulsd  xmm1, [rip + Lgravity]
    divsd  xmm1, xmm0
    movsd  xmm2, [rip + Lone]
    subsd  xmm2, xmm1
    mulsd  xmm2, [rip + Lhalf]         /* W */
    movapd xmm3, xmm2
    mulsd  xmm3, xmm2
    movapd xmm4, xmm9
    divsd  xmm4, [rip + Lthrust]
    addsd  xmm3, xmm4
    sqrtsd xmm3, xmm3
    addsd  xmm3, xmm2
    mulsd  xmm0, xmm3
    ucomisd xmm0, xmm15
    jbe    Ladvance
    movapd xmm1, xmm11
    mulsd  xmm1, xmm9
    divsd  xmm1, xmm0
    addsd  xmm1, [rip + Lmargin]
    movapd xmm12, xmm11
    subsd  xmm12, [rip + Ldry]
    divsd  xmm12, xmm14
    minsd  xmm12, xmm1
    call   Lpredict
    ucomisd xmm8, xmm15
    jbe    Lcontact
Ladvance:
    call   Lcommit
    jmp    Lstep

/*
 * Contact is bracketed by the current and predicted states. Follow the
 * original quadratic correction to 5 ms. Never advance past the bracket,
 * even on a near-tangent approach or a step ending exactly at cutoff.
 */
Lcontact:
    movapd xmm6, xmm12
    ucomisd xmm6, [rip + Lresolution]
    jb     Lbisect
    mov    ecx, 32
Lrefine:
    movsd  xmm0, [rip + Lthrust]
    mulsd  xmm0, xmm14
    divsd  xmm0, xmm11
    movsd  xmm1, [rip + Lgravity]
    subsd  xmm1, xmm0
    movapd xmm2, xmm10
    addsd  xmm2, xmm10
    mulsd  xmm1, xmm2
    movapd xmm3, xmm9
    mulsd  xmm3, xmm9
    addsd  xmm1, xmm3                  /* v*v + 2*h*(g - thrust*k/m) */
    ucomisd xmm1, xmm15
    jb     Lbisect
    sqrtsd xmm1, xmm1
    addsd  xmm1, xmm9
    ucomisd xmm1, xmm15
    jbe    Lbisect
    divsd  xmm2, xmm1
    ucomisd xmm2, xmm15
    jbe    Lbisect
    minsd  xmm2, xmm6
    movapd xmm12, xmm2
    call   Lpredict
    call   Lcommit
    subsd  xmm6, xmm12
    ucomisd xmm6, xmm15
    jbe    Llanded
    ucomisd xmm10, xmm15
    jbe    Llanded
    ucomisd xmm12, [rip + Lresolution]
    jb     Llanded
    dec    ecx
    jnz    Lrefine

/* Fallback for an ill-conditioned root or a very short initial step. */
Lbisect:
    xorpd  xmm5, xmm5
    mov    ecx, 48
Lsplit:
    movapd xmm12, xmm6
    addsd  xmm12, xmm5
    mulsd  xmm12, [rip + Lhalf]
    call   Lpredict
    ucomisd xmm8, xmm15
    ja     Lairborne
    movapd xmm6, xmm12
    jmp    Lnext_split
Lairborne:
    movapd xmm5, xmm12
Lnext_split:
    dec    ecx
    jnz    Lsplit
    movapd xmm12, xmm6
    call   Lpredict
    call   Lcommit
Llanded:
    mov    eax, 1
    xorpd  xmm10, xmm10
    jmp    Lfinish

/* After cutoff, the remaining flight is a single ballistic arc. */
Lcoast:
    movsd  xmm0, [rdi + 24]
    movsd  [rdi + 32], xmm0
    movsd  xmm11, [rip + Ldry]
    movapd xmm1, xmm10
    addsd  xmm1, xmm10
    mulsd  xmm1, [rip + Lgravity]
    movapd xmm2, xmm9
    mulsd  xmm2, xmm9
    addsd  xmm1, xmm2
    sqrtsd xmm1, xmm1
    subsd  xmm1, xmm9
    divsd  xmm1, [rip + Lgravity]
    addsd  xmm0, xmm1
    movsd  [rdi + 24], xmm0
    mulsd  xmm1, [rip + Lgravity]
    addsd  xmm9, xmm1
    xorpd  xmm10, xmm10
    mov    eax, 2
Lfinish:
    movsd  [rdi], xmm10
    movsd  [rdi + 8], xmm9
    movsd  [rdi + 16], xmm11
    add    rsp, 8
    ret

/* Commit the trial in xmm8:xmm7, preserving dt and contact bounds. */
.p2align 4
Lcommit:
    movsd  xmm0, [rdi + 24]
    addsd  xmm0, xmm12
    movsd  [rdi + 24], xmm0
    subsd  xmm13, xmm12
    movapd xmm0, xmm12
    mulsd  xmm0, xmm14
    subsd  xmm11, xmm0
    maxsd  xmm11, [rip + Ldry]
    movapd xmm10, xmm8
    movapd xmm9, xmm7
    ret

/*
 * Q = dt * rate / mass. Sum the two fifth-order propellant series in
 * parallel, low lane Q^n/n and high lane Q^n/(n*(n+1)). Increasing
 * powers preserve the source's rounding order. The old flight state,
 * contact bounds and integer registers survive each trial unchanged.
 */
.p2align 4
Lpredict:
    movapd xmm1, xmm12
    mulsd  xmm1, xmm14
    divsd  xmm1, xmm11
    unpcklpd xmm1, xmm1
    movapd xmm0, xmm1
    movapd xmm2, xmm0
    divpd  xmm2, [rip + Lcoef1]
    mulpd  xmm0, xmm1
    movapd xmm3, xmm0
    divpd  xmm3, [rip + Lcoef2]
    addpd  xmm2, xmm3
    mulpd  xmm0, xmm1
    movapd xmm3, xmm0
    divpd  xmm3, [rip + Lcoef3]
    addpd  xmm2, xmm3
    mulpd  xmm0, xmm1
    movapd xmm3, xmm0
    divpd  xmm3, [rip + Lcoef4]
    addpd  xmm2, xmm3
    mulpd  xmm0, xmm1
    divpd  xmm0, [rip + Lcoef5]
    addpd  xmm2, xmm0

    movsd  xmm0, [rip + Lgravity]
    mulsd  xmm0, xmm12
    movapd xmm7, xmm9
    addsd  xmm7, xmm0
    movsd  xmm1, [rip + Lthrust]
    movapd xmm3, xmm1
    mulsd  xmm3, xmm2
    subsd  xmm7, xmm3                  /* v + g*dt - thrust*series_v */

    mulsd  xmm0, xmm12
    mulsd  xmm0, [rip + Lhalf]
    movapd xmm8, xmm10
    subsd  xmm8, xmm0
    movapd xmm3, xmm9
    mulsd  xmm3, xmm12
    subsd  xmm8, xmm3
    unpckhpd xmm2, xmm2
    mulsd  xmm1, xmm12
    mulsd  xmm1, xmm2
    addsd  xmm8, xmm1                  /* h - g*dt^2/2 - v*dt + thrust*dt*series_h */
    ret

#ifdef __APPLE__
.section __TEXT,__const
#else
.section .rodata
#endif
.p2align 4
Lcoef1:        .double 1.0, 2.0
Lcoef2:        .double 2.0, 6.0
Lcoef3:        .double 3.0, 12.0
Lcoef4:        .double 4.0, 20.0
Lcoef5:        .double 5.0, 30.0
Lhundred:      .double 100.0
Lthousand:     .double 1000.0
Linitial_alt:  .double 120.0
Linitial_mass: .double 32500.0
Ldry:          .double 16500.0
Lgravity:      .double 0.001
Lthrust:       .double 1.8
Lhalf:         .double 0.5
Lone:          .double 1.0
Lten:          .double 10.0
Lmargin:       .double 0.05
Lepsilon:      .double 0.001
Lresolution:   .double 0.005
Lpoor:         .double 22.0
Ldamage:       .double 40.0
Lcrash:        .double 60.0
#ifndef __APPLE__
.section .note.GNU-stack,"",@progbits
#endif
