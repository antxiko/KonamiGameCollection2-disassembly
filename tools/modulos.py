#!/usr/bin/env python3
"""Los modulos nuevos de un disco (colecciones.py, `modulos`), para el Makefile.

Uso: modulos.py <disco>            los nombres, separados por espacios
     modulos.py <disco> org <mod>  donde se ejecuta ese modulo (0xNNNN)
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from colecciones import DISCOS             # noqa: E402

mods = DISCOS[sys.argv[1]]["modulos"]
if len(sys.argv) > 3 and sys.argv[2] == "org":
    print("0x%04X" % [org for m, s0, n, org in mods if m == sys.argv[3]][0])
else:
    print(" ".join(m for m, s0, n, org in mods))
