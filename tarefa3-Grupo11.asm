; ===== cabecalho =====
; ============================================================
; Tarefa 3 - Grupo 11
; Integrantes: Isabela Neves Gonella, Jorge Carneiro Silva Junior, 
;              Maria Júlia Costa de Lima, Millena Nunes Cupolillo
; Programa: lê um arquivo UTF-8 e grava o code point de cada
;           caractere em hexadecimal (um por linha).
; Como montar: use o Makefile (make) ou, manualmente:
;   nasm -f elf64 tarefa3-Grupo11.asm -o tarefa3.o
;   ld tarefa3.o -o tarefa3
; ============================================================

; ===== convenção de chamada =====
; Parâmetros: todos pela pilha, 8 bytes cada, empilhados na ORDEM INVERSA
;             do protótipo (LIFO - Last in, First Out)
; Retorno:    em RAX.
; Chamador:   push param2          ; último parâmetro primeiro
;             push param1          ; primeiro parâmetro por último
;             call funcao
;             add rsp, 16          ; o CHAMADOR libera a pilha (N params x 8)
; Dentro da função, após "push rbp / mov rbp, rsp":
;             [rbp+16] = param1
;             [rbp+24] = param2
;             [rbp+32] = param3 ...
; Preservados pelo callee: rbx, rbp, rsp, r12, r13, r14, r15
; Livres (caller salva se precisar): rax, rdi, rsi, rdx, rcx, r8-r11
; ATENÇÃO: syscall destrói RCX e R11 (e devolve o resultado em RAX).
; Prólogo:    push rbp
;             mov  rbp, rsp
; Epílogo:    pop  rbp
;             ret

; ===== constantes =====
SYS_READ equ 0 ; números dos pedidos ao Linux (syscall)
SYS_WRITE equ 1
SYS_OPEN equ 2
SYS_CLOSE equ 3
SYS_EXIT equ 60

STDIN equ 0 ; teclado
STDOUT equ 1 ; tela

MODO_LEITURA equ 0 ; abrir só para ler
MODO_ESCRITA equ 577 ; abrir para escrever, criar e apagar o conteúdo antigo
PERMISSAO equ 438 ; permissões do arquivo criado


; ===== section .data =====
    section .data
        msg_entrada db "Digite o nome do arquivo de entrada: ", 0
        msg_saida   db "Digite o nome do arquivo de saída: ", 0

; ===== section .bss =====
    section .bss
        nome_entrada resb 256
        nome_saida   resb 256
        byte_arq     resb 1
        buffer_hex   resb 16
        descr_entrada resq 1
        descr_saida   resq 1
        code_point    resq 1

; ===== section .text e global _start =====
    global _start

    section .text

; ===== le_string =====


; ===== escreve_string =====


; ===== abre_arquivo =====


; ===== fecha_arquivo =====
fecha_arquivo:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    mov rdi, [rbp+16] ; rdi recebe o parâmetro (que está a 16 bytes do marcador), que é o arquivo a ser fechado
    mov rax, SYS_CLOSE ; fechar o arquivo
    syscall
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta

; ===== le_byte_arquivo =====


; ===== grava_string_arquivo =====


; ===== gera_string_hexadecimal =====


; ===== tamanho_string =====


; ===== decodifica_utf8 =====


; ===== _start e fim_programa =====

_start:
    ; TODO: solicitar e ler nome do arquivo de entrada
    ; TODO: solicitar e ler nome do arquivo de saída
    ; TODO: abrir arquivos usando abre_arquivo
    ; TODO: loop de leitura byte a byte
    ; TODO: determinar se a sequência UTF-8 possui 1, 2, 3 ou 4 bytes
    ; TODO: combinar bits para reconstruir o code point
    ; TODO: chamar gera_string_hexadecimal e grava_string_arquivo
    ; TODO: fechar os arquivos e encerrar com sys_exit
    jmp fim_programa

; fim_programa: encerra o processo com código de saída 0
fim_programa:
    mov rax, SYS_EXIT          
    xor rdi, rdi                ; código de saída = 0
    syscall