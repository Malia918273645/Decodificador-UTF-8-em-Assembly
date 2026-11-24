SYS_READ  equ 0
SYS_WRITE equ 1
SYS_OPEN  equ 2
SYS_EXIT  equ 60
STDOUT    equ 1

section .data
    arq db "c.bin", 0

section .bss
    byte_arq resb 1
    descr    resq 1
    saida    resb 1

global _start
section .text

le_byte_arquivo:
    push rbp
    mov rbp, rsp
    mov rdi, [rbp+16]
    mov rsi, [rbp+24]
    mov rdx, 1
    mov rax, SYS_READ
    syscall
    pop rbp
    ret

le_continuacao:
    push rbp
    mov rbp, rsp
    push byte_arq
    push qword [rbp+16]
    call le_byte_arquivo
    add rsp, 16
    xor rax, rax
    mov al, [byte_arq]
    and rax, 0x3F
    pop rbp
    ret

_start:
    mov rax, SYS_OPEN
    mov rdi, arq
    mov rsi, 0
    mov rdx, 0
    syscall
    mov [descr], rax
    mov rbx, 3
.loop:
    push qword [descr]
    call le_continuacao
    add rsp, 8
    mov [saida], al
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    mov rsi, saida
    mov rdx, 1
    syscall
    dec rbx
    jnz .loop
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall
