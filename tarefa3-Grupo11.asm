; ===== cabecalho =====
; ============================================================
; Tarefa 3 - Grupo 11
; Integrantes: Isabela Neves Gonella, Jorge Carneiro Silva Junior, 
;              Maria Júlia Costa de Lima, Millena Nunes Cupolillo
; Programa: lê um arquivo UTF-8 e grava o code point de cada
;           caractere em hexadecimal (um por linha).
; Como montar: use o Makefile (make) ou, manualmente:
;              nasm -f elf64 tarefa3-Grupo11.asm -o tarefa3.o
;              ld tarefa3.o -o tarefa3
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
; le_string(char* buffer, int tam_max)
;   Lê uma linha do teclado, um byte por vez, até ENTER (LF) ou até
;   atingir tam_max - 1 caracteres. Guarda a string terminada em NUL
;   (o LF não é guardado).
;   Parâmetros: [rbp+16] = buffer, [rbp+24] = tam_max
;   Retorno: rax = quantidade de caracteres lidos (sem o NUL)

le_string:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo para acessar os parâmetros

    push rbx                    ; preserva rbx 
    push r12                    ; preserva r12 
    push r13                    ; preserva r13 

    mov  r12, [rbp+16]          ; r12 = endereço do buffer de destino
    mov  r13, [rbp+24]          ; r13 = tamanho máximo do buffer

    xor  rbx, rbx               ; rbx = 0 (quantidade de caracteres lidos)

    test r13, r13               ; tam_max é menor ou igual a zero?
    jle  .finaliza              ; se sim, não há espaço para ler nada

    dec  r13                    ; reserva 1 posição para o terminador NUL

.leitura:
    cmp  rbx, r13               ; já atingiu o limite útil do buffer?
    jae  .finaliza              ; se sim, encerra a leitura

    mov  rax, SYS_READ          ; rax = número da syscall read
    mov  rdi, STDIN             ; rdi = descritor 0 (entrada padrão / teclado)
    lea  rsi, [r12+rbx]         ; rsi = posição atual no buffer para gravar o byte
    mov  rdx, 1                 ; rdx = lê 1 byte por vez
    syscall                     ; chama o kernel (destrói RCX e R11)

    cmp  rax, 1                 ; leu exatamente 1 byte?
    jne  .finaliza

    cmp  byte [r12+rbx], 10     ; o byte lido é quebra de linha (LF = 10 / ENTER)?
    je   .finaliza              ; se for ENTER, para sem incluir o LF

    inc  rbx                    ; incrementa o contador de caracteres lidos
    jmp  .leitura               ; lê o próximo byte

.finaliza:
    mov  byte [r12+rbx], 0      ; escreve o terminador NUL no fim da string
    mov  rax, rbx               ; retorno: quantidade de caracteres lidos

    pop  r13                    ; restaura registradores na ordem inversa do push
    pop  r12
    pop  rbx
    pop  rbp                    ; restaura o rbp de quem chamou
    ret                         ; volta ao chamador



; ===== escreve_string =====
; escreve_string(char* buffer)
;   Escreve na saída padrão (tela) a string terminada em NUL.
;   Usa tamanho_string para descobrir quantos bytes mandar para o sys_write.
;   Parâmetros: [rbp+16] = buffer
;   Retorno: rax = resultado do sys_write

escreve_string:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo no topo atual da pilha

    push qword [rbp+16]         ; empilha o buffer, que é o parâmetro de tamanho_string
    call tamanho_string         ; rax = tamanho da string
    add  rsp, 8                 ; o chamador (nós) libera o parâmetro da pilha (1 x 8 bytes)

    mov  rdx, rax               ; rdx = quantidade de bytes a escrever
    mov  rsi, [rbp+16]          ; rsi = endereço do buffer
    mov  rdi, STDOUT            ; rdi = descritor 1 (tela)
    mov  rax, SYS_WRITE         ; rax = número da syscall write
    syscall                     ; pede ao Linux para escrever (destrói RCX e R11)

    pop  rbp                    ; restaura o rbp de quem chamou
    ret                         ; volta ao chamador


; ===== abre_arquivo =====
; abre_arquivo(char* nome_arquivo, int modo_abertura)
;   Abre um arquivo com sys_open (permissão 438).
;   Parâmetros: [rbp+16] = nome_arquivo, [rbp+24] = modo_abertura
;   Retorno: rax = descritor do arquivo (negativo se der erro)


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
; fecha_arquivo(int descritor_arquivo)
;   Fecha um arquivo previamente aberto (sys_close).
;   Parâmetros: [rbp+16] = descritor_arquivo
;   Retorno: rax = resultado do sys_close

