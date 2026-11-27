#!/usr/bin/env python3
"""Las lineas D de los datos de una imagen SCC, desde su estructura y lo medido ejecutandola
(work/<disco>_<modulo>.lecturas.json, de tools/lee_datos_scc.py).

Orden de los datos (el mismo en las tres imagenes del Vol. 2):
  tabla de musicas (la de la peticion) -> cabeceras de las musicas -> envolventes (tabla_b2_0..
  tabla_b4, del listado) -> tabla de ondas de la orden 0xF8 -> las ondas (32 bytes) -> datos de
  los efectos del cartucho y partituras de la musica, mezclados -> ceros.
Lo que va detras de las ondas se parte por quien lo lee: las rutinas de los efectos del cartucho
(antes de empieza_musica) o las del motor SCC (desde ahi). Los bytes sin leer se juntan con el
bloque que tienen delante y se cuentan.

Uso: datos_scc.py <disco> <modulo>   (saca las lineas para el .notes por la salida)
"""
import json
import os
import re
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import piezas_scc  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main():
    disco, modulo = sys.argv[1:3]
    img = open(os.path.join(RAIZ, "work", "%s_%s.bin" % (disco, modulo)), "rb").read()
    asm = open(os.path.join(RAIZ, "src", "%s_%s.asm" % (disco, modulo)), encoding="utf-8").read()
    lec = {int(k, 16): v for k, v in json.load(open(os.path.join(
        RAIZ, "work", "%s_%s.lecturas.json" % (disco, modulo)))).items()}
    w = lambda a: struct.unpack_from("<H", img, a - 0x4000)[0]  # noqa: E731
    etq = lambda n: int(re.search(r"^%s:\s*;\s*0x([0-9A-F]{4})" % n, asm, re.M).group(1), 16)  # noqa: E731
    t, ptr = piezas_scc.tabla(img)
    musica0 = img.find(bytes([0x4F, 0x21, 0x81, 0xD2])) + 0x4000    # empieza_musica
    env = etq("tabla_b2_0")
    f8 = int(re.search(r"^orden_F8:.*tabla 0x([0-9A-F]{4})", asm, re.M).group(1), 16)
    ondas = []
    a = f8
    while not ondas or a < min(ondas):
        ondas.append(w(a))
        a += 2
    fin_tabla_ondas, onda0, onda_fin = a, min(ondas), max(ondas) + 32
    ultimo = max(i for i in range(len(img)) if img[i]) + 0x4000 + 1

    def leidos(a, b):
        return sum(1 for x in range(a, b) if x in lec)

    out = []

    def D(a, b, nom, txt):
        out.append("D 0x%04X 0x%04X %s  %s; leidos %d de %d bytes con todas las piezas y efectos "
                   "que pide el juego (tools/lee_datos_scc.py)" % (a, b, nom, txt, leidos(a, b), b - a))
    D(t, t + 2 * len(ptr), "tabla_musicas", "%d punteros, uno por musica (A and 0x7F), a su cabecera; "
      "la entrada 0 no se pide" % len(ptr))
    out.append("F 0x%04X w8" % t)
    D(t + 2 * len(ptr), env, "cabeceras_musicas", "las cabeceras: la peticion (0x42E6 en scc_j0) copia 18 bytes de cada una "
      "(canales, prioridad y una direccion por canal); se solapan y la ultima sigue en las envolventes")
    D(env, f8, "envolventes", "las tablas de envolventes de volumen (tabla_b2_0 a tabla_b4, segun +9 "
      "bits 2-4) y sus pasos")
    D(f8, fin_tabla_ondas, "tabla_ondas", "%d punteros a las ondas (orden 0xF8)" % len(ondas))
    out.append("F 0x%04X w8" % f8)
    D(onda0, onda_fin, "ondas", "las formas de onda del SCC: 32 muestras desde cada puntero (los punteros van de 32 en 32 y alguno se solapa)")
    out.append("F 0x%04X 16" % onda0)
    # detras de las ondas: por quien lo lee
    clase = {}
    for x, quien in lec.items():
        if x >= onda_fin:
            clase[x] = "musica" if any(q >= musica0 for q in quien) else "efectos"
    bloques, cur = [], None
    for x in range(onda_fin, ultimo):
        c = clase.get(x)
        if cur is None or (c is not None and c != cur[2]):
            cur = [x, x + 1, c or "efectos"]
            bloques.append(cur)
        else:
            cur[1] = x + 1
    for a, b, c in bloques:
        if c == "musica":
            D(a, b, "partituras_%04X" % a, "partituras de la musica SCC (las leen las rutinas del motor SCC)")
        else:
            D(a, b, "efectos_%04X" % a, "datos de los efectos del cartucho (los lee su motor de efectos por "
              "el PSG: tabla de sonidos y guiones)")
    out.append("D 0x%04X 0xC000 ceros  a cero hasta el final de la imagen (32 KB del cartucho de sonido)" % ultimo)
    print("\n".join(out))


if __name__ == "__main__":
    main()
