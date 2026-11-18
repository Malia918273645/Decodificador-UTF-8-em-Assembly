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

; ===== convencao de chamada =====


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


; ===== le_byte_arquivo =====
    ; le_byte_arquivo(int descritor_arquivo, char* byte_arq)
    ;   Lê 1 byte do arquivo e guarda em byte_arq.
    ;   Parâmetros: [rbp+16] = descritor_arquivo, [rbp+24] = byte_arq
    ;   Retorno: rax = bytes lidos (0 = fim do arquivo)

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

; ===== grava_string_arquivo =====


; ===== gera_string_hexadecimal =====


; ===== tamanho_string =====


; ===== decodifica_utf8 =====


; ===== _start =====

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