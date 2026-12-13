// Shared read-only data for the two teletype front ends.
// Preserve the CC0 lunar-zig transcripts, including spaces and blank lines.
#ifdef __APPLE__
.section __TEXT,__const
#else
.section .rodata
#endif
.p2align 3
Lft_per_mi:     .double 5280.0
Lsec_per_hr:    .double 3600.0
Ldry_mass:      .double 16500.0
Lmin_rate:      .double 8.0
Lmax_rate:      .double 200.0
Lcrater_coeff:  .double 0.277777

// Indexed by unsigned input byte. Bit 0 marks decimal digits and bit 1
// marks hexadecimal digits. Used only to validate numeric separators.
Ldigits:
    .space 48, 0
    .space 10, 3                       // 0..9
    .space 7, 0
    .space 6, 2                        // A..F
    .space 26, 0
    .space 6, 2                        // a..f
    .space 153, 0

Lecho_arg:      .asciz "--echo"
Lintro:
    .ascii "CONTROL CALLING LUNAR MODULE. MANUAL CONTROL IS NECESSARY\n"
    .ascii "YOU MAY RESET FUEL RATE K EACH 10 SECS TO 0 OR ANY VALUE\n"
    .ascii "BETWEEN 8 & 200 LBS/SEC. YOU'VE 16000 LBS FUEL. ESTIMATED\n"
    .asciz "FREE FALL IMPACT TIME-120 SECS. CAPSULE WEIGHT-32500 LBS\n\n\n"
Lheader:
    .ascii "FIRST RADAR CHECK COMING UP\n\n\n"
    .ascii "COMMENCE LANDING PROCEDURE\n"
    .asciz "TIME,SECS   ALTITUDE,MILES+FEET   VELOCITY,MPH   FUEL,LBS   FUEL RATE\n"
Lrow:           .asciz "%7.0f%16.0f%7.0f%15.2f%12.1f      "
Lprompt:        .asciz "K=:"
Linvalid:
    .ascii "NOT POSSIBLE"
    .rept 51
    .byte 46
    .endr
    .byte 0
Lfuel_out:      .asciz "FUEL OUT AT %8.2f SECS\n"
Ltouchdown:
    .ascii "ON THE MOON AT %8.2f SECS\n"
    .ascii "IMPACT VELOCITY OF %8.2f M.P.H.\n"
    .asciz "FUEL LEFT: %8.2f LBS\n"
Lperfect:       .asciz "PERFECT LANDING !-(LUCKY)\n"
Lgood:          .asciz "GOOD LANDING-(COULD BE BETTER)\n"
Lpoor:          .asciz "CONGRATULATIONS ON A POOR LANDING\n"
Ldamaged:       .asciz "CRAFT DAMAGE. GOOD LUCK\n"
Lcrash:         .asciz "CRASH LANDING-YOU'VE 5 HRS OXYGEN\n"
Lcrater:
    .ascii "SORRY,BUT THERE WERE NO SURVIVORS-YOU BLEW IT!\n"
    .asciz "IN FACT YOU BLASTED A NEW LUNAR CRATER %8.2f FT. DEEP\n"
Lretry:         .asciz "\n\n\nTRY AGAIN?\n"
Lyes_no:        .asciz "(ANS. YES OR NO):"
Lsignoff:       .asciz "CONTROL OUT\n\n\n"
Leof:           .ascii "\nEND OF INPUT\n"