fecha_arquivo:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    mov rdi, [rbp+16] ; rdi recebe o parâmetro (que está a 16 bytes do marcador), que é o arquivo a ser fechado
    mov rax, SYS_CLOSE ; fechar o arquivo
    syscall
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta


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
; grava_string_arquivo(int descritor_arquivo, char* buffer)
;   Grava no arquivo a string terminada em NUL, incluindo o LF, mas SEM o NUL.
;   Como tamanho_string não conta o NUL, o tamanho já sai certo.
;   Parâmetros: [rbp+16] = descritor_arquivo, [rbp+24] = buffer
;   Retorno: rax = resultado do sys_write

grava_string_arquivo:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo no topo atual da pilha

    push qword [rbp+24]         ; empilha o buffer (2º parâmetro), que é o parâmetro de tamanho_string
    call tamanho_string         ; rax = tamanho da string (sem o NUL)
    add  rsp, 8                 ; o chamador (nós) libera o parâmetro da pilha

    mov  rdx, rax               ; rdx = quantidade de bytes a gravar
    mov  rsi, [rbp+24]          ; rsi = endereço do buffer (2º parâmetro)
    mov  rdi, [rbp+16]          ; rdi = descritor do arquivo (1º parâmetro)
    mov  rax, SYS_WRITE         ; rax = número da syscall write
    syscall                     ; grava no arquivo (destrói RCX e R11)

    pop  rbp                    ; restaura o rbp de quem chamou
    ret                         ; volta ao chamador


; ===== gera_string_hexadecimal =====
; gera_string_hexadecimal(int valor, char* buffer)
;   Escreve em buffer: "0x" + dígitos hex maiúsculos + LF + NUL.
;   Parâmetros: [rbp+16] = valor, [rbp+24] = buffer
;   Retorno: nada (o resultado fica no buffer)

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
; tamanho_string(char* buffer)
;   Conta quantos bytes existem antes do NUL e devolve esse tamanho em RAX.
;   O NUL não entra na contagem (o LF, se existir, entra).
;   Parâmetros: [rbp+16] = buffer
;   Retorno: rax = tamanho da string

tamanho_string:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo no topo atual da pilha, para acessar os parâmetros

    mov  rsi, [rbp+16]          ; rsi = endereço do buffer (1º parâmetro)
    xor  rax, rax               ; rax = 0, é o contador de bytes (e o índice na string)

.laco:
    cmp  byte [rsi+rax], 0      ; o byte na posição rsi+rax é o NUL?
    je   .fim                   ; se for, chegamos ao fim da string
    inc  rax                    ; se não for, conta mais um byte
    jmp  .laco                  ; volta para olhar o próximo byte

.fim:
    pop  rbp                    ; restaura o rbp de quem chamou
    ret                         ; volta ao chamador, com o tamanho em RAX


; ===== le_continuacao =====
; le_continuacao(int descritor_arquivo)
;   Lê 1 byte de continuação e devolve só os 6 bits de dados.
;   Parâmetros: [rbp+16] = descritor_arquivo
;   Retorno: rax = byte lido & 0x3F

le_continuacao:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    push byte_arq ; 2º parâmetro de le_byte_arquivo: onde guardar o byte
    push qword [rbp+16] ; 1º parâmetro de le_byte_arquivo: o arquivo
    call le_byte_arquivo ; lê 1 byte para byte_arq
    add rsp, 16 ; libera os 2 parâmetros (2 x 8)
    xor rax, rax ; zera rax
    mov al, [byte_arq] ; al recebe o byte lido
    and rax, 0x3F ; fica só com os 6 bits de dados
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta


; ===== decodifica_2bytes =====
; decodifica_2bytes(int descritor_arquivo, int b0)
;   Monta o code point de um caractere de 2 bytes (110xxxxx 10xxxxxx).
;   Parâmetros: [rbp+16] = descritor_arquivo, [rbp+24] = b0 (1º byte, já lido)
;   Retorno: rax = code point

decodifica_2bytes:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    push rbx ; guarda rbx, que a convenção manda preservar
    mov rbx, [rbp+24] ; rbx recebe o 1º byte (b0)
    and rbx, 0x1F ; fica só com os 5 bits de dados
    shl rbx, 6 ; abre espaço para os 6 bits do 2º byte
    push qword [rbp+16] ; parâmetro de le_continuacao: o arquivo
    call le_continuacao ; rax recebe os 6 bits do 2º byte
    add rsp, 8 ; libera o parâmetro
    or rax, rbx ; junta os dois pedaços
    pop rbx ; devolve o valor original de rbx
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta


