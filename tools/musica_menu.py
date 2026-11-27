"""El motor de sonido del menu del Vol. 2 (PSG, en el cargador) ejecutado: musica_menu.py registros 0x02"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import motor_musica
c=dict(rom="work/vol2_cargador.bin", org=0xC100, mapper=None, init=[], frame=0xCB07, pide=0xCA44,
       ram=(0xD300,0xD330), hz=60, psg0={7:0xB8}, max_s=60, piezas=[], sp=0xF380)
sys.exit(motor_musica.main(c, sys.argv[1:]))
