#!/usr/bin/env bash
# Testa decodifica_utf8 (e as funcoes de que ela depende).
# Uso (a partir da raiz do repositorio):
#   ./testes_funcoes/testar_decod.sh [arquivo.asm]
# Padrao: tarefa3-Grupo11.asm
# Requer: nasm, ld, python3 (so para gerar casos, se faltarem).
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
ASM="${1:-$DIR/../tarefa3-Grupo11.asm}"
BUILD="$DIR/build"
MARCA="; ===== _start e fim_programa ====="
TEMPO_MAX="${TEMPO_MAX:-60}"   # segundos por caso (o WSL em /mnt/c e lento)

[ -f "$ASM" ] || { echo "Nao achei $ASM"; exit 1; }
[ -d "$DIR/casos" ] || python3 "$DIR/gera_casos.py" || exit 1
mkdir -p "$BUILD"

# Copia o .asm ate a marcacao do _start real e anexa o _start provisorio.
if ! grep -qF -- "$MARCA" "$ASM"; then
    echo "Marcacao '$MARCA' nao encontrada em $ASM"; exit 1
fi
awk -v m="$MARCA" 'index($0, m) == 1 { exit } { print }' "$ASM" > "$BUILD/teste_decod.asm"
cat "$DIR/_start_provisorio.asm" >> "$BUILD/teste_decod.asm"

nasm -f elf64 "$BUILD/teste_decod.asm" -o "$BUILD/teste_decod.o" || { echo "Falha no nasm"; exit 1; }
ld "$BUILD/teste_decod.o" -o "$BUILD/teste_decod" || { echo "Falha no ld"; exit 1; }

ok=0; falha=0
for entrada in "$DIR"/casos/*.txt; do
    nome="$(basename "$entrada" .txt)"
    esperado="$DIR/casos/$nome.esperado"
    obtido="$BUILD/$nome.obtido"
    timeout "$TEMPO_MAX" "$BUILD/teste_decod" "$entrada" > "$obtido"
    status=$?
    if cmp -s "$esperado" "$obtido"; then
        printf 'OK     %s\n' "$nome"; ok=$((ok+1))
    else
        printf 'FALHOU %s\n' "$nome"; falha=$((falha+1))
        case $status in
            124) echo "   >>> TIMEOUT (${TEMPO_MAX}s): o programa foi interrompido, nao e erro de decodificacao.";
                 echo "   >>> Se o repo esta em /mnt/c (WSL), mova para ~/ ou aumente: TEMPO_MAX=120 ./testar_decod.sh";;
            139) echo "   >>> SEGFAULT: o programa quebrou (acesso invalido a memoria/pilha).";;
            0)   ;;
            *)   echo "   >>> codigo de saida: $status";;
        esac
        echo "   --- diff (esperado vs obtido, primeiras linhas) ---"
        diff "$esperado" "$obtido" | head -n 6 | sed 's/^/   /'
    fi
done
echo "-----"
echo "Passaram: $ok   Falharam: $falha"
[ "$falha" -eq 0 ]
