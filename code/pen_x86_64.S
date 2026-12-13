/*
 * Quartz and AppKit drawing for a flipped view. Each call receives
 * (context, 0xRRGGBB, x, y, width, height), with the final pair
 * replaced by an endpoint for lines or (signed size, UTF-8) for text.
 */
.intel_syntax noprefix
.section __TEXT,__const
.p2align 3
LpFull: .double 255.0
LpOne:  .double 1.0
LpHalf: .double 0.5
.text

/* Convert the packed color in eax to four CGFloat arguments. */
.macro COLOR
    mov r10d, eax
    shr r10d, 16
    and r10d, 255
    cvtsi2sd xmm0, r10d
    mov r10d, eax
    shr r10d, 8
    and r10d, 255
    cvtsi2sd xmm1, r10d
    and eax, 255
    cvtsi2sd xmm2, eax
    movsd xmm4, qword ptr [rip + LpFull]
    divsd xmm0, xmm4
    divsd xmm1, xmm4
    divsd xmm2, xmm4
    movsd xmm3, qword ptr [rip + LpOne]
.endm

.p2align 4
.globl _box
_box:
    xor r11d, r11d
    jmp LpFill
.globl _disc
_disc:
    mov r11d, 1
LpFill:
    push rbp
    mov rbp, rsp
    sub rsp, 48
    mov qword ptr [rbp - 8], rdi
    mov dword ptr [rbp - 12], r11d

    /* The 32-byte CGRect is passed by value at the top of the stack. */
    cvtsi2sd xmm0, edx
    cvtsi2sd xmm1, ecx
    cvtsi2sd xmm2, r8d
    cvtsi2sd xmm3, r9d
    movsd qword ptr [rsp], xmm0
    movsd qword ptr [rsp + 8], xmm1
    movsd qword ptr [rsp + 16], xmm2
    movsd qword ptr [rsp + 24], xmm3
    mov eax, esi
    COLOR
    call _CGContextSetRGBFillColor
    mov rdi, qword ptr [rbp - 8]
    cmp dword ptr [rbp - 12], 0
    jne LpEllipse
    call _CGContextFillRect
    leave
    ret
LpEllipse:
    call _CGContextFillEllipseInRect
    leave
    ret

.p2align 4
.globl _line
_line:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    mov qword ptr [rbp - 8], rdi
    mov dword ptr [rbp - 12], edx
    mov dword ptr [rbp - 16], ecx
    mov dword ptr [rbp - 20], r8d
    mov dword ptr [rbp - 24], r9d
    mov eax, esi
    COLOR
    call _CGContextSetRGBStrokeColor
    mov rdi, qword ptr [rbp - 8]
    movsd xmm0, qword ptr [rip + LpOne]
    call _CGContextSetLineWidth
    mov rdi, qword ptr [rbp - 8]
    call _CGContextBeginPath
    mov rdi, qword ptr [rbp - 8]
    cvtsi2sd xmm0, dword ptr [rbp - 12]
    cvtsi2sd xmm1, dword ptr [rbp - 16]
    addsd xmm0, qword ptr [rip + LpHalf]
    addsd xmm1, qword ptr [rip + LpHalf]
    call _CGContextMoveToPoint
    mov rdi, qword ptr [rbp - 8]
    cvtsi2sd xmm0, dword ptr [rbp - 20]
    cvtsi2sd xmm1, dword ptr [rbp - 24]
    addsd xmm0, qword ptr [rip + LpHalf]
    addsd xmm1, qword ptr [rip + LpHalf]
    call _CGContextAddLineToPoint
    mov rdi, qword ptr [rbp - 8]
    leave
    jmp _CGContextStrokePath

/* Prepare a class method. Preserve the receiver across selector lookup. */
.macro CLASSSEL cls, sel
    lea rdi, [rip + \cls]
    call _objc_getClass
    mov r13, rax
    lea rdi, [rip + \sel]
    call _sel_registerName
    mov rsi, rax
    mov rdi, r13
.endm

/* Internal helper. Caller saves r13. */
LpMakeString:
    push rdi
    CLASSSEL LpString, LpUTF8
    pop rdx
    xor eax, eax
    jmp _objc_msgSend

.p2align 4
.globl _text
_text:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    sub rsp, 64
    /* Values at rsp+0 and +8, keys at +16 and +24. */
    mov dword ptr [rsp + 32], esi
    mov dword ptr [rsp + 36], edx
    mov dword ptr [rsp + 40], ecx
    mov dword ptr [rsp + 44], r8d
    mov rdi, r9
    call LpMakeString
    test rax, rax
    jz LpDone
    mov r12, rax

    /* Positive size selects the monospaced face. Negative selects sans. */
    mov eax, dword ptr [rsp + 44]
    lea rdi, [rip + LpMono]
    test eax, eax
    jns LpHaveSize
    neg eax
    lea rdi, [rip + LpSans]
LpHaveSize:
    cvtsi2sd xmm0, eax
    movsd qword ptr [rsp + 48], xmm0
    call LpMakeString
    mov qword ptr [rsp + 56], rax
    CLASSSEL LpFont, LpNamed
    mov rdx, qword ptr [rsp + 56]
    movsd xmm0, qword ptr [rsp + 48]
    mov eax, 1
    call _objc_msgSend
    test rax, rax
    jnz LpHaveFont
    CLASSSEL LpFont, LpSystem
    movsd xmm0, qword ptr [rsp + 48]
    mov eax, 1
    call _objc_msgSend
    test rax, rax
    jz LpDone
LpHaveFont:
    mov qword ptr [rsp], rax
    CLASSSEL LpColor, LpSRGB
    mov eax, dword ptr [rsp + 32]
    COLOR
    mov eax, 4
    call _objc_msgSend
    test rax, rax
    jz LpDone
    mov qword ptr [rsp + 8], rax

    /* Read the NSString constants exported by AppKit, via their GOT entries. */
    mov rax, qword ptr [rip + _NSFontAttributeName@GOTPCREL]
    mov rax, qword ptr [rax]
    mov qword ptr [rsp + 16], rax
    mov rax, qword ptr [rip + _NSForegroundColorAttributeName@GOTPCREL]
    mov rax, qword ptr [rax]
    mov qword ptr [rsp + 24], rax
    CLASSSEL LpDictionary, LpCreate
    mov rdx, rsp
    lea rcx, [rsp + 16]
    mov r8d, 2
    xor eax, eax
    call _objc_msgSend
    mov r13, rax

    lea rdi, [rip + LpDraw]
    call _sel_registerName
    mov rsi, rax
    mov rdi, r12
    mov rdx, r13
    cvtsi2sd xmm0, dword ptr [rsp + 36]
    cvtsi2sd xmm1, dword ptr [rsp + 40]
    mov eax, 2
    call _objc_msgSend
LpDone:
    add rsp, 64
    pop r13
    pop r12
    pop rbp
    ret

#include "pen_names.inc"
