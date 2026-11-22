#!/usr/bin/env python3
"""Gera os arquivos de entrada (casos/*.txt) e as saidas esperadas (casos/*.esperado)
para testar decodifica_utf8. Gabarito = code points calculados pelo Python."""
import os, random

casos = {
    "01_enunciado":      b"AB\xc3\xa7\n",
    "02_emoji_4bytes":   b"\xf0\x9f\x98\x8e",
    "03_1byte_max":      b"\x7f",
    "04_2bytes_min":     b"\xc2\x80",
    "05_2bytes_max":     b"\xdf\xbf",
    "06_3bytes_min":     b"\xe0\xa0\x80",
    "07_3bytes_euro":    b"\xe2\x82\xac",
    "08_3bytes_max":     b"\xef\xbf\xbf",
    "09_4bytes_min":     b"\xf0\x90\x80\x80",
    "10_4bytes_max":     b"\xf4\x8f\xbf\xbf",
    "11_byte_nul":       b"\x00",
    "12_vazio":          b"",
    "13_sem_lf_final":   b"abc",
    "14_crlf":           b"a\r\n",
    "15_so_lf":          b"\n",
    "16_misto":          "Olá, mundo! ção ñ € 😎 日本語 𝄞\nSegunda linha: π≈3,14\n".encode("utf-8"),
    "17_multibyte_seq":  "çã€😎çã€😎\n".encode("utf-8"),
}

# arquivo grande: 20000 caracteres aleatorios de 1 a 4 bytes (sem surrogates)
random.seed(42)
faixas = [(0x20, 0x7E), (0x80, 0x7FF), (0x800, 0xD7FF), (0xE000, 0xFFFD), (0x10000, 0x10FFFF)]
texto = "".join(chr(random.randint(*random.choice(faixas))) for _ in range(20000))
casos["18_grande_aleatorio"] = texto.encode("utf-8")

os.makedirs("casos", exist_ok=True)
for nome, dados in casos.items():
    with open(f"casos/{nome}.txt", "wb") as f:
        f.write(dados)
    esperado = "".join("0x%X\n" % ord(c) for c in dados.decode("utf-8"))
    with open(f"casos/{nome}.esperado", "w", newline="") as f:
        f.write(esperado)
print(f"{len(casos)} casos gerados em casos/")
