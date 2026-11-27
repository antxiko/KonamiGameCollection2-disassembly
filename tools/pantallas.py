#!/usr/bin/env python3
"""Las pantallas del disco dibujadas EJECUTANDO el cargador (tools/kgc_run.py): la VRAM en
SCREEN 2 (tabla de nombres, patrones y colores de los tres tercios, segun los registros del
VDP) con los sprites encima, y la paleta del TMS9918 del MSX1.

Uso:
    pantallas.py <disco> cuadros N1,N2,...   la pantalla tras N cuadros de la interrupcion del menu
                                             (0xC171) -> work/<disco>_cuadro_N.png
    pantallas.py <disco> todas                docs/imagenes/<disco>_portada.gif, _titulo.png y _menu.png
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from kgc_run import lee_disco  # noqa: E402
import mapa  # noqa: E402

RAIZ = os.path.join(AQUI, "..")
# la paleta del TMS9918 (la de openMSX para el MSX1)
TMS = [(0, 0, 0), (0, 0, 0), (33, 200, 66), (94, 220, 120), (84, 85, 237), (125, 118, 252),
       (212, 82, 77), (66, 235, 245), (252, 85, 84), (255, 121, 120), (212, 193, 84),
       (230, 206, 128), (33, 176, 59), (201, 91, 186), (204, 204, 204), (255, 255, 255)]


def screen2(v, sprites=True):
    """La imagen (PIL) de la VRAM v (el V9938 de msx2run) en SCREEN 2."""
    from PIL import Image
    r = getattr(v, "r", None) or v.regs
    nom = (r[2] & 0x0F) << 10
    col = (r[3] & 0x80) << 6
    pat = (r[4] & 0x04) << 11
    fondo = TMS[r[7] & 15]
    im = Image.new("RGB", (256, 192))
    px = im.load()
    for fila in range(24):
        tercio = fila // 8
        for c in range(32):
            t = v.vram[nom + fila * 32 + c] + tercio * 256
            for y in range(8):
                p = v.vram[pat + t * 8 + y]
                k = v.vram[col + t * 8 + y]
                for x in range(8):
                    n = (k >> 4) if p & (0x80 >> x) else (k & 15)
                    px[c * 8 + x, fila * 8 + y] = TMS[n] if n else fondo
    if sprites:
        pinta_sprites(v, im)
    return im


def pinta_sprites(v, im):
    """Los sprites del modo 1 (TMS9918): un color por sprite, 8x8 o 16x16 (bit 1 de R1),
    ampliados con el bit 0; la Y 208 acaba la lista; el de menos numero tapa."""
    r = getattr(v, "r", None) or v.regs
    px = im.load()
    attr = (r[5] & 0x7F) << 7
    pat = (r[6] & 0x07) << 11
    g = 16 if r[1] & 2 else 8
    amp = 2 if r[1] & 1 else 1
    lista = []
    for n in range(32):
        y = v.vram[attr + 4 * n]
        if y == 208:
            break
        lista.append(n)
    for n in reversed(lista):
        y, x, d, c = v.vram[attr + 4 * n:attr + 4 * n + 4]
        if c & 0x80:
            x -= 32
        y = (y + 1) & 0xFF
        if y > 0xE0:
            y -= 256
        if g == 16:
            d &= 0xFC
        color = c & 15
        if not color:
            continue
        for fy in range(g):
            for fx in range(g):
                b = v.vram[pat + d * 8 + (fx // 8) * 16 + fy] if g == 16 else v.vram[pat + d * 8 + fy]
                if b & (0x80 >> (fx & 7)):
                    for ay in range(amp):
                        for ax in range(amp):
                            X, Y = x + fx * amp + ax, y + fy * amp + ay
                            if 0 <= X < 256 and 0 <= Y < 192:
                                px[X, Y] = TMS[color]


def hoja_de_caracteres(v, desde, hasta, tercio, por_fila=16, escala=3):
    """Los caracteres [desde, hasta) del tercio dado, con su color, sobre gris (el 0 transparente)."""
    from PIL import Image
    r = getattr(v, "r", None) or v.regs
    col = (r[3] & 0x80) << 6
    pat = (r[4] & 0x04) << 11
    n = hasta - desde
    filas = (n + por_fila - 1) // por_fila
    im = Image.new("RGB", (por_fila * 9 + 1, filas * 9 + 1), (90, 90, 90))
    px = im.load()
    for k in range(n):
        t = desde + k + tercio * 256
        x0, y0 = 1 + (k % por_fila) * 9, 1 + (k // por_fila) * 9
        for y in range(8):
            p, c = v.vram[pat + t * 8 + y], v.vram[col + t * 8 + y]
            for x in range(8):
                nn = (c >> 4) if p & (0x80 >> x) else (c & 15)
                px[x0 + x, y0 + y] = TMS[nn] if nn else (0, 0, 0)
    return im.resize((im.width * escala, im.height * escala), Image.NEAREST)


def flecha(v, escala=6):
    """Los sprites 0, 1 y 2 (los de la flecha del menu, 16x16) por separado y juntos, con el color
    de cada uno sacado de sus atributos: el de menos numero tapa."""
    from PIL import Image
    r = getattr(v, "r", None) or v.regs
    attr = (r[5] & 0x7F) << 7
    pat = (r[6] & 0x07) << 11
    im = Image.new("RGB", (4 * 18 + 2, 18), (90, 90, 90))
    px = im.load()

    def pinta(n, x0):
        d, c = v.vram[attr + 4 * n + 2] & 0xFC, v.vram[attr + 4 * n + 3] & 15
        for fy in range(16):
            for fx in range(16):
                if v.vram[pat + d * 8 + (fx // 8) * 16 + fy] & (0x80 >> (fx & 7)):
                    px[x0 + fx, 1 + fy] = TMS[c]
    for n in range(3):
        for y in range(16):
            for x in range(16):
                px[2 + n * 18 + x, 1 + y] = (0, 0, 0)
        pinta(n, 2 + n * 18)
    for y in range(16):
        for x in range(16):
            px[2 + 3 * 18 + x, 1 + y] = (0, 0, 0)
    for n in (2, 1, 0):
        pinta(n, 2 + 3 * 18)
    return im.resize((im.width * escala, im.height * escala), Image.NEAREST)


def main():
    nombre, que = sys.argv[1], sys.argv[2]
    k = mapa._menu(lee_disco(nombre))
    if que == "cuadros":
        hechos = 0
        for n in sorted(int(x) for x in sys.argv[3].split(",")):
            while hechos < n:
                k.sp = 0xF000
                k.corre(0xC171, tope=5_000_000)
                hechos += 1
            p = os.path.join(RAIZ, "work", "%s_cuadro_%d.png" % (nombre, n))
            screen2(k.vdp).save(p)
            print(p)
    elif que == "todas":
        # la portada cuadro a cuadro (la interrupcion del cargador, 0xC171) hasta que el "push space
        # key" se ha encendido y apagado una vez; el titulo con el texto encendido; y el menu (pinta_menu,
        # con los sprites del cursor de 0xD680, que la interrupcion sube a 0x3B00). Cotejado con
        # openMSX (tools/omsx_pantallas.tcl): titulo identico, menu identico salvo los atributos del cursor.
        sal = os.path.join(RAIZ, "docs", "imagenes")
        os.makedirs(sal, exist_ok=True)
        cuadros, titulo, encendido, apagado = [], None, None, None
        for n in range(3000):
            k.sp = 0xF000
            k.corre(0xC171, tope=5_000_000)
            im = screen2(k.vdp)
            if n % 2 == 0:
                cuadros.append(im)
            on = k.vdp.vram[0x3A69] != 0
            if on and encendido is None:
                encendido, titulo = n, im
            if encendido is not None and not on and apagado is None:
                apagado = n
            if apagado is not None and n >= apagado + 32:
                break
        cuadros[0].save(os.path.join(sal, "%s_portada.gif" % nombre), save_all=True,
                        append_images=cuadros[1:], duration=33, loop=0)
        titulo.save(os.path.join(sal, "%s_titulo.png" % nombre))
        # la fuente del cargador (pinta_fuente: los caracteres 0xD0-0xFF), tal como queda en la VRAM
        hoja_de_caracteres(k.vdp, 0xD0, 0x100, 0).save(os.path.join(sal, "%s_fuente.png" % nombre))
        k.sp = 0xF000
        k.corre(0xC658)
        k.vdp.vram[0x3B00:0x3B80] = k.mem[0xD680:0xD700]
        screen2(k.vdp).save(os.path.join(sal, "%s_menu.png" % nombre))
        # la flecha del menu: sus tres sprites, cada uno en su color, y los tres juntos
        flecha(k.vdp).save(os.path.join(sal, "%s_flecha.png" % nombre))
        print("portada: %d cuadros (texto encendido en el %d); titulo y menu en %s" % (n + 1, encendido, sal))


if __name__ == "__main__":
    main()
