.section .text.start
.global _start
_start:
    li sp, 0x20000100
    call main
1:  j 1b
