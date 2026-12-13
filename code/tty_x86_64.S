// LUNAR / x86-64 teletype. System V AMD64 calling convention, baseline SSE2.
// macOS links against libSystem. The ELF path permits Linux regression runs.
#ifdef __APPLE__
#define LIB(sym) _##sym
#else
#define LIB(sym) sym
#endif
#include "tty.inc"
.intel_syntax noprefix
.text
.p2align 4
.globl LIB(main)
LIB(main):
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 1104
    mov r12, rsp                     // Flight state (64), parse scratch (16).
    lea r14, [rsp + 80]              // Bounded 1 KiB line buffer.
    xor r13d, r13d
    cmp edi, 2
    jl Lintro_print
    mov rdi, [rsi + 8]
    lea rsi, [rip + Lecho_arg]
    call LIB(strcmp)
    test eax, eax
    sete r13b
Lintro_print:
    lea rdi, [rip + Lintro]
    xor eax, eax
    call LIB(printf)
Lnew_game:
    mov rdi, r12
    call _reset
    lea rdi, [rip + Lheader]
    xor eax, eax
    call LIB(printf)
Lturn:
    // printf's five variadic doubles live in XMM0..XMM4, count in AL.
    movsd xmm0, [r12 + 24]
    movsd xmm2, [r12]
    cvttsd2si rax, xmm2
    cvtsi2sd xmm1, rax
    subsd xmm2, xmm1
    mulsd xmm2, [rip + Lft_per_mi]
    movsd xmm3, [r12 + 8]
    mulsd xmm3, [rip + Lsec_per_hr]
    movsd xmm4, [r12 + 16]
    subsd xmm4, [rip + Ldry_mass]
    lea rdi, [rip + Lrow]
    mov eax, 5
    call LIB(printf)
    jmp Lask
Lbad:
    lea rdi, [rip + Linvalid]
    xor eax, eax
    call LIB(printf)
Lask:
    lea rdi, [rip + Lprompt]
    call Lread_line
    test rax, rax
    jz Lend_input
    // Remove Zig-style separators in place, only between two digits.
    // strtod below handles signs, exponent syntax and the numeric value.
    mov r15, rax
    mov rcx, rax
    lea r8, [rip + Ldigits]
    mov r9d, 1
Lscan:
    mov dl, [rax]
    test dl, dl
    jz Lparse
    cmp dl, 32
    jbe Lbad
    cmp dl, 95                       // underscore
    jne Lcopy
    cmp rax, r15
    je Lbad
    movzx edi, byte ptr [rax - 1]
    movzx esi, byte ptr [rax + 1]
    mov dl, [r8 + rdi]
    and dl, [r8 + rsi]
    test dl, r9b
    jz Lbad
    jmp Lnext
Lcopy:
    mov [rcx], dl
    inc rcx
    or dl, 32
    cmp dl, 120                      // x indicates a hexadecimal literal
    jne Lnext
    mov r9d, 2
Lnext:
    inc rax
    jmp Lscan
Lparse:
    mov byte ptr [rcx], 0
    mov rdi, r15
    lea rsi, [r12 + 64]
    call LIB(strtod)
    mov rdx, [r12 + 64]
    cmp rdx, r15                     // Require at least one converted byte.
    je Lbad
    cmp byte ptr [rdx], 0            // And no unconsumed suffix.
    jne Lbad
    pxor xmm1, xmm1
    ucomisd xmm0, xmm1
    jb Lbad                          // Negative or unordered (NaN).
    je Lvalid
    ucomisd xmm0, [rip + Lmin_rate]
    jb Lbad
    ucomisd xmm0, [rip + Lmax_rate]
    ja Lbad                          // Includes positive infinity.
Lvalid:
    mov rdi, r12
    call _burn
    test eax, eax
    jz Lturn
    cmp eax, 2
    jne Llanded
    movsd xmm0, [r12 + 32]
    call _cutoffDisplay
    lea rdi, [rip + Lfuel_out]
    mov eax, 1
    call LIB(printf)
