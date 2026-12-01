.section .text.start
.global _start
_start:
    li sp, 0x00000400
    call main
1:  j 1b
