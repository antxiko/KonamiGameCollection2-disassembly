#!/usr/bin/env python3
"""Cada tramo "DATOS sin identificar" de la imagen de un juego, para identificarlo a mano:
quien lo nombra en el listado del disco (su etiqueta o su direccion) y que era en el cartucho
(sus primeros bytes buscados en la ROM del desensamblado de la serie, y el bloque B/D de sus
notas que cubre esa direccion).

Uso: sin_identificar.py <disco> <n>
"""
import glob
import os
import re
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from colecciones import DISCOS  # noqa: E402

RAIZ = os.path.join(AQUI, "..")


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    asm = open(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)), encoding="utf-8").read()
    base = os.path.join(RAIZ, "..", DISCOS[nombre]["desam"][i])
    rom_c = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    bloques = []
    for ln in open(glob.glob(os.path.join(base, "src", "*.notes"))[0], encoding="utf-8"):
        m = re.match(r"^([BD]) 0x([0-9A-Fa-f]{4})(?: 0x([0-9A-Fa-f]{4}))?\s+(.*)$", ln.rstrip("\n"))
        if m:
            a = int(m.group(2), 16)
            b = int(m.group(3), 16) if m.group(3) else a + 1
            bloques.append((a, b, m.group(1), m.group(4)[:90]))
    # los bytes de la imagen del disco, de las filas del listado
    img = {}
    for m in re.finditer(r"^\tdefb ([^;]*?)\s*; ([0-9a-f]{4})", asm, re.M):
        ad = int(m.group(2), 16)
        for k, t in enumerate(x.strip() for x in m.group(1).split(",")):
            img[ad + k] = int(t.rstrip("h"), 16)
    for m in re.finditer(r"DATOS sin identificar\s+0x([0-9a-f]{4})\.\.0x([0-9a-f]{4})\s+\((\d+) bytes\)", asm):
        a, b = int(m.group(1), 16), int(m.group(2), 16)
        et = "DATA_%04X" % a
        quien = sorted({l.split(";")[-1].strip()[:4] for l in asm.splitlines()
                        if (et in l or "%04xh" % a in l) and not l.startswith(et) and ";" in l})
        print("== 0x%04X-0x%04X (%d B)  usan: %s" % (a, b, b - a, " ".join(quien) or "-"))
        trozo = bytes(img.get(x, 0) for x in range(a, min(b, a + 8)))
        if len(set(trozo)) <= 1:
            print("   bytes todos 0x%02X" % trozo[0] if trozo else "")
            continue
        p = rom_c.find(trozo)
        if p < 0:
            print("   no esta en la ROM del cartucho")
            continue
        ca = 0x4000 + p
        hits = [x for x in bloques if x[0] <= ca < x[1]]
        print("   cartucho 0x%04X: %s" % (ca, " || ".join("%s 0x%04X-0x%04X %s" % (t, x, y, d) for x, y, t, d in hits) or "sin bloque"))


if __name__ == "__main__":
    main()