Llanded:
    movsd xmm0, [r12 + 24]
    movsd xmm1, [r12 + 8]
    mulsd xmm1, [rip + Lsec_per_hr]
    movsd xmm2, [r12 + 16]
    subsd xmm2, [rip + Ldry_mass]
    lea rdi, [rip + Ltouchdown]
    mov eax, 3
    call LIB(printf)
    movsd xmm0, [r12 + 8]
    mulsd xmm0, [rip + Lsec_per_hr]
    call _grade
    lea rdi, [rip + Lperfect]
    test eax, eax
    je Lresult
    lea rdi, [rip + Lgood]
    cmp eax, 1
    je Lresult
    lea rdi, [rip + Lpoor]
    cmp eax, 2
    je Lresult
    lea rdi, [rip + Ldamaged]
    cmp eax, 3
    je Lresult
    lea rdi, [rip + Lcrash]
    cmp eax, 4
    je Lresult
    lea rdi, [rip + Lcrater]
    movsd xmm0, [r12 + 8]
    mulsd xmm0, [rip + Lsec_per_hr]
    mulsd xmm0, [rip + Lcrater_coeff]
    mov eax, 1
    call LIB(printf)
    jmp Lreplay
Lresult:
    xor eax, eax
    call LIB(printf)
Lreplay:
    lea rdi, [rip + Lretry]
    xor eax, eax
    call LIB(printf)
Lanswer:
    lea rdi, [rip + Lyes_no]
    call Lread_line
    test rax, rax
    jz Lend_input
    mov al, byte ptr [rax]
    or al, 32                        // ASCII case fold.
    cmp al, 121                      // y
    je Lnew_game
    cmp al, 110                      // n
    jne Lanswer
    lea rdi, [rip + Lsignoff]
    xor eax, eax
    call LIB(printf)
    xor eax, eax
    jmp Lreturn
Lend_input:
    mov edi, 2
    lea rsi, [rip + Leof]
    mov edx, 14
    call LIB(write)
    mov eax, 1
Lreturn:
    add rsp, 1104
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

// RDI = prompt. R13D = echo flag. R14 = buffer. Return the trimmed
// string in RAX, or NULL on EOF. NUL and overlong lines are drained
// through newline and yield an empty string, never a partial command.
.p2align 4
Lread_line:
    push r15
    xor eax, eax
    call LIB(printf)
    xor edi, edi
    call LIB(fflush)
    xor r15d, r15d
Lread_char:
    call LIB(getchar)
    test eax, eax
    js Leof_line
    cmp eax, 10
    je Lread_done
    cmp r15d, 1023
    jae Ldrain
    test eax, eax
    jz Ldrain
    mov [r14 + r15], al
    inc r15d
    jmp Lread_char
Ldrain:
    mov r15d, 1024
    jmp Lread_char
Leof_line:
    test r15d, r15d
    jnz Lread_done
    xor eax, eax
    pop r15
    ret
Lread_done:
    cmp r15d, 1024
    jb Lterminate
    xor r15d, r15d
Lterminate:
    mov byte ptr [r14 + r15], 0
    test r13d, r13d
    jz Ltrim_right
    mov rdi, r14
    call LIB(puts)
Ltrim_right:
    test r15d, r15d
    jz Lleft
    mov dl, [r14 + r15 - 1]
    cmp dl, 32
    je Lchop
    cmp dl, 9
    je Lchop
    cmp dl, 13
    jne Lleft
Lchop:
    dec r15d
    mov byte ptr [r14 + r15], 0
    jmp Ltrim_right
Lleft:
    mov rax, r14
Ltrim_left:
    mov dl, [rax]
    cmp dl, 32
    je Lskip
    cmp dl, 9
    je Lskip
    cmp dl, 13
    jne Lready
Lskip:
    inc rax
    jmp Ltrim_left
Lready:
    pop r15
    ret
#ifndef __APPLE__
.section .note.GNU-stack,"",@progbits
#endif
