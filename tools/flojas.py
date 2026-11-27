#!/usr/bin/env python3
"""Las rutinas flojas de un listado (>= 6 instrucciones y < 10 % comentadas, como
tools/densidad.py), impresas compactas para leerlas y comentarlas: una linea por
instruccion, "direccion  instruccion  ; comentario si lo tiene".

Uso: flojas.py <modulo> [cuantas] [desde_hex]
"""
import re
import sys

m = sys.argv[1]
cuantas = int(sys.argv[2]) if len(sys.argv) > 2 else 10
desde = int(sys.argv[3], 16) if len(sys.argv) > 3 else 0
lineas = open("src/%s.asm" % m, encoding="utf-8").read().splitlines()
bloques, cur = [], None
for ln in lineas:
    mm = re.match(r"^([A-Za-z_][A-Za-z_0-9]*):\s*(?:;\s*(.*))?$", ln)
    if mm:
        cur = [mm.group(1), mm.group(2) or "", []]
        bloques.append(cur)
        continue
    mm = re.match(r"^\t(.*?)\s*;([0-9a-f]{4})(?:\s*;\s*(.*))?$", ln)
    if mm and cur is not None:
        cur[2].append((int(mm.group(2), 16), re.sub(r"\s+", " ", mm.group(1).strip()), mm.group(3)))
hechas = 0
for nom, desc, ins in bloques:
    n = len(ins)
    c = sum(1 for i in ins if i[2])
    if n < 6 or c * 100 // n >= 10 or ins[0][0] < desde:
        continue
    print("== %s %s" % (nom, ("; " + desc) if desc else ""))
    for a, t, k in ins:
        print("%04X %s%s" % (a, t, ("  ; " + k) if k else ""))
    hechas += 1
    if hechas >= cuantas:
        break
