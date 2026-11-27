#!/usr/bin/env python3
"""Las diferencias de cada juego del disco con su cartucho, separadas en tres clases:

  - movido: los tramos iguales (difflib) van en otro sitio (otro desplazamiento disco - ROM);
  - reubicado: una direccion de 16 bits que cambia SOLO porque lo que apunta se movio: el valor
    de la ROM, llevado por el mapa ROM -> disco de los tramos iguales, da el del disco;
  - cambio: lo demas, lo que Konami cambio de verdad (se lista con los bytes de los dos lados).

La imagen del juego es la que deja el cargador EJECUTANDOSE (tools/juegos.py: imagen()).

Uso: diferencias.py <disco> <n>        resumen y los cambios de verdad
     diferencias.py <disco> <n> json   lo mismo en JSON (work/<disco>_dif_<n>.json)
"""
import json
import os
import struct
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import juegos  # noqa: E402

ORG = 0x4000


def empareja(rom, img, k=8):
    """delta[o] = posicion en la imagen - o para cada byte o de la ROM que esta en la imagen,
    buscando cada tramo en CUALQUIER sitio (los bloques movidos tambien casan): semillas de k
    bytes alargadas hacia delante; entre varias, la mas larga y, a igualdad, el desplazamiento
    del tramo anterior."""
    idx = {}
    for p in range(len(img) - k + 1):
        idx.setdefault(img[p:p + k], []).append(p)
    delta = [None] * len(rom)
    usado = bytearray(len(img))
    o, prev = 0, 0
    while o <= len(rom) - k:
        mejor = None
        for p in idx.get(rom[o:o + k], ()):
            if usado[p]:
                continue
            n = k
            while o + n < len(rom) and p + n < len(img) and rom[o + n] == img[p + n] and not usado[p + n]:
                n += 1
            clave = (n, (p - o) == prev)
            if mejor is None or clave > mejor[0]:
                mejor = (clave, p, n)
        if mejor is None:
            o += 1
            continue
        _, p, n = mejor
        for x in range(n):
            delta[o + x] = p - o
            usado[p + x] = 1
        prev = p - o
        o += n
    return delta, usado


def notas_del_cartucho(nombre, i, rom):
    """donde(dir. de la ROM base) -> texto de las notas del desensamblado del cartucho que la
    contienen: el bloque de datos D, o la ultima rutina L antes de ella."""
    import glob
    import re
    from colecciones import DISCOS
    d = DISCOS[nombre].get("desam")
    if not d or not d[i]:
        return lambda a: ""
    base = os.path.join(AQUI, "..", "..", d[i])
    notas = glob.glob(os.path.join(base, "src", "*.notes"))[0]
    rom_d = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    trad = None
    if rom_d != rom:
        trad, _ = empareja(rom, rom_d)
    ds, ls = [], []
    for ln in open(notas, encoding="utf-8"):
        m = re.match(r"^D 0x([0-9A-Fa-f]{4}) 0x([0-9A-Fa-f]{4}) (\S+)", ln)
        if m:
            ds.append((int(m.group(1), 16), int(m.group(2), 16), m.group(3)))
        m = re.match(r"^L 0x([0-9A-Fa-f]{4}) (\S+)", ln)
        if m:
            ls.append((int(m.group(1), 16), m.group(2)))
    ls.sort()

    def donde(a):
        if trad is not None:
            o = a - ORG
            if not 0 <= o < len(trad) or trad[o] is None:
                return ""
            a = a + trad[o]
        for x, y, n in ds:
            if x <= a < y:
                return "datos %s (0x%04X)" % (n, a)
        prev = [n for x, n in ls if x <= a]
        return "%s (0x%04X)" % (prev[-1], a) if prev else ""
    return donde


def semillas_del_cartucho(nombre, i):
    """Las instrucciones del listado del cartucho (su desensamblado en la serie) llevadas a la
    imagen del disco: solo las que casan enteras (todos sus bytes en un tramo igual)."""
    import glob
    import re
    from colecciones import DISCOS
    base = os.path.join(AQUI, "..", "..", DISCOS[nombre]["desam"][i])
    asm = glob.glob(os.path.join(base, "src", "*.asm"))
    rom_d = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    rom = juegos.rom(nombre, i)
    img = juegos.imagen(nombre, i)[0]
    d_img, _ = empareja(rom, img)
    d_tr = empareja(rom_d, rom)[0] if rom_d != rom else None
    ins = re.compile(r"^	([a-z]+)[^;]*;([0-9a-f]{4})")
    out = set()
    lineas = [ln for f in asm for ln in open(f, encoding="utf-8")]
    todas = sorted(int(m.group(2), 16) for ln in lineas for m in [ins.match(ln)]
                   if m and m.group(1) not in ("db", "dw", "defb", "defw", "defs"))
    # solo las etiquetas (los puntos de entrada y destinos de salto del listado del cartucho)
    dirs, pend = [], False
    for ln in lineas:
        if re.match(r"^[A-Za-z_][A-Za-z_0-9]*:", ln) and not ln.startswith("DATA_"):
            pend = True
            continue
        m = ins.match(ln)
        if m and pend and m.group(1) not in ("db", "dw", "defb", "defw", "defs"):
            dirs.append(int(m.group(2), 16))
        if m:
            pend = False
    import bisect
    for a in dirs:
        k = bisect.bisect_left(todas, a)
        fin = todas[k + 1] if k + 1 < len(todas) and todas[k + 1] - a <= 4 else a + 1
        o = a - ORG
        if d_tr is not None:
            if not 0 <= o < len(d_tr) or d_tr[o] is None:
                continue
            o += d_tr[o]
        if not 0 <= o < len(d_img) or d_img[o] is None:
            continue
        if all(0 <= o + x < len(d_img) and d_img[o + x] == d_img[o] for x in range(fin - a)):
            out.add(o + d_img[o] + ORG)
    return out


def trazado_del_cartucho(nombre, i):
    """El trazado del cartucho (work/*.trace.json de su desensamblado) llevado al disco por el mapa
    byte a byte: (semillas: el principio de cada bloque de codigo y cada entrada, los que casan;
    datos: los rangos del disco que en el cartucho son datos, para el .nocode)."""
    import glob
    import json as js
    from colecciones import DISCOS
    base = os.path.join(AQUI, "..", "..", DISCOS[nombre]["desam"][i])
    tr = js.load(open(glob.glob(os.path.join(base, "work", "*.trace.json"))[0]))
    lleva = mapa_bytes(nombre, i)
    semillas, datos = set(), []
    for k, a, b in tr["blocks"]:
        if k == "c":
            x = lleva(a)
            if x is not None:
                semillas.add(x)
        else:
            run = None
            for o in range(a, b):
                x = lleva(o)
                if x is not None and run and x == run[1]:
                    run[1] = x + 1
                elif x is not None:
                    run = [x, x + 1]
                    datos.append(run)
                else:
                    run = None
    for e in tr.get("entries", []):
        x = lleva(e)
        if x is not None:
            semillas.add(x)
    return semillas, [tuple(r) for r in datos]


def mapa_bytes(nombre, i):
    """direccion del listado del cartucho -> direccion en la imagen del disco, byte a byte
    (None si ese byte no casa)."""
    import glob
    from colecciones import DISCOS
    base = os.path.join(AQUI, "..", "..", DISCOS[nombre]["desam"][i])
    rom_d = open(glob.glob(os.path.join(base, "*.rom"))[0], "rb").read()
    rom = juegos.rom(nombre, i)
    img = juegos.imagen(nombre, i)[0]
    d_img, _ = empareja(rom, img)
    d_tr = empareja(rom_d, rom)[0] if rom_d != rom else None

    def lleva(a):
        o = a - ORG
        if d_tr is not None:
            if not 0 <= o < len(d_tr) or d_tr[o] is None:
                return None
            o += d_tr[o]
        if not 0 <= o < len(d_img) or d_img[o] is None:
            return None
        return o + d_img[o] + ORG
    return lleva


