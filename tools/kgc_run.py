#!/usr/bin/env python3
"""Un disquete de la Konami Game Collection EJECUTADO: el arranque, el cargador y la
carga de cada juego, con las lecturas de disco apuntadas.

- Memoria: 64 KB de RAM plana (los cuatro slots de RAM que pide el cargador con ENASLT
  son la misma RAM). La BIOS, la de tools/msx2run.py (MSX1).
- El disco: 0xF37D (BDOS) con C = 0x1A fija el destino (DE) y C = 0x2F lee H sectores
  desde el DE; aqui se copian del .dsk y se apuntan en self.lecturas.
- El cartucho SCC con RAM (ranura en 0xD514 en el Vol. 2): no esta (0xFF).
- 0xFD9F (H.TIMI) y 0xD7F0 (su copia): un `ret`.

Uso:
    kgc_run.py lecturas <disco>     el arranque y cada juego: (sector, cuantos, destino)
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from msx2run import Msx, ParadaZ80        # noqa: E402

SECTOR = 512
RAIZ = os.path.join(AQUI, "..")


def lee_disco(nombre):
    return open(os.path.join(RAIZ, "disk", nombre + ".dsk"), "rb").read()


class Kgc(Msx):
    def __init__(self, dsk):
        self.dsk = dsk
        super().__init__(bytes(0x8000), msx2=False)
        self.mem[0x4000:0xC000] = bytes(0x8000)
        for a in (0xFD9F, 0xFD9A, 0xD7F0):
            self.mem[a] = 0xC9
        self.mem[0xFFA7] = 0xC9
        for a in (0xF341, 0xF342, 0xF343, 0xF344, 0xFCC1):
            self.mem[a] = 0
        self.dta = 0
        self.lecturas = []
        self.paradas = set()
        self.slot_scc = 0xFF

    def pon_banco(self, ventana, banco):      # RAM plana: no hay mapper
        pass

    def enaslt(self, slot, pagina):
        pass

    def _escribir(self, d, v):
        self.mem[d & 0xFFFF] = v & 0xFF

    def sectores(self, primero, cuantos, destino):
        t = self.dsk[primero * SECTOR:(primero + cuantos) * SECTOR]
        for i, x in enumerate(t):
            self.mem[(destino + i) & 0xFFFF] = x
        self.lecturas.append((primero, cuantos, destino))

    def corre(self, desde, tope=60_000_000, hasta=None):
        centinela = 0xFFFE
        if hasta is None:
            self.sp = (self.sp - 2) & 0xFFFF
            self._escribir16(self.sp, centinela)
        self.pc = desde
        self.pasos = 0
        fin = {hasta if hasta is not None else centinela} | self.paradas
        while self.pc not in fin:
            if self.pc == 0xF37D:                 # BDOS
                if self.c == 0x1A:
                    self.dta = (self.d << 8) | self.e
                elif self.c == 0x2F:
                    self.sectores((self.d << 8) | self.e, self.h, self.dta)
                    self.a = 0
                else:
                    raise ParadaZ80("BDOS 0x%02X sin hacer (pc 0x%04X)" % (self.c, self._leer16(self.sp)))
                self.pc = self._pop()
                continue
            if self.pc < 0x4000:
                if self.pc == 0x0014:             # WRSLT: nada (no hay cartucho SCC)
                    pass
                elif self.pc == 0x000C:           # RDSLT
                    self.a = 0xFF
                else:
                    self.bios(self.pc)
                self.pc = self._pop()
                continue
            self.pasos += 1
            if self.pasos > tope:
                raise ParadaZ80("mas de %d instrucciones (pc=0x%04X)" % (tope, self.pc))
            self._una()
        return self.pc


SIN_EFECTO = {0x0069: "CLRSPR", 0x00C0: "BEEP", 0x0156: "KILBUF", 0x0090: "GICINI",
              0x0072: "INIT32", 0x007B: "INIGRP", 0x006F: "INITXT", 0x00D5: "GTSTCK",
              0x00D8: "GTTRIG", 0x0144: "PHYDIO"}


def _bios(self, pc):
    if pc in SIN_EFECTO:
        self.bios_rara.append(pc)
        return
    Msx.bios(self, pc)


Kgc.bios = _bios


def arranca(k):
    """El sector 0 en 0xC000 y su codigo desde 0xC01E (con el acarreo puesto, como la
    segunda llamada del Disk BASIC), hasta que salta a 0xC100."""
    k.mem[0xC000:0xC200] = k.dsk[:SECTOR]
    k.sp = 0xF000
    k.f |= 1
    k.paradas = {0xC100}
    pc = k.corre(0xC01E)
    if pc != 0xC100 and k.mem[0xFEDA] == 0xC3:   # el arranque solo puso el gancho H.STKE
        k.sp = 0xF000
        k.corre((k.mem[0xFEDC] << 8) | k.mem[0xFEDB])
    k.paradas = set()


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "lecturas":
        k = Kgc(lee_disco(sys.argv[2]))
        arranca(k)
        for s, n, d in k.lecturas:
            print("arranque  sector %4d (0x%03X)  %3d sectores  -> 0x%04X" % (s, s, n, d))
    else:
        print(__doc__)
