#!/bin/bash
# Uso: ./testar.sh <pasta_entradas> <pasta_saidas_esperadas> <executavel>
# Para cada <nome>.txt da pasta de entradas, roda o programa informando o
# arquivo de entrada e um arquivo de saída, e compara com <nome>_saida.txt.

ent="$1"; esp="$2"; exe="$3"
ok=0; falhou=0
mkdir -p build/saidas

for f in "$ent"/*.txt; do
  [ -e "$f" ] || continue
  base=$(basename "$f" .txt)
  esperado="$esp/${base}_saida.txt"
  obtido="build/saidas/${base}_obtido.txt"
  if [ ! -f "$esperado" ]; then
    echo "[PULADO] $base (sem saída esperada)"
    continue
  fi
  rm -f "$obtido"
  printf '%s\n%s\n' "$f" "$obtido" | "$exe" > /dev/null
  if diff -q "$esperado" "$obtido" > /dev/null 2>&1; then
    echo "[PASSOU] $base"; ok=$((ok+1))
  else
    echo "[FALHOU] $base"; falhou=$((falhou+1))
  fi
done

echo "$ok passaram, $falhou falharam"
[ "$falhou" -eq 0 ]
