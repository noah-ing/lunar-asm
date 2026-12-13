/* LM-69 • Quartz display driver for x86-64.
 * A 16-byte drawing record consists of an opcode and RGB, two (x,y) pairs
 * (or a point and signed type size), and a relative string reference.
 * There are no absolute pointers or writable instructions in the panel.
 */
.intel_syntax noprefix
#ifndef __APPLE__
#define _snprintf snprintf
#endif
.text
.macro measure dest, fmt
    lea rdi,[rip + \dest]
    mov esi,48
    lea rdx,[rip + \fmt]
    mov eax,1
    call _snprintf
.endm
.macro panel label
    lea rsi,[rip + \label]
    xor edx,edx
    xor ecx,ecx
    call Lpaint
.endm
.globl _draw
_draw:
    push rbp
    mov rbp,rsp
    push r12
    push r13
    push r14
    push r15
    mov r12,rdi
    lea r13,[rip + _ship]
    /* Radar applies two square roots to preserve the last few feet. */
    movsd xmm0,[r13]
    divsd xmm0,[rip + Lceiling]
    sqrtsd xmm0,xmm0
    sqrtsd xmm0,xmm0
    mulsd xmm0,[rip + Ltravel]
    cvtsd2si eax,xmm0
    mov r14d,200
    cmp eax,r14d
    cmova eax,r14d
    mov r14d,397
    sub r14d,eax
    movsd xmm0,[r13 + 24]
    measure Ltimer,LtimeFmt
    movsd xmm0,[r13]
    cvttsd2si eax,xmm0
    cvtsi2sd xmm0,eax
    measure Lmiles,LmiFmt
    movsd xmm0,[r13]
    cvttsd2si eax,xmm0
    cvtsi2sd xmm1,eax
    subsd xmm0,xmm1
    mulsd xmm0,[rip + Lft]
    measure Lfeet,LftFmt
    movsd xmm0,[r13 + 8]
    mulsd xmm0,[rip + Lmph]
    measure Lspeed,LspeedFmt
    movsd xmm0,[r13 + 16]
    subsd xmm0,[rip + Ldry]
    movapd xmm1,xmm0
    mulsd xmm1,[rip + Lgauge]
    cvtsd2si eax,xmm1
    mov word ptr [rip + Lfill + 8],ax
    measure Lfuel,LfuelFmt
    movsd xmm0,[r13 + 40]
    measure Llast,LlastFmt
    movsd xmm0,[r13 + 32]
    call _cutoffDisplay
    measure Lout,LoutFmt
    lea rdi,[rip + Linput]
    mov esi,48
    lea rdx,[rip + LkFmt]
    lea rcx,[rip + _entry]
    xor eax,eax
    call _snprintf

    panel Lface
    cmp dword ptr [rip + _moves],0
    je Lbefore
    panel Lprevious
    jmp Lchoose
Lbefore:
    panel Linitial
Lchoose:
    cmp dword ptr [rip + _result],0
    jne Lfinished
    panel Lactive
    cmp dword ptr [rip + _issue],1
    je Lerror
    cmp dword ptr [rip + _issue],2
    je Lempty
    panel Lhint
    jmp Lengines
Lerror:
    panel Linvalid
    jmp Lengines
Lempty:
    panel Lnoundo
Lengines:
    xorpd xmm1,xmm1
    movsd xmm0,[r13 + 40]
    ucomisd xmm0,xmm1
    jbe Lcraft
    /* The jet shows the last completed command. Keep it above the pad. */
    cmp r14d,358
    ja Lcraft
    lea rsi,[rip + Lflame]
    mov edx,317
    mov ecx,r14d
    call Lpaint
    jmp Lcraft
Lfinished:
    panel Lend
    cmp dword ptr [rip + _result],2
    jne Lgrade
    panel Lcut
Lgrade:
    movsd xmm0,[r13 + 8]
    mulsd xmm0,[rip + Lmph]
    call _grade
    mov r15d,eax
    lea rsi,[rip + Lratings]
    shl eax,5
    add rsi,rax
    xor edx,edx
    xor ecx,ecx
    call Lpaint
    cmp r15d,4
    jb Lcraft
    ja Lpit
    panel Lair
    jmp Lcraft
Lpit:
    movsd xmm0,[r13 + 8]
    mulsd xmm0,[rip + Lmph]
    mulsd xmm0,[rip + Lfactor]
    measure Lcrater,LpitFmt
    panel Lwreck
    jmp Lpainted
Lcraft:
    lea rsi,[rip + LlittleShip]
    mov edx,317
    mov ecx,r14d
    call Lpaint
Lpainted:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

/* r12 = CGContext, rsi = table, edx/ecx = integer translation. */
Lpaint:
    push r13
    push r14
    push r15
    mov r13,rsi
    mov r14d,edx
    mov r15d,ecx
Lrecord:
    mov esi,[r13]
    test esi,esi
    jz Ldone
    mov eax,esi
    shr eax,24
    and esi,0xffffff
    mov rdi,r12
    movsx edx,word ptr [r13 + 4]
    movsx ecx,word ptr [r13 + 6]
    add edx,r14d
    add ecx,r15d
    movsx r8d,word ptr [r13 + 8]
    movsx r9d,word ptr [r13 + 10]
    add r13,16
    cmp eax,1
    je Lbox
    cmp eax,2
    je Ldisc
    cmp eax,3
    je Lline
    movsxd r9,dword ptr [r13 - 4]
    lea rax,[rip + Lbase]
    add r9,rax
    call _text
    jmp Lrecord
Lbox:
    call _box
    jmp Lrecord
Ldisc:
    call _disc
    jmp Lrecord
Lline:
    add r8d,r14d
    add r9d,r15d
    call _line
    jmp Lrecord
Ldone:
    pop r15
    pop r14
    pop r13
    ret
#include "panel.inc"
#ifndef __APPLE__
.section .note.GNU-stack,"",@progbits
#endif
