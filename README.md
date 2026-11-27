# Decodificador UTF-8 em Assembly (NASM x86-64)

**Tarefa 3, MAC0216 Técnicas de Programação I, Grupo 11**
IME-USP, 2026. Docente: Prof. Dr. Helder Oliveira

Programa em Assembly NASM para Linux 64 bits que lê um arquivo de texto em UTF-8 e grava, em outro arquivo, o **code point Unicode de cada caractere em hexadecimal**, um por linha.

## Integrantes

| Integrante | NUSP | GitHub | Responsabilidades |
|---|---|---|---|
| Isabela Neves Gonella | 17897490 | @isaneevess | Cabeçalho do `.asm` e constantes `equ`; funções `fecha_arquivo` e `gera_string_hexadecimal`; `_start` (leitura dos nomes dos arquivos e abertura de entrada e saída); `.gitignore` |
| Jorge Carneiro Silva Junior | 17836928 | @JorgecsJR | Funções `le_string` e `abre_arquivo`; `_start` (laço principal de decodificação, conversão e gravação até o fim do arquivo e fechamento dos arquivos com `fecha_arquivo`); testagem de comandos e padronização de comentários |
| Maria Júlia Costa de Lima | 17974116 | @Malia918273645 |Estrutura do repositório e Makefile; base do `.asm` com o esqueleto do professor; funções `le_byte_arquivo`, `le_continuacao`, `decodifica_2bytes` e `decodifica_3bytes`; testes isolados das funções e testes de fronteira do UTF-8|
| Millena Nunes Cupolillo | 15757513 | @Mihcup | Convenção de chamada (bloco de comentário), `global _start` e `section .text`, rótulo `fim_programa`; funções `escreve_string`, `grava_string_arquivo` e `tamanho_string`; `decodifica_utf8` e `decodifica_4bytes`; testes isolados de `decodifica_utf8` (1 a 4 bytes, fronteiras entre tamanhos, LF e arquivo vazio). |


## O que o programa faz

Se `entrada.txt` contém `ABç` e uma quebra de linha, a saída é:

```
0x41
0x42
0xE7
0xA
```

Formato da saída:

- um code point por linha;
- prefixo `0x` e dígitos hexadecimais **maiúsculos**, sem zeros à esquerda (`0xA`, e não `0x0A`);
- o LF (`0x0A`) da entrada também é um caractere e gera a linha `0xA`;
- o NUL que termina as strings internas **não** é gravado no arquivo.

## Como o UTF-8 é decodificado

O primeiro byte indica o tamanho da sequência. Os bytes de continuação (`10xxxxxx`) trazem 6 bits cada.

| Padrão | Tamanho | Teste no 1º byte (b0) | Fórmula do code point |
|---|---|---|---|
| `0xxxxxxx` | 1 byte | `b0 < 0x80` | `b0` |
| `110xxxxx 10xxxxxx` | 2 bytes | `(b0 & 0xE0) == 0xC0` | `((b0 & 0x1F) << 6) \| c1` |
| `1110xxxx 10xxxxxx 10xxxxxx` | 3 bytes | `(b0 & 0xF0) == 0xE0` | `((b0 & 0x0F) << 12) \| (c1 << 6) \| c2` |
| `11110xxx 10xxxxxx 10xxxxxx 10xxxxxx` | 4 bytes | `(b0 & 0xF8) == 0xF0` | `((b0 & 0x07) << 18) \| (c1 << 12) \| (c2 << 6) \| c3` |

Cada `c` é um byte de continuação com `& 0x3F`. Exemplo: 😎 = `F0 9F 98 8E` → `0x1F60E`.

Os arquivos de entrada são considerados UTF-8 válido, e nenhuma biblioteca externa é usada.

## Requisitos

Linux x86-64 (no Windows, use WSL2) com `nasm`, `ld` (binutils), `make` e, opcionalmente, `gdb`:

```bash
sudo apt update && sudo apt install nasm binutils make gdb
```

## Como montar e executar

Com Makefile:

```bash
make          # monta e liga
make test     # roda os testes e compara com as saídas esperadas
make clean    # remove os arquivos gerados
```

Manualmente:

```bash
mkdir -p build
nasm -f elf64 tarefa3-Grupo11.asm -o build/tarefa3.o
ld build/tarefa3.o -o build/tarefa3
./build/tarefa3
```

O programa pede os dois nomes de arquivo:

```
Digite o nome do arquivo de entrada: entradas/teste1_ascii.txt
Digite o nome do arquivo de saída: minha_saida.txt
```

Ou, sem digitar:

```bash
printf 'entradas/teste1_ascii.txt\nminha_saida.txt\n' | ./build/tarefa3
diff saidas_esperadas/teste1_ascii_saida.txt minha_saida.txt   # sem saída = igual
```

## Estrutura do repositório

```
tarefa3-Grupo11.asm     código-fonte completo (entrega)
Makefile                alvos: all, test, clean
testar.sh               roda todas as entradas e compara com diff
entradas/               arquivos de teste do professor
saidas_esperadas/       saídas de referência
testes_extra/           testes adicionais do grupo
testes_funcoes/         testes isolados de cada função
relatorio/              relatório da entrega
```

## Organização do código

O `tarefa3-Grupo11.asm` é dividido em regiões marcadas por `; ===== nome =====`: cabeçalho, convenção de chamada, constantes, `.data`, `.bss`, `.text`, funções, e por fim `_start` e `fim_programa`.

### Convenção de chamada

- Parâmetros **pela pilha**, 8 bytes cada, empilhados na **ordem inversa do protótipo** (o último primeiro).
- Dentro da função, após `push rbp` / `mov rbp, rsp`: 1º parâmetro em `[rbp+16]`, 2º em `[rbp+24]`, e assim por diante.
- O **chamador** libera a pilha após o `call` (`add rsp, 8*N`).
- Retorno em **RAX**. O *callee* preserva `rbx, rbp, rsp, r12–r15`. A `syscall` destrói `RCX` e `R11`.

### Funções obrigatórias

| Função | Descrição |
|---|---|
| `le_string(buffer, tam_max)` | Lê uma linha da entrada padrão (`sys_read`), termina com NUL e devolve a quantidade de caracteres lidos |
| `escreve_string(buffer)` | Escreve na saída padrão uma string terminada em NUL (`sys_write`) |
| `abre_arquivo(nome, modo)` | Abre arquivo (`sys_open`): modo `0` leitura, `577` escrita/criação/truncamento, permissões `438`. Devolve o descritor |
| `fecha_arquivo(descritor)` | Fecha o arquivo (`sys_close`) |
| `le_byte_arquivo(descritor, byte_arq)` | Lê 1 byte (`sys_read`). Devolve a quantidade lida (`0` = fim do arquivo) |
| `grava_string_arquivo(descritor, buffer)` | Grava a string no arquivo, incluindo o LF e **sem o NUL** |
| `gera_string_hexadecimal(valor, buffer)` | Converte para `0x...` maiúsculo, acrescenta LF e NUL |

### Funções auxiliares

| Função | Descrição |
|---|---|
| `tamanho_string(buffer)` | Devolve o número de bytes antes do NUL (usada por `escreve_string` e `grava_string_arquivo`) |
| `le_continuacao(descritor)` | Lê um byte de continuação e devolve `byte & 0x3F` |
| `decodifica_2bytes`, `decodifica_3bytes`, `decodifica_4bytes` `(descritor, b0)` | Leem as continuações e devolvem o code point |
| `decodifica_utf8(descritor)` | Lê o 1º byte, descobre o tamanho, chama a função certa e devolve o code point, ou **-1 no fim do arquivo** |

### Fluxo do programa

```
_start
 ├─ escreve_string(msg_entrada); le_string(nome_entrada)
 ├─ escreve_string(msg_saida);   le_string(nome_saida)
 ├─ abre_arquivo(entrada, 0);    abre_arquivo(saída, 577)
 ├─ laço até decodifica_utf8 devolver -1:
 │     decodifica_utf8 → gera_string_hexadecimal → grava_string_arquivo
 ├─ fecha_arquivo × 2
 └─ fim_programa (sys_exit, código 0)
```

## Testes

- **Do professor:** `teste1_ascii.txt`, `teste2_multibyte.txt` e `teste3_misto.txt`, via `make test` ou `./testar.sh entradas saidas_esperadas build/tarefa3`.
- **Extras:** fronteiras (`U+007F/U+0080`, `U+07FF/U+0800`, `U+FFFF/U+10000`), arquivo vazio, só `\n`, sem LF no final, `CRLF`, só emojis e arquivo grande (`python3 testes_extra/gera_testes.py`).
- **Isolados:** algumas funções têm um teste em `testes_funcoes/`, com um `_start` provisório.

## Git e entrega

Uma branch por integrante, pull request para a `main` e revisão cruzada.
