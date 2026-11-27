#!/usr/bin/env python3
"""Hereda comentarios de un listado ya comentado de la serie a otro con el MISMO codigo.

El motor de sonido SCC de los discos es el de Nemesis 3, Space Manbow y Pennant Race 2,
recolocado (otras direcciones de RAM y de ROM). Se casan los dos listados instruccion a
instruccion con las direcciones de 16 bits tapadas (difflib sobre la secuencia), y solo en
tramos iguales de al menos MIN instrucciones seguidas se lleva el comentario de la fuente.

Los numeros de 4 cifras del texto (0xE2C2, p10:6180) se traducen con las parejas sacadas de
los propios operandos casados (la misma instruccion, la direccion de la fuente y la del
destino). Si un numero del texto no tiene pareja, ese comentario NO se lleva: se cuenta
como saltado. Lo que ya tiene nota en el destino no se toca (las notas a mano mandan).

Uso: hereda_notas.py <destino.asm> <destino.notes> <salida.notes> fuente.asm:fuente.notes:NOMBRE ...
Escribe en <salida.notes> solo lo heredado (para revisarlo y anadirlo despues).
"""
import collections
import difflib
import re
import sys

MIN = 6
REG = set("a b c d e h l i r af bc de hl sp ix iy ixh ixl iyh iyl af' z nz nc po pe p m".split())
INS = re.compile(r"^\t([a-z]+)(?:\s+([^;]*?))?\s*;([0-9a-f]{4})")
ETQ = re.compile(r"^([A-Za-z_][A-Za-z_0-9]*):")


def valor(tok, etiquetas):
    """El valor de 16 bits de un operando (numero o etiqueta), o None."""
    m = re.fullmatch(r"0*([0-9a-f]+)h", tok)
    if m:
        v = int(m.group(1), 16)
        return v if v > 0xFF else None
    if tok in etiquetas:
        return etiquetas[tok]
    return None


def lee(asm):
    """Lista de (direccion, firma, [valores de 16 bits]) y el mapa etiqueta -> direccion."""
    lineas = open(asm, encoding="utf-8").read().splitlines()
    etiquetas, pend = {}, []
    for ln in lineas:
        m = ETQ.match(ln)
        if m:
            pend.append(m.group(1))
            continue
        m = INS.match(ln)
        if m:
            for e in pend:
                etiquetas[e] = int(m.group(3), 16)
            pend = []
    ins = []
    for ln in lineas:
        m = INS.match(ln)
        if not m or m.group(1) in ("db", "dw", "defb", "defw", "defs", "ds"):
            continue
        mn, ops, ad = m.group(1), (m.group(2) or "").strip(), int(m.group(3), 16)
        firma, vals, cortos = [mn], [], set(re.findall(r"\b0*([0-9a-f]{1,2})h\b", ops))
        for t in re.split(r"(\(|\)|,|\+|-)", ops):
            t = t.strip()
            if not t:
                continue
            if t in "(),+-" or t in REG:
                firma.append(t)
                continue
            v = valor(t, etiquetas)
            if v is not None:
                firma.append("N")
                vals.append(v)
            else:
                firma.append(t)
        ins.append((ad, " ".join(firma), vals, {int(x, 16) for x in cortos}))
    return ins, etiquetas


def lee_notas(path, todo=None):
    c, l = {}, {}
    for ln in open(path, encoding="utf-8").read().splitlines():
        if todo is not None:
            m = re.match(r"^([BDF]) 0x([0-9A-Fa-f]{4}) (.*)$", ln)
            if m:
                todo.append((m.group(1), int(m.group(2), 16), m.group(3)))
        m = re.match(r"^C 0x([0-9A-Fa-f]{4}) (.*)$", ln)
        if m:
            c[int(m.group(1), 16)] = m.group(2).strip()
        m = re.match(r"^L 0x([0-9A-Fa-f]{4}) (\S+)\s*(.*)$", ln)
        if m:
            l[int(m.group(1), 16)] = (m.group(2), m.group(3).strip())
    return c, l


def casa(dst, src):
    """dir. destino -> (dir. fuente, largo del tramo); y parejas valor fuente -> destino."""
    sm = difflib.SequenceMatcher(None, [x[1] for x in src], [x[1] for x in dst], autojunk=False)
    m, parejas = {}, collections.defaultdict(collections.Counter)
    for i, j, n in sm.get_matching_blocks():
        if n < MIN:
            continue
        for k in range(n):
            sa, _, sv, _c = src[i + k]
            da, _, dv, _c = dst[j + k]
            m[da] = (sa, n)
            for a, b in zip(sv, dv):
                parejas[a][b] += 1
    return m, parejas


