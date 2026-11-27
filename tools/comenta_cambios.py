#!/usr/bin/env python3
"""Un comentario "DISCO: ..." en la primera instruccion de cada cambio de verdad de un juego
(work/<disco>_cambios_<n>.json, de tools/clasifica_cambios.py), con lo que habia en el cartucho
en ese sitio, sacado de su listado:
  reubicado  la misma instruccion; cambia la direccion porque lo apuntado se movio
  gancho     la llamada va al gancho del disco (0xC800-0xC9FF) en vez de a la rutina del cartucho
  a_cero     bytes a cero (lo que habia en el cartucho)
  otro       distinto: las instrucciones del cartucho en ese sitio
Si en esa direccion ya habia un comentario heredado, se le pone detras.

Uso: comenta_cambios.py <disco> <n>   (escribe work/<disco>_juego_j<n>.disco.notes)
"""
import glob
import json
import os
import re
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import diferencias  # noqa: E402
import clasifica_cambios as cc  # noqa: E402
from colecciones import DISCOS  # noqa: E402

RAIZ = os.path.join(AQUI, "..")


NUM = re.compile(r"\b0*([0-9a-f]{3,})h\b|\$[+-]\d+|\b[A-Z_][A-Z_0-9]*\b")


def forma(t):
    """La instruccion con los destinos (numeros de 3+ cifras, etiquetas, $+n) tapados."""
    return NUM.sub("N", t.split("  ;")[0].strip())


def recolocado(c, d0, rom, lis):
    """Si el cambio es la misma secuencia de instrucciones que la ROM en ese sitio y solo cambian
    los destinos: la lista "`ROM` -> `disco`" de lo que difiere. Si no, None."""
    import lee_cambios
    a, b = c["disco"]
    dis = [(d, t) for d, t, _ in lis if d0 <= d < b]
    if not dis or not c.get("rom"):
        return None
    rr = c["rom"] + (d0 - a)
    largo = (b - d0) + 16
    if rr < 0x4000 or rr - 0x4000 + largo > len(rom):
        return None
    rs = lee_cambios.dasm(rom[rr - 0x4000:rr - 0x4000 + largo], rr)[:len(dis)]
    if len(rs) < len(dis):
        return None
    out = []
    for (d, t), r in zip(dis, rs):
        r = r.split("  ;")[0].strip()
        if forma(t) != forma(r):
            return None
        if t != r:
            out.append("`%s` -> `%s`" % (r, t))
    return out or None


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    cambios = json.load(open(os.path.join(RAIZ, "work", "%s_cambios_%d.json" % (nombre, i))))
    base = os.path.join(RAIZ, "..", DISCOS[nombre]["desam"][i])
    cl = cc.textos(glob.glob(os.path.join(base, "src", "*.asm"))[0])
    cdirs = sorted(cl)
    import juegos
    rom = juegos.rom(nombre, i)
    rom_d = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    tr = diferencias.empareja(rom, rom_d)[0] if rom_d != rom else None
    ganchos = {}
    gn = os.path.join(RAIZ, "src", "%s_gancho_j%d.notes" % (nombre, i))
    if os.path.exists(gn):
        for ln in open(gn, encoding="utf-8"):
            m = re.match(r"^L 0x([0-9A-F]{4}) (\S+)", ln)
            if m:
                ganchos[int(m.group(1), 16)] = m.group(2)
    notas = open(os.path.join(RAIZ, "src", "%s_juego_j%d.notes" % (nombre, i)), encoding="utf-8").read()
    previo = {int(m.group(1), 16): m.group(2) for m in re.finditer(r"^C 0x([0-9A-F]{4}) (.*)$", notas, re.M)}
    import bisect
    out = []
    # las filas de datos del listado (`defb ... ; 4000  texto`): un cambio en datos va en su fila
    filas = sorted(int(m.group(1), 16) for m in re.finditer(
        r"^\tdef[bw] .*?; ([0-9a-f]{4})\b", open(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)),
                                                 encoding="utf-8").read(), re.M))
    hechas = set()
    import lee_cambios
    lis = lee_cambios.listado(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)))
    for c in cambios:
        if c["clase"] == "cabecera":
            continue
        if not c["instr"]:
            k = bisect.bisect_right(filas, c["disco"][0]) - 1
            if k < 0:
                continue
            f0 = filas[k]
            if f0 in previo and previo[f0].startswith("DISCO") or f0 in hechas:
                continue
            hechas.add(f0)
            donde = c["dentro"].split(" (")[0]
            out.append("C 0x%04X DISCO: datos distintos del cartucho%s (desde 0x%04X, %d bytes)" % (
                f0, " (%s)" % donde if donde else "", c["disco"][0], c["disco"][1] - c["disco"][0]))
            continue
        d0 = c["instr"][0][0]
        r = c.get("rom") if c.get("en_sitio") else None
        rd = None
        if r:
            rd = r + (d0 - c["disco"][0])
            if tr is not None:
                o = rd - 0x4000
                rd = rd + tr[o] if 0 <= o < len(tr) and tr[o] is not None else None
        cart = []
        if rd:
            k = bisect.bisect_left(cdirs, rd)
            cart = [cl[x] for x in cdirs[k:k + 3]]
        donde = c["dentro"].split(" (")[0]
        if c["clase"] == "reubicado":
            t = "DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)"
        elif c["clase"] == "direccion":
            t = "DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)"
        elif c["clase"] == "gancho":
            w = re.search(r"0c([89a-f][0-9a-f]{2})h", c["instr"][0][1])
            g = ganchos.get(int("C" + w.group(1), 16)) if w else None
            t = "DISCO: al gancho%s en vez de %s" % (" (%s)" % g if g else "", "`%s`" % cart[0] if cart else "el cartucho")
        elif c["clase"] == "a_cero":
            t = "DISCO: a cero%s" % (" (en el cartucho, `%s`)" % " / ".join(cart[:2]) if cart else "")
        else:
            igual = recolocado(c, d0, rom, lis) if c.get("en_sitio") else None
            if igual:
                t = "DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): %s" % "; ".join(igual)
            elif c.get("en_sitio"):
                t = "DISCO: cambia%s%s" % (" en %s" % donde if donde else "",
                                           "; en el cartucho, `%s`" % " / ".join(cart) if cart else "")
            else:
                t = "DISCO: %d bytes distintos del cartucho, con bytes de mas o de menos%s" % (
                    c["disco"][1] - c["disco"][0], " (tras %s)" % donde if donde else "")
        if d0 in previo and previo[d0].startswith("DISCO"):
            continue                           # ya explicado a mano
        if d0 in previo:
            t += " | " + previo[d0]
        out.append("C 0x%04X %s" % (d0, t))
    p = os.path.join(RAIZ, "work", "%s_juego_j%d.disco.notes" % (nombre, i))
    open(p, "w", encoding="utf-8").write("# --- DISCO: cada cambio de verdad (tools/comenta_cambios.py) ---\n" + "\n".join(out) + "\n")
    print("%d comentarios -> %s" % (len(out), p))


if __name__ == "__main__":
    main()