; ===== decodifica_3bytes =====
; decodifica_3bytes(int descritor_arquivo, int b0)
;   Monta o code point de um caractere de 3 bytes (1110xxxx 10xxxxxx 10xxxxxx).
;   Parâmetros: [rbp+16] = descritor_arquivo, [rbp+24] = b0 (1º byte, já lido)
;   Retorno: rax = code point

decodifica_3bytes:
    push rbp ; coloca no topo da pilha o marcador de quem chamou
    mov rbp, rsp ; marcador fixo, copia o topo atual da pilha para rbp
    push rbx ; guarda rbx, que a convenção manda preservar
    mov rbx, [rbp+24] ; rbx recebe o 1º byte (b0)
    and rbx, 0x0F ; fica só com os 4 bits de dados
    shl rbx, 12 ; abre espaço para os 12 bits dos 2 bytes seguintes
    push qword [rbp+16] ; parâmetro de le_continuacao: o arquivo
    call le_continuacao ; rax recebe os 6 bits do 2º byte
    add rsp, 8 ; libera o parâmetro
    shl rax, 6 ; coloca esses 6 bits na posição certa
    or rbx, rax ; junta em rbx
    push qword [rbp+16] ; parâmetro de le_continuacao: o arquivo
    call le_continuacao ; rax recebe os 6 bits do 3º byte
    add rsp, 8 ; libera o parâmetro
    or rax, rbx ; junta tudo em rax
    pop rbx ; devolve o valor original de rbx
    pop rbp ; o topo da pilha agora é o endereço de volta
    ret ; vai para o endereço de volta


; ===== decodifica_4bytes =====
; decodifica_4bytes(int descritor_arquivo, int b0)
;   Reconstrói o code point de uma sequência UTF-8 de 4 bytes.
;   b0 (1º byte, formato 11110xxx) já foi lido; lê os 3 de continuação.
;   Parâmetros: [rbp+16] = descritor_arquivo, [rbp+24] = b0
;   Retorno: rax = code point
;   Fórmula: ((b0 & 0x07) << 18) | (c1 << 12) | (c2 << 6) | c3

decodifica_4bytes:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo para acessar os parâmetros
    push rbx                    ; rbx deve ser preservado (vamos usá-lo)
    push r12                    ; r12 também

    mov  r12, [rbp+16]          ; r12 = descritor (sobrevive às chamadas)
    mov  rbx, [rbp+24]          ; rbx = b0
    and  rbx, 0x07              ; fica só com os 3 bits de dados de b0
    shl  rbx, 18                ; (b0 & 0x07) << 18

    push r12                    ; parâmetro de le_continuacao: o descritor
    call le_continuacao         ; rax = c1 (6 bits)
    add  rsp, 8                 ; o chamador (nós) libera a pilha
    shl  rax, 12                ; c1 << 12
    or   rbx, rax               ; acumula em rbx

    push r12
    call le_continuacao         ; rax = c2
    add  rsp, 8
    shl  rax, 6                 ; c2 << 6
    or   rbx, rax

    push r12
    call le_continuacao         ; rax = c3
    add  rsp, 8
    or   rbx, rax               ; c3 entra sem deslocamento

    mov  rax, rbx               ; retorno: code point em rax

    pop  r12                    ; restaura na ordem inversa do push
    pop  rbx
    pop  rbp
    ret


; ===== decodifica_utf8 =====
; decodifica_utf8(int descritor_arquivo)
;   Lê um caractere UTF-8 do arquivo e devolve o seu code point.
;   Parâmetros: [rbp+16] = descritor_arquivo
;   Retorno: rax = code point, ou -1 se o arquivo terminou

decodifica_utf8:
    push rbp                    ; guarda o rbp de quem chamou
    mov  rbp, rsp               ; rbp fixo para acessar os parâmetros
    push rbx                    ; preserva rbx (vai guardar b0)
    push r12                    ; preserva r12 (vai guardar o descritor)

    mov  r12, [rbp+16]          ; r12 = descritor

    push byte_arq               ; 2º param de le_byte_arquivo: onde guardar o byte
    push r12                    ; 1º param: descritor
    call le_byte_arquivo        ; rax = bytes lidos
    add  rsp, 16                ; libera os 2 parâmetros (2 x 8)

    cmp  rax, 0                 ; leu algum byte?
    jle  .fim_arquivo           ; 0 = fim do arquivo (negativo = erro, tratado igual)

    movzx rbx, byte [byte_arq]  ; rbx = b0 (primeiro byte, sem sinal)

    cmp  rbx, 0x80              ; b0 < 0x80 ? (formato 0xxxxxxx)
    jb   .um_byte

    mov  rax, rbx
    and  rax, 0xE0              ; isola os 3 bits mais altos
    cmp  rax, 0xC0              ; 110xxxxx ?
    je   .dois_bytes

    mov  rax, rbx
    and  rax, 0xF0              ; isola os 4 bits mais altos
    cmp  rax, 0xE0              ; 1110xxxx ?
    je   .tres_bytes

    cmp  rax, 0xF0              ; aqui rax ainda é b0 & 0xF0
    je   .quatro_bytes
    jmp  .fim_arquivo            ; byte inválido (não ocorre: a entrada é UTF-8 válido); encerra a leitura
   
