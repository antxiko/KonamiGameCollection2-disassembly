"""Lleva comentarios del cartucho a la imagen del disco dentro de rutinas con el mismo nombre
y el mismo numero de instrucciones: instruccion a instruccion, si el mnemonico y los registros
casan. Los numeros de 4 cifras del texto se traducen por las etiquetas (direccion del cartucho
-> la de la misma etiqueta en el disco); si alguno no tiene pareja, no se lleva."""
import re, sys
sys.path.insert(0, 'tools')
from densidad import escrito
INS = re.compile(r"^\t([a-z]+)(?:\s+([^;]*?))?\s*;([0-9a-f]{4})(.*)$")
def lee(asm):
    r, nom, et = {}, None, {}
    for ln in open(asm, encoding='utf-8'):
        ln = ln.rstrip('\n')
        m = re.match(r"^([A-Za-z_][A-Za-z_0-9]*):", ln)
        if m:
            nom = m.group(1); r.setdefault(nom, []); continue
        m = INS.match(ln)
        if m and nom:
            ad = int(m.group(3), 16)
            if not r[nom]: et[nom] = ad
            def tapa(mo):
                t = mo.group(0)
                if t.endswith("h") and not (0x4000 <= int(t[:-1], 16) < 0xC000):
                    return "%X" % int(t[:-1], 16)
                return "N"
            ops = re.sub(r"\b[0-9a-f]+h\b|\b[A-Z_][A-Z_0-9]*\b", tapa, m.group(2) or "")
            r[nom].append((ad, m.group(1) + " " + ops, escrito(m.group(4))))
    return r, et
dasm, casm, cnotes, salida = sys.argv[1:5]
d, ed = lee(dasm); c, ec = lee(casm)
cn = {}
for ln in open(cnotes, encoding='utf-8'):
    m = re.match(r"^C 0x([0-9A-Fa-f]{4}) (.*)$", ln.rstrip('\n'))
    if m: cn[int(m.group(1), 16)] = m.group(2)
tr = {ec[k]: ed[k] for k in ec if k in ed}
out, salt = [], 0
for k, li in d.items():
    if k not in c or len(c[k]) != len(li): continue
    for (da, df, dc), (ca, cf, cc) in zip(li, c[k]):
        if dc or not cc or df != cf or ca not in cn: continue
        txt = cn[ca]; ok = True
        def f(mo):
            global ok
            v = int(mo.group(1), 16)
            if v < 0x4000 or v >= 0xC000: return mo.group(0)   # RAM, VRAM: no cambian
            if v in tr: return "0x%04X" % tr[v]
            ok = False; return mo.group(0)
        txt = re.sub(r"0x([0-9A-Fa-f]{4})\b", f, txt)
        if not ok: salt += 1; continue
        out.append("C 0x%04X %s" % (da, txt))
open(salida, 'w', encoding='utf-8').write("\n".join(out) + "\n")
print(len(out), "llevados;", salt, "saltados por numero sin pareja")
