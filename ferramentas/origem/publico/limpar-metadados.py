#!/usr/bin/env python3
"""Tira dos PNGs os blocos de texto e data (tEXt, iTXt, zTXt, tIME, eXIf), sem mexer na imagem.

Uso: limpar-metadados.py <pasta>
Alguns PNGs de terceiros trazem anotações de quem os criou (programa, posição na tela da captura etc.).
O gerar-run.sh roda isto na cópia do pacote antes de empacotar; os arquivos de origem não mudam.
"""
import struct
import sys
from pathlib import Path

FORA = {b"tEXt", b"iTXt", b"zTXt", b"tIME", b"eXIf"}
ASSINATURA = b"\x89PNG\r\n\x1a\n"


def limpar(dados):
    if not dados.startswith(ASSINATURA):
        return None
    saida, i, mudou = [ASSINATURA], 8, False
    while i + 8 <= len(dados):
        n, tipo = struct.unpack(">I4s", dados[i:i + 8])
        bloco = dados[i:i + 12 + n]
        if len(bloco) < 12 + n:
            return None          # PNG truncado: deixa como está
        if tipo in FORA:
            mudou = True
        else:
            saida.append(bloco)
        i += 12 + n
        if tipo == b"IEND":
            break
    return b"".join(saida) if mudou else None


def main(raiz):
    n = 0
    for p in Path(raiz).rglob("*"):
        if p.is_symlink() or not p.is_file() or p.suffix.lower() != ".png":
            continue
        novo = limpar(p.read_bytes())
        if novo is not None:
            p.write_bytes(novo)
            n += 1
    print(f"metadados removidos de {n} PNG")


if __name__ == "__main__":
    if len(sys.argv) != 2 or not Path(sys.argv[1]).is_dir():
        sys.exit(__doc__)
    main(sys.argv[1])
