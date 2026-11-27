#!/usr/bin/env python3
"""Las notas del cartucho para la imagen de un juego del disco: los comentarios y etiquetas
(C, L) con tools/hereda_notas.py (instruccion a instruccion), y los bloques y rangos de datos
(B, D, F) por el mapa byte a byte de tools/diferencias.py: un rango D pasa si su primer y su
ultimo byte casan con el mismo desplazamiento (el rango entero va junto).

Uso: hereda_juego.py <disco> <n>   (escribe work/<disco>_juego_j<n>.hereda.notes)
"""
import glob
import os
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import diferencias  # noqa: E402
from colecciones import DISCOS  # noqa: E402

RAIZ = os.path.join(AQUI, "..")


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    m = "juego_j%d" % i
    base = os.path.join(RAIZ, "..", DISCOS[nombre]["desam"][i])
    sasm = glob.glob(os.path.join(base, "src", "*.asm"))[0]
    snotes = glob.glob(os.path.join(base, "src", "*.notes"))[0]
    dasm = os.path.join(RAIZ, "src", "%s_%s.asm" % (nombre, m))
    dnotes = os.path.join(RAIZ, "src", "%s_%s.notes" % (nombre, m))
    tmp = os.path.join(RAIZ, "work", "%s_%s.cl.notes" % (nombre, m))
    r = subprocess.run([sys.executable, os.path.join(AQUI, "hereda_notas.py"), dasm, dnotes, tmp,
                        "%s:%s:CART" % (sasm, snotes)], capture_output=True, text=True)
    print(r.stdout.strip())
    cl = [ln for ln in open(tmp, encoding="utf-8").read().splitlines() if ln[:2] in ("C ", "L ", "# ")]
    lleva = diferencias.mapa_bytes(nombre, i)
    import juegos
    img = juegos.imagen(nombre, i)[0]

    def numeros(t):
        """las direcciones de la ROM del texto, llevadas al disco; las que no casan, marcadas"""
        def f(mo):
            v = int(mo.group(1), 16)
            if not 0x4000 <= v < 0xC000:
                return mo.group(0)
            w = lleva(v)
            return "0x%04X" % w if w is not None else "0x%04X del cartucho" % v
        return re.sub(r"0x([0-9A-Fa-f]{4})\b", f, t)
    bdf, n_d, n_b = [], 0, 0
    for ln in open(snotes, encoding="utf-8"):
        mo = re.match(r"^D 0x([0-9A-Fa-f]{4}) 0x([0-9A-Fa-f]{4}) (.*)$", ln.rstrip("\n"))
        if mo:
            a, b = int(mo.group(1), 16), int(mo.group(2), 16)
            x, y = lleva(a), lleva(b - 1)
            if x is not None and y is not None and y - x == b - 1 - a:
                bdf.append("D 0x%04X 0x%04X %s" % (x, y + 1, numeros(mo.group(3))))
                n_d += 1
            elif lleva(a - 3) is not None and img[lleva(a - 3) - 0x4000] == 0xCD:
                # una tabla pegada tras un `call` (la de una despachadora): sus punteros cambian al
                # reubicarse y no casan, pero va detras del mismo `call`, con el mismo largo
                x = lleva(a - 3) + 3
                bdf.append("D 0x%04X 0x%04X %s" % (x, x + b - a, numeros(mo.group(3))))
                n_d += 1
            continue
        mo = re.match(r"^([BF]) 0x([0-9A-Fa-f]{4}) (.*)$", ln.rstrip("\n"))
        if mo:
            x = lleva(int(mo.group(2), 16))
            if x is not None:
                bdf.append("%s 0x%04X %s" % (mo.group(1), x, numeros(mo.group(3)) if mo.group(1) == "B" else mo.group(3)))
                n_b += 1
    # segundo paso: los C y L del cartucho que la herencia por instrucciones no trajo (numeros sin
    # pareja), por el mapa byte a byte: solo si los 4 bytes desde ahi casan con el mismo desplazamiento
    ya = {int(x.split()[1], 16) for x in cl if x[:2] in ("C ", "L ")}
    nombres = {x.split()[2] for x in cl if x.startswith("L ")}
    extra = 0
    for ln in open(snotes, encoding="utf-8"):
        mo = re.match(r"^([CL]) 0x([0-9A-Fa-f]{4}) (.*)$", ln.rstrip("\n"))
        if not mo:
            continue
        a = int(mo.group(2), 16)
        x = lleva(a)
        if x is None or x in ya or any(lleva(a + k) != x + k for k in range(1, 4)):
            continue
        t = numeros(mo.group(3))
        if mo.group(1) == "L":
            nm = t.split()[0]
            if nm in nombres:
                continue
            nombres.add(nm)
        cl.append("%s 0x%04X %s" % (mo.group(1), x, t))
        ya.add(x)
        extra += 1
    print("por el mapa de bytes: %d mas" % extra)
    out = os.path.join(RAIZ, "work", "%s_%s.hereda.notes" % (nombre, m))
    open(out, "w", encoding="utf-8").write("\n".join(cl + ["# --- bloques y datos del cartucho, por el mapa byte a byte ---"] + bdf) + "\n")
    print("D %d, B/F %d -> %s" % (n_d, n_b, out))


if __name__ == "__main__":
    main()
