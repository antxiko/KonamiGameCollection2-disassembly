#!/usr/bin/env python3
"""Corta del disquete cada modulo nuevo (colecciones.py, `modulos`) y traza su flujo.

Semillas de cada modulo:
- su primera direccion (lo que se ejecuta al cargarlo);
- src/<disco>_<modulo>.entries (a mano: tablas, !skip, ...);
- cada direccion de src/<disco>_<modulo>.ejecutado (tools/cobertura.py) que el trazado
  estatico no alcanza: se anaden de una en una (la primera) y se vuelve a trazar;
- en los ganchos de 0xC800, cada call/jp de la imagen de su juego a 0xC800-0xC9FF;
- en las imagenes de los juegos, las instrucciones de su cartucho que casan (diferencias.py).

Salen work/<disco>_<modulo>.bin, .entries (todas las semillas), .blocks y .trace.json.

Uso: traza.py <disco>
"""
import json
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from colecciones import DISCOS             # noqa: E402

RAIZ = os.path.join(AQUI, "..")
SRC = os.path.join(RAIZ, "src")
WORK = os.path.join(RAIZ, "work")
SECTOR = 512


def lee_ejecutado(p):
    out = []
    if os.path.exists(p):
        for ln in open(p):
            ln = ln.split("#")[0].strip()
            if ln:
                out.append(int(ln, 0))
    return out


def llamadas_del_juego(nombre, i, gancho):
    """Destinos en 0xC800-0xC9FF de los `call nn` y `jp nn` de la imagen del juego i (sin SCC).
    Los condicionales no: en los datos del juego salen bytes que lo parecen (0xDC 0x8D 0xC8...);
    y tampoco los que caen en un byte a cero del gancho (la cola del sector, sin usar)."""
    import juegos
    img = juegos.imagen(nombre, i)[0]
    out = set()
    for j in range(len(img) - 2):
        if img[j] in (0xCD, 0xC3):
            d = img[j + 1] | (img[j + 2] << 8)
            if 0xC800 <= d < 0xCA00 and gancho[d - 0xC800]:
                out.add(d)
    return out


def traza(nombre, m, s0, n, org, dsk):
    base = os.path.join(WORK, "%s_%s" % (nombre, m))
    binp = base + ".bin"
    open(binp, "wb").write(dsk[s0 * SECTOR:(s0 + n) * SECTOR])
    manual = []
    pm = os.path.join(SRC, "%s_%s.entries" % (nombre, m))
    if os.path.exists(pm):
        manual = [ln.rstrip("\n") for ln in open(pm)]
    semillas = {org}
    if m.startswith("juego_j"):
        # la imagen del juego: el trazado de su cartucho llevado al disco (semillas y, en el
        # .nocode, lo que alli son datos); la entrada 0x4000 no: ahi va la cabecera
        import diferencias
        sem, datos = diferencias.trazado_del_cartucho(nombre, int(m[len("juego_j"):]))
        import juegos
        img = juegos.imagen(nombre, int(m[len("juego_j"):]))
        semillas = set(sem) | {img[1]}   # la entrada en el disco
        # las rutinas que saltan por la tabla que va tras su `call` (`add a,a / pop hl ... jp (hl)`):
        # sin esto el trazado lee la tabla como codigo (sus punteros, reubicados, no casan con el cartucho)
        for k in range(len(img[0]) - 14):
            if img[0][k:k + 2] == b"\x87\xE1" and 0xE9 in img[0][k + 2:k + 14]:
                manual.append("!tabla 0x%04X   # despachadora (traza.py)" % (org + k))
        with open(os.path.join(SRC, "%s_%s.nocode" % (nombre, m)), "w") as f:
            f.write("# tools/traza.py: los datos del trazado del cartucho, llevados al disco (no editar)\n")
            f.write("".join("0x%04X 0x%04X\n" % r for r in datos))
    if m.startswith("gancho_j"):
        semillas |= llamadas_del_juego(nombre, int(m[len("gancho_j"):]), dsk[s0 * SECTOR:(s0 + n) * SECTOR])
    ejec = lee_ejecutado(os.path.join(SRC, "%s_%s.ejecutado" % (nombre, m)))
    nocode = os.path.join(SRC, "%s_%s.nocode" % (nombre, m))
    while True:
        with open(base + ".entries", "w") as f:
            f.write("\n".join(manual + ["0x%04X" % a for a in sorted(semillas)]) + "\n")
        r = subprocess.run([sys.executable, os.path.join(AQUI, "z80trace.py"), binp, hex(org),
                            base + ".entries", base, nocode], capture_output=True, text=True)
        if r.returncode:
            raise SystemExit(r.stdout + r.stderr)
        tr = json.load(open(base + ".trace.json"))
        codigo = set()
        for k, a, b in tr["blocks"]:
            if k == "c":
                codigo.update(range(a, b))
        falta = [a for a in ejec if a not in codigo and a not in semillas]
        if not falta:
            break
        semillas.add(falta[0])
    print("%-10s %s" % (m, r.stdout.strip().splitlines()[2] if r.stdout else ""))
    print("           semillas %d, puntos ciegos %d" % (len(semillas), len(tr["blind"])))


def main():
    nombre = sys.argv[1]
    dsk = open(os.path.join(RAIZ, "disk", nombre + ".dsk"), "rb").read()
    for m, s0, n, org in DISCOS[nombre]["modulos"]:
        traza(nombre, m, s0, n, org, dsk)


if __name__ == "__main__":
    main()
