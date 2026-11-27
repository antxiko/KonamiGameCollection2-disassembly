# omsx_pantallas.tcl - cotejo de tools/pantallas.py, sincronizado con el cargador (no con el reloj):
#  - titulo: la primera vez que pulsa_espacio (0xC3EC) corre con "push space key" ya en la tabla de
#    nombres (VRAM 0x3A69 distinto de 0): la VRAM (16 KB) y los registros 0-7; y se pulsa ESPACIO
#  - menu: medio segundo despues de que pinta_menu acabe (0xC69E)
# Velocidad normal. OMSX_DIR: carpeta de salida.
set ::dir $::env(OMSX_DIR)
set ::hecho 0
proc vuelca {nombre} {
    set f [open "$::dir/$nombre.vram" wb]
    puts -nonewline $f [debug read_block VRAM 0 16384]
    close $f
    set f [open "$::dir/$nombre.regs" w]
    for {set r 0} {$r < 8} {incr r} { puts -nonewline $f "[vdpreg $r] " }
    close $f
}
debug set_bp 0xC3EC {} {
    if {!$::hecho && [debug read VRAM 0x3A69] != 0} {
        set ::hecho 1
        vuelca titulo
        keymatrixdown 8 1
        after time 0.3 { keymatrixup 8 1 }
    }
}
debug set_bp 0xC69E {} {
    after time 0.5 { vuelca menu ; exit }
}
after time 60 { exit }
