#!/usr/bin/env python3
"""Cada juego del disquete, cargado EJECUTANDO el cargador (tools/kgc_run.py), contra su ROM
de cartucho: bytes en comun (difflib, por bloques: Konami los reensamblo y el codigo va
corrido) y los tramos que cambian.

La imagen es lo que el cargador deja en 0x4000 sin cartucho SCC con RAM (las lecturas a
0x8000 que se copian a 0x4000); el sector suelto que va a 0xC800 es aparte (no se coteja).

Uso:
    juegos.py                     tabla de todos
    juegos.py <disco> <n>         los tramos que cambian de ese juego
"""
import difflib
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from kgc_run import Kgc, lee_disco               # noqa: E402
from colecciones import DISCOS, ROMS            # noqa: E402
import mapa                                     # noqa: E402


def imagen(nombre, i):
    """(bytes desde 0x4000, entrada del juego, lecturas) del juego i sin cartucho SCC."""
    c = DISCOS[nombre]
    k = mapa._menu(lee_disco(nombre))
    k.lecturas = []
    k.mem[0xD540] = i
    k.mem[0xD514] = 0xFF
    k.sp = 0xF000
    k.paradas = set(range(0x4000, 0xA000))
    entrada = k.corre(c["tabla"])
    tot = sum(n for s, n, d in k.lecturas if d == 0x8000) * 512
    return bytes(k.mem[0x4000:0x4000 + tot]), entrada, list(k.lecturas)


def rom(nombre, i):
    f = DISCOS[nombre]["rom"][i]
    return open(os.path.join(AQUI, ROMS, f), "rb").read() if f else None


def cotejo(nombre, i):
    img, entrada, _ = imagen(nombre, i)
    r = rom(nombre, i)
    sm = difflib.SequenceMatcher(None, r, img, autojunk=False)
    iguales = sum(b.size for b in sm.get_matching_blocks())
    cambios = [op for op in sm.get_opcodes() if op[0] != "equal"]
    return dict(img=len(img), rom=len(r), iguales=iguales, cambios=cambios, entrada=entrada)


if __name__ == "__main__":
    if len(sys.argv) == 3:
        x = cotejo(sys.argv[1], int(sys.argv[2]))
        for t, a1, a2, b1, b2 in x["cambios"]:
            print("%-7s rom 0x%04X-0x%04X (%4d)  disco 0x%04X-0x%04X (%4d)"
                  % (t, 0x4000 + a1, 0x4000 + a2, a2 - a1, 0x4000 + b1, 0x4000 + b2, b2 - b1))
        sys.exit()
    for nombre, c in DISCOS.items():
        for i in range(c["n"]):
            if not c["rom"][i]:
                continue
            x = cotejo(nombre, i)
            print("%-8s %d %-22s imagen %5d  rom %5d  iguales %5d (%5.1f %% de la rom)  tramos %4d  entra 0x%04X"
                  % (nombre, i, c["juegos"][i], x["img"], x["rom"], x["iguales"],
                     100 * x["iguales"] / x["rom"], len(x["cambios"]), x["entrada"]))
