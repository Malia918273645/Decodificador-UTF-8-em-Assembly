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

le_byte_arquivo:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    mov rdi, [rbp+16] ; rdi recebe o arquivo a ser lido
    mov rsi, [rbp+24] ; rsi recebe o endereço onde o byte será guardado
    mov rdx, 1 ; lê apenas 1 byte
    mov rax, SYS_READ ; ler do arquivo
    syscall ; rax recebe os bytes lidos (0 no fim do arquivo)
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta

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
