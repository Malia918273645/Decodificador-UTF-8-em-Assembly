#!/bin/bash
# Testa decodifica_4bytes com o código REAL de ../tarefa3-Grupo11.asm.
cd "$(dirname "$0")" || exit 1
ASM=../tarefa3-Grupo11.asm

# extrai o trecho entre "; ===== nome =====" e a próxima marcação
extrai() {
    awk -v m="; ===== $1 =====" 'index($0,m)==1{f=1;next} /^; =====/{f=0} f' "$ASM"
}

: > funcoes_4bytes.inc
for f in le_byte_arquivo le_continuacao decodifica_4bytes; do
    trecho=$(extrai "$f")
    if echo "$trecho" | grep -q "^$f:"; then
        echo "$trecho" >> funcoes_4bytes.inc
    else
        echo "ERRO: $f não encontrada em $ASM (marcação ou rótulo errado?)"
        exit 1
    fi
done

# só os bytes de continuação de cada caso:
#   9F 98 8E | 90 80 80 | 8F BF BF | 9F 92 A9
printf '\x9f\x98\x8e\x90\x80\x80\x8f\xbf\xbf\x9f\x92\xa9' > teste_4bytes.bin

nasm -f elf64 -g -F dwarf teste_4bytes.asm -o teste_4bytes.o || exit 1
ld teste_4bytes.o -o teste_4bytes || exit 1

./teste_4bytes
rc=$?
case $rc in
    0)  echo "OK      decodifica_4bytes (4 casos, rbx/r12 preservados, pilha equilibrada)";;
    1)  echo "FALHOU  caso 1: F0 9F 98 8E, esperado 0x1F60E";;
    2)  echo "FALHOU  caso 2: F0 90 80 80, esperado 0x10000 (menor de 4 bytes)";;
    3)  echo "FALHOU  caso 3: F4 8F BF BF, esperado 0x10FFFF (maior de 4 bytes)";;
    4)  echo "FALHOU  caso 4: F0 9F 92 A9, esperado 0x1F4A9";;
    10) echo "FALHOU  rbx não foi preservado (falta push rbx / pop rbx?)";;
    11) echo "FALHOU  r12 não foi preservado (falta push r12 / pop r12?)";;
    20) echo "FALHOU  a pilha não voltou ao lugar (push/pop desbalanceado?)";;
    *)  echo "FALHOU  código inesperado: $rc";;
esac