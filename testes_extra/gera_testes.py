#!/usr/bin/env python3
"""Gera entradas de teste (casos de fronteira do UTF-8) e as saídas esperadas.

As saídas esperadas são calculadas pelo Python, independente do programa em
Assembly. Uso (a partir da raiz do repositório):
    python3 testes_extra/gera_testes.py
"""
import os

base = os.path.dirname(os.path.abspath(__file__))
ent = os.path.join(base, "entradas")
sai = os.path.join(base, "saidas_esperadas")
os.makedirs(ent, exist_ok=True)
os.makedirs(sai, exist_ok=True)

casos = {
    "fronteira_1_2_bytes": chr(0x7F) + chr(0x80),
    "fronteira_2_3_bytes": chr(0x7FF) + chr(0x800),
    "fronteira_3_4_bytes": chr(0xFFFF) + chr(0x10000),
    "maximo_unicode": chr(0x10FFFF),
    "sem_lf_final": "ABç",
    "somente_lf": "\n\n\n",
    "crlf": "linha1\r\nlinha2\r\n",
    "vazio": "",
    "misto_longo": "Olá, mundo! ção 日本語 😎\n" * 200,
}

for nome, texto in casos.items():
    with open(os.path.join(ent, nome + ".txt"), "wb") as f:
        f.write(texto.encode("utf-8"))
    esperado = "".join("0x%X\n" % ord(c) for c in texto)
    with open(os.path.join(sai, nome + "_saida.txt"), "wb") as f:
        f.write(esperado.encode("ascii"))

print("Gerados %d casos em %s" % (len(casos), base))
