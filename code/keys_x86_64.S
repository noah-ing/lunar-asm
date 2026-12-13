/*
 * LUNAR  /  Intel 64 instrument panel
 *
 * _key takes one Unicode code unit in edi. Only the listed ASCII keys
 * have actions. Numeric input is bounded to seven bytes plus a terminator.
 * The history contains full pre-burn states, including the last rate.
 */
.intel_syntax noprefix
#include "keys.inc"
#ifndef __APPLE__
/* Allow ELF tests to read the panel globals from the same linked image. */
.protected _ship, _entry, _result, _issue, _moves
#endif

.globl _startFlight
.p2align 4
_startFlight:
    xor    eax, eax
    mov    [rip + _entry], rax
    mov    [rip + _result], eax
    mov    [rip + _issue], eax
    mov    [rip + _moves], eax
    mov    [rip + Lavailable], eax
    lea    rdi, [rip + _ship]
    jmp    _reset

.globl _key
.p2align 4
_key:
    mov    eax, edi
    or     eax, 32
    cmp    eax, 114                     /* R */
    je     _startFlight
    cmp    eax, 117                     /* U */
    je     Lundo
    cmp    edi, 3                       /* keypad Enter */
    je     Lenter
    cmp    edi, 10
    je     Lenter
    cmp    edi, 13
    je     Lenter
    cmp    dword ptr [rip + _result], 0
    jne    Ldone
    cmp    edi, 27
    je     Lclear
    cmp    edi, 127
    je     Lparse
    cmp    edi, 8
    je     Lparse
    cmp    edi, 44                      /* decimal comma */
    je     Ldecimal
    cmp    edi, 46
    je     Lparse
    lea    eax, [rdi - 48]
    cmp    eax, 9
    ja     Ldone
    jmp    Lparse
Ldecimal:
    mov    edi, 46
    jmp    Lparse
Lenter:
    cmp    dword ptr [rip + _result], 0
    jne    _startFlight
    mov    edi, 13

/*
 * Parse the existing buffer in a single pass. r9d/r10d is an exact ratio
 * of small integers. r8d records whether a decimal point was encountered.
 * The only floating-point rounding occurs on division at submission.
 */
Lparse:
    lea    rsi, [rip + _entry]
    xor    ecx, ecx
    xor    r8d, r8d
    xor    r9d, r9d
    mov    r10d, 1
Lscan:
    movzx  eax, byte ptr [rsi + rcx]
    test   eax, eax
    je     Ldispatch
    cmp    eax, 46
    je     Ldot
    sub    eax, 48
    imul   r9d, r9d, 10
    add    r9d, eax
    test   r8d, r8d
    jz     LnextChar
    imul   r10d, r10d, 10
    jmp    LnextChar
Ldot:
    mov    r8d, 1
LnextChar:
    inc    ecx
    jmp    Lscan

Ldispatch:
    cmp    edi, 13
    je     Lsubmit
    cmp    edi, 8
    je     Lerase
    cmp    edi, 127
    je     Lerase
    cmp    ecx, 7
    jae    Linvalid
    cmp    edi, 46
    jne    Lappend
    test   r8d, r8d
    jnz    Linvalid
Lappend:
    mov    byte ptr [rsi + rcx], dil
    mov    byte ptr [rsi + rcx + 1], 0
    jmp    Lok
Lerase:
    test   ecx, ecx
    jz     Lok
    mov    byte ptr [rsi + rcx - 1], 0
Lok:
    mov    dword ptr [rip + _issue], 0
Ldone:
    ret

Lsubmit:
    cmp    ecx, r8d                     /* empty or just a dot */
    jbe    Linvalid
    test   r9d, r9d
    jz     Laccepted
    imul   eax, r10d, 8
    cmp    r9d, eax
    jb     Linvalid
    imul   eax, r10d, 200
    cmp    r9d, eax
    ja     Linvalid
Laccepted:
    cvtsi2sd xmm0, r9d
    cvtsi2sd xmm1, r10d
    divsd  xmm0, xmm1

    /* Only a valid command may consume a slot or advance the clock. */
    mov    eax, [rip + _moves]
    and    eax, 255
    shl    eax, 6
    lea    rdi, [rip + Lhistory]
    add    rdi, rax
    lea    rsi, [rip + _ship]
    mov    ecx, 8
    rep movsq
    inc    dword ptr [rip + _moves]
    cmp    dword ptr [rip + Lavailable], 256
    jae    Lfly
    inc    dword ptr [rip + Lavailable]
Lfly:
    sub    rsp, 8
    lea    rdi, [rip + _ship]
    call   _burn
    add    rsp, 8
    mov    [rip + _result], eax
    jmp    Lclear

Lundo:
    cmp    dword ptr [rip + Lavailable], 0
    je     LnoHistory
    dec    dword ptr [rip + Lavailable]
    dec    dword ptr [rip + _moves]
    mov    eax, [rip + _moves]
    and    eax, 255
    shl    eax, 6
    lea    rsi, [rip + Lhistory]
    add    rsi, rax
    lea    rdi, [rip + _ship]
    mov    ecx, 8
    rep movsq
    mov    dword ptr [rip + _result], 0
Lclear:
    xor    eax, eax
    jmp    Lmessage
LnoHistory:
    mov    eax, 2
    jmp    Lmessage
Linvalid:
    mov    eax, 1
Lmessage:
    mov    [rip + _issue], eax
    mov    qword ptr [rip + _entry], 0
    ret

#ifndef __APPLE__
.section .note.GNU-stack,"",@progbits
#endif
