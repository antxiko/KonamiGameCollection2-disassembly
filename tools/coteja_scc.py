#!/usr/bin/env python3
"""Coteja el motor SCC ejecutado aqui (tools/musica.py) con lo que hizo openMSX
(tools/omsx_scc.tcl -> work/omsx/scc.txt): se repite la misma secuencia de cuadros ("F") y
peticiones ("P n" a 0x4003, "Q n" a 0x4009) y arranques de la imagen ("I" tras el primer cuadro) y se comparan, en orden, las escrituras en los
registros del SCC ("W reg valor", reg = desplazamiento desde 0xB800).

Uso: coteja_scc.py <disco> <modulo> [work/omsx/scc.txt]
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import motor_musica  # noqa: E402
import musica  # noqa: E402

RAIZ = os.path.join(AQUI, "..")


def main():
    disco, modulo = sys.argv[1:3]
    log = sys.argv[3] if len(sys.argv) > 3 else os.path.join(RAIZ, "work", "omsx", "scc.txt")
    cfg = musica.cfg(disco, modulo)
    rom = open(os.path.join(RAIZ, cfg["rom"]), "rb").read()
    z = motor_musica.Cartucho(cfg, rom)
    z.sp = cfg.get("sp", 0xF000)
    z.maq.psg[7] = 0xB8
    ellos, mios = [], []
    empezado = False
    ranuras = None
    lineas = [ln.split() for ln in open(log) if ln.strip()]
    from collections import Counter
    # las ranuras del motor: las de sus cuadros; los sucesos con otras son codigo del juego en su
    # RAM en las mismas direcciones (0x4000, 0x4003, 0x4009), no la imagen SCC
    motor = Counter(t[1] for t in lineas if t[0] == "F" and len(t) > 1).most_common(1)
    motor = motor[0][0] if motor else None
    for t in lineas:
        if t[0] != "W" and motor and t[-1] != motor and len(t) > (1 if t[0] in "IF" else 2):
            continue
        if t[0] == "W":
            # solo las hechas con las ranuras del ultimo suceso (I, F, P, Q): las otras son el juego
            # escribiendo en su RAM de 0xB800 mientras la marca de "dentro" seguia puesta
            if empezado and (len(t) < 4 or ranuras is None or t[3] == ranuras):
                ellos.append((int(t[1], 16), int(t[2], 16)))
            continue
        if t[0] in "IF" and len(t) > 1:
            ranuras = t[1]
        elif t[0] in "PQ" and len(t) > 2:
            ranuras = t[2]
        if t[0] == "I" and not empezado and len(t) < 2:
            continue                     # sin ranuras apuntadas: la primera "I" es el salto al juego (su 0x4000, en RAM)
        empezado = True
        z.scc.clear()
        z.sp = cfg.get("sp", 0xF000)
        if t[0] == "I":
            z.corre(0x4000)              # el arranque de la imagen SCC
        elif t[0] == "F":
            z.corre(cfg["frame"])
        else:
            z.a = int(t[1]) & 0xFF
            z.corre(0x4003 if t[0] == "P" else 0x4009)
        mios += [(o - 0x100, v) for o, v in z.scc]
    iguales = 0
    for a, b in zip(ellos, mios):
        if a != b:
            break
        iguales += 1
    print("openMSX %d escrituras, aqui %d; iguales en orden: %d" % (len(ellos), len(mios), iguales))
    if iguales < max(len(ellos), len(mios)):
        print("  primera distinta (n %d): openMSX %s, aqui %s" % (
            iguales, ellos[iguales:iguales + 3], mios[iguales:iguales + 3]))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
