global _start

SYS_READ  equ 0
SYS_WRITE equ 1
SYS_OPEN  equ 2
SYS_CLOSE equ 3
SYS_EXIT  equ 60

section .data
    arq      db "teste_4bytes.bin", 0
    b0s      db 0xF0, 0xF0, 0xF4, 0xF0                      ; primeiros bytes de cada caso
    esperado dq 0x1F60E, 0x10000, 0x10FFFF, 0x1F4A9         ; code points esperados

section .bss
    byte_arq resb 1                     ; buffer usado por le_continuacao

section .text
%include "funcoes_4bytes.inc"           ; gerado pelo script a partir do arquivo principal

_start:
    mov  rax, SYS_OPEN                  ; abre o arquivo só com os bytes de continuação
    mov  rdi, arq
    xor  rsi, rsi                       ; modo leitura
    xor  rdx, rdx
    syscall
    mov  r14, rax                       ; r14 = descritor
    xor  r13, r13                       ; r13 = índice do caso atual

    mov  rbx, 0x1111                    ; valores sentinela: a função tem que preservá-los
    mov  r12, 0x2222

.proximo:
    mov  r15, rsp                       ; guarda a pilha antes da chamada

    movzx rax, byte [b0s + r13]         ; rax = b0 do caso atual
    push rax                            ; 2º parâmetro: b0
    push r14                            ; 1º parâmetro: descritor
    call decodifica_4bytes
    add  rsp, 16                        ; o chamador libera os 2 parâmetros

    mov  rdi, 20                        ; código 20 = a pilha não voltou ao lugar
    cmp  rsp, r15
    jne  .sair

    mov  rdi, 10                        ; código 10 = rbx não foi preservado
    cmp  rbx, 0x1111
    jne  .sair

    mov  rdi, 11                        ; código 11 = r12 não foi preservado
    cmp  r12, 0x2222
    jne  .sair

    lea  rdi, [r13+1]                   ; código 1 a 4 = o caso que errou o valor
    cmp  rax, [esperado + r13*8]
    jne  .sair

    inc  r13
    cmp  r13, 4                         ; já testou os 4 casos?
    jb   .proximo

    xor  rdi, rdi                       ; código 0 = tudo certo

.sair:
    mov  rax, SYS_EXIT
    syscall