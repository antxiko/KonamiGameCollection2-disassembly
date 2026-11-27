#!/usr/bin/env python3
"""Los cambios de verdad de un juego, con el listado delante: un cambio cuyas instrucciones
del disco se leen IGUAL que las del listado del cartucho en el mismo sitio (mismo mnemonico y
operandos, con las etiquetas por su nombre, que el listado del disco hereda del cartucho) es
solo una direccion reubicada; los demas quedan para explicarlos a mano.

Uso: clasifica_cambios.py <disco> <n>   (escribe work/<disco>_cambios_<n>.json)
"""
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


def textos(asm):
    out = {}
    for ln in open(asm, encoding="utf-8"):
        m = LIN.match(ln.rstrip("\n"))
        if m:
            out[int(m.group(2), 16)] = re.sub(r"\s+", " ", m.group(1)).strip()
    return out


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    dl = textos(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)))
    base = os.path.join(RAIZ, "..", DISCOS[nombre]["desam"][i])
    cl = textos(glob.glob(os.path.join(base, "src", "*.asm"))[0])
    import juegos
    rom = juegos.rom(nombre, i)
    rom_d = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    tr = diferencias.empareja(rom_d, rom)[0] if rom_d != rom else None
    inv_tr = {}
    if tr:
        for o, d in enumerate(tr):
            if d is not None:
                inv_tr[o + d] = o
    x = json.load(open(os.path.join(RAIZ, "work", "%s_dif_%d.json" % (nombre, i))))
    img = juegos.imagen(nombre, i)[0]
    dimg, _ = diferencias.empareja(rom, img)
    pos = {}                                     # posicion en la imagen -> desplazamiento
    for o, d in enumerate(dimg):
        if d is not None:
            pos[o + d] = d
    lleva = diferencias.mapa_bytes(nombre, i)    # direccion del listado del cartucho -> disco

    def en_sitio(a, b):
        """el desplazamiento del byte casado de antes y el de despues son el mismo: el cambio
        esta en su sitio y la ROM de enfrente es [a - d, b - d)"""
        p, q = a - 0x4000 - 1, b - 0x4000
        while p >= 0 and p not in pos:
            p -= 1
        while q < len(img) and q not in pos:
            q += 1
        if p < 0 or q >= len(img) or pos[p] != pos[q]:
            return None
        return pos[p]

    def igual_llevando(tc, td):
        """el texto del cartucho, con sus direcciones llevadas al disco, es el del disco"""
        def f(m):
            v = int(m.group(1), 16)
            w = lleva(v) if 0x4000 <= v < 0xC000 else v
            return "0%04xh" % w if w is not None else m.group(0)
        return re.sub(r"\b0?([0-9a-f]{4})h\b", f, tc) == td
    dirs = sorted(dl)
    todas_lineas = sorted(set(dirs) | {int(m.group(1), 16) for m in re.finditer(
        r"^\tdef[bw] .*?; ([0-9a-f]{4})\b",
        open(os.path.join(RAIZ, "src", "%s_juego_j%d.asm" % (nombre, i)), encoding="utf-8").read(), re.M)})
    fin_de = {x: y for x, y in zip(todas_lineas, todas_lineas[1:])}
    import bisect
    import subprocess
    z80dasm = (glob.glob("C:/Users/Antxiko/AppData/Local/Programs/pasmo/z80dasm*") or ["z80dasm"])[0]

    def dz(datos, org):
        tmp = os.path.join(RAIZ, "work", "_clasifica.bin")
        open(tmp, "wb").write(datos)
        r = subprocess.run([z80dasm, "-a", "-g", hex(org), tmp], capture_output=True, text=True).stdout
        return [re.sub(r"\s+", " ", ln.split(";")[0].strip()) for ln in r.splitlines()
                if ";" in ln and not ln.startswith(";") and ln.strip()]

    def lleva_base(v):
        """direccion de la ROM base -> imagen del disco, por el byte casado (o un vecino)"""
        for k in (0, -1, 1, -2, 2):
            o = v - 0x4000 + k
            if 0 <= o < len(dimg) and dimg[o] is not None:
                return v + dimg[o]
        return None

    def reubicado_en_la_rom(a, b, r):
        """los mismos bytes desensamblados en los dos lados (disco desde a, ROM base desde r, con
        dos bytes de margen): las instrucciones iguales salvo los numeros de 16 bits, y cada numero
        de la ROM, llevado al disco, el del disco"""
        k = bisect.bisect_right(dirs, a) - 1          # desde la instruccion que contiene a
        s0 = dirs[k] if k >= 0 and a - dirs[k] < 4 else a
        a, r = s0, r - (a - s0)
        d = dz(img[a - 0x4000:b - 0x4000 + 2], a)
        j = dz(rom[r - 0x4000:r - 0x4000 + (b - a) + 2], r)
        if not d or len(d) != len(j):
            return False
        for x, y in zip(d, j):
            if re.sub(r"0[0-9a-f]{4}h", "N", x) != re.sub(r"0[0-9a-f]{4}h", "N", y):
                return False
        todas = True
        for x, y in zip(d, j):
            for nx, ny in zip(re.findall(r"0([0-9a-f]{4})h", x), re.findall(r"0([0-9a-f]{4})h", y)):
                vx, vy = int(nx, 16), int(ny, 16)
                if vx != vy and lleva_base(vy) != vx:
                    todas = False
        # True: los numeros llevados dan los del disco; "direccion": la misma instruccion con otra
        # direccion que no se puede llevar (lo apuntado tambien cambio)
        return True if todas else "direccion"
    out = []
    for c in x["cambios"]:
        a, b = c["disco"]
        k = bisect.bisect_right(dirs, a) - 1
        # solo las instrucciones que tocan [a, b): la de antes cuenta si acaba despues de a
        # (su largo, hasta la siguiente linea del listado, de codigo o de datos)
        ins = [d for d in dirs[max(k, 0):] if d < b and (d >= a or fin_de.get(d, d + 1) > a)]
        d_sitio = en_sitio(a, b)
        r = (a - d_sitio) if d_sitio is not None else None
        clase = c["clase"]
        r0 = r if r is not None else c.get("rom")   # en su sitio, o por el byte casado de antes
        if clase == "otro" and r0 and ins:
            igual = True
            for d in ins:
                rr = r0 + (d - a)                 # el mismo sitio en la ROM base
                if tr is not None:
                    rr = inv_tr.get(rr - 0x4000)
                    rr = None if rr is None else rr + 0x4000
                t = cl.get(rr) if rr else None
                if t is None or (t != dl[d] and not igual_llevando(t, dl[d])):
                    igual = False
                    break
            if igual:
                clase = "reubicado"
        if clase == "otro" and c.get("rom"):
            v = reubicado_en_la_rom(c["disco"][0], c["disco"][1], c["rom"])
            if v:
                clase = "reubicado" if v is True else "direccion"
        out.append(dict(c, clase=clase, instr=[(d, dl[d]) for d in ins], en_sitio=d_sitio is not None,
                        rom=r))
    json.dump(out, open(os.path.join(RAIZ, "work", "%s_cambios_%d.json" % (nombre, i)), "w"), indent=0)
    from collections import Counter
    n = Counter()
    for c in out:
        n[c["clase"]] += c["disco"][1] - c["disco"][0]
    print("%s %d: %s" % (nombre, i, dict(n)))


if __name__ == "__main__":
    main()
