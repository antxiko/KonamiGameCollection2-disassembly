#!/usr/bin/env python3
"""El mapa de sectores de cada disquete, sacado EJECUTANDO el disco (tools/kgc_run.py).

Cada sector con datos tiene dueno:
  arranque        el sector 0
  menu            lo que leen el arranque y el cargador antes del bucle (0xC100, 0xA000...)
  jN              lo que lee el cargador al elegir el juego N (sin cartucho SCC con RAM)
  jN+scc          lo mismo con el cartucho SCC con RAM (0xD514 = una ranura)
  jN+juego        lo que lee el juego ya en marcha (colecciones.extra)
  resto           sectores que nada lee (colecciones.restos, con lo que son)
Un sector con datos y sin dueno sale como '?'.

Uso:
    mapa.py [disco...]          tramos y dueno; al final, los '?'
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from kgc_run import Kgc, arranca, lee_disco, SECTOR    # noqa: E402
from colecciones import DISCOS                          # noqa: E402

N_SECTORES = 1440


def _menu(dsk):
    k = Kgc(dsk)
    arranca(k)
    bucle = bytes(k.mem[0xC100:0xD000]).find(b"\x18\xfe") + 0xC100   # el `jr $` del cargador
    k.sp = 0xF000
    k.paradas = {bucle}
    k.corre(0xC100)
    k.paradas = set()
    return k


def lecturas(nombre):
    """[(dueno, sector, cuantos, destino)] de todo lo que lee el disco."""
    c = DISCOS[nombre]
    dsk = lee_disco(nombre)
    out = []
    k = _menu(dsk)
    out += [("menu", s, n, d) for s, n, d in k.lecturas]
    for scc, sufijo in ((0xFF, ""), (0x83, "+scc")):
        for i in range(c["n"]):
            k = _menu(dsk)
            k.lecturas = []
            k.mem[0xD540] = i
            k.mem[0xD514] = scc
            k.sp = 0xF000
            k.paradas = set(range(0x4000, 0xA000))      # el salto al juego
            k.corre(c["tabla"])
            out += [("j%d%s" % (i, sufijo), s, n, d) for s, n, d in k.lecturas]
            ex = c.get("extra", {}).get(i)
            if ex and not sufijo:
                base = bytes(k.mem)
                for fase in ex["fases"]:
                    for r in ex["rutinas"]:
                        j = Kgc(dsk)
                        j.mem[:] = base
                        j.mem[ex["espera"]] = 0xC9               # la espera al cuadro: fuera
                        j.mem[ex["fase"]] = fase
                        j.sp = 0xF000
                        j.corre(r)
                        out += [("j%d+juego" % i, s, n, d) for s, n, d in j.lecturas]
    return out


def mapa(nombre):
    """Lista de N_SECTORES duenos (conjuntos de texto); vacio = sin datos."""
    dsk = lee_disco(nombre)
    duenos = [set() for _ in range(N_SECTORES)]
    duenos[0].add("arranque")
    for d, s, n, _ in lecturas(nombre):
        for x in range(s, min(s + n, N_SECTORES)):
            duenos[x].add(d)
    for (a, b), _ in DISCOS[nombre]["restos"].items():
        for x in range(a, b + 1):
            if not duenos[x]:
                duenos[x].add("resto")
    for x in range(N_SECTORES):
        if not duenos[x] and con_datos(dsk, x):
            duenos[x].add("?")
    return duenos


def con_datos(dsk, s):
    return any(b not in (0x00, 0xE5) for b in dsk[s * SECTOR:(s + 1) * SECTOR])


def tramos(duenos):
    out = []
    for s, d in enumerate(duenos):
        k = "+".join(sorted(d))
        if out and out[-1][2] == k and out[-1][1] == s - 1:
            out[-1][1] = s
        else:
            out.append([s, s, k])
    return [t for t in out if t[2]]


if __name__ == "__main__":
    for nombre in sys.argv[1:] or list(DISCOS):
        print("==", nombre, "-", DISCOS[nombre]["titulo"])
        m = mapa(nombre)
        for a, b, k in tramos(m):
            print("  0x%03X-0x%03X  %4d  %s" % (a, b, b - a + 1, k))
        print("  sin dueno:", sum("?" in d for d in m))