def analiza(nombre, i):
    img = juegos.imagen(nombre, i)[0]
    rom = juegos.rom(nombre, i)
    # el relleno del final de la ROM (0xFF) y lo que le toca en el disco (0): fuera del cotejo
    fin = len(rom)
    while fin and rom[fin - 1] == 0xFF:
        fin -= 1
    relleno = len(rom) - fin if len(rom) - fin >= 64 else 0
    fin_img = len(img)
    while fin_img and img[fin_img - 1] == 0:
        fin_img -= 1
    if relleno:
        rom = rom[:len(rom) - relleno]
        img = img[:max(fin_img, 1)]
    delta, usado = empareja(rom, img)

    def lleva(v):
        o = v - ORG
        if 0 <= o < len(rom):
            for d in (0, -1, 1, -2, 2):         # el byte apuntado o uno vecino casado
                if 0 <= o + d < len(rom) and delta[o + d] is not None:
                    return v + delta[o + d]
        return None

    from collections import Counter
    cuenta = Counter(d for d in delta if d is not None)
    comun = cuenta.most_common(1)[0][0]
    # tramos movidos: corridas con un desplazamiento distinto del comun
    movidos, o = [], 0
    while o < len(rom):
        d = delta[o]
        q = o
        while q < len(rom) and delta[q] == d:
            q += 1
        if d is not None and d != comun and q - o >= 16:
            movidos.append((o + ORG, o + d + ORG, q - o))
        o = q
    # bytes de la ROM sin casar: palabras reubicadas (con el desplazamiento del vecino de antes)
    reub = 0
    o = 0
    while o < len(rom):
        if delta[o] is not None:
            o += 1
            continue
        d = next((delta[x] for x in range(o - 1, -1, -1) if delta[x] is not None), 0)
        hecho = False
        for p in (o - 1, o):
            if p < 0 or p + 2 > len(rom) or not 0 <= p + d <= len(img) - 2:
                continue
            vr = struct.unpack_from("<H", rom, p)[0]
            vd = struct.unpack_from("<H", img, p + d)[0]
            if vr != vd and lleva(vr) == vd:
                reub += 1
                for x in (p, p + 1):
                    if delta[x] is None:
                        delta[x] = d
                    usado[x + d] = 1
                hecho = True
                break
        o += 1 if not hecho else 0
        if hecho:
            o = p + 2
    # cambios de verdad: bytes de la imagen que no salen de la ROM
    al_gancho = 0
    cambios, p = [], 0
    while p < len(img):
        if usado[p]:
            p += 1
            continue
        q = p
        while q < len(img) and (not usado[q] or (q + 3 < len(img) and not all(usado[q:q + 4]))):
            q += 1
        cambios.append((p + ORG, q + ORG))
        p = q

    def clase(a, b):
        t = img[a - ORG:b - ORG]
        if a == ORG and b - a <= 3 and rom[:2] == b"AB":
            return "cabecera"
        ws = [struct.unpack_from("<H", img, x - ORG)[0] for x in range(max(ORG, a - 1), min(b, ORG + len(img) - 1))]
        if any(0xC800 <= w < 0xCA00 for w in ws) and b - a <= 4:
            return "gancho"
        if all(v == 0 for v in t):
            return "a_cero"
        return "otro"
    donde = notas_del_cartucho(nombre, i, juegos.rom(nombre, i))

    def en_rom(a):
        """la direccion de la ROM que corresponde a la del disco a: por el byte casado de antes"""
        p = a - ORG
        for x in range(p - 1, -1, -1):
            if usado[x]:
                o = next((o for o in range(len(delta)) if delta[o] is not None and o + delta[o] == x), None)
                return None if o is None else o + (p - x) + ORG
        return None
    inv = {}
    for o, d in enumerate(delta):
        if d is not None:
            inv[o + d] = o

    def en_rom(a):  # noqa: F811
        p = a - ORG
        for x in range(p - 1, max(-1, p - 64), -1):
            if x in inv:
                return inv[x] + (p - x) + ORG
        return None
    return dict(rom=len(rom), img=len(img), iguales=sum(1 for d in delta if d is not None),
                desp_comun=comun, movidos=movidos, reubicadas=reub,
                relleno=relleno,
                cambios=[dict(disco=[a, b], clase=clase(a, b), bytes_disco=img[a - ORG:b - ORG].hex(),
                              rom=en_rom(a), dentro=(donde(en_rom(a)) if en_rom(a) else ""))
                         for a, b in cambios])


def main():
    nombre, i = sys.argv[1], int(sys.argv[2])
    x = analiza(nombre, i)
    if len(sys.argv) > 3:
        json.dump(x, open(os.path.join(AQUI, "..", "work", "%s_dif_%d.json" % (nombre, i)), "w"), indent=1)
        # la lista que mira el test: cada cambio de verdad tiene que llevar su explicacion
        with open(os.path.join(AQUI, "..", "src", "%s_juego_j%d.cambios" % (nombre, i)), "w") as f:
            f.write("# tools/diferencias.py: los bytes del disco que no salen del cartucho (no editar)\n")
            for c in x["cambios"]:
                f.write("0x%04X 0x%04X %s %s\n" % (c["disco"][0], c["disco"][1], c["clase"], c["dentro"]))
    from collections import Counter
    cl = Counter()
    for c in x["cambios"]:
        cl[c["clase"]] += c["disco"][1] - c["disco"][0]
    print("relleno %d; por clase (bytes): %s" % (x["relleno"], dict(cl)))
    print("rom %d, imagen %d, casados %d; desplazamiento comun %+d; %d tramos movidos (>= 16 B); "
          "%d direcciones reubicadas; %d cambios de verdad (%d bytes del disco)" % (
              x["rom"], x["img"], x["iguales"], x["desp_comun"], len(x["movidos"]), x["reubicadas"],
              len(x["cambios"]), sum(c["disco"][1] - c["disco"][0] for c in x["cambios"])))
    for c in x["cambios"]:
        print("disco 0x%04X-0x%04X (%4d) %-9s %-40s %s" % (
            c["disco"][0], c["disco"][1], c["disco"][1] - c["disco"][0], c["clase"], c["dentro"][:40],
            c["bytes_disco"][:40]))


if __name__ == "__main__":
    main()
