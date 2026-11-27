#!/usr/bin/env python3
"""Las piezas de musica SCC de una imagen: su tabla de musicas (la que lee la peticion,
`ld hl,0xD281 / ld (hl),c / ld hl,TABLA`) va justo delante de las cabeceras, asi que tiene
(primera cabecera - tabla) / 2 entradas; la 0 no se pide (el numero lleva el bit 7 y
0x80 no llega a la tabla con musica). Cada cabecera distinta se ejecuta una vez con el
motor de la propia imagen (tools/musica.py) pidiendo el primer numero 0x80 + n que la usa.

Uso: piezas_scc.py <disco> <modulo> [entrada de peticion, 0x4003]
Saca una linea por cabecera: los numeros que la piden, cuadros, vuelta, volumenes del SCC.
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import motor_musica as M  # noqa: E402
import musica  # noqa: E402


def tabla(img):
    k = img.find(bytes([0x21, 0x81, 0xD2, 0x71, 0x21]))
    t = struct.unpack_from("<H", img, k + 5)[0]
    ptr = [struct.unpack_from("<H", img, t - 0x4000 + 2 * i)[0] for i in range(64)]
    primera = min(p for p in ptr[1:] if 0x4000 <= p < 0xC000)
    n = (primera - t) // 2
    return t, ptr[:n]


def main():
    disco, modulo = sys.argv[1:3]
    c = musica.cfg(disco, modulo)
    c["ram"] = (0xD000, 0xE030)
    if len(sys.argv) > 3:
        c["pide"] = int(sys.argv[3], 0)
    img = open(os.path.join(M.RAIZ, c["rom"]), "rb").read()
    t, ptr = tabla(img)
    print("tabla 0x%04X: %d entradas" % (t, len(ptr)))
    vistas = {}
    for n in range(1, len(ptr)):
        vistas.setdefault(ptr[n], []).append(n)
    for cab, ns in sorted(vistas.items(), key=lambda x: x[1][0]):
        cuadros, vuelta = M.ejecuta(c, img, 0x80 | ns[0], 60 * 240)
        scc = sum(1 for e in cuadros for r, v in e if 0x2AA <= r <= 0x2AE and v & 0x0F)
        print("cabecera 0x%04X  numeros %s  %5d cuadros (%.1f s)  vuelta %s  SCC %d" % (
            cab, " ".join("0x%02X" % (0x80 | n) for n in ns), len(cuadros), len(cuadros) / 60,
            vuelta, scc))


if __name__ == "__main__":
    main()
