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


le_string:
    push rbp ; salva o valor antigo na pilha
    mov rbp, rsp ; acesso aos argumentos

    ;registradores
    push rbx
    push r12
    push r13

    ;argumentos
    mov r12, [rbp + 16]    
    mov r13, [rbp + 24]    

    xor rbx, rbx           ; contador de caracteres = 0

    test r13, r13
    jle .finaliza

    dec r13 ; byte pra o NUL

.leitura:
    cmp rbx, r13 ; verificar limite
    jae .finaliza

    mov rax, 0            
    mov rdi, 0            
    lea rsi, [r12 + rbx]   ; endereço onde guardar o byte
    mov rdx, 1             
    syscall

    ; if nao leu 1 byte, parar código
    cmp rax, 1
    jne .finaliza

    ; verifica se o caractere é ENTER (LF = 10)
    cmp byte [r12 + rbx], 10
    je .finaliza

    inc rbx ; conta o caracter lido

    jmp .leitura

.finaliza:
    ; Coloca o NUL
    mov byte [r12 + rbx], 0

    mov rax, rbx ; retorna a quant de caracteres

    pop r13
    pop r12
    pop rbx

    pop rbp
    ret

; ===== escreve_string =====


; ===== abre_arquivo =====

abre_arquivo:
    push rbp
    mov rbp, rsp

    mov rdi, [rbp + 16]    ; nome do arquivo
    mov rsi, [rbp + 24]    ; abertura
    mov rdx, 438           ; permissões 
    mov rax, 2             ; syscall open

    syscall

    pop rbp
    ret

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
; gera_string_hexadecimal(int valor, char* buffer)
;   Escreve em buffer: "0x" + dígitos hex maiúsculos + LF + NUL.
;   Parâmetros: [rbp+16] = valor, [rbp+24] = buffer

gera_string_hexadecimal:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp

    mov rax, [rbp+16] ; rax = valor
    mov rdi, [rbp+24] ; rdi = endereço do buffer
    mov byte [rdi], '0' ; buffer[0] = '0'
    mov byte [rdi+1], 'x' ; buffer[1] = 'x'
    add rdi, 2 ; rdi aponta para a próxima posição livre

    mov rcx, 0 ; zera o contador de quantos dígitos foram empilhados

.empilha:
    mov rdx, rax ; rdx = cópia do valor
    and rdx, 0xF ; equivale ao resto da divisão por 16; rdx vai guardar o último dígito (0 a 15)
    cmp rdx, 10 ; compara o dígito com 10
    jb .digito_numero ; se for < 10, pula para .digito_numero
    add rdx, 'A' - 10 ; se for >= 10, vira a letra correspondente (A a F)
    jmp .guarda ; pula para .guarda

.digito_numero:
    add rdx, '0' ; vira o caractere '0' a '9'

.guarda:
    push rdx ; empilha o caractere
    inc rcx ; contador += 1
    shr rax, 4 ; joga fora o dígito que acabamos de tratar
    jnz .empilha ; se rax não zerou, ainda há dígitos, então volta para .empilha

.desempilha:
    pop rdx ; tira o topo da pilha
    mov [rdi], dl ; escreve o caractere no buffer
    inc rdi ; avança no buffer
    dec rcx ; falta 1 dígito a menos
    jnz .desempilha ; se rcx não zerou, repete

    mov byte [rdi], 10 ; LF (quebra de linha)
    mov byte [rdi+1], 0 ; NUL (marca o fim da string)
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta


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