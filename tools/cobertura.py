#!/usr/bin/env python3
"""Por donde pasa el codigo nuevo de un disquete, EJECUTANDOLO: el arranque, el menu (con
teclas pulsadas) y la carga de cada juego con y sin el cartucho SCC.

Sale src/<disco>_<modulo>.ejecutado: cada direccion de cada modulo (colecciones.py,
`modulos`) donde empezo una instruccion. tools/traza.py siembra el trazado con las que el
trazado estatico no alcanza (los saltos por
tabla, `jp (hl)`, y lo que entra por el gancho de interrupcion).

Las imagenes del cartucho de sonido (scc_*): su arranque, cada sonido 0x00-0x3F por las dos
ordenes y 300 cuadros de su motor tras cada uno, sin el juego.

Los ganchos de 0xC800 los llama el juego ya en marcha: aqui no se ejecutan; sus entradas
salen de las llamadas que les hace la imagen del juego (tools/traza.py).

Uso: cobertura.py <disco>
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from colecciones import DISCOS             # noqa: E402
from kgc_run import Kgc, lee_disco, arranca, ParadaZ80   # noqa: E402
import mapa                                # noqa: E402

SRC = os.path.join(AQUI, "..", "src")

# Teclas del menu (tools/../src: el cargador lee el mando con RDPSG 14 y las filas 4 y 8 del
# teclado con SNSMAT, y deja en 0xD508 lo recien pulsado). Fila 8: bit 0 espacio, 5 arriba,
# 6 abajo, 4 izquierda, 7 derecha.
FILA8 = {"espacio": 0xFE, "arriba": 0xDF, "abajo": 0xBF, "izquierda": 0xEF, "derecha": 0x7F}


def _guion(pasos):
    """[(cuadros, tecla o None)]"""
    out = []
    for n, t in pasos:
        out += [t] * n
    return out


GUIONES = {
    "quieto": _guion([(3000, None)]),
    "abajo": _guion([(60, None)] + [(4, "abajo"), (30, None)] * 8),
    "arriba": _guion([(60, None)] + [(4, "arriba"), (30, None)] * 8),
    "lados": _guion([(60, None)] + [(4, "derecha"), (30, None), (4, "izquierda"), (30, None)] * 4),
    "espacio": _guion([(60, None), (4, "espacio"), (400, None)]),
    "abajo_espacio": _guion([(60, None), (4, "abajo"), (30, None), (4, "espacio"), (400, None)]),
}


def ejecuta(nombre):
    c = DISCOS[nombre]
    mods = c["modulos"]
    dsk = lee_disco(nombre)
    por_modulo = {None: set()}       # las imagenes SCC van todas en 0x4000: cada una en el suyo
    actual = [None]
    orig = Kgc._una

    def una(self):
        por_modulo[actual[0]].add(self.pc)
        orig(self)
    Kgc._una = una
    try:
        k = Kgc(dsk)
        arranca(k)
        mapa._menu(dsk)
        for g, teclas in GUIONES.items():
            k = mapa._menu(dsk)
            k.tolera_bios = True
            for t in teclas:
                k.teclas = {8: FILA8[t]} if t else {}
                k.sp = 0xF000
                try:
                    k.corre(0xC171, tope=5_000_000)        # el gancho de interrupcion del menu
                except ParadaZ80 as e:
                    print("  %s: %s" % (g, e))
                    break
        for scc in (0xFF, 0x83):
            for i in range(c["n"]):
                k = mapa._menu(dsk)
                k.mem[0xD540] = i
                k.mem[0xD514] = scc
                k.sp = 0xF000
                k.paradas = set(range(0x4000, 0xA000))
                k.corre(c["tabla"])
        # las imagenes del cartucho de sonido: su arranque (0x4000), cada sonido 0x00-0x3F por
        # las dos ordenes (0x4003 y 0x4009) y 300 cuadros de su motor (0x4006) tras cada uno
        for m, s0, n, org in mods:
            if not m.startswith("scc"):
                continue
            actual[0] = m
            por_modulo[m] = set()
            k = Kgc(dsk)
            k.tolera_bios = True
            k.mem[0x4000:0xC000] = dsk[s0 * 512:(s0 + n) * 512]
            for orden in (0x4003, 0x4009):
                for sonido in range(0x40):
                    k.sp = 0xF000
                    k.corre(0x4000, tope=5_000_000)
                    k.a = sonido
                    k.sp = 0xF000
                    k.corre(orden, tope=5_000_000)
                    for _ in range(300):
                        k.sp = 0xF000
                        k.corre(0x4006, tope=5_000_000)
    finally:
        Kgc._una = orig
    for m, s0, n, org in mods:
        if m.startswith("gancho"):
            continue
        pcs = por_modulo[m] if m.startswith("scc") else por_modulo[None]
        dentro = sorted(p for p in pcs if org <= p < org + n * 512)
        with open(os.path.join(SRC, "%s_%s.ejecutado" % (nombre, m)), "w") as f:
            f.write("# tools/cobertura.py: cada direccion donde empezo una instruccion (no editar a mano)\n")
            for a in dentro:
                f.write("0x%04X\n" % a)
        print("%-10s %5d direcciones" % (m, len(dentro)))


if __name__ == "__main__":
    ejecuta(sys.argv[1])
