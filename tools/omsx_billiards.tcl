# omsx_billiards.tcl - la pantalla de titulo y menu NUEVA de Billiards en el disco (Vol. 2):
# en el menu del disco, abajo dos veces y ESPACIO; cuando el juego pinta los rotulos del menu
# (0x43EE, pinta_los_rotulos_del_menu) se espera 1 s y se vuelca la VRAM. Velocidad normal.
set ::dir $::env(OMSX_DIR)
set ::paso 0
proc vuelca {nombre} {
    set f [open "$::dir/$nombre.vram" wb]
    puts -nonewline $f [debug read_block VRAM 0 16384]
    close $f
    set f [open "$::dir/$nombre.regs" w]
    for {set r 0} {$r < 8} {incr r} { puts -nonewline $f "[vdpreg $r] " }
    close $f
}
proc tecla {fila bit cuando} {
    after time $cuando "keymatrixdown $fila $bit"
    after time [expr {$cuando + 0.2}] "keymatrixup $fila $bit"
}
# en el "push space key": espacio
debug set_bp 0xC3EC {} {
    if {$::paso == 0 && [debug read VRAM 0x3A69] != 0} {
        set ::paso 1
        tecla 8 1 0.1
    }
}
# acabado el menu: abajo, abajo, espacio
debug set_bp 0xC69E {} {
    if {$::paso == 1} {
        set ::paso 2
        tecla 8 0x40 1.0
        tecla 8 0x40 1.6
        tecla 8 1 2.4
    }
}
debug set_bp 0x43EE {} {
    if {$::paso == 2 && [debug read memory 0x43EE] == 0x21} {
        set ::paso 3
        after time 1.0 { vuelca billiards ; after time 3 { vuelca billiards_3s ; exit } }
    }
}
after time 90 { exit }