def traduce(texto, tr, cortos=None):
    """Cambia los numeros de 4 cifras del texto por los del destino; None si falta alguno.
    Con `cortos` (los valores de 8 bits de las instrucciones vecinas del destino), un 0xNN
    del texto que no este ahi tambien lo tira: el comentario hablaria de otro valor."""
    falta = []
    if cortos is not None:
        for h in re.findall(r"0x([0-9A-Fa-f]{1,2})\b", texto):
            if int(h, 16) not in cortos:
                return None

    def num(mo):
        pre, h = mo.group(1), mo.group(2)
        v = int(h, 16)
        if v not in tr:
            falta.append(h)
            return mo.group(0)
        return "0x%04X" % tr[v]
    t = re.sub(r"(0x|p\d\d:)([0-9A-Fa-f]{4})\b", num, texto)
    return None if falta else t


def main():
    dasm, dnotes, salida = sys.argv[1:4]
    dst, detq = lee(dasm)
    vecinos = {}
    for k, x in enumerate(dst):
        v = set()
        for y in dst[max(0, k - 4):k + 5]:
            v |= y[3]
        vecinos[x[0]] = v
    ya_c, ya_l = lee_notas(dnotes)
    nombres_ya = {n for n, _ in ya_l.values()} | set(detq)
    mejor = {}
    fuentes = []
    otras_1, tr_1 = [], {}  # B, D y F solo de la primera fuente (el mismo disco)
    ya_bdf = set()
    for ln in open(dnotes, encoding="utf-8").read().splitlines():
        m = re.match(r"^([BDF]) 0x([0-9A-Fa-f]{4})", ln)
        if m:
            ya_bdf.add((m.group(1), int(m.group(2), 16)))
    for arg in sys.argv[4:]:
        sasm, snotes, nom = arg.split(":")
        src, _ = lee(sasm)
        otras = []
        sc, sl = lee_notas(snotes, otras)
        m, parejas = casa(dst, src)
        tr = {a: c.most_common(1)[0][0] for a, c in parejas.items()}
        for da, (sa, n) in m.items():
            tr.setdefault(sa, da)  # la propia direccion de codigo casada
        fuentes.append((nom, sc, sl, tr, m))
        if not otras_1:
            otras_1.extend(otras); tr_1.update(tr)
        for da, (sa, n) in m.items():
            if da not in mejor or n > mejor[da][2]:
                mejor[da] = (len(fuentes) - 1, sa, n)
        print(f"{nom}: {len(m)} de {len(dst)} instrucciones casadas en tramos de >= {MIN}")
    out = [f"# --- HEREDADO (hereda_notas.py) de {', '.join(f[0] for f in fuentes)}: el mismo codigo "
           f"instruccion a instruccion; numeros traducidos con los operandos casados ---"]
    nc = nl = salt = 0
    for da in sorted(mejor):
        fi, sa, n = mejor[da]
        nom, sc, sl, tr, _m = fuentes[fi]
        # se prueba la fuente elegida y luego las otras que tambien casen esa instruccion
        if da not in ya_c:
            for nom2, sc2, sl2, tr2, m2 in [fuentes[fi]] + [f for k, f in enumerate(fuentes) if k != fi]:
                sa2 = m2[da][0] if da in m2 else None
                if sa2 is None or sa2 not in sc2:
                    continue
                t = traduce(sc2[sa2], tr2, vecinos[da])
                if t is None:
                    salt += 1
                    continue
                out.append(f"C 0x{da:04X} {t}")
                nc += 1
                break
        if da not in ya_l and sa in sl:
            nm, d = sl[sa]
            t = traduce(d, tr)
            if not nm.startswith("L_") and nm not in nombres_ya and t is not None:
                out.append(f"L 0x{da:04X} {nm}  {t}")
                nombres_ya.add(nm)
                nl += 1
    nb = 0
    for tipo, a, resto in otras_1:
        if a not in tr_1 or (tipo, tr_1[a]) in ya_bdf:
            continue
        if tipo == "D":
            mo = re.match(r"0x([0-9A-Fa-f]{4}) (.*)$", resto)
            b = int(mo.group(1), 16)
            if b not in tr_1 or tr_1[b] - tr_1[a] != b - a:
                continue
            t = traduce(mo.group(2), tr_1)
            if t is None:
                continue
            out.append(f"D 0x{tr_1[a]:04X} 0x{tr_1[b]:04X} {t}")
        else:
            t = traduce(resto, tr_1)
            if t is None:
                continue
            out.append(f"{tipo} 0x{tr_1[a]:04X} {t}")
        nb += 1
    print(f"bloques y datos (B, D, F): {nb} de {len(otras_1)}")
    open(salida, "w", encoding="utf-8").write("\n".join(out) + "\n")
    print(f"heredados: {nc} comentarios, {nl} etiquetas; saltados por numero sin pareja: {salt}")


if __name__ == "__main__":
    main()
