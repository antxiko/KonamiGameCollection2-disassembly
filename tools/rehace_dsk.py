#!/usr/bin/env python3
"""Rehace un disquete: los bytes de cada modulo nuevo (colecciones.py, `modulos`) salen
de su listado reensamblado (work/<disco>_<modulo>.out.bin) y el resto, del disco
original. Tiene que dar el sha1 de disk/SHA1SUMS.

Uso: rehace_dsk.py <disco>
"""
import hashlib
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from colecciones import DISCOS             # noqa: E402

RAIZ = os.path.join(AQUI, "..")
WORK = os.path.join(RAIZ, "work")
SECTOR = 512


def sha1_esperado(nombre):
    for ln in open(os.path.join(RAIZ, "disk", "SHA1SUMS")):
        h, f = ln.split()
        if f.lstrip("*") == nombre + ".dsk":
            return h
    raise SystemExit("%s.dsk no esta en disk/SHA1SUMS" % nombre)


def main(nombre):
    orig = open(os.path.join(RAIZ, "disk", nombre + ".dsk"), "rb").read()
    out = bytearray(orig)
    puestos = bytearray(len(orig))
    for m, s0, n, org in DISCOS[nombre]["modulos"]:
        p = os.path.join(WORK, "%s_%s.out.bin" % (nombre, m))
        if not os.path.exists(p):
            print("FALLO: falta %s (ensambla antes los listados)" % p)
            return 1
        b = open(p, "rb").read()
        o, largo = s0 * SECTOR, n * SECTOR
        if len(b) != largo:
            print("FALLO: %s tiene %d bytes, no %d" % (p, len(b), largo))
            return 1
        if any(puestos[o:o + largo]):
            print("FALLO: %s pisa a otro modulo" % m)
            return 1
        out[o:o + largo] = b
        puestos[o:o + largo] = b"\x01" * largo
    open(os.path.join(WORK, "reensamblado_%s.dsk" % nombre), "wb").write(out)
    h = hashlib.sha1(out).hexdigest()
    ok = h == sha1_esperado(nombre)
    print("  %s: %d bytes de los listados; %s %s" % (nombre, sum(puestos), h, "OK" if ok else "DIFIERE"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
