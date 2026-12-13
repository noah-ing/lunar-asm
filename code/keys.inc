/* Input and history storage for one instrument panel. All public scalars
 * are 32-bit integers. The next snapshot is at _moves modulo 256.
 * Lavailable prevents retrieving old slots after branching or restarting.
 */
.data
.p2align 4
.globl _ship
_ship:       .space 64
.globl _entry
_entry:      .space 8
.globl _result
_result:     .long 0
.globl _issue
_issue:      .long 0
.globl _moves
_moves:      .long 0
Lavailable:  .long 0
#ifdef __APPLE__
.zerofill __DATA,__bss,Lhistory,16384,4
#else
.bss
.p2align 4
Lhistory:    .space 16384
#endif
.text