.um_byte:
    mov  rax, rbx               ; ASCII: o code point é o próprio byte
    jmp  .fim

.dois_bytes:
    push rbx
    push r12
    call decodifica_2bytes
    add  rsp, 16
    jmp  .fim

.tres_bytes:
    push rbx
    push r12
    call decodifica_3bytes
    add  rsp, 16
    jmp  .fim

.quatro_bytes:                  ; 11110xxx: 4 bytes
    push rbx                    ; 2º param: b0
    push r12                    ; 1º param: descritor
    call decodifica_4bytes
    add  rsp, 16
    jmp  .fim

.fim_arquivo:
    mov  rax, -1                ; sinaliza o fim do arquivo

.fim:
    pop  r12                    ; restaura na ordem inversa do push
    pop  rbx
    pop  rbp
    ret


; ===== _start e fim_programa =====

_start:
    ; --- mostra a mensagem e lê o nome do arquivo de entrada ---
    push msg_entrada ; param1: endereço do texto a mostrar
    call escreve_string ; chama a função
    add  rsp, 8 ; libera 1 parâmetro

    push 255 ; param2: tamanho máximo do nome
    push nome_entrada ; param1: onde guardar o nome digitado
    call le_string ; chama a função
    add  rsp, 16 ; libera 2 parâmetros

    ; --- mostra a mensagem e lê o nome do arquivo de saída ---
    push msg_saida ; param1: endereço do texto a mostrar
    call escreve_string ; chama a função
    add  rsp, 8 ; libera 1 parâmetro

    push 255 ; param2: tamanho máximo do nome
    push nome_saida ; param1: onde guardar o nome digitado (primeiro parâmetro deve ser o último empilhado)
    call le_string ; chama a função
    add  rsp, 16 ; libera 2 parâmetros

    ; --- abre o arquivo de entrada (leitura) ---
    push MODO_LEITURA ; param2: modo de abertura
    push nome_entrada ; param1: nome do arquivo
    call abre_arquivo ; chama a função
    add  rsp, 16 ; libera 2 parâmetros 
    mov  [descr_entrada], rax ; guarda o descritor devolvido em rax

    ; --- abre o arquivo de saída (escrita, cria e apaga o conteúdo antigo) ---
    push MODO_ESCRITA ; param2: modo de abertura
    push nome_saida ; param1: nome do arquivo
    call abre_arquivo ; chama a função
    add  rsp, 16 ; libera 2 parâmetros 
    mov  [descr_saida], rax ; guarda o descritor devolvido em rax

    ; --- laço principal: lê 1 caractere por volta ---
.laco:
    push qword [descr_entrada]      ; 1o param de decodifica_utf8: descritor de entrada
    call decodifica_utf8            ; rax = code point, ou -1 no fim do arquivo
    add  rsp, 8                     

    cmp  rax, -1                    ; acabou o arquivo?
    je   .fim_laco                  ; se sim, sai do laço
    mov  [code_point], rax          ; guarda o code point na variavel

    push buffer_hex                 ; 2o param de gera_string_hexadecimal: onde escrever o texto hexadecimal
    push qword [code_point]         ; 1o param: valor a converter
    call gera_string_hexadecimal    
    add  rsp, 16                    

    push buffer_hex                 ; 2o param de grava_string_arquivo: texto pronto
    push qword [descr_saida]        ; 1o param: arquivo de saida
    call grava_string_arquivo       ; grava no arquivo (inclui LF, ignora NUL)
    add  rsp, 16                    

    jmp  .laco                      ; volta para ler o próximo caractere

.fim_laco:
    ; --- fecha os dois arquivos  ---
    push qword [descr_entrada]      ; 1o param de fecha_arquivo
    call fecha_arquivo
    add  rsp, 8                     

    push qword [descr_saida]        ; 1o param de fecha_arquivo
    call fecha_arquivo
    add  rsp, 8                     

    jmp fim_programa

; fim_programa: encerra o processo com código de saída 0
fim_programa:
    mov rax, SYS_EXIT          
    xor rdi, rdi                ; código de saída = 0
    syscall