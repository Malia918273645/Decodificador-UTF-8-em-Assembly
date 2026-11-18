SYS_READ  equ 0
SYS_WRITE equ 1
SYS_OPEN  equ 2
SYS_EXIT  equ 60
STDOUT    equ 1

section .data
    arq db "t.txt", 0

section .bss
    byte_arq resb 1
    descr    resq 1

global _start
section .text

; (cole aqui a função le_byte_arquivo)

_start:
    mov rax, SYS_OPEN
    mov rdi, arq
    mov rsi, 0
    mov rdx, 0
    syscall
    mov [descr], rax
.loop:
    push byte_arq
    push qword [descr]
    call le_byte_arquivo
    add rsp, 16
    cmp rax, 0
    jle .fim
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, byte_arq
    mov rdx, 1
    syscall
    jmp .loop
.fim:
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall