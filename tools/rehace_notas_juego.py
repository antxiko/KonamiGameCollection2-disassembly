#!/usr/bin/env python3
"""Rehace las notas de la imagen de un juego (src/<disco>_juego_j<n>.notes) en orden:
  1. guarda lo escrito a mano (las secciones "# --- A MANO ..." hasta la siguiente "# --- ");
  2. lista con solo eso y hereda las del cartucho (tools/hereda_juego.py);
  3. lista con heredado + a mano, clasifica los cambios (tools/clasifica_cambios.py) y pone el
     "DISCO: ..." de cada uno (tools/comenta_cambios.py);
  4. notas = heredado + a mano + DISCO, y lista otra vez.
Hay que haber trazado antes (make trace) y tener work/<disco>_dif_<n>.json (diferencias.py json).

Uso: rehace_notas_juego.py <disco> <n>
"""
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")


def corre(*a):
    r = subprocess.run(a, cwd=RAIZ, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(r.stdout + r.stderr)
    return r.stdout


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    m = "juego_j%d" % i
    p = os.path.join(RAIZ, "src", "%s_%s.notes" % (nombre, m))
    mano, dentro = [], False
    for ln in open(p, encoding="utf-8").read().splitlines():
        if ln.startswith("# --- "):
            dentro = ln.startswith("# --- A MANO")
        if dentro:
            mano.append(ln)

    def escribe(*partes):
        open(p, "w", encoding="utf-8").write("\n".join(x for parte in partes for x in parte) + "\n")

    def lista():
        return corre("make", "-s", "listado_%s" % m, "DISCO=%s" % nombre).strip().splitlines()[-1]
    escribe(mano)
    lista()
    print(corre(sys.executable, os.path.join(AQUI, "hereda_juego.py"), nombre, str(i)).strip().splitlines()[-1])
    her = open(os.path.join(RAIZ, "work", "%s_%s.hereda.notes" % (nombre, m)), encoding="utf-8").read().splitlines()
    escribe(her, mano)
    lista()
    print(corre(sys.executable, os.path.join(AQUI, "clasifica_cambios.py"), nombre, str(i)).strip())
    corre(sys.executable, os.path.join(AQUI, "comenta_cambios.py"), nombre, str(i))
    dis = open(os.path.join(RAIZ, "work", "%s_%s.disco.notes" % (nombre, m)), encoding="utf-8").read().splitlines()
    escribe(her, mano, dis)
    print(lista())


if __name__ == "__main__":
    main()
