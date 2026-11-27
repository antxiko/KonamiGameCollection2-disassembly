#!/usr/bin/env python3
"""Cada cambio de verdad de un juego (src/<disco>_juego_jN.cambios), para leerlo: las
instrucciones del listado del disco que lo tocan y, al lado, las del cartucho en el mismo sitio
(la direccion de la ROM que da el tramo casado de antes).

Uso: lee_cambios.py <disco> <n> [desde_hex] [cuantos]
"""
import os
import re
import subprocess
import sys
import tempfile

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import juegos  # noqa: E402

RAIZ = os.path.join(AQUI, "..")
LIN = re.compile(r"^\t(\S.*?)\s*;([0-9a-f]{4})(.*)$")


def listado(asm):
    out = []
    for ln in open(asm, encoding="utf-8"):
        m = LIN.match(ln.rstrip("\n"))
        if m:
            out.append((int(m.group(2), 16), re.sub(r"\s+", " ", m.group(1)), m.group(3).split(";", 1)[-1].strip()
                        if ";" in m.group(3) else ""))
    return out


def dasm(datos, org):
    with tempfile.NamedTemporaryFile(delete=False, suffix=".bin", dir=os.path.join(RAIZ, "work")) as f:
        f.write(datos)
    r = subprocess.run(["z80dasm", "-a", "-g", hex(org), os.path.basename(f.name)], capture_output=True, text=True,
                       cwd=os.path.dirname(f.name), env=dict(os.environ, TMP=".", TEMP=".", TMPDIR="."))      # nombre suelto: el z80dasm de Windows no lee rutas /c/...
    os.unlink(f.name)
    return [re.sub(r"\s+", " ", ln.split(";")[0].strip()) + "  ;" + ln.split(";")[1][:4]
            for ln in r.stdout.splitlines() if ";" in ln and not ln.startswith(";")]


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    desde = int(sys.argv[3], 16) if len(sys.argv) > 3 else 0
    cuantos = int(sys.argv[4]) if len(sys.argv) > 4 else 20
    ls = listado(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)))
    rom = juegos.rom(nombre, i)
    import json
    x = json.load(open(os.path.join(RAIZ, "work", "%s_dif_%d.json" % (nombre, i))))
    hechos = 0
    for c in x["cambios"]:
        a, b = c["disco"]
        if a < desde or c["clase"] in ("cabecera",):
            continue
        toca = [k for k, (d, _, _) in enumerate(ls) if d < b and (k + 1 == len(ls) or ls[k + 1][0] > a)]
        if not toca:
            continue
        k0, k1 = max(0, toca[0] - 1), min(len(ls), toca[-1] + 2)
        print("=== disco 0x%04X-0x%04X (%d) %s | %s" % (a, b, b - a, c["clase"], c["dentro"]))
        for d, t, cm in ls[k0:k1]:
            print("   D %04X %-24s %s" % (d, t, cm[:70]))
        r = c.get("rom")
        if r:
            ini = max(0x4000, r - 3)
            for t in dasm(rom[ini - 0x4000:r - 0x4000 + (b - a) + 4], ini)[:12]:
                print("   C " + t)
        hechos += 1
        if hechos >= cuantos:
            break


if __name__ == "__main__":
    main()
