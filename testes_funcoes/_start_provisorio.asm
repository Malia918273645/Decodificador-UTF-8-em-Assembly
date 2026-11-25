; ===== _start PROVISORIO (somente para testar decodifica_utf8) =====
; Anexado pelo testar_decod.sh no lugar do _start real.
; Uso: ./programa arquivo.txt   -> imprime um code point por linha na tela.
; O nome do arquivo vem de argv[1] (em [rsp+16] na entrada do _start).

_start:
    mov  rdi, [rsp+16]          ; rdi = argv[1]
    test rdi, rdi               ; sem argumento?
    jz   fim_programa
    mov  rax, SYS_OPEN
    mov  rsi, MODO_LEITURA
    mov  rdx, PERMISSAO
    syscall
    test rax, rax               ; erro ao abrir (rax negativo)?
    js   fim_programa
    mov  [descr_entrada], rax

.laco:
    push qword [descr_entrada]
    call decodifica_utf8
    add  rsp, 8
    cmp  rax, -1                ; fim do arquivo?
    je   .fim

    push buffer_hex             ; 2o param: buffer
    push rax                    ; 1o param: valor
    call gera_string_hexadecimal
    add  rsp, 16

    push buffer_hex
    call escreve_string
    add  rsp, 8
    jmp  .laco

.fim:
    push qword [descr_entrada]
    call fecha_arquivo
    add  rsp, 8

fim_programa:
    mov  rax, SYS_EXIT
    xor  rdi, rdi
    syscall
