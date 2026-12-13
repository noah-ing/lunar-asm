/* LM-69 / Instrument face. One set of original vector drawings for both CPUs.
 * 1 box, 2 ellipse, 3 rule, 4 type. Negative sizes select the sans face.
 * The two fixed-width formats at Lratings make each grade exactly 32 bytes.
 */
#define PAIR(a,b) (((a)&65535) + (((b)&65535)<<16))
#define BOX(c,x,y,w,h) .long 0x1000000+c,PAIR(x,y),PAIR(w,h),0
#define DOT(c,x,y,w,h) .long 0x2000000+c,PAIR(x,y),PAIR(w,h),0
#define SEG(c,x,y,u,v) .long 0x3000000+c,PAIR(x,y),PAIR(u,v),0
#define TXT(c,x,y,s,name) .long 0x4000000+c,PAIR(x,y),PAIR(s,0),name-Lbase
#define END .long 0,0,0,0
#define PAPER 0xedece2
#define INK 0x172626
#define WARM 0xd64b21
#define RULE 0xb4b9ac
#define FADE 0x485954
#define NIGHT 0x0a1c20
#define GRID 0x152e31
#define TRACE 0x315559
#define DIM 0x78a69b
#define PHOS 0x9eeed0
#define LIGHT 0xe4ffec
#define FUEL 0xe19a46
#define HEAT 0xffb969
#define CLAY 0x99472b

.data
.p2align 4
Lbase:
Lft:       .double 5280.0
Lmph:      .double 3600.0
Ldry:      .double 16500.0
Lgauge:    .double 0.0205   /* 328 points at 16,000 pounds */
Lceiling:  .double 120.0
Ltravel:   .double 183.0
Lfactor:   .double 0.277777
Lcrater:   .space 48
LpitFmt:   .asciz "CRATER DEPTH  %.2f FT"
Ltimer:    .space 48
Lmiles:    .space 48
Lfeet:     .space 48
Lspeed:    .space 48
Lfuel:     .space 48
Llast:     .space 48
Linput:    .space 48
Lout:      .space 48
LtimeFmt:  .asciz "T+ %06.2f S"
LmiFmt:    .asciz "%03.0f"
LftFmt:    .asciz "%04.0f"
LspeedFmt: .asciz "%.2f"
LfuelFmt:  .asciz "%.1f"
LlastFmt:  .asciz "LAST BURN   %.2f LB/S"
LoutFmt:   .asciz "FUEL OUT   T+ %.2f S"
LkFmt:     .asciz "%s_"
Lname:     .asciz "LUNAR"
Lseries:   .asciz "Descent Computer"
Lmark:     .asciz "LM-69"
Lmod:      .asciz "MANUAL CONTROL"
Lradar:    .asciz "RADAR CONTACT"
Lground:   .asciz "SURFACE CONTACT"
LnoBurn:   .asciz "AWAITING FIRST BURN"
Lalt:      .asciz "ALTITUDE"
Lmi:       .asciz "MI"
LfeetU:    .asciz "FT"
Lvelocity: .asciz "DESCENT SPEED"
LmphU:     .asciz "MPH"
Lweight:   .asciz "FUEL REMAINING"
LlbU:      .asciz "LB"
Lrate:     .asciz "BURN RATE"
Lunit:     .asciz "LB/S"
Lzero:     .asciz "0 to coast    /    8 to 200 to burn"
Lsubmit:   .asciz "RETURN"
Ltip:      .asciz "Set a rate every 10 seconds. Touch down at 1 mph or less."
LerrorMsg: .asciz "Enter 0 or a rate from 8 to 200 pounds per second."
LnoMsg:    .asciz "No earlier burn to undo."
Lagain:    .asciz "Press Return for another flight."
Lreport:   .asciz "TOUCHDOWN REPORT"
LkeyU:     .asciz "U"
LkeyR:     .asciz "R"
LkeyQ:     .asciz "Q"
Lundo:     .asciz "Undo"
Lreset:    .asciz "Reset"
Lquit:     .asciz "Quit"
Lperfect:  .asciz "Perfect landing"
Lgood:     .asciz "Good landing"
Lpoor:     .asciz "Rough landing"
Ldamage:   .asciz "Craft damaged"
Lcrash:    .asciz "Crash landing"
Llost:     .asciz "Crew lost"
LdoOver:   .asciz "Press U to try a different final burn."
Loxygen:   .asciz "OXYGEN RESERVE   5 HRS"
Lsite:     .asciz "SITE  01"
.p2align 4
Lface:
    BOX(PAPER,0,0,992,640)
    /* Rising disc and horizontal registration bars */
    DOT(WARM,25,19,44,44)
    BOX(PAPER,24,42,47,3)
    BOX(PAPER,24,49,47,3)
    BOX(PAPER,24,56,47,3)
    TXT(INK,82,19,-36,Lname)
    BOX(RULE,227,23,1,34)
    TXT(INK,247,27,-22,Lseries)
    TXT(FADE,705,33,14,Lmod)
    BOX(INK,842,22,85,37)
    TXT(PAPER,855,30,19,Lmark)
    BOX(WARM,931,22,12,37)
    BOX(0xe98739,947,22,9,37)
    BOX(0xecad4c,960,22,7,37)

    /* Phosphor scope */
    BOX(INK,24,82,586,462)
    BOX(NIGHT,28,86,578,454)
    .set gx,57
    .rept 14
    BOX(GRID,gx,139,1,342)
    .set gx,gx+40
    .endr
    .set gy,157
    .rept 9
    BOX(GRID,42,gy,550,1)
    .set gy,gy+40
    .endr
    BOX(TRACE,46,134,542,1)
    BOX(TRACE,46,490,542,1)
    TXT(LIGHT,46,99,17,Ltimer)
    TXT(DIM,516,505,14,Lsite)
    /* Scope references */
    .set ty,157
    .rept 17
    BOX(TRACE,48,ty,6,1)
    BOX(TRACE,581,ty,6,1)
    .set ty,ty+20
    .endr
    .set ty,157
    .rept 5
    BOX(DIM,48,ty,13,1)
    BOX(DIM,574,ty,13,1)
    .set ty,ty+80
    .endr
    .set ty,148
    .rept 29
    BOX(TRACE,317,ty,1,5)
    .set ty,ty+10
    .endr
    /* A crescent earth and a sparse star field */
    DOT(TRACE,451,178,68,68)
    DOT(PHOS,452,179,66,66)
    DOT(NIGHT,448,175,61,61)
    BOX(DIM,76,194,2,2)
    BOX(LIGHT,137,275,2,2)
    BOX(PHOS,202,166,2,2)
    BOX(DIM,391,233,2,2)
    BOX(DIM,426,162,2,2)
    BOX(PHOS,511,290,2,2)
    BOX(DIM,536,252,2,2)
    BOX(LIGHT,231,337,2,2)
    BOX(DIM,174,239,2,2)
    BOX(DIM,395,301,2,2)
    BOX(PHOS,159,183,1,7)
    BOX(PHOS,156,186,7,1)
    BOX(LIGHT,418,263,1,7)
    BOX(LIGHT,415,266,7,1)
    BOX(DIM,94,298,1,5)
    BOX(DIM,92,300,5,1)
    BOX(DIM,242,271,1,5)
    BOX(DIM,240,273,5,1)
    BOX(DIM,542,161,1,5)
    BOX(DIM,540,163,5,1)
    BOX(DIM,506,348,1,5)
    BOX(DIM,504,350,5,1)
#include "terrain.inc"
    /* Landing zone */
    DOT(TRACE,221,431,192,27)
    DOT(NIGHT,223,432,188,25)
    DOT(DIM,236,436,162,17)
    DOT(NIGHT,239,437,156,15)
    BOX(PHOS,239,444,156,2)
    BOX(PHOS,237,438,2,11)
    BOX(PHOS,395,438,2,11)
    BOX(PHOS,303,441,28,1)
    BOX(PHOS,303,448,28,1)
    BOX(PHOS,317,438,1,13)

    /* The three instruments */
    BOX(INK,639,82,328,3)
    TXT(FADE,639,98,14,Lalt)
    TXT(INK,637,118,39,Lmiles)
    TXT(FADE,722,140,16,Lmi)
    TXT(INK,807,118,39,Lfeet)
    TXT(FADE,945,140,16,LfeetU)
    BOX(RULE,639,179,328,1)
    TXT(FADE,639,193,14,Lvelocity)
    TXT(INK,637,213,39,Lspeed)
    TXT(FADE,934,235,16,LmphU)
    BOX(RULE,639,273,328,1)
    TXT(FADE,639,287,14,Lweight)
    TXT(INK,637,307,39,Lfuel)
    TXT(FADE,945,329,16,LlbU)
    BOX(0xcdd1c7,639,365,328,13)
Lfill:
    BOX(0x167367,639,365,328,13)
    .set gi,1
    .rept 15
    BOX(PAPER,638+((gi*41)/2),365,2,13)
    .set gi,gi+1
    .endr
    BOX(INK,639,404,328,3)
    /* Keystroke legends */
    BOX(RULE,25,567,942,1)
    BOX(INK,677,588,28,28)
    TXT(PAPER,686,592,16,LkeyU)
    TXT(INK,714,592,-16,Lundo)
    BOX(INK,782,588,28,28)
    TXT(PAPER,791,592,16,LkeyR)
    TXT(INK,819,592,-16,Lreset)
    BOX(INK,892,588,28,28)
    TXT(PAPER,901,592,16,LkeyQ)
    TXT(INK,929,592,-16,Lquit)
    END
Lprevious:
    TXT(PHOS,46,505,14,Llast)
    END
Linitial:
    TXT(PHOS,46,505,14,LnoBurn)
    END
Lactive:
    DOT(PHOS,451,106,9,9)
    TXT(PHOS,471,101,15,Lradar)
    TXT(FADE,639,422,14,Lrate)
    TXT(FADE,932,422,14,Lunit)
    BOX(INK,639,449,328,59)
    TXT(HEAT,653,458,32,Linput)
    BOX(0xffb969,865,460,91,37)
    TXT(INK,883,469,15,Lsubmit)
    TXT(FADE,639,524,-16,Lzero)
    END
Lhint:
    TXT(INK,25,591,-17,Ltip)
    END
Linvalid:
    TXT(WARM,25,591,-17,LerrorMsg)
    END
Lnoundo:
    TXT(WARM,25,591,-17,LnoMsg)
    END
Lend:
    DOT(HEAT,433,106,9,9)
    TXT(HEAT,453,101,15,Lground)
    TXT(FADE,639,422,14,Lreport)
    TXT(FADE,639,524,-16,Lagain)
    TXT(INK,25,591,-17,LdoOver)
    END
Lcut:
    TXT(CLAY,639,495,14,Lout)
    END
Lratings:
    TXT(0x116658,637,445,-34,Lperfect)
    END
    TXT(0x116658,637,445,-34,Lgood)
    END
    TXT(INK,637,445,-34,Lpoor)
    END
    TXT(WARM,637,445,-34,Ldamage)
    END
    TXT(WARM,637,445,-34,Lcrash)
    END
    TXT(WARM,637,445,-34,Llost)
    END
Lair:
    BOX(NIGHT,42,499,368,32)
    TXT(HEAT,46,505,14,Loxygen)
    END
Lwreck:
    BOX(NIGHT,42,499,368,32)
    TXT(HEAT,46,505,14,Lcrater)
    DOT(CLAY,216,429,202,38)
    DOT(FUEL,222,430,190,32)
    DOT(NIGHT,226,431,182,28)
    DOT(CLAY,248,435,138,19)
    DOT(NIGHT,255,438,124,17)
    SEG(HEAT,225,437,166,408)
    SEG(HEAT,237,430,190,384)
    SEG(FUEL,278,424,261,380)
    SEG(HEAT,287,428,274,401)
    SEG(FUEL,330,426,343,376)
    SEG(HEAT,344,422,360,396)
    SEG(HEAT,377,427,436,390)
    SEG(FUEL,414,438,474,414)
    BOX(HEAT,166,376,6,4)
    BOX(FUEL,141,399,4,6)
    BOX(HEAT,237,352,5,4)
    BOX(FUEL,247,378,3,3)
    BOX(HEAT,320,372,4,5)
    BOX(FUEL,358,354,3,4)
    BOX(HEAT,387,370,6,4)
    BOX(FUEL,422,381,2,6)
    BOX(HEAT,455,363,3,4)
    BOX(FUEL,466,401,6,5)
    END
#include "module.inc"
