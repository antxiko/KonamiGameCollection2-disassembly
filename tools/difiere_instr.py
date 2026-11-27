#!/usr/bin/env python3
"""Las diferencias de un juego con su cartucho INSTRUCCION A INSTRUCCION: el listado del disco
contra el del cartucho (difflib sobre los textos). Para que una instruccion solo reubicada se lea
igual, en el texto del cartucho cada direccion de la ROM (numero o etiqueta L_XXXX) se cambia por
la que le toca en el disco (mapa byte a byte de tools/diferencias.py) y cada etiqueta con nombre se
deja tal cual (el listado del disco hereda los nombres del cartucho).

Saca work/<disco>_instr_<n>.json: [{tipo, disco: [(dir, texto)], cartucho: [(dir, texto)]}] con
tipo "cambia" (replace), "nuevo" (solo en el disco) o "quitado" (solo en el cartucho; va con la
instruccion del disco que lo sigue).

Uso: difiere_instr.py <disco> <n>
"""
import difflib
import glob
import json
import os
import re
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import diferencias  # noqa: E402
from colecciones import DISCOS  # noqa: E402

RAIZ = os.path.join(AQUI, "..")
LIN = re.compile(r"^\t(\S.*?)\s*;([0-9a-f]{4})")
ETQ = re.compile(r"^([A-Za-z_][A-Za-z_0-9]*):")


def lee(asm):
    """[(dir, texto)] de las instrucciones (sin datos) y {etiqueta: dir}, {dir: etiqueta}."""
    ins, etq, pend = [], {}, []
    for ln in open(asm, encoding="utf-8"):
        m = ETQ.match(ln)
        if m:
            pend.append(m.group(1))
            continue
        m = LIN.match(ln.rstrip("\n"))
        if m:
            a = int(m.group(2), 16)
            for e in pend:
                etq[e] = a
            pend = []
            t = re.sub(r"\s+", " ", m.group(1)).strip()
            if not t.startswith(("defb", "defw", "db ", "dw ", "defs")):
                ins.append((a, t))
    return ins, etq, {v: k for k, v in etq.items()}


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    base = os.path.join(RAIZ, "..", DISCOS[nombre]["desam"][i])
    cins, cetq, _ = lee(glob.glob(os.path.join(base, "src", "*.asm"))[0])
    dins, detq, dnom = lee(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)))
    lleva = diferencias.mapa_bytes(nombre, i)

    def norm_c(t):
        def num(m):
            v = int(m.group(1), 16)
            w = lleva(v) if 0x4000 <= v < 0xC000 else None
            return "0%04xh" % w if w is not None else m.group(0)
        t = re.sub(r"\b0?([0-9a-f]{4})h\b", num, t)

        def etq(m):
            # toda etiqueta del cartucho, por la direccion del disco que le toca
            a = cetq[m.group(0)]
            w = lleva(a) if 0x4000 <= a < 0xC000 else a
            return "0%04xh" % w if w is not None else m.group(0)
        return re.sub(r"\b[A-Za-z_][A-Za-z_0-9]*\b", lambda m: etq(m) if m.group(0) in cetq else m.group(0), t)

    def norm_d(t):
        # en el disco, toda etiqueta por su direccion; los numeros, tal cual
        return re.sub(r"\b[A-Za-z_][A-Za-z_0-9]*\b",
                      lambda m: "0%04xh" % detq[m.group(0)] if m.group(0) in detq else m.group(0), t)

    def num4(t):
        # el mismo formato para los numeros de 4 cifras de los dos lados (z80dasm pone o no el 0)
        return re.sub(r"\b0?([0-9a-f]{4})h\b", lambda m: "0%sh" % m.group(1), t)

    ct = [num4(norm_c(t)) for _, t in cins]
    dt = [num4(norm_d(t)) for _, t in dins]
    sm = difflib.SequenceMatcher(None, ct, dt, autojunk=False)
    out = []
    for op, a1, a2, b1, b2 in sm.get_opcodes():
        if op == "equal":
            continue
        tipo = {"replace": "cambia", "insert": "nuevo", "delete": "quitado"}[op]
        d = dins[b1:b2] if b2 > b1 else dins[b1:b1 + 1]
        out.append(dict(tipo=tipo, disco=d, cartucho=cins[a1:a2]))
    json.dump(out, open(os.path.join(RAIZ, "work", "%s_instr_%d.json" % (nombre, i)), "w"), indent=0)
    from collections import Counter
    n = Counter(x["tipo"] for x in out)
    print("%s %d: %d instrucciones del cartucho, %d del disco; tramos %s; instrucciones del disco "
          "cambiadas o nuevas %d" % (nombre, i, len(cins), len(dins), dict(n),
                                     sum(len(x["disco"]) for x in out if x["tipo"] != "quitado")))


if __name__ == "__main__":
    main()
