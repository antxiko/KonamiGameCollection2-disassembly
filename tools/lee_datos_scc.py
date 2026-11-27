#!/usr/bin/env python3
"""Los datos de una imagen SCC, medidos EJECUTANDO su motor: se pide cada numero de la tabla
de musicas (0x81 en adelante, tools/piezas_scc.py) y cada efecto que pide el juego, y se apunta
cada byte de la imagen que se lee (sin los de la propia instruccion) con la instruccion que lo
lee. Los bytes leidos seguidos por las mismas instrucciones forman un bloque.

Uso: lee_datos_scc.py <disco> <modulo> <entrada de peticion> <desde: primer byte de datos>
     [numeros extra que pide el juego, 0x03 0x06 ...]
Escribe work/<disco>_<modulo>.lecturas.json: {direccion: [lectores]} y saca las lineas D
(bloques con quien los lee) por la salida.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import motor_musica as M  # noqa: E402
import musica  # noqa: E402
import piezas_scc  # noqa: E402


def mide(c, img, numero, desde, leido):
    z = M.Cartucho(c, img)
    pc = [0]
    una, lee = z._una, z._leer

    def _una():
        pc[0] = z.pc
        una()

    def _leer(a):
        a &= 0xFFFF
        if desde <= a < 0xC000 and not pc[0] <= a < pc[0] + 4:
            leido.setdefault(a, set()).add(pc[0])
        return lee(a)
    z._una, z._leer = _una, _leer
    z.sp = c.get("sp", 0xF000)
    z.maq.psg[7] = 0xB8
    for d, regs in c.get("init", ()):
        z.corre(d)
    M.corre_frame(z)
    z.a = numero
    z.corre(c["pide"])
    a, b = c["ram"]
    vistos = set()
    for _ in range(60 * 240):
        M.corre_frame(z)
        z.scc.clear()
        z.escrituras.clear()
        h = bytes(z.mem[a:b])
        if h in vistos:
            break
        vistos.add(h)


def main():
    disco, modulo, pide, desde = sys.argv[1], sys.argv[2], int(sys.argv[3], 0), int(sys.argv[4], 0)
    extra = [int(x, 0) for x in sys.argv[5:]]
    c = musica.cfg(disco, modulo)
    c["pide"] = pide
    img = open(os.path.join(M.RAIZ, c["rom"]), "rb").read()
    t, ptr = piezas_scc.tabla(img)
    leido = {}
    numeros = [0x80 | n for n in range(1, len(ptr))] + extra
    for n in numeros:
        mide(c, img, n, desde, leido)
    json.dump({"%04X" % a: sorted(v) for a, v in sorted(leido.items())},
              open(os.path.join(M.RAIZ, "work", "%s_%s.lecturas.json" % (disco, modulo)), "w"))
    # bloques: bytes seguidos con el mismo juego de lectores
    bloques, cur = [], None
    for a in sorted(leido):
        quien = tuple(sorted(leido[a]))
        if cur and a == cur[1] and quien == cur[2]:
            cur[1] = a + 1
        else:
            cur = [a, a + 1, quien]
            bloques.append(cur)
    print("leidos %d bytes desde 0x%04X en %d bloques (numeros %d)" % (
        len(leido), desde, len(bloques), len(numeros)))
    for a, b, q in bloques:
        print("0x%04X 0x%04X %4d  %s" % (a, b, b - a, " ".join("%04X" % x for x in q)))


if __name__ == "__main__":
    main()
