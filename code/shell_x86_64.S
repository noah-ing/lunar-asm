/*
 * Darwin x86-64 AppKit bridge. The same view and event logic serves Intel
 * and Apple Silicon. This side uses the ordinary SysV integer calling ABI.
 */
.intel_syntax noprefix
#define APP     r12
#define OBJ     r13
#define CTL     r14
#define TMP     r15
#define AUX     rbx
#define ARG0    rdi
#define ARG1    rsi
#define ARG2    rdx
#define ARG3    rcx
#define ARG4    r8
#define RESULT  rax
#define CALL    call

.macro ADDR dest, name
    lea \dest, [rip + \name]
.endm

.macro CLASS dest, name
    ADDR rdi, \name
    call _objc_getClass
    mov \dest, rax
.endm

.macro SELECT name
    ADDR rdi, \name
    call _sel_registerName
    mov rsi, rax
.endm

.macro SEND obj, sel
    SELECT \sel
    mov rdi, \obj
    call _objc_msgSend
.endm

.macro SEND1 obj, sel, arg
    SELECT \sel
    mov rdi, \obj
    mov rdx, \arg
    call _objc_msgSend
.endm

.macro STRING dest, value
    CLASS \dest, LstringClass
    SELECT LfromUTF8
    mov rdi, \dest
    ADDR rdx, \value
    call _objc_msgSend
    mov \dest, rax
.endm

.macro IFZERO reg, target
    test \reg, \reg
    jz \target
.endm

.macro METHOD sel, imp, types
    SELECT \sel
    mov rdi, OBJ
    ADDR rdx, \imp
    ADDR rcx, \types
    call _class_addMethod
    test al, al
    jz LlaunchFailure
.endm

// A 32-byte CGRect is passed by value in the outgoing stack area, while
// styleMask, backing and defer remain in rdx, rcx and r8 respectively.
.macro RECT
    xorps xmm0, xmm0
    movaps [rsp], xmm0
    mov eax, 992
    cvtsi2sd xmm0, eax
    movsd [rsp+16], xmm0
    mov eax, 640
    cvtsi2sd xmm0, eax
    movsd [rsp+24], xmm0
.endm

.text
.globl _main
.p2align 4
_main:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    push r15
    sub rsp, 40                      // CGRect, pool token and 16B alignment
    call _objc_autoreleasePoolPush
    mov [rsp+32], rax
#include "shell_launch.inc"
    xor r12d, r12d
    jmp Lcleanup
LlaunchFailure:
    call _NSBeep
    mov r12d, 1
Lcleanup:
    mov rdi, [rsp+32]
    call _objc_autoreleasePoolPop
    mov eax, r12d
    add rsp, 40
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

.p2align 4
Lyes:
    mov eax, 1
    ret

.p2align 4
Lpaint:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    CLASS r12, Lgraphics
    SEND r12, Lcurrent
    mov r12, rax
    SEND r12, Lcontext
    test rax, rax
    jz LpaintDone
    mov rdi, rax
    call _draw
LpaintDone:
    pop r13
    pop r12
    pop rbp
    ret

.p2align 4
Lpress:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    mov r12, rdi                     // self
    mov r13, rdx                     // NSEvent
    SEND r13, Lcharacters
    mov r13, rax
    SEND r13, Llength
    test rax, rax
    jz LpressDone
    SEND1 r13, LcharAt, 0
    movzx edi, ax
    or eax, 32
    cmp ax, 113
    je Lquit
Lforward:
    call _key
    SEND1 r12, Lredisplay, 1
    jmp LpressDone
Lquit:
    CLASS r13, Lapplication
    SEND r13, Lshared
    mov r13, rax
    SEND1 r13, Lterminate, r12
LpressDone:
    pop r13
    pop r12
    pop rbp
    ret

// Convert window coordinates using the view's own transform. NSPoint
// occupies xmm0/xmm1. Preserve both across the selector lookup.
.p2align 4
Lclick:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    mov r12, rdi
    mov r13, rdx
    SEND r13, Llocation
    sub rsp, 16
    movsd [rsp], xmm0
    movsd [rsp+8], xmm1
    SELECT Lconvert
    movsd xmm0, [rsp]
    movsd xmm1, [rsp+8]
    add rsp, 16
    mov rdi, r12
    xor edx, edx
    call _objc_msgSend
    cvttsd2si r8d, xmm0
    cvttsd2si r9d, xmm1
    mov eax, [rip + _result]

.macro HIT left, top, width, height, target
    mov r10d, r8d
    sub r10d, \left
    cmp r10d, \width
    jae 1f
    mov r10d, r9d
    sub r10d, \top
    cmp r10d, \height
    jb \target
1:
.endm
#define GO jmp
#include "shell_hits.inc"
#include "shell_strings.inc"
