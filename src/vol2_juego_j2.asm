; ==========================================================================
; Konami Game Collection - vol2 - juego_j2 (se ejecuta en 0x4000)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ======================================================================
; CODIGO 0x4000..0x4074  (116 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; DISCO: EL ARRANQUE (el `init` del cartucho, 0x405F). Lo mismo, salvo: H.KEYI va al gancho 0xC800 (el motor SCC y luego la interrupcion del juego) en vez de a la interrupcion del cartucho (0x4034); no hace `di / im 1` (ya llega asi del cargador); el logo y la fuente se cargan en el primer tercio y se copian a los otros dos de VRAM a VRAM (L_4924, L_4711, L_4722); el rotulo grande sale de L_5756; y el sonido de arranque (0x90) va por el gancho
; ----------------------------------------------------------------------
L_4000:
	ld a,0c3h		;4000   ; DISCO: H.KEYI = `jp 0xC800` (el gancho del disco); en el cartucho, `di / im 1` y `jp 0x4034` (su interrupcion)
	ld (0fd9ah),a		;4002
	ld hl,0c800h		;4005
	ld (0fd9bh),hl		;4008   ; y detras el destino: a partir de aqui el cartucho manda
	ld sp,0e400h		;400b   ; la pila, justo debajo de la RAM de trabajo
	ld hl,0e000h		;400e   ; borra los 4 KB de 0xE000 a 0xEFFF con el LDIR solapado de siempre
	ld de,0e001h		;4011
	ld bc,00fffh		;4014
	ld (hl),000h		;4017
	ldir		;4019
	ld a,001h		;401b   ; el cerrojo puesto ANTES de abrir: la carga de tiles no debe verse interrumpida por un paso de juego
	ld (0e005h),a		;401d
	call monta_la_pantalla		;4020
	call carga_el_logo		;4023   ; DISCO: el logo, por L_4924 (en el cartucho, carga_los_tiles_del_logo)
	ld hl,040dah		;4026   ; DISCO: 0x180 bytes de 0x40DA (la fuente) a la VRAM 0x2600 (0x6600: con el bit de escritura)
	ld de,06600h		;4029
	ld bc,00180h		;402c
	call L_46DB		;402f
	ld de,04600h		;4032   ; DISCO: y sus colores, 0x70, en 0x0600 de la tabla de colores (0x4600 con el bit de escritura)
	ld bc,00180h		;4035
	ld a,070h		;4038
	call rellena_vram		;403a
	call carga_los_tiles_de_la_mesa		;403d
	call carga_la_fuente		;4040
	call carga_el_rotulo_grande		;4043   ; DISCO: el rotulo grande por L_5756 (en el cartucho, carga_los_tiles_del_rotulo_grande)
	xor a			;4046
	ld (0e005h),a		;4047   ; ya esta todo cargado: se suelta el cerrojo
	ld a,090h		;404a   ; DISCO: el sonido de arranque, 0x90...
	call 0c86fh		;404c   ; DISCO: ...por el gancho 0xC86F (suena_2: la imagen SCC o la ROM); en el cartucho, pide_un_sonido_sin_mirar_la_partida
	call 0013eh		;404f   ; BIOS RDVDP - Reads VDP status register
	ei			;4052
L_4053:
	jr L_4053		;4053

; ----------------------------------------------------------------------
; EL MAPA DE LA RAM. Todo lo que el juego escribe cabe entre 0xE000 y
; 0xE202, y el INIT lo borra de un golpe al arrancar; la pila esta en 0xE400.
; ---
; EL RELOJ Y LAS BANDERAS
; 0xE000 = el estado del juego, indice de la tabla de 0x4350 del cartucho (0 a 15).
; 0xE002 = banderas. Bit 7: de quien es el turno. Bit 6: partida de verdad
; -sin el no se puntua ni suena nada, que es como corre el attract-. Bit 5:
; hay segundo jugador.
; 0xE003 = contador de cuadros, el que marca todos los parpadeos.
; 0xE004 = la espera del estado en curso. En la cortina, ademas, su bit 6
; conmuta entre las dos columnas que borra en cada paso.
; 0xE005 = cerrojo, para que una interrupcion no entre dentro de otra.
; 0xE006 = la opcion del menu, 0 o 1.
; 0xE008 y 0xE009 = las teclas del cuadro anterior y las de este. De
; compararlas salen los flancos, y ahi es donde el attract escribe sus
; pulsaciones fingidas.
; 0xE00A = filas que le quedan al logo, y de paso bloquea el refresco de
; sprites mientras haya animacion en marcha.
; 0xE00B = por que se vuelve al titulo. 0xE00C = tacada terminada.
; 0xE00D = mesa completada. 0xE00E = la esquina del logo en la VRAM.
; 0xE010 = los tres canales de sonido, de nueve bytes cada uno.
; ---
; EL MARCADOR
; 0xE040 = el record, tres bytes BCD. 0xE043 = el marcador del primer
; jugador y 0xE046 el del segundo, tambien de tres bytes BCD.
; 0xE050 = bolas de reserva. 0xE051 = el numero de fase en BCD.
; 0xE052 = el millar en el que toca bola extra. 0xE053 = los intentos que
; le quedan a esta bola.
; 0xE080 = la misma terna del jugador que espera, MENOS la fase: 0xE051 no
; se intercambia nunca, asi que los dos jugadores comparten numero.
; ---
; LA MESA: 0xE100, ocho registros de dieciseis bytes. Los siete primeros
; son las bolas -la blanca y seis de color-; el octavo, 0xE170, no es una
; bola sino el punto al que se apunta. Cada registro:
; +0 = 0xFF mientras la bola sigue en el pano.
; +1 = la energia que le queda; a cero, la bola esta parada.
; +2 = el angulo con el que va.
; +3 = la Y en 16 bits, con el +4 de parte entera.
; +5 = la X en 16 bits, con el +6 de parte entera.
; +7 = la velocidad Y con signo, y +9 la velocidad X.
; +11 = numero de patron de sprite, y +12 su color.
; +13 = el frenado del pano, ya repartido por componentes.
; +15 = con que bola choco la ultima vez.
; Los cuatro que el VDP necesita -el +4, el +6, el +11 y el +12- son los
; que 0x4678 vuelca de un tiron a los atributos de sprite.
; ---
; EL TIRO Y EL CHOQUE
; 0xE188 = dY del tiro, 0xE18A = dX. 0xE18E y 0xE190 = el vector unidad,
; ya dividido por la distancia.
; 0xE18F no es una variable: es una BOLA FALSA, montada para que su +7 y
; su +9 caigan en 0xE196 y 0xE198. Asi la rutina de la pendiente, sin
; cambiarle una linea, trabaja sobre la recta que une dos centros. 0xE1EA
; es la otra bola falsa, la que usa el attract para apuntar.
; 0xE194 = la bola que se esta moviendo, 0xE19C = con la que choca.
; 0xE19F = hay un tiro rodando. 0xE1A0 = la fuerza, que cicla sola 1, 2, 3.
; 0xE1A1 = el angulo. 0xE1A2 = los dos espejos. 0xE1A3 = la pendiente.
; 0xE1A4 = cual de los dos ejes es el mayor. 0xE1A5 y 0xE1A6 = las dos
; componentes del vector unidad.
; 0xE1AD = la blanca ha caido. 0xE1AE = cuantas bolas seguidas se llevan
; embocadas, o sea el multiplicador de puntos.
; 0xE1AF = queda recuento pendiente, 0xE1B0 = en que fase va.
; 0xE1D0 = las bolas embocadas en esta tacada, las que van a cobrarse.
; 0xE1D7 = las ya cobradas, las que se ven en la fila de arriba.
; 0xE1F0 = el submodo del attract. 0xE1F6 = la cuenta atras de cuando
; todo se para. 0xE1F9 = por que eje se puede mover la mira, y 0xE1FA por
; donde la lleva el attract.
; 0xE1FB = si la siguiente entrada lleva cortina o no.
; 0xE201 = el submodo del estado 8. 0xE202 = el reloj de abandono.
; ----------------------------------------------------------------------
escribe_en_vram:		; WRTVRM de la BIOS con los registros cruzados: DE es la direccion y A el dato
	ex de,hl			;4055   ; DE trae la direccion de VRAM y A el dato; WRTVRM la quiere en HL
	call 0004dh		;4056   ; BIOS WRTVRM - Writes data in VRAM | la BIOS escribe el byte
	ex de,hl			;4059   ; devuelve DE como estaba: quien llama sigue usandolo de puntero
	ret			;405a
lee_de_vram:		; RDVRM de la BIOS con DE como direccion
	ex de,hl			;405b   ; mismo cruce para leer
	call 0004ah		;405c   ; BIOS RDVRM - Reads the content of VRAM
	ex de,hl			;405f
	ret			;4060
L_4061:
	ex de,hl			;4061   ; SETWRT deja el VDP apuntando y en modo escritura
	call 00053h		;4062   ; BIOS SETWRT - Enables VDP to write
	ex de,hl			;4065
	push af			;4066   ; el dato de A no se pierde por lo que viene
	ld a,(00007h)		;4067   ; la BIOS guarda en 0x0007 el puerto de datos del VDP de esta maquina
	exx			;406a   ; al juego alterno: C' es el puerto que usan los `out (c),r` de las copias
	ld c,a			;406b
	exx			;406c
	pop af			;406d   ; y A vuelve intacto
	ret			;406e
suma_a_a_hl:		; HL += A sin tocar mas registros
	add a,l			;406f   ; el acarreo del byte bajo sube a H
	ld l,a			;4070
	ret nc			;4071   ; sin acarreo no hay nada que arrastrar
	inc h			;4072
	ret			;4073

; ----------------------------------------------------------------------
; DATOS hueco_a_cero_1: Tres ceros tras el `ret` de la rutina de VRAM de
;   delante: ninguna instruccion del disco los nombra
;   0x4074..0x4077  (3 bytes)
DATA_hueco_a_cero_1:
	defb 000h,000h,000h	; 4074

; ======================================================================
; CODIGO 0x4077..0x407c  (5 bytes)
; ======================================================================


suma_a_a_de:		; DE += A
	add a,e			;4077   ; DISCO: 36 bytes distintos del cartucho, con bytes de mas o de menos (tras suma_a_a_de)
	ld e,a			;4078
	ret nc			;4079
	inc d			;407a
	ret			;407b

; ----------------------------------------------------------------------
; DATOS hueco_a_cero_2: Otros tres ceros tras un `ret`: ninguna instruccion
;   del disco los nombra
;   0x407c..0x407f  (3 bytes)
DATA_hueco_a_cero_2:
	defb 000h,000h,000h	; 407c

; ======================================================================
; CODIGO 0x407f..0x40da  (91 bytes)
; ======================================================================


despachador:		; Coge la direccion de retorno con `pop hl`, le suma el doble del indice A y salta a la palabra que hay alli: la tabla va pegada detras del `call`
	add a,a			;407f   ; A es el indice; se dobla porque la tabla va de dos en dos
	pop hl			;4080   ; la direccion de retorno ES la base de la tabla
	call suma_a_a_hl		;4081   ; y el indice se le suma
	ld e,(hl)			;4084   ; saca la palabra
	inc hl			;4085
	ld d,(hl)			;4086
	ex de,hl			;4087
	jp (hl)			;4088   ; salta sin volver: el `ret` de la rutina destino ya vuelve al que llamo al despachador
lee_los_mandos:		; DISCO: NUEVO. La lectura de mandos de cada cuadro, llamada por el gancho (call 0x4089 en 0xC81C): con el bit 4 de 0xE002 lee el teclado; si no, el joystick (el del puerto 2 si juega el jugador 2)
	ld a,(0e002h)		;4089   ; el modo de juego del menu
	bit 4,a		;408c   ; bit 4: se juega con el teclado (opciones 3 y 4 del menu)
	jr nz,lee_las_dos_filas_del_teclado		;408e   ; entonces, las teclas
	ld e,08fh		;4090   ; 0x8F para el registro 15: el joystick del puerto 1
	ld hl,0e002h		;4092   ; el bit 7 de 0xE002: el turno del jugador 2
	bit 7,(hl)		;4095   ; con el turno del jugador 2...
	jr z,lee_joystick_y_teclado		;4097   ; ...y si no, el puerto 1
	set 6,e		;4099   ; el jugador 2 juega con el joystick del puerto 2 (bit 6 del registro 15)
lee_joystick_y_teclado:
	ld a,00fh		;409b   ; registro 15 del PSG: la seleccion de puerto
	call 00093h		;409d   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;40a0   ; y el 14, donde se leen los pines
	di			;40a2   ; la lectura del PSG no puede partirse
	call 00096h		;40a3   ; BIOS RDPSG - Reads value from PSG-register
	ei			;40a6
	cpl			;40a7   ; los pines estan a cero cuando se pulsan
	and 03fh		;40a8   ; se quedan las seis: arriba, abajo, izquierda, derecha y los dos botones
L_40AA:
	ld hl,0e009h		;40aa
	ld c,(hl)			;40ad   ; lo de este cuadro pasa a ser lo del anterior
	ld (hl),a			;40ae   ; 0xE009 = ahora
	dec hl			;40af
	ld (hl),c			;40b0   ; 0xE008 = antes; de esos dos sale el flanco de 0x40AA del cartucho
	ret			;40b1
lee_las_dos_filas_del_teclado:
	ld a,007h		;40b2   ; fila 7 de la matriz: RETURN, SELECT, BS, STOP, TAB, ESC, F5, F4
	call 00141h		;40b4   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;40b7   ; la matriz tambien da cero al pulsar
	rrca			;40b8   ; una rotacion: el bit 6 cae en el 5
	and 020h		;40b9   ; y el bit 5 es el boton B del joystick, asi que SELECT hace de boton B
	ld e,a			;40bb
	ld a,008h		;40bc   ; fila 8: derecha, abajo, arriba, izquierda, DEL, INS, HOME, ESPACIO
	push de			;40be   ; SNSMAT se lleva por delante DE
	call 00141h		;40bf   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	pop de			;40c2
	cpl			;40c3
	rrca			;40c4   ; dos rotaciones
	rrca			;40c5
	ld b,a			;40c6
	and 004h		;40c7   ; el bit 4 (izquierda) cae en el 2, que es el de izquierda del joystick
	or e			;40c9
	ld c,a			;40ca
	ld a,b			;40cb
	rrca			;40cc   ; dos mas, cuatro en total
	rrca			;40cd
	ld b,a			;40ce
	and 018h		;40cf   ; el bit 7 (derecha) cae en el 3, y el bit 0 (ESPACIO) en el 4: el ESPACIO es el boton de tiro
	or c			;40d1
	ld c,a			;40d2
	ld a,b			;40d3
	rrca			;40d4   ; una quinta rotacion
	and 003h		;40d5   ; los bits 5 y 6 (arriba y abajo) caen en el 0 y el 1
	or c			;40d7   ; y ya estan las seis teclas colocadas en el mismo formato que el joystick
	jr L_40AA		;40d8   ; DISCO: 2 bytes distintos del cartucho, con bytes de mas o de menos (tras lee_las_dos_filas_del_teclado)

; ----------------------------------------------------------------------
; DATOS fuente: Los 48 glifos de 8 bytes (caracteres 0x30-0x5F: digitos y
;   letras) del cartucho, que en el cartucho estaban en 0x4136. Los copian a
;   VRAM 0x4026 (el arranque nuevo) y 0x47A9
;   0x40da..0x425a  (384 bytes)
DATA_fuente:
	defb 000h,01ch,022h,063h,063h,063h,022h,01ch	; 40da  .."ccc".
	defb 000h,018h,038h,018h,018h,018h,018h,07eh	; 40e2  ..8....~
	defb 000h,03eh,063h,003h,00eh,03ch,070h,07fh	; 40ea  .>c..<p.
	defb 000h,03eh,063h,003h,00eh,003h,063h,03eh	; 40f2  .>c...c>
	defb 000h,00eh,01eh,036h,066h,066h,07fh,006h	; 40fa  ...6ff..
	defb 000h,07fh,060h,07eh,063h,003h,063h,03eh	; 4102  ..`~c.c>
	defb 000h,03eh,063h,060h,07eh,063h,063h,03eh	; 410a  .>c`~cc>
	defb 000h,07fh,063h,006h,00ch,018h,018h,018h	; 4112  ..c.....
	defb 000h,03eh,063h,063h,03eh,063h,063h,03eh	; 411a  .>cc>cc>
	defb 000h,03eh,063h,063h,03fh,003h,063h,03eh	; 4122  .>cc?.c>
	defb 03ch,042h,099h,0a1h,0a1h,099h,042h,03ch	; 412a  <B....B<
	defb 000h,003h,003h,003h,003h,003h,003h,003h	; 4132  ........
	defb 01ch,038h,070h,0e1h,0cdh,0cdh,0fdh,079h	; 413a  .8p....y
	defb 000h,000h,000h,0eeh,06bh,06bh,06bh,0ebh	; 4142  ....kkk.
	defb 000h,000h,000h,073h,01ah,07ah,05ah,07ah	; 414a  ...s.zZz
	defb 000h,003h,000h,0f3h,05bh,05bh,05bh,05bh	; 4152  ....[[[[
	defb 000h,000h,000h,000h,07eh,000h,000h,000h	; 415a  ....~...
	defb 000h,01ch,036h,063h,063h,07fh,063h,063h	; 4162  ..6cc.cc
	defb 000h,07eh,063h,063h,07eh,063h,063h,07eh	; 416a  .~cc~cc~
	defb 000h,03eh,063h,060h,060h,060h,063h,03eh	; 4172  .>c```c>
	defb 000h,07ch,066h,063h,063h,063h,066h,07ch	; 417a  .|fcccf|
	defb 000h,07fh,060h,060h,07eh,060h,060h,07fh	; 4182  ..``~``.
	defb 000h,07fh,060h,060h,07eh,060h,060h,060h	; 418a  ..``~```
	defb 000h,03eh,063h,060h,067h,063h,063h,03fh	; 4192  .>c`gcc?
	defb 000h,063h,063h,063h,07fh,063h,063h,063h	; 419a  .ccc.ccc
	defb 000h,03ch,018h,018h,018h,018h,018h,03ch	; 41a2  .<.....<
	defb 000h,01fh,006h,006h,006h,006h,066h,03ch	; 41aa  ......f<
	defb 000h,063h,066h,06ch,078h,07ch,06eh,067h	; 41b2  .cflx|ng
	defb 000h,060h,060h,060h,060h,060h,060h,07fh	; 41ba  .``````.
	defb 000h,063h,077h,07fh,07fh,06bh,063h,063h	; 41c2  .cw..kcc
	defb 000h,063h,073h,07bh,07fh,06fh,067h,063h	; 41ca  .cs{.ogc
	defb 000h,03eh,063h,063h,063h,063h,063h,03eh	; 41d2  .>ccccc>
	defb 000h,07eh,063h,063h,063h,07eh,060h,060h	; 41da  .~ccc~``
	defb 000h,03eh,063h,063h,063h,06fh,066h,03dh	; 41e2  .>cccof=
	defb 000h,07eh,063h,063h,062h,07ch,066h,063h	; 41ea  .~ccb|fc
	defb 000h,03eh,063h,060h,03eh,003h,063h,03eh	; 41f2  .>c`>.c>
	defb 000h,07eh,018h,018h,018h,018h,018h,018h	; 41fa  .~......
	defb 000h,063h,063h,063h,063h,063h,063h,03eh	; 4202  .cccccc>
	defb 000h,063h,063h,063h,063h,036h,01ch,008h	; 420a  .cccc6..
	defb 000h,063h,063h,06bh,06bh,07fh,077h,022h	; 4212  .cckk.w"
	defb 000h,063h,076h,03ch,01ch,01eh,037h,063h	; 421a  .cv<..7c
	defb 000h,066h,066h,07eh,03ch,018h,018h,018h	; 4222  .ff~<...
	defb 000h,07fh,007h,00eh,01ch,038h,070h,07fh	; 422a  .....8p.
	defb 000h,024h,024h,024h,000h,000h,000h,000h	; 4232  .$$$....
	defb 000h,000h,040h,049h,05ah,073h,052h,059h	; 423a  ..@IZsRY	DISCO: datos distintos del cartucho (datos fuente) (desde 0x423B, 31 bytes)
	defb 000h,000h,000h,092h,052h,0ceh,002h,0dch	; 4242  ....R...
	defb 000h,000h,002h,000h,08ah,0aah,0aah,0dah	; 424a  ........
	defb 000h,000h,008h,048h,0eeh,04ah,04ah,06ah	; 4252  ...H.JJj

; ----------------------------------------------------------------------
; DATOS rotulo_del_marcador: Lista formato A del marco del marcador: "1P" en
;   la fila 0 columna 2, "HI" en la 12 y "STAGE" en la 22, cada uno con el
;   tile 0x40 detras como separador. La pinta 0x482B al refrescar el marcador.
;   0x425a..0x426f  (21 bytes)
DATA_rotulo_del_marcador:
	defb 00ch,038h,048h,049h,040h,0feh,016h,038h,053h,054h,041h,047h,045h,040h,0feh,002h	; 425a  .8HI@..8STAGE@..
	defb 038h,031h,050h,040h,0ffh	; 426a

; ----------------------------------------------------------------------
; DATOS rotulo_2p: Lista formato A: "2P" en la fila 1 columna 2. Solo se pinta
;   si hay segundo jugador (bit 5 de 0xE002, comprobado en 0x4831).
;   0x426f..0x4275  (6 bytes)
DATA_rotulo_2p:
	defb 022h,038h,032h,050h,040h,0ffh	; 426f

; ----------------------------------------------------------------------
; DATOS rotulos_del_menu: Listas formato A del titulo y del menu NUEVO del
;   disco: "(c) Konami 1984", "PLAY SELECT" y las cuatro lineas que se eligen
;   con las teclas 1 a 4: "1-key 1PLAYER with JOYSTICK", "2-key 2PLAYERS with
;   JOYSTICK", "3-key 1PLAYER with KEYBOARD", "4-key 2PLAYERS with KEYBOARD"
;   (letras en los caracteres 0xD1-0xEA, A = 0xD1; "-key" son 0xD0 0xEC 0xED y
;   "with" 0xEE 0xEF). Las pintan 0x43E8 y 0x4918. Cotejado con la VRAM de
;   openMSX (tools/omsx_billiards.tcl). En el cartucho, los rotulos de
;   0x42D1-0x435E (PLAY SELECT, 1 PLAYER...)
;   0x4275..0x4301  (140 bytes)
DATA_rotulos_del_menu:
	defb 00bh,039h,03ah,03bh,03ch,03dh,03eh,03fh,000h,031h,039h,038h,034h,0ffh,0abh,039h	; 4275  .9:.<=>?.1984..9	DISCO: datos distintos del cartucho (datos rotulo_copyright) (desde 0x4278, 5 bytes)
	defb 050h,04ch,041h,059h,000h,053h,045h,04ch,045h,043h,054h,0feh,004h,03ah,0c1h,0d0h	; 4285  PLAY.SELECT..:..	DISCO: datos distintos del cartucho (datos rotulo_play_select) (desde 0x4290, 112 bytes)
	defb 0ech,0edh,000h,0c1h,0e0h,0dch,0d1h,0e9h,0d5h,0e2h,000h,000h,0eeh,0efh,000h,0dah	; 4295  ................
	defb 0dfh,0e9h,0e3h,0e4h,0d9h,0d3h,0dbh,0feh,044h,03ah,0c2h,0d0h,0ech,0edh,000h,0c2h	; 42a5  ........D:......
	defb 0e0h,0dch,0d1h,0e9h,0d5h,0e2h,0e3h,000h,0eeh,0efh,000h,0dah,0dfh,0e9h,0e3h,0e4h	; 42b5  ................
	defb 0d9h,0d3h,0dbh,0feh,084h,03ah,0c3h,0d0h,0ech,0edh,000h,0c1h,0e0h,0dch,0d1h,0e9h	; 42c5  .....:..........
	defb 0d5h,0e2h,000h,000h,0eeh,0efh,000h,0dbh,0d5h,0e9h,0d2h,0dfh,0d1h,0e2h,0d4h,0feh	; 42d5  ................
	defb 0c4h,03ah,0c4h,0d0h,0ech,0edh,000h,0c2h,0e0h,0dch,0d1h,0e9h,0d5h,0e2h,0e3h,000h	; 42e5  .:..............
	defb 0eeh,0efh,000h,0dbh,0d5h,0e9h,0d2h,0dfh,0d1h,0e2h,0d4h,0ffh	; 42f5  ............

; ----------------------------------------------------------------------
; DATOS rotulo_game_over_y_player: Lista formato A de dos entradas que pinta
;   0x4503 del cartucho al acabarse las bolas: "GAME OVER" en la fila 11
;   columna 11 (destino 0x396B, con dos tiles 0 de separacion en medio) y,
;   tras el 0xFE, "PLAYER" en la fila 9 columna 12 (destino 0x392C). El aviso
;   de turno del estado 9 NO usa el interprete: 0x4469 copia a pelo los seis
;   tiles que hay en 0x4310 -el "PLAYER" ya sin su cabecera de destino- a la
;   VRAM 0x386C, que es la fila 3 columna 12, y le pega el digito del jugador
;   en la columna 19.
;   0x4301..0x4317  (22 bytes)
DATA_rotulo_game_over_y_player:
	defb 06bh,039h,047h,041h,04dh,045h,000h,000h,04fh,056h,045h,052h,0feh,02ch,039h,050h	; 4301  k9GAME..OVER.,9P
	defb 04ch,041h,059h,045h,052h,0ffh	; 4311

; ----------------------------------------------------------------------
; DATOS raya_y_software: Lista FORMATO B del titulo (la unica de texto en ese
;   formato; la pinta 0x438D del cartucho con 0x4965 del cartucho): doce tiles
;   0x1B seguidos en la fila 10 -la raya bajo el logo- y los ocho literales
;   "SOFTWARE" en la fila 11.
;   0x4317..0x4328  (17 bytes)
DATA_raya_y_software:
	defb 04ah,039h,00ch,01bh,0ffh,06ch,039h,088h,053h,04fh,046h,054h,057h,041h,052h,045h	; 4317  J9...l9.SOFTWARE
	defb 000h	; 4327

; ======================================================================
; CODIGO 0x4328..0x4341  (25 bytes)
; ======================================================================


avanza_el_juego:		; El paso de juego que corre dentro de la interrupcion: incrementa el contador de cuadros (0xE003) y despacha el estado (0xE000) por la tabla de 0x4350 del cartucho
	ld hl,0e003h		;4328
	inc (hl)			;432b
	ld a,(0e000h)		;432c   ; los estados por debajo del 8 son la pantalla del titulo y el menu
	cp 00bh		;432f   ; DISCO: lo mismo en otro orden: primero el parpadeo del jugador del turno (estado 11 o mas) y despues el menu, ahora por teclas 1-4 (estado < 8); el estado queda en C, en el cartucho en la pila (push af / pop af)
	call nc,parpadea_el_jugador_del_turno		;4331
	ld a,(0e000h)		;4334
	ld c,a			;4337
	cp 008h		;4338
	call c,menu_por_teclas_1_a_4		;433a
	ld a,c			;433d
	call despachador		;433e   ; la tabla de las dieciseis palabras va justo detras, sin etiqueta ni puntero

; ----------------------------------------------------------------------
; DATOS tabla_de_estados: Los dieciseis estados del juego (0xE000, de 0 a 15)
;   que reparte el despachador de 0x433E: estado_0_prepara_el_titulo,
;   estado_1_sube_el_logo... estado_14_tras_el_game_over; en el cartucho la
;   tabla estaba en 0x4350
;   0x4341..0x4361  (32 bytes)
DATA_tabla_de_estados:
	defb 061h,043h,072h,043h,085h,043h,06bh,045h,097h,043h,0a2h,043h,0aeh,043h,0b8h,043h	; 4341  aCrC.CkE.C.C.C.C
	defb 0f4h,043h,04eh,044h,083h,044h,09dh,044h,0b1h,044h,004h,045h,02ch,045h,04eh,045h	; 4351  .CND.D.D.D.E,ENE

; ======================================================================
; CODIGO 0x4361..0x443d  (220 bytes)
; ======================================================================


estado_0_prepara_el_titulo:		; Programa los registros del VDP y arma la subida del logo: 14 pasos (0xE00A) desde la fila 21 (0xE00E=0x3AAA)
	ld a,00eh		;4361   ; catorce filas de subida para el logotipo
	ld (0e00ah),a		;4363
	ld hl,03aaah		;4366   ; 0x3AAA: nombres 0x7800 + 0x2AA, o sea la fila 21 columna 10
	ld (0e00eh),hl		;4369
	call programa_los_registros_del_vdp		;436c   ; el titulo necesita el VDP tal y como lo dejo el arranque
	jp solo_pasa_de_estado		;436f   ; DISCO: 51 bytes distintos del cartucho, con bytes de mas o de menos (tras estado_0_prepara_el_titulo) | sin contador: el estado 1 va por su cuenta
estado_1_sube_el_logo:		; Cada dos cuadros pinta el logotipo KONAMI una fila mas arriba (0x493E); al llegar pinta la raya y SOFTWARE (lista 0x4317) y pasa
	ld a,(0e003h)		;4372
	rra			;4375   ; el bit 0 del contador de cuadros al acarreo
	ret nc			;4376   ; un cuadro si y otro no: el logo sube a la mitad de velocidad
	call sube_el_logo_konami		;4377
	ret nz			;437a   ; devuelve no-cero mientras le queden filas
	ld hl,04317h		;437b   ; la raya y el SOFTWARE de debajo, ya en su sitio definitivo
	call pinta_lista_formato_b		;437e
	xor a			;4381   ; contador a cero, que son 256 cuadros de espera en el estado 2
	jp pasa_con_este_contador		;4382
estado_2_despeja_el_titulo:		; Agota el contador 0xE004, restaura el borde, borra sprites y tabla de nombres (0x43CD) y pasa
	ld hl,0e004h		;4385
	dec (hl)			;4388
	ret nz			;4389
	call restaura_el_borde		;438a   ; el borde vuelve a negro
	xor a			;438d
	ld (0e00ah),a		;438e
	call borra_sprites_y_nombres		;4391
	jp solo_pasa_de_estado		;4394   ; y al estado 3, que solo es un `inc`: la tabla lo manda a 0x456B
rearma_el_titulo:		; Lo llama el teclado fuera del menu: pinta la pantalla del titulo entera de golpe (0x48F2) y salta al estado 5, el menu
	call despliega_el_logo_grande		;4397   ; el atajo del teclado: la misma pantalla pero sin animacion
	ret c			;439a
	call pinta_los_rotulos_del_menu		;439b
	xor a			;439e
	jp pasa_con_este_contador		;439f
L_43A2:
	ld hl,0e004h		;43a2
	dec (hl)			;43a5
	ret nz			;43a6   ; mientras no se agote, aqui se queda esperando teclas
	xor a			;43a7
	ld (0e00bh),a		;43a8   ; 0xE00B a cero: al volver por el estado 7 sera para el attract
	jp pasa_al_estado_siguiente		;43ab
estado_6_cortina_hacia_la_partida:		; Corre la cortina de borrado (0x472A) y al terminar entra en el modo de juego (0x48EA)
	call cortina_de_borrado		;43ae   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ret p			;43b1   ; signo positivo mientras a la cortina le queden columnas
	call arranca_el_modo_de_juego		;43b2   ; con la pantalla ya negra, entra la partida
	jp pasa_al_estado_siguiente		;43b5
estado_7_vuelta_al_titulo:		; Segun 0xE00B: arranca el modulo del attract (0x5EA2) o corre la cortina y vuelve al estado 0
	ld a,(0e00bh)		;43b8
	or a			;43bb   ; 0xE00B dice de que vuelta se trata
	jr nz,cortina_y_vuelta_al_estado_0		;43bc
	jp salta_al_modulo_de_la_mesa		;43be   ; a cero, la que sale del menu: arranca el attract
cortina_y_vuelta_al_estado_0:
	call cortina_de_borrado		;43c1   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ret p			;43c4
	xor a			;43c5
	ld (0e00bh),a		;43c6   ; gastado el aviso
	ld (0e000h),a		;43c9   ; y a empezar de nuevo por el estado 0
	ret			;43cc
borra_sprites_y_nombres:		; Corta la lista de sprites (0xD0 en 0x7B00) y pone a cero la tabla de nombres entera
	ld de,07b00h		;43cd   ; DISCO: 52 bytes distintos del cartucho, con bytes de mas o de menos (tras borra_sprites_y_nombres) | 0x7B00 son los atributos de sprite
	ld a,0d0h		;43d0   ; una Y de 0xD0 corta la lista: el VDP no dibuja ni ese sprite ni los siguientes
	call escribe_en_vram		;43d2
	ld de,07800h		;43d5   ; la tabla de nombres
	ld bc,00300h		;43d8   ; 24 filas por 32 columnas
	xor a			;43db
	jp rellena_vram		;43dc
L_43DF:
	xor a			;43df
	ld (0e00ah),a		;43e0   ; el contador de filas del logo, a cero
suelta_el_logo_sin_parar:
	call despliega_el_logo_grande		;43e3   ; la version de golpe: se le llama en bucle
	jr c,suelta_el_logo_sin_parar		;43e6   ; hasta que suelta el acarreo
	ld hl,04275h		;43e8   ; el copyright de 1984
	call pinta_lista_formato_a		;43eb
pinta_los_rotulos_del_menu:
	ld hl,04283h		;43ee   ; los tres rotulos del menu, la entrada que tambien usa el estado 4
	jp pinta_lista_formato_a		;43f1
L_43F4:
	ld a,(0e201h)		;43f4
	dec a			;43f7
	jr z,parpadea_la_opcion_elegida		;43f8
	dec a			;43fa
	jr z,$+70		;43fb
	call borra_sprites_y_nombres		;43fd
	call L_43DF		;4400
	ld a,050h		;4403   ; 0x50 cuadros de parpadeo
	ld (0e004h),a		;4405
	ld a,08dh		;4408
	call 0c82ch		;440a   ; DISCO: 5 bytes distintos del cartucho, con bytes de mas o de menos (tras estado_8_confirma_la_seleccion)
	call restaura_el_borde		;440d
pasa_al_submodo_siguiente:
	ld hl,0e201h		;4410   ; y al submodo siguiente
	inc (hl)			;4413
	ret			;4414
parpadea_la_opcion_elegida:
	ld hl,0e004h		;4415
	dec (hl)			;4418   ; agotado el parpadeo, al submodo 2
	jr z,pasa_al_submodo_siguiente		;4419
	ld a,(hl)			;441b   ; DISCO: 50 bytes distintos del cartucho, con bytes de mas o de menos (tras parpadea_la_opcion_elegida)
	and 008h		;441c
	jr nz,L_43DF		;441e
	ld a,(0e002h)		;4420
	rra			;4423
	rra			;4424
	rra			;4425
	rra			;4426
	and 003h		;4427
	ld hl,0443dh		;4429
	call suma_a_a_hl		;442c
	ld a,(hl)			;442f
	ld de,03a00h		;4430
	call suma_a_a_de		;4433
	ld bc,00020h		;4436
	xor a			;4439
	jp rellena_vram		;443a

; ----------------------------------------------------------------------
; DATOS filas_a_borrar: Cuatro desplazamientos de fila (0x00, 0x80, 0x40,
;   0xC0) que 0x4429 suma a 0x3A00 segun dos bits de 0xE002 para borrar 32
;   caracteres de la tabla de nombres. En el cartucho estos cuatro bytes
;   estaban en 0x4462 y nadie los leia: el disco los usa
;   0x443d..0x4441  (4 bytes)
DATA_filas_a_borrar:
	defb 000h,080h,040h,0c0h	; 443d

; ======================================================================
; CODIGO 0x4441..0x45a5  (356 bytes)
; ======================================================================


L_4441:
	call prepara_la_partida		;4441
	ld a,(0e000h)		;4444
	xor a			;4447
	ld (0e00ch),a		;4448   ; la fisica, parada
	jp pasa_al_estado_siguiente		;444b
estado_9_saca_bola:		; Gasta una bola de reserva (0xE050), refresca el marcador y, con dos jugadores, pinta PLAYER y el numero del que entra
	ld hl,0e1fbh		;444e   ; 0xE1FB dice si esta entrada lleva cortina
	ld a,(hl)			;4451
gasta_la_bandera_de_cortina:
	ld (hl),000h		;4452   ; se gasta al leerlo: solo vale para una vuelta
	and a			;4454
	jr nz,gasta_bola_y_avisa_del_turno		;4455   ; puesto a uno, se salta la cortina (viene de un cambio de jugador)
	call cortina_de_borrado		;4457   ; a cero, primero se borra la pantalla columna a columna
	ret p			;445a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
gasta_bola_y_avisa_del_turno:
	ld hl,0e050h		;445b   ; 0xE050: las bolas de reserva
	dec (hl)			;445e   ; sacar cuesta una
	call refresca_el_marcador		;445f
	ld a,(0e002h)		;4462
	and 020h		;4465   ; el bit 5 de 0xE002: hay segundo jugador
	jr z,fija_la_espera_de_entrada		;4467
	ld hl,04310h		;4469   ; 0x4310 no es una lista: son los seis tiles de PLAYER, sin la cabecera de destino que llevan delante
	ld bc,00006h		;446c
	ld de,0386ch		;446f   ; 0x386C = fila 3, columna 12; el aviso del turno va arriba, no donde el GAME OVER
	call L_46DB		;4472   ; copia cruda, sin pasar por el interprete
	ld hl,00006h		;4475   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | copia_a_vram no mueve DE, asi que la suma se hace aqui
	add hl,de			;4478
	ex de,hl			;4479
	call pinta_el_digito_del_jugador		;447a   ; y detras el 1 o el 2 del jugador
	ld a,04fh		;447d
fija_la_espera_de_entrada:
	inc a			;447f   ; sin segundo jugador se llega con A a cero: un solo cuadro de espera y a la mesa
	jp pasa_con_este_contador		;4480
estado_10_monta_la_mesa:		; Borra el aviso de PLAYER y coloca las bolas en su posicion inicial (0x45DB)
	ld hl,0e004h		;4483
	dec (hl)			;4486
	jp nz,refresca_sin_tocar_la_fisica		;4487   ; mientras se lee el PLAYER n, los sprites siguen refrescandose
borra_el_aviso_y_coloca:
	xor a			;448a
	ld (0e00ah),a		;448b
	ld bc,00008h		;448e   ; ocho tiles desde 0x386C: PLAYER, el hueco y el digito
	ld de,0386ch		;4491
	call rellena_vram		;4494
	call coloca_las_bolas		;4497   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y las bolas a su sitio
	jp pasa_al_estado_siguiente		;449a
estado_11_la_tacada:		; Refresca los sprites de las bolas (0x464A) y espera a que la fisica diga: 0xE00C en marcha, y 0xE00D distinto de cero manda al estado 15
	call refresca_los_sprites		;449d
	ld hl,0e00ch		;44a0   ; 0xE00C: la fisica en marcha
	xor a			;44a3
	cp (hl)			;44a4
	jp nz,solo_pasa_de_estado		;44a5   ; se ha movido algo, asi que la tacada ha terminado
	inc hl			;44a8
	cp (hl)			;44a9   ; 0xE00D: la mesa se ha quedado limpia
	ret z			;44aa   ; nada que decidir, sigue la tacada
	ld a,00fh		;44ab   ; estado 15: mesa completada
	ld (0e000h),a		;44ad
	ret			;44b0
estado_12_fin_de_tacada:		; Espera a que se apague el canal de sonido y decide: sin bolas de reserva es el GAME OVER (musica, cortina, cartel y estado 13); con ellas restablece los intentos y vuelve a sacar por el estado 9, o le pasa el turno al otro si conserva bolas
	ld a,(0e024h)		;44b1   ; 0xE024 es el canal de sonido de mas peso
	cp 005h		;44b4   ; el 5 es el golpe de bola: hasta que no acabe no se decide nada
	ret z			;44b6
	ld a,(0e1adh)		;44b7   ; 0xE1AD: la blanca cayo en una tronera
	and a			;44ba
	call nz,devuelve_las_bolas_a_la_mesa		;44bb
	ld a,001h		;44be
	ld (0e1b6h),a		;44c0   ; 0xE1B6 a uno: la proxima llamada a coloca_las_bolas NO recolocara
	xor a			;44c3
	ld (0e00ch),a		;44c4   ; la fisica, parada
	ld hl,0e050h		;44c7
	or (hl)			;44ca   ; quedan bolas de reserva?
	jr nz,decide_si_sigue_o_cambia		;44cb   ; si quedan, la partida sigue
	ld a,(0e024h)		;44cd
	cp 08ah		;44d0   ; no repetir la musica si ya esta sonando
	jr z,cortina_del_game_over		;44d2
	ld a,08ah		;44d4   ; 0x8A: la musica del final
	call 0c82ch		;44d6   ; DISCO: la musica 0x8A va al gancho 0xC82C (el sonido del disco, SCC si hay cartucho de sonido) en vez de a pide_un_sonido del cartucho; lo demas, igual con las direcciones recolocadas
cortina_del_game_over:
	xor a			;44d9
	ld (0e053h),a		;44da   ; y se acabo el credito
	call cortina_de_borrado		;44dd
	ret p			;44e0
	ld hl,04301h		;44e1   ; el cartel GAME OVER con el numero de jugador
	call pinta_cartel_y_numero_de_jugador		;44e4
	ld a,00dh		;44e7   ; 0x0D, que el `inc` de L_458D convierte en el estado 14
	ld (0e000h),a		;44e9
	xor a			;44ec
	jp pasa_con_este_contador		;44ed   ; contador a cero: 256 cuadros de cartel
decide_si_sigue_o_cambia:
	call restablece_los_intentos		;44f0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | los intentos de la bola siguiente, otra vez a dos
	ld hl,0e080h		;44f3   ; 0xE080 y 0xE082: las reservas y el credito del OTRO jugador
	ld a,(hl)			;44f6
	inc hl			;44f7
	inc hl			;44f8
	or (hl)			;44f9
	ld hl,0e1fbh		;44fa
	ld (hl),001h		;44fd   ; de entrada, la siguiente entrada sin cortina
	jr nz,solo_pasa_de_estado		;44ff   ; al otro le queda algo, asi que le toca: estado 13
	dec (hl)			;4501   ; no queda nadie mas, asi que se sigue con cortina
	jr vuelve_a_sacar_bola		;4502
L_4504:
	ld hl,0e050h		;4504   ; la terna del jugador que sale
	ld de,0e080h		;4507   ; y la del que entra
	call intercambia_un_byte		;450a   ; intercambia las bolas de reserva
	inc hl			;450d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | SALTA 0xE051: el numero de fase NO se intercambia, los dos jugadores comparten el mismo
	call intercambia_un_byte		;450e   ; el umbral de la bola extra
	call intercambia_un_byte		;4511   ; y el credito
	ld hl,0e002h		;4514
	ld a,(hl)			;4517
	xor 080h		;4518   ; el bit 7 de 0xE002 es de quien es el turno
	ld (hl),a			;451a
	ld hl,0e1fbh		;451b
	ld a,(hl)			;451e
	xor 001h		;451f   ; y la bandera de la cortina se conmuta: quien entra por aqui si la ve
	ld (hl),a			;4521
	jr vuelve_a_sacar_bola		;4522
intercambia_un_byte:
	ld b,(hl)			;4524   ; el intercambio de un byte, con los dos punteros avanzando
	ld a,(de)			;4525
	ld (hl),a			;4526
	ld a,b			;4527
	ld (de),a			;4528
	inc hl			;4529
	inc de			;452a
	ret			;452b
estado_14_tras_el_game_over:		; Deja el cartel un rato: si el otro jugador sigue vivo le pasa el turno; si no, apaga y vuelve al titulo por el estado 7
	ld hl,0e004h		;452c
	dec (hl)			;452f   ; mientras el cartel siga puesto
	ret nz			;4530
	ld a,(0e080h)		;4531   ; las bolas del otro jugador
	or a			;4534
	ld a,00ch		;4535   ; 0x0C, que con el `inc` de abajo da el estado 13
	ld hl,0e1fbh		;4537
	ld (hl),001h		;453a   ; cortina saltada para el que entra
	jr nz,fija_el_estado_y_pasa		;453c   ; le queda vida al otro: se le pasa el turno
	dec (hl)			;453e   ; no queda nadie: se acabo la partida
	ld hl,0e002h		;453f
	res 6,(hl)		;4542   ; fuera el reparto de puertos de joystick, que vuelve a mandar el 1
	ld a,006h		;4544   ; el 6 sirve dos veces: aviso en 0xE00B y estado 6, que con el `inc` da el 7
	ld (0e00bh),a		;4546
fija_el_estado_y_pasa:
	ld (0e000h),a		;4549
	jr pasa_al_estado_siguiente		;454c
estado_15_mesa_completada:		; Bola de reserva de regalo, STAGE+1 en BCD, restablece los intentos y a sacar de nuevo
	ld hl,0e050h		;454e
	inc (hl)			;4551   ; completar la mesa regala una bola
	inc hl			;4552
	ld a,(hl)			;4553
	add a,001h		;4554   ; y sube la fase, en BCD para que el marcador la pinte tal cual
	daa			;4556
	ld (hl),a			;4557
	call restablece_los_intentos		;4558
	xor a			;455b
	ld (0e00dh),a		;455c   ; la mesa ya no esta limpia
vuelve_a_sacar_bola:
	ld a,008h		;455f   ; estado 8 mas el `inc` = 9, a sacar bola
	ld (0e000h),a		;4561
	jr pasa_al_estado_siguiente		;4564
pasa_al_estado_siguiente:		; 0xE004=0x50 y estado+1 (la entrada 0x4568 deja poner otro contador, y 0x456B solo incrementa)
	ld a,050h		;4566   ; 0x50 cuadros, la espera de siempre
pasa_con_este_contador:
	ld (0e004h),a		;4568   ; la entrada con contador a medida
solo_pasa_de_estado:
	ld hl,0e000h		;456b   ; y la que solo pasa de estado
	inc (hl)			;456e
	ret			;456f
pinta_cartel_y_numero_de_jugador:		; Pinta la lista que llega en HL y le anade el digito 1 o 2 segun el bit 7 de 0xE002
	call pinta_lista_formato_a		;4570
pinta_el_digito_del_jugador:
	ld a,(0e002h)		;4573
	rlca			;4576   ; el bit 7 al bit 0
	and 001h		;4577
	add a,031h		;4579   ; 0x31 es el ASCII del uno, que tambien es su numero de tile
	inc de			;457b   ; un hueco entre el rotulo y la cifra
	call escribe_en_vram		;457c
	ret			;457f   ; DISCO: 46 bytes distintos del cartucho, con bytes de mas o de menos (tras pinta_el_digito_del_jugador)
menu_por_teclas_1_a_4:		; DISCO: NUEVO, en vez de lee_las_teclas_del_menu del cartucho: lee la fila 0 del teclado (SNSMAT) y con la tecla 1, 2, 3 o 4 pone 0xE002 a 0x40, 0x60, 0x50 o 0x70 (tabla 0x45A5) y pasa al estado 8, confirmar; sin tecla, vuelve
	xor a			;4580   ; fila 0 del teclado: las teclas 0-7
	push bc			;4581
	call 00141h		;4582   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	pop bc			;4585
	cpl			;4586   ; a 1 lo pulsado
	and 01eh		;4587   ; las teclas 1 a 4 (bits 1-4)
	rra			;4589   ; la tecla 1 da 0, la 2 da 1, la 3 da 3, la 4 da 7
	dec a			;458a
	cp 008h		;458b   ; fuera de la tabla: nada
	ret nc			;458d
	ld hl,045a5h		;458e   ; la tabla de 0x45A5
	call suma_a_a_hl		;4591
	ld a,(hl)			;4594   ; el valor de 0xE002 para esa tecla
	or a			;4595   ; 0: dos teclas a la vez, nada
	ret z			;4596
	ld (0e002h),a		;4597   ; 0xE002: los jugadores (bit 6 y 5) y el bit 4
	xor a			;459a   ; el submodo a cero...
	ld (0e201h),a		;459b
	ld a,008h		;459e   ; ...y el estado 8: confirmar la seleccion
	ld (0e000h),a		;45a0
	pop hl			;45a3   ; sin volver a quien llamo: salta al despachador de estados
	ret			;45a4

; ----------------------------------------------------------------------
; DATOS teclas_del_menu: el 0xE002 de cada tecla: 1 = 0x40 (un jugador), 2 =
;   0x60 (dos), 3 = 0x50, 4 = 0x70; los ceros son dos teclas a la vez
;   0x45a5..0x45ad  (8 bytes)
DATA_teclas_del_menu:
	defb 040h,060h,000h,050h,000h,000h,000h,070h	; 45a5  @`.P...p

; ======================================================================
; CODIGO 0x45ad..0x45d7  (42 bytes)
; ======================================================================


prepara_la_partida:		; Borra los marcadores y las variables (0xE043-0xE1FA), copia los valores iniciales y, con dos jugadores, arma la terna del segundo
	ld hl,0e043h		;45ad   ; desde 0xE043
	ld de,0e044h		;45b0
	ld bc,001b8h		;45b3   ; hasta 0xE1FB: marcadores, bolas y todo el estado de la mesa
	ld (hl),000h		;45b6
	ldir		;45b8
	ld hl,045d7h		;45ba   ; los cuatro valores de arranque
	ld de,0e050h		;45bd
	ld bc,00004h		;45c0
	ldir		;45c3
	ld a,(0e002h)		;45c5
	bit 5,a		;45c8   ; hay segundo jugador?
	ret z			;45ca
	ld hl,0e080h		;45cb
	ld (hl),003h		;45ce   ; tres bolas para el, igual que el primero
	inc hl			;45d0
	ld (hl),001h		;45d1   ; su umbral de bola extra
	inc hl			;45d3
	ld (hl),002h		;45d4   ; y sus dos creditos
	ret			;45d6

; ----------------------------------------------------------------------
; DATOS valores_iniciales_de_la_partida: Los cuatro bytes que 0x45BA copia a
;   0xE050-0xE053 al empezar: BALL=3 (las bolas blancas de reserva del
;   marcador), 0xE051=1, 0xE052=1 (el umbral en millares BCD de la siguiente
;   bola extra) y 0xE053=2.
;   0x45d7..0x45db  (4 bytes)
DATA_valores_iniciales_de_la_partida:
	defb 003h,001h,001h,002h	; 45d7

; ======================================================================
; CODIGO 0x45db..0x462a  (79 bytes)
; ======================================================================


coloca_las_bolas:		; Pinta la mesa y reparte los ocho registros de 0x462A en los registros de bola de 0xE100 (dieciseis bytes por bola)
	call pinta_la_mesa		;45db   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | el fieltro y las bandas
	call pinta_la_barra_de_fuerza		;45de
	ld hl,0e1b6h		;45e1   ; 0xE1B6 lo pone el fin de tacada: entonces las bolas se quedan donde estan
	ld a,(hl)			;45e4
	ld (hl),000h		;45e5   ; se gasta al leerlo
	and a			;45e7
	ret nz			;45e8   ; puesto, solo habia que repintar la mesa
	ld (0e1f9h),a		;45e9
	ld hl,0e1d7h		;45ec   ; los siete bytes de 0xE1D7
	ld b,007h		;45ef
borra_los_siete_de_e1d7:
	ld (hl),000h		;45f1
	inc hl			;45f3
	djnz borra_los_siete_de_e1d7		;45f4
	call pinta_las_bolas_embocadas		;45f6
	ld hl,0e100h		;45f9   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | los registros de bola, de dieciseis bytes cada uno
	ld de,0462ah		;45fc   ; la tabla de arranque, de cuatro bytes por bola
	ld b,008h		;45ff   ; las ocho bolas
coloca_una_bola:
	ld (hl),0ffh		;4601   ; el byte +0 a 0xFF: la bola entra en juego
	ld a,004h		;4603   ; al +4
	call suma_a_a_hl		;4605
	ld a,(de)			;4608   ; la Y
	ld (hl),a			;4609
	inc hl			;460a
	inc de			;460b
	inc hl			;460c   ; al +6
	ld a,(de)			;460d   ; la X
	inc de			;460e
	ld (hl),a			;460f
	ld a,005h		;4610   ; al +11
	call suma_a_a_hl		;4612
	ld a,(de)			;4615   ; el numero de patron
	inc de			;4616
	ld (hl),a			;4617
	inc hl			;4618
	ld a,(de)			;4619   ; y el color, en el +12
	inc de			;461a
	ld (hl),a			;461b
	ld a,004h		;461c   ; al +16, la bola siguiente
	call suma_a_a_hl		;461e
	djnz coloca_una_bola		;4621
	ld hl,0e100h		;4623   ; 0xE194 apunta a la bola en juego, y se empieza por la blanca
	ld (0e194h),hl		;4626
	ret			;4629

; ----------------------------------------------------------------------
; DATOS posiciones_iniciales_de_las_bolas: Ocho registros de cuatro bytes (Y,
;   X, numero de patron, color) que el bucle de 0x4601 reparte por los
;   registros de bola de 0xE100, de dieciseis bytes cada uno: el +0 a 0xFF (la
;   bola entra en juego), la Y en el +4, la X en el +6, el patron en el +11 y
;   el color en el +12. La bola blanca sale en Y=0x70 X=0x40 y el triangulo de
;   colores en X=0x98, 0xA5 y 0xB2, mas la octava entrada en Y=0x80 X=0xE1,
;   fuera del pano. Los patrones van de 4 en 4 porque los sprites son de
;   16x16, y el color es el del palo de cada bola.
;   0x462a..0x464a  (32 bytes)
DATA_posiciones_iniciales_de_las_bolas:
	defb 070h,040h,000h,00fh	; 462a
	defb 070h,098h,004h,008h	; 462e
	defb 068h,0a5h,008h,009h	; 4632
	defb 078h,0a5h,00ch,00eh	; 4636
	defb 060h,0b2h,010h,00ah	; 463a
	defb 070h,0b2h,014h,007h	; 463e
	defb 080h,0b2h,018h,00bh	; 4642
	defb 080h,0e1h,01ch,00fh	; 4646

; ======================================================================
; CODIGO 0x464a..0x46cc  (130 bytes)
; ======================================================================


refresca_los_sprites:		; Vuelca el estado de las bolas de 0xE100 a los atributos de sprite de la VRAM
	call paso_de_la_partida		;464a   ; la mira tambien es un sprite: los dos grupos de cuatro cubren las ocho entradas
refresca_sin_tocar_la_fisica:
	ld a,(0e00ah)		;464d   ; la entrada que usa el estado 10 mientras espera: refresca sin tocar la fisica
	and a			;4650   ; 0xE00A distinto de cero: hay una animacion pintando y los sprites no se tocan
	ret nz			;4651
	ld de,07b00h		;4652   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | los atributos de sprite
	call L_4061		;4655
	ld a,(0e003h)		;4658   ; el contador de cuadros decide el orden
	ld c,a			;465b
	rra			;465c   ; su bit 0 al acarreo
	ld hl,0e104h		;465d   ; 0xE104: la Y de la primera bola
	jr nc,vuelca_los_dos_grupos		;4660
	ld hl,0e144h		;4662   ; 0xE144: la Y de la quinta
vuelca_los_dos_grupos:
	di			;4665   ; los dieciseis bytes tienen que salir de un tiron: el VDP va autoincrementando
	call vuelca_cuatro_bolas		;4666
	rr c		;4669   ; el mismo bit 0, otra vez al acarreo
	ld hl,0e144h		;466b   ; y el reparto se invierte
	jr nc,vuelca_el_segundo_grupo		;466e
	ld hl,0e104h		;4670
vuelca_el_segundo_grupo:
	call vuelca_cuatro_bolas		;4673   ; asi que cada cuadro se turna que grupo de cuatro bolas va primero en la lista
	ei			;4676
	ret			;4677
vuelca_cuatro_bolas:		; Escribe de un tiron los dieciseis bytes de cuatro sprites por el puerto de datos: de cada registro de bola saca la Y (+4), la X (+6), el patron (+11) y el color (+12), y salta al +16 para la siguiente.
	ld a,(00007h)		;4678   ; cada bola son cuatro bytes seguidos en la VRAM
	exx			;467b
	ld c,a			;467c
	exx			;467d
	ld b,004h		;467e   ; cuatro bolas por pasada
vuelca_los_cuatro_bytes_de_una_bola:
	ld a,(hl)			;4680   ; la Y, en el +4 del registro de bola
	exx			;4681
	out (c),a		;4682
	exx			;4684
	inc hl			;4685   ; al +6
	inc hl			;4686
	ld a,(hl)			;4687   ; la X
	exx			;4688
	out (c),a		;4689
	exx			;468b
	ld a,005h		;468c   ; al +11
	call suma_a_a_hl		;468e
	ld a,(hl)			;4691   ; el numero de patron
	exx			;4692
	out (c),a		;4693
	exx			;4695
	inc hl			;4696   ; al +12
	ld a,(hl)			;4697   ; el color
	exx			;4698
	out (c),a		;4699
	exx			;469b
	ld a,008h		;469c   ; al +16, el registro de la bola siguiente
	call suma_a_a_hl		;469e
	djnz vuelca_los_cuatro_bytes_de_una_bola		;46a1   ; DISCO: al gancho en vez de `djnz vuelca_los_cuatro_bytes_de_una_bola`
	ret			;46a3
monta_la_pantalla:		; Programa los ocho registros del VDP y escribe 0xB8 en el registro 7 del PSG, que es el mezclador: abre los tres canales de tono, corta los tres de ruido y deja el puerto A de entrada (el joystick) y el B de salida. Lo que mantiene el chip callado son los volumenes, que estan a cero. Luego borra los 16 KB de VRAM de un golpe.
	call programa_los_registros_del_vdp		;46a4
	ld a,007h		;46a7   ; registro 7 del PSG: el mezclador
	ld e,0b8h		;46a9   ; 0xB8 abre los tres canales de tono, corta los tres de ruido y deja el puerto A de entrada para el joystick
	call 00093h		;46ab   ; BIOS WRTPSG - Writes data to PSG-register
	call 0c8dbh		;46ae   ; DISCO: al gancho (inicia_scc) en vez de el cartucho
	ld de,00000h		;46b1   ; los 16 KB enteros de VRAM
	ld bc,04000h		;46b4
	xor a			;46b7
	jp rellena_vram		;46b8
programa_los_registros_del_vdp:		; Escribe los ocho valores de 0x46CC en los registros 0-7
	ld hl,046cch		;46bb   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | los ocho valores estan seguidos
	ld d,008h		;46be
	ld c,000h		;46c0   ; empezando por el registro 0
escribe_un_registro_del_vdp:
	ld b,(hl)			;46c2   ; el valor
	call 00047h		;46c3   ; BIOS WRTVDP - Writes data in the VDP-register | y C dice a que registro va
	inc hl			;46c6
	inc c			;46c7
	dec d			;46c8
	jr nz,escribe_un_registro_del_vdp		;46c9
	ret			;46cb

; ----------------------------------------------------------------------
; DATOS registros_del_vdp: Los ocho valores que 0x46AD del cartucho escribe en
;   los registros 0-7 del VDP al arrancar: 02 E2 0E 7F 07 76 03 E4. Es SCREEN
;   2 con la tabla de nombres en 0x3800 (R2=0x0E), colores en 0x0000
;   (R3=0x7F), patrones en 0x2000 (R4=0x07), atributos de sprites en 0x3B00
;   (R5=0x76), patrones de sprites en 0x1800 (R6=0x03) y borde de color 4, el
;   azul oscuro (R7=0xE4).
;   0x46cc..0x46d4  (8 bytes)
DATA_registros_del_vdp:
	defb 002h,0e2h,00eh,07fh,007h,076h,003h,0e4h	; 46cc  .....v..

; ======================================================================
; CODIGO 0x46d4..0x48e6  (530 bytes)
; ======================================================================


restaura_el_borde:		; Registro 7 = 0xE0
	ld c,007h		;46d4
	ld b,0e0h		;46d6
	jp 00047h		;46d8   ; BIOS WRTVDP - Writes data in the VDP-register
L_46DB:
	set 6,d		;46db   ; DISCO: 7 bytes distintos del cartucho, con bytes de mas o de menos (tras copia_a_vram)
	call L_4061		;46dd
	res 6,d		;46e0
cuerpo_de_copia_a_vram:		; El bucle de copia, sin abrir la VRAM: lo reaprovecha el interprete del formato B para soltar sus tramos de literales.
	ld a,(hl)			;46e2   ; el byte
	exx			;46e3
	out (c),a		;46e4   ; al puerto de datos, que el VDP ya va autoincrementando
	exx			;46e6
	inc hl			;46e7   ; el origen avanza
	dec bc			;46e8
	ld a,b			;46e9   ; y la cuenta baja
	or c			;46ea
	jr nz,cuerpo_de_copia_a_vram		;46eb
	ret			;46ed
rellena_vram:		; Escribe BC veces el byte A desde la direccion DE
	ld h,a			;46ee
	set 6,d		;46ef   ; DISCO: 7 bytes distintos del cartucho, con bytes de mas o de menos (tras rellena_vram)
	call L_4061		;46f1
	res 6,d		;46f4
bucle_de_relleno:
	ld a,h			;46f6   ; siempre el mismo byte
	exx			;46f7
	out (c),a		;46f8
	exx			;46fa
	dec bc			;46fb   ; hasta agotar la cuenta
	ld a,b			;46fc
	or c			;46fd
	jr nz,bucle_de_relleno		;46fe
	ret			;4700
copia_vram_a_vram:		; DISCO: NUEVO: BC bytes de la VRAM en DE a la VRAM en HL, de uno en uno con la BIOS (lee_de_vram, escribe_en_vram)
	call lee_de_vram		;4701   ; DISCO: 41 bytes distintos del cartucho, con bytes de mas o de menos (tras cortina_de_borrado) | lee el byte de DE
	ex de,hl			;4704   ; y lo escribe en HL
	call escribe_en_vram		;4705
	ex de,hl			;4708
	inc hl			;4709   ; los dos avanzan
	inc de			;470a
	dec bc			;470b   ; BC menos uno, hasta cero
	ld a,c			;470c
	or b			;470d
	jr nz,copia_vram_a_vram		;470e
	ret			;4710
colores_a_los_tres_tercios:		; DISCO: NUEVO: el primer tercio de la tabla de colores (0x2000) al segundo (0x2800) y el segundo al tercero (0x3000): los tres iguales
	ld de,02000h		;4711   ; desde el primer tercio...
	ld hl,02800h		;4714   ; ...al segundo
L_4717:
	ld bc,00800h		;4717   ; 2 KB
	call copia_vram_a_vram		;471a
	ld bc,00800h		;471d   ; y del segundo al tercero
	jr copia_vram_a_vram		;4720
patrones_a_los_tres_tercios:		; DISCO: NUEVO: lo mismo con la tabla de patrones (0x0000 a 0x0800 y 0x1000)
	ld de,00000h		;4722
	ld hl,00800h		;4725
	jr L_4717		;4728
cortina_de_borrado:		; Borra la pantalla una columna por cuadro segun el contador de 0xE004; devuelve signo cuando ha terminado
	ld a,001h		;472a   ; 0xE00A a uno: mientras corre la cortina, los sprites no se refrescan
	ld (0e00ah),a		;472c
	ld d,038h		;472f   ; la tabla de nombres
	ld hl,0e004h		;4731
	ld b,018h		;4734   ; 24 filas de alto
	bit 6,(hl)		;4736   ; el bit 6 de 0xE004 hace de conmutador entre las dos mitades de cada paso
	jr nz,segunda_mitad_del_paso_de_cortina		;4738
	ld a,01fh		;473a   ; la columna 31 menos el contador: la cortina viene tambien desde la derecha
	sub (hl)			;473c
	ld e,a			;473d
	set 6,(hl)		;473e   ; y deja marcado que la proxima vez toca la otra
	jr cortina_recorta_por_el_marcador		;4740
segunda_mitad_del_paso_de_cortina:
	res 6,(hl)		;4742   ; la segunda mitad del paso
	dec (hl)			;4744   ; y aqui es donde el contador baja de verdad, un cuadro de cada dos
	ret m			;4745   ; pasado de cero: la cortina ha terminado
	ld e,(hl)			;4746   ; la columna que toca por la izquierda
cortina_recorta_por_el_marcador:		; Del estado 12 en adelante la cortina no borra la pantalla entera: empieza tres filas mas abajo y solo se lleva 21, para dejar el marcador de arriba en su sitio.
	ld a,(0e000h)		;4747
	cp 00ch		;474a   ; el estado 12 es el primero con marcador que respetar
	jr c,borra_una_columna		;474c
	ld a,060h		;474e   ; 0x60: tres filas mas abajo
	add a,e			;4750
	ld e,a			;4751
	ld b,015h		;4752   ; y solo 21 filas
borra_una_columna:
	xor a			;4754   ; el tile en blanco
	call escribe_en_vram		;4755
	ld a,020h		;4758   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | 32 bytes: la fila de debajo
	call suma_a_a_de		;475a
	djnz borra_una_columna		;475d   ; la columna entera
	ld de,03b00h		;475f   ; y de paso corta la lista de sprites
	ld a,0d0h		;4762
	call escribe_en_vram		;4764
	xor a			;4767   ; la cortina devuelve cero al terminar
	ret			;4768
borra_lista_formato_a:		; La entrada que enmascara con 0x00: la misma lista que pinta, borra
	ld c,000h		;4769   ; la misma lista sirve para borrar: basta con enmascarar los tiles a cero
	jr lee_el_destino_de_la_lista		;476b
pinta_lista_formato_a:		; [destino:2][tiles...] con 0xFE = otro destino y 0xFF = fin
	ld c,0ffh		;476d   ; y con 0xFF pasan tal cual
lee_el_destino_de_la_lista:
	ld e,(hl)			;476f   ; los dos primeros bytes son el destino en VRAM
	inc hl			;4770
	ld d,(hl)			;4771
	inc hl			;4772
lee_el_tile_siguiente:
	ld a,(hl)			;4773   ; el tile siguiente
	inc hl			;4774
	ld b,a			;4775   ; la comprobacion se hace sobre una copia, que A hace falta entero
	inc b			;4776   ; 0xFF + 1 = 0: fin de la lista
	ret z			;4777
	inc b			;4778   ; 0xFE + 1 + 1 = 0: viene otro destino
	jr z,lee_el_destino_de_la_lista		;4779
	and c			;477b   ; y si no, es un tile: la mascara decide si pinta o borra
	call escribe_en_vram		;477c
	inc de			;477f   ; DISCO: 31 bytes distintos del cartucho, con bytes de mas o de menos (tras lee_el_tile_siguiente) | la VRAM avanza sola
	jr lee_el_tile_siguiente		;4780
prepara_la_vram_del_texto:		; DISCO: NUEVO. Borra los patrones 0x2000-0x207F, escribe en 0x0000 dieciseis colores de ocho bytes (0, 1, 2... 15) y sube la fuente de 0x40DA con sus colores; ninguna instruccion del disco nombra 0x4782 (se entra de corrido)
	ld de,02000h		;4782   ; desde la VRAM 0x2000...
	xor a			;4785   ; ...a cero...
	ld bc,00080h		;4786   ; ...0x80 bytes: los patrones de los primeros dieciseis caracteres
	call rellena_vram		;4789
	ld de,00000h		;478c   ; y en la tabla de colores, desde 0x0000
	xor a			;478f   ; el primer valor, el 0
	ld c,010h		;4790   ; dieciseis grupos
L_4792:
	ld b,008h		;4792   ; de ocho bytes cada uno
L_4794:
	call escribe_en_vram		;4794   ; un byte del color
	inc de			;4797
	djnz L_4794		;4798   ; los ocho del grupo
	inc a			;479a   ; el valor siguiente
	dec c			;479b
	jr nz,L_4792		;479c   ; hasta los dieciseis
carga_la_fuente:		; Rellena los colores (0xF0) y copia los 48 glifos de 0x40DA a los tiles 0x30-0x5F de los tres tercios
	ld a,0f0h		;479e   ; 0xF0: blanco sobre transparente
	ld de,00180h		;47a0   ; los colores de los tiles 0x30-0x5F (0x30 * 8 = 0x180)
	ld bc,00180h		;47a3   ; 384 bytes, que son los 48 glifos
	call rellena_vram		;47a6   ; DISCO: 21 bytes distintos del cartucho, con bytes de mas o de menos (tras carga_la_fuente)
	ld hl,040dah		;47a9   ; los glifos
	ld a,020h		;47ac   ; la misma fuente, 0x2000 mas alla: el segundo tercio
	add a,d			;47ae
	ld d,a			;47af
	ld bc,00180h		;47b0   ; los 48 glifos
	call L_46DB		;47b3
	call colores_a_los_tres_tercios		;47b6   ; y los colores a los tres tercios
	jp patrones_a_los_tres_tercios		;47b9
suma_al_marcador:		; Suma DE en BCD al marcador del jugador activo (0xE043 o 0xE046 segun el bit 7 de 0xE002), con tope en 999999; de paso da la bola extra al cruzar el umbral de 0xE052 y actualiza el record (0xE040) si toca
	ld a,(0e002h)		;47bc
	add a,a			;47bf   ; el bit 6 de 0xE002 al signo: dice si hay partida de verdad
	ret p			;47c0   ; en el attract nadie puntua
	ld hl,0e043h		;47c1   ; y el bit 7 quedo en el acarreo: de quien es el turno
	jr nc,suma_las_tres_cifras_bcd		;47c4
	ld l,046h		;47c6   ; 0xE046, el marcador del segundo jugador
suma_las_tres_cifras_bcd:
	ld a,(hl)			;47c8   ; las tres cifras en BCD, de dos en dos
	add a,e			;47c9
	daa			;47ca   ; `daa` tras cada suma: el marcador se guarda ya en decimal para pintarlo tal cual
	ld (hl),a			;47cb
	ld e,a			;47cc   ; DE se va quedando con lo que hay, para compararlo con el record
	inc l			;47cd
	ld a,(hl)			;47ce
	adc a,d			;47cf
	daa			;47d0
	ld (hl),a			;47d1
	ld d,a			;47d2
	jr nc,sin_acarreo_al_tercer_byte		;47d3
	inc hl			;47d5
	ld a,(hl)			;47d6
	add a,001h		;47d7   ; el tercer byte solo recibe el acarreo
	daa			;47d9
	ld (hl),a			;47da
	jr nc,mira_si_toca_bola_extra		;47db
	ld bc,09999h		;47dd   ; seis nueves: se ha desbordado el marcador y se clava en 999999
	ld (0e040h),bc		;47e0   ; dos escrituras de 16 bits para tres bytes, aprovechando el solape
	ld (0e041h),bc		;47e4
	jr pinta_el_record		;47e8
sin_acarreo_al_tercer_byte:
	inc hl			;47ea
mira_si_toca_bola_extra:
	ld a,(0e052h)		;47eb   ; 0xE052: el millar en el que toca bola extra
	cp (hl)			;47ee   ; el byte alto del marcador ya lo ha pasado?
	push de			;47ef
	push hl			;47f0
	jr nc,sigue_sin_bola_extra		;47f1
	add a,005h		;47f3   ; el siguiente umbral, cinco millares mas arriba
	daa			;47f5
	jr nc,da_la_bola_extra		;47f6   ; si se sale de la cuenta, se pone tan alto que no vuelve a saltar
	ld a,0ffh		;47f8
da_la_bola_extra:
	ld (0e052h),a		;47fa
	ld hl,0e050h		;47fd
	inc (hl)			;4800   ; una bola de regalo
	call pinta_ball_y_reserva		;4801   ; DISCO: igual que en el cartucho, recolocado; y el sonido 7 va al gancho 0xC82C en vez de a pide_un_sonido
	ld a,007h		;4804   ; sonido 7: el aviso de la bola extra
	call 0c82ch		;4806
	pop hl			;4809
	jr compara_con_el_record		;480a
sigue_sin_bola_extra:
	pop hl			;480c
compara_con_el_record:
	ld a,(0e042h)		;480d   ; 0xE042 es el byte alto del record
	ld b,(hl)			;4810
	sub (hl)			;4811   ; el marcador aun no llega
	ex de,hl			;4812
	pop de			;4813
	jr c,el_marcador_pasa_a_ser_record		;4814
	jr nz,pinta_el_marcador_del_turno		;4816   ; lo pasa de largo: record nuevo
	push hl			;4818
	ld hl,(0e040h)		;4819   ; empatados arriba, hay que mirar los cuatro digitos de abajo
	sbc hl,de		;481c
	pop hl			;481e
	jr nc,pinta_el_marcador_del_turno		;481f   ; el record sigue siendo mejor
el_marcador_pasa_a_ser_record:
	ld (0e040h),de		;4821   ; y si no, el marcador pasa a ser el record
	ld a,b			;4825
	ld (0e042h),a		;4826
	jr pinta_el_record		;4829
refresca_el_marcador:		; Pinta los rotulos del marcador y los numeros: 1P, 2P si procede, HI, STAGE, BALL y las cifras
	ld hl,0425ah		;482b   ; el marco: 1P, HI y STAGE
	call pinta_lista_formato_a		;482e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(0e002h)		;4831
	bit 5,a		;4834   ; hay segundo jugador?
	jr z,pinta_el_resto_del_marco		;4836
	ld hl,0426fh		;4838   ; entonces tambien el 2P de la fila 1
	call pinta_lista_formato_a		;483b   ; DISCO: la misma secuencia que en el cartucho; cambian las direcciones (las rutinas del marcador estan en otro sitio)
	ld a,(0e002h)		;483e
	xor 080h		;4841   ; invierte el turno para pintar el marcador del OTRO
	call L_485B		;4843
pinta_el_resto_del_marco:
	call pinta_ball_y_reserva		;4846   ; las bolas de reserva
	call pinta_el_numero_de_fase		;4849   ; y el numero de fase
	call pinta_los_intentos		;484c
pinta_el_record:		; Las seis cifras BCD de 0xE040-0xE042 en la fila 0 columnas 15-20, detras del rotulo HI.
	ld hl,0e042h		;484f   ; el record: 0xE042 es el byte alto, y el bucle va hacia atras
	ld de,0380fh		;4852   ; fila 0, columna 15, detras del HI
	call tres_bytes_de_cifras		;4855
pinta_el_marcador_del_turno:
	ld a,(0e002h)		;4858   ; y por ultimo el marcador del jugador que tiene el turno
L_485B:
	ld de,03805h		;485b   ; fila 0, columna 5: el del primer jugador
	ld hl,0e045h		;485e   ; 0xE045, otra vez el byte alto
	add a,a			;4861   ; el bit 7: de quien es el turno
	jr nc,tres_bytes_de_cifras		;4862
	ld e,025h		;4864   ; 0x3825 = fila 1, columna 5
	ld hl,0e048h		;4866   ; y su marcador, 0xE048
tres_bytes_de_cifras:
	ld b,003h		;4869   ; tres bytes BCD, o sea seis cifras
	jr pinta_cifras_bcd		;486b
pinta_el_numero_de_fase:		; Las dos cifras BCD de 0xE051 en la fila 0 columnas 28-29, detras del rotulo STAGE. El record lo pinta 0x484F, que entra en el mismo bucle con tres bytes en vez de uno.
	ld de,0381ch		;486d   ; fila 0, columna 28, detras del STAGE
	ld hl,0e051h		;4870   ; 0xE051, el numero de fase
	ld b,001h		;4873   ; un solo byte: dos cifras
pinta_cifras_bcd:		; El bucle comun del marcador: B bytes BCD leidos de HL hacia ATRAS, cada uno en dos tiles (el digito alto primero) a partir de la direccion de VRAM DE.
	ld a,(hl)			;4875
	push af			;4876
	and 00fh		;4877   ; el digito de abajo
	or 030h		;4879   ; 0x30 es el ASCII del cero, y tambien su numero de tile
	ld c,a			;487b
	pop af			;487c
	and 0f0h		;487d   ; y el de arriba
	rra			;487f   ; cuatro rotaciones para bajarlo
	rra			;4880
	rra			;4881
	rra			;4882
	or 030h		;4883
	call escribe_en_vram		;4885   ; el de arriba va primero
	inc de			;4888   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,c			;4889
	call escribe_en_vram		;488a
	dec hl			;488d   ; los bytes se leen del mas alto al mas bajo
	inc de			;488e
	djnz pinta_cifras_bcd		;488f
	ret			;4891
parpadea_el_jugador_del_turno:		; Del estado 11 en adelante, uno de cada 32 cuadros: lee de la VRAM el rotulo 1P o 2P del jugador que tiene el turno (fila 0 o 1, columna 2) y lo borra si estaba, o lo pinta si no. La lectura de la propia pantalla es lo que hace de bandera: no hay variable de parpadeo.
	ld hl,(0e002h)		;4892   ; H se queda con el contador de cuadros y L con 0xE002
	ld a,01fh		;4895   ; uno de cada 32 cuadros
	and h			;4897
	ret nz			;4898
	ld de,03802h		;4899   ; fila 0, columna 2
	ld a,l			;489c
	ld c,040h		;489d   ; 0x40, el tile que hace de separador
	ld h,031h		;489f   ; 0x31: el "1" de 1P
	rla			;48a1   ; el bit 7 al acarreo
	jr nc,mira_lo_que_hay_en_pantalla		;48a2
	ld e,022h		;48a4   ; fila 1, columna 2
	inc h			;48a6   ; y el "2" de 2P
mira_lo_que_hay_en_pantalla:
	ld l,050h		;48a7   ; 0x50, la "P"
	call lee_de_vram		;48a9   ; mira lo que hay puesto ahora mismo
	and a			;48ac
	jr z,escribe_los_tres_tiles		;48ad   ; esta vacio, asi que toca pintarlo
	xor a			;48af   ; esta puesto, asi que toca borrarlo: de ahi el parpadeo
	ld h,a			;48b0
	ld l,a			;48b1
	ld c,a			;48b2
escribe_los_tres_tiles:
	ld a,h			;48b3   ; el tile del "1" o el "2"
	call escribe_en_vram		;48b4   ; arriba, en la fila del jugador
	inc de			;48b7   ; DISCO: la misma secuencia que en el cartucho; cambian las direcciones (escribe_en_vram, el texto BALL 0x48E6 y la copia L_46DB, recolocados)
	ld a,l			;48b8   ; la "P"
	call escribe_en_vram		;48b9
	ld a,c			;48bc
	inc de			;48bd   ; y el separador
	call escribe_en_vram		;48be
	ret			;48c1
pinta_ball_y_reserva:		; El rotulo BALL de 0x48E6 y el numero de bolas de reserva (0xE050)
	ld de,03834h		;48c2   ; fila 1, columna 20
	ld hl,048e6h		;48c5   ; los cuatro tiles del BALL
	ld bc,00004h		;48c8
	call L_46DB		;48cb
	ld de,0383dh		;48ce   ; fila 1, columna 29
	ld a,(0e050h)		;48d1   ; las bolas de reserva
	ld c,a			;48d4
	ld b,005h		;48d5   ; cinco huecos, se pinten o no
	ld a,0eeh		;48d7   ; DISCO: la bolita de reserva es el caracter 0xEE (en el cartucho, 0x5F): el disco tiene los graficos de la mesa en otros caracteres
pinta_una_bola_de_reserva:
	dec c			;48d9   ; una menos
	jp p,escribe_el_hueco_o_la_bola		;48da   ; mientras queden, bolita
	ld a,000h		;48dd   ; y cuando se acaban, hueco
escribe_el_hueco_o_la_bola:
	call escribe_en_vram		;48df
	dec de			;48e2   ; se pinta de derecha a izquierda
	djnz pinta_una_bola_de_reserva		;48e3
	ret			;48e5

; ----------------------------------------------------------------------
; DATOS rotulo_ball: Los cuatro tiles ASCII "BALL" que 0x4888 del cartucho
;   copia a la fila 1 columna 20 del marcador, delante del numero de bolas de
;   reserva (0xE050) que pinta a continuacion en la columna 29.
;   0x48e6..0x48ea  (4 bytes)
DATA_rotulo_ball:
	defb 042h,041h,04ch,04ch	; 48e6

; ======================================================================
; CODIGO 0x48ea..0x499b  (177 bytes)
; ======================================================================


arranca_el_modo_de_juego:		; No salta a ningun sitio: solo pone a cero 0xE1F0, el indice del despachador del modulo de la mesa, para que la partida empiece por su primer submodo. Quien salta de verdad al modulo es 0x48EF, y lo llama el estado 7.
	xor a			;48ea
	ld (0e1f0h),a		;48eb   ; no salta al modulo de la mesa: solo rearma su despachador al primer submodo
	ret			;48ee
salta_al_modulo_de_la_mesa:
	jp modulo_de_la_mesa		;48ef
despliega_el_logo_grande:		; Pinta el KONAMIS de la lista 0xE00A y suelta una COLUMNA del BILLIARDS verde por llamada, contando en 0xE00A. Son quince columnas de dos tiles cada una -0xC1 a 0xCF arriba y 0xD0 a 0xDE abajo-, no quince letras: las letras del rotulo tienen anchuras distintas y las anchas se llevan dos columnas. Devuelve acarreo mientras queden.
	ld hl,0e00ah		;48f2   ; DISCO: 75 bytes distintos del cartucho, con bytes de mas o de menos (tras despliega_el_logo_grande) | el KONAMI'S de arriba se repinta entero en cada llamada
	ld a,(hl)			;48f5
	inc (hl)			;48f6
	cp 017h		;48f7
	jr nc,L_4917		;48f9
	ld de,03885h		;48fb   ; 0x3885 = fila 5, columna 9
	ld c,a			;48fe   ; guarda el indice, que A va a cambiar
	add a,e			;48ff   ; la columna avanza con la letra
	ld e,a			;4900
	ld a,c			;4901
	add a,a			;4902
	add a,0c0h		;4903
	ld c,a			;4905
	ld b,003h		;4906
	xor a			;4908
L_4909:
	call escribe_en_vram		;4909
	ld a,020h		;490c
	call suma_a_a_de		;490e
	ld a,c			;4911
	inc c			;4912
	djnz L_4909		;4913
	scf			;4915
	ret			;4916
L_4917:
	push af			;4917
	ld hl,04275h		;4918
	call pinta_lista_formato_a		;491b
	pop af			;491e
	cp 034h		;491f
	ret c			;4921
	or a			;4922
	ret			;4923
carga_el_logo:		; DISCO: NUEVO, en vez de carga_los_tiles_del_logo: descomprime el logo (0x499B) en el primer tercio (0x2008, con el bit de escritura), le pone color 0xF0 y lo copia a los otros dos tercios
	ld hl,0499bh		;4924   ; el logo comprimido
	ld de,06008h		;4927   ; en 0x2008 (0x6008: con el bit de escritura)
	call descomprime_formato_b		;492a
	ld de,04008h		;492d   ; sus colores (0x0008)...
	ld bc,000d8h		;4930
	ld a,0f0h		;4933   ; ...0xF0, blanco sobre transparente
	call rellena_vram		;4935
	call colores_a_los_tres_tercios		;4938   ; colores y patrones a los tres tercios
	jp patrones_a_los_tres_tercios		;493b
sube_el_logo_konami:		; Pinta el logotipo (tiles 0x01-0x1A, filas de 3+11+12) una fila mas arriba y borra la que deja atras; cuenta en 0xE00A
	ld hl,(0e00eh)		;493e   ; 0xE00E lleva la esquina del logo en la VRAM
	ld de,0ffe0h		;4941   ; restar 32 es subir una fila
	add hl,de			;4944
	ld (0e00eh),hl		;4945
	ld a,001h		;4948   ; el logotipo son los tiles 1 a 26 seguidos
	ld b,003h		;494a   ; la fila de arriba, tres tiles
	call pinta_tiles_seguidos		;494c
	ld bc,00b0ch		;494f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call pinta_tiles_seguidos		;4952
	ld b,c			;4955   ; y la de abajo, doce
	call pinta_tiles_seguidos		;4956
	xor a			;4959   ; con BC ya en 12 por el `djnz` de la ultima fila
	ex de,hl			;495a   ; DE quedo en la fila siguiente y HL en la ultima pintada
	call rellena_vram		;495b   ; y se borra la fila que el logo acaba de dejar atras
	ld hl,0e00ah		;495e
	dec (hl)			;4961   ; una fila menos de las catorce
	ret			;4962
pinta_tiles_seguidos:		; B tiles consecutivos desde el numero A en la direccion DE, y devuelve la fila siguiente
	push hl			;4963   ; la direccion de entrada, para poder devolver la fila siguiente
escribe_un_tile_de_la_tira:
	ex de,hl			;4964   ; el cruce que espera escribe_en_vram
	call escribe_en_vram		;4965
	ex de,hl			;4968
	inc hl			;4969   ; la columna avanza
	inc a			;496a   ; y el numero de tile tambien: van seguidos
	djnz escribe_un_tile_de_la_tira		;496b
	pop de			;496d   ; DE vuelve a ser el principio de la fila
	ld hl,00020h		;496e   ; y HL sale apuntando 32 bytes mas abajo: la fila de debajo
	add hl,de			;4971
	ret			;4972
pinta_lista_formato_b:		; Lee el destino de los dos primeros bytes y entra en 0x4977
	ld e,(hl)			;4973   ; DISCO: 6 bytes distintos del cartucho, con bytes de mas o de menos (tras descomprime_en_los_tres_tercios) | la entrada con el destino delante
	inc hl			;4974
	ld d,(hl)			;4975
	inc hl			;4976
descomprime_formato_b:		; [ordenes] con bit 7 = copia literales, sin bit 7 = repite el byte siguiente, 0xFF = otro destino, 0x00 = fin
	call L_4061		;4977   ; y la que ya lo trae puesto en DE
lee_la_orden_del_formato_b:
	ld a,(hl)			;497a   ; la orden siguiente
	inc hl			;497b
	or a			;497c   ; 0x00 cierra el bloque
	ret z			;497d
	cp 0ffh		;497e   ; 0xFF: se acabo este trozo y viene otro destino
	jr z,pinta_lista_formato_b		;4980
	bit 7,a		;4982   ; el bit 7 separa los dos tipos de orden
	jr nz,copia_los_literales		;4984
	ld b,a			;4986   ; sin el bit 7, el numero es la cuenta de repeticiones
	ld a,(hl)			;4987   ; y detras va el byte que se repite
	inc hl			;4988
repite_el_byte:
	exx			;4989   ; por el puerto, que el VDP ya va autoincrementando
	out (c),a		;498a
	exx			;498c
	djnz repite_el_byte		;498d
	jr lee_la_orden_del_formato_b		;498f
copia_los_literales:
	res 7,a		;4991   ; con el bit 7, lo que queda es cuantos literales vienen
	ld c,a			;4993
	ld b,000h		;4994
	call cuerpo_de_copia_a_vram		;4996   ; y se copian tal cual con el cuerpo de copia_a_vram
	jr lee_la_orden_del_formato_b		;4999

; ----------------------------------------------------------------------
; DATOS tiles_del_logo_konami: Bloque formato B que 0x490A del cartucho
;   descomprime en VRAM 0x2008 de los tres tercios: los patrones de los tiles
;   0x01-0x1B. Los 26 primeros son el logotipo KONAMI en tres filas (3+11+12
;   tiles, las anchuras que pinta 0x493E al hacerlo subir por el titulo),
;   luego el simbolo (c) -los bytes 38 44 BA AA B2 AA 44 38- y la raya de
;   subrayado (0x1B). El relleno posterior les pone color 0xF0 (blanco sobre
;   transparente).
;   0x499b..0x4a32  (151 bytes)
DATA_tiles_del_logo_konami:
	defb 00fh,000h,001h,001h,006h,000h,082h,0ffh,0feh,008h,00fh,084h,0c3h,0c7h,0cfh,0dfh	; 499b  ................
	defb 003h,0ffh,089h,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,007h,007h,005h,000h,083h,003h	; 49ab  ................
	defb 0cfh,0dfh,005h,000h,083h,0e1h,0f9h,07dh,005h,000h,083h,0efh,0ffh,0f7h,005h,000h	; 49bb  .......}........
	defb 083h,007h,08fh,09eh,005h,000h,083h,0f0h,0f8h,078h,005h,000h,083h,0f7h,0ffh,0fbh	; 49cb  .........x......
	defb 005h,000h,08bh,08fh,0dfh,0f7h,00ch,01eh,01eh,00ch,000h,01eh,09eh,09eh,008h,00fh	; 49db  ................
	defb 090h,0ffh,0ffh,0dfh,0cfh,0c7h,0c3h,0c1h,0c0h,007h,087h,0c7h,0efh,0ffh,0ffh,0ffh	; 49eb  ................
	defb 0fch,004h,0deh,084h,09eh,09fh,00fh,003h,005h,03dh,083h,07dh,0f9h,0e1h,008h,0e3h	; 49fb  .........=.}....
	defb 090h,0dch,0c0h,0c7h,0deh,0dch,0deh,0cfh,0c3h,03ch,07ch,0fch,03ch,03ch,07ch,0fch	; 4a0b  .........<|.<<|.
	defb 0deh,008h,0f1h,008h,0e3h,008h,0deh,088h,038h,044h,0bah,0aah,0b2h,0aah,044h,038h	; 4a1b  ........8D....D8
	defb 003h,000h,001h,0ffh,004h,000h,000h	; 4a2b

; ======================================================================
; CODIGO 0x4a32..0x4a7b  (73 bytes)
; ======================================================================


carga_los_tiles_de_la_mesa:		; Copia los patrones 0x4A7B a 0x6400 de los tres tercios y descomprime sus colores (0x4C4B)
	ld de,06400h		;4a32   ; DISCO: 23 bytes distintos del cartucho, con bytes de mas o de menos (tras carga_los_tiles_de_la_mesa)
	ld bc,001d8h		;4a35   ; 472 bytes, cincuenta y nueve tiles
	ld hl,04a7bh		;4a38
	call L_46DB		;4a3b   ; los patrones, iguales en los tres tercios
	ld hl,04c4bh		;4a3e   ; los colores van comprimidos
	jp pinta_lista_formato_b		;4a41
pinta_la_mesa:		; Recorre el plano de 0x4C66: cada grupo es un bloque formato B que se repite N filas desde VRAM 0x78E2; al acabar carga los patrones de sprite (0x4B3B) y corta la lista de sprites
	di			;4a44   ; la mesa se pinta de un tiron, sin que entre la interrupcion en medio
	ld hl,04c66h		;4a45   ; el plano de filas
	ld de,078e2h		;4a48   ; 0x78E2 = fila 7, columna 2: la esquina de arriba a la izquierda de la mesa
lee_el_grupo_del_plano:
	ld a,(hl)			;4a4b
	inc hl			;4a4c
	and a			;4a4d   ; un cero cierra el plano
	jr z,carga_los_sprites_y_corta_la_lista		;4a4e
	ld b,a			;4a50   ; el numero dice cuantas filas seguidas van con este mismo dibujo
	ld (0e1b2h),hl		;4a51   ; y detras del numero empieza el bloque
despliega_una_fila_de_la_mesa:
	ld hl,(0e1b2h)		;4a54   ; se recarga en cada vuelta porque el interprete deja HL al final del bloque
	push bc			;4a57
	call descomprime_formato_b		;4a58
	pop bc			;4a5b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,020h		;4a5c   ; y la fila de abajo
	call suma_a_a_de		;4a5e
	djnz despliega_una_fila_de_la_mesa		;4a61   ; las filas repetidas
	jr lee_el_grupo_del_plano		;4a63   ; al salir, HL ya esta en el numero del grupo siguiente
carga_los_sprites_y_corta_la_lista:
	ld de,01800h		;4a65   ; 0x1800: los patrones de sprite
	ld hl,04b3bh		;4a68   ; los mismos bytes que ya se copiaron como tiles de la mesa
	ld bc,00120h		;4a6b   ; DISCO: la misma secuencia que en el cartucho; la copia (L_46DB) y escribe_en_vram cambian de direccion
	call L_46DB		;4a6e
	ld de,03b1ch		;4a71   ; 0x3B1C es la Y del sprite 7, el octavo
	ld a,0d0h		;4a74   ; y con 0xD0 el VDP corta ahi la lista, pero solo hasta el refresco siguiente: 0x464A vuelve a escribir los ocho
	call escribe_en_vram		;4a76
	ei			;4a79
	ret			;4a7a

; ----------------------------------------------------------------------
; DATOS tiles_de_la_mesa: Los patrones que 0x4A32 copia tal cual a VRAM 0x2400
;   en los tres tercios: 0x1D8 bytes, los tiles 0x80-0xBA con el dibujo de la
;   mesa (bandas, troneras, tapete). SOLAPE DELIBERADO, dos veces: los ultimos
;   8 bytes de la copia (0x4C4D-0x4C54) son a la vez el principio del bloque
;   de colores siguiente; y el tramo 0x4B3B-0x4C5C se copia ADEMAS a VRAM
;   0x1800 como los nueve patrones de sprite de 16x16 (0x4A68): las bolas y la
;   marca de la blanca son los mismos bytes leidos como sprites.
;   0x4a7b..0x4c4b  (464 bytes)
DATA_tiles_de_la_mesa:
	defb 000h,001h,003h,007h,005h,00ah,015h,02ah,000h,080h,0c0h,0e0h,050h,0a8h,054h,0aah	; 4a7b  .......*....P.T.
	defb 0a0h,050h,0a0h,050h,0f0h,0f0h,0f0h,0e0h,002h,005h,00ah,00eh,00fh,00fh,00fh,007h	; 4a8b  .P.P............
	defb 075h,03ah,015h,00ah,005h,002h,001h,000h,05eh,0ach,058h,0a0h,040h,080h,000h,000h	; 4a9b  u:......^.X.@...
	defb 0f5h,0fah,0f5h,0fah,0f5h,0fah,0f5h,0fah,02ah,015h,00ah,005h,007h,003h,001h,000h	; 4aab  ........*.......
	defb 000h,080h,040h,0a0h,050h,0a8h,05ch,0aeh,0aah,055h,0aah,055h,0ffh,0ffh,0ffh,0ffh	; 4abb  ..@.P.\..U.U....
	defb 000h,000h,001h,002h,005h,08ah,035h,07ah,054h,0a8h,050h,0a0h,0e0h,0c0h,080h,000h	; 4acb  ......5zT.P.....	DISCO: datos distintos del cartucho (datos tiles_de_la_mesa) (desde 0x4AD0, 1 bytes)
	defb 0e0h,0f0h,0f0h,0f0h,050h,0f0h,050h,0f0h,05fh,0afh,05fh,0afh,05fh,0afh,05fh,0afh	; 4adb  ....P.P._._._._.
	defb 0ffh,0ffh,0ffh,0ffh,055h,0aah,055h,0aah,05ah,0afh,05ah,0afh,05ah,0afh,05ah,0afh	; 4aeb  ....U.U.Z.Z.Z.Z.
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0f0h,0f0h,0f0h,050h,0a0h,050h,0a0h	; 4afb  ............P.P.
	defb 007h,00fh,00fh,00fh,005h,00ah,005h,002h,07fh,03fh,01fh,00fh,007h,003h,001h,000h	; 4b0b  .........?......
	defb 000h,080h,0c0h,0e0h,0f0h,0f8h,0fch,0feh,001h,003h,007h,00fh,01fh,03fh,07fh,0ffh	; 4b1b  .............?..
	defb 0ffh,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h,000h,07fh,07fh,07fh,07fh,000h,000h	; 4b2b  ................
	defb 000h,000h,003h,007h,00fh,00fh,01fh,01fh,01fh,01fh,00fh,00fh,007h,003h,000h,000h	; 4b3b  ................
	defb 000h,000h,0c0h,0e0h,0f0h,0f0h,0f8h,0f8h,0f8h,0f8h,0f0h,0f0h,0e0h,0c0h,000h,000h	; 4b4b  ................
	defb 000h,000h,003h,007h,00eh,00eh,01eh,01eh,01eh,01eh,00eh,00eh,007h,003h,000h,000h	; 4b5b  ................
	defb 000h,000h,0c0h,0e0h,070h,070h,078h,078h,078h,078h,070h,070h,0e0h,0c0h,000h,000h	; 4b6b  ....ppxxxxpp....
	defb 000h,000h,003h,007h,00ch,00bh,01fh,01fh,01ch,018h,008h,00fh,007h,003h,000h,000h	; 4b7b  ................
	defb 000h,000h,0c0h,0e0h,030h,0d0h,0d8h,038h,0f8h,0f8h,010h,0f0h,0e0h,0c0h,000h,000h	; 4b8b  ....0..8........
	defb 000h,000h,003h,007h,00ch,00bh,01fh,01eh,01fh,01bh,00ch,00fh,007h,003h,000h,000h	; 4b9b  ................
	defb 000h,000h,0c0h,0e0h,030h,0d0h,0d8h,038h,0d8h,0d8h,030h,0f0h,0e0h,0c0h,000h,000h	; 4bab  ....0..8..0.....
	defb 000h,000h,003h,007h,00fh,00fh,01eh,01dh,018h,01fh,00fh,00fh,007h,003h,000h,000h	; 4bbb  ................
	defb 000h,000h,0c0h,0e0h,0b0h,030h,0b8h,0b8h,018h,0b8h,0b0h,0f0h,0e0h,0c0h,000h,000h	; 4bcb  .....0..........
	defb 000h,000h,003h,007h,00fh,00ch,01dh,01ch,01fh,01fh,00dh,00eh,007h,003h,000h,000h	; 4bdb  ................
	defb 000h,000h,0c0h,0e0h,0f0h,030h,0f8h,038h,0d8h,0d8h,0d0h,030h,0e0h,0c0h,000h,000h	; 4beb  .....0.8...0....
	defb 000h,000h,003h,007h,00ch,00bh,01bh,018h,01bh,01bh,00ch,00fh,007h,003h,000h,000h	; 4bfb  ................
	defb 000h,000h,0c0h,0e0h,030h,0d0h,0f8h,038h,0d8h,0d8h,030h,0f0h,0e0h,0c0h,000h,000h	; 4c0b  ....0..8..0.....
	defb 000h,000h,000h,000h,000h,000h,001h,003h,003h,001h,000h,000h,000h,000h,000h,000h	; 4c1b  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,0c0h,080h,000h,000h,000h,000h,000h,000h	; 4c2b  ................
	defb 000h,000h,000h,0feh,000h,0feh,000h,000h,000h,082h,044h,028h,010h,028h,044h,082h	; 4c3b  ..........D(.(D.

; ----------------------------------------------------------------------
; DATOS destino_de_los_colores: El destino del bloque formato B de los colores
;   de la mesa que sigue: 0x4400, la VRAM 0x0400 con el bit de escritura.
;   0x4A3E apunta aqui; en el cartucho el bloque empezaba sin el
;   0x4c4b..0x4c4d  (2 bytes)
DATA_destino_de_los_colores:
	defb 000h,044h	; 4c4b	DISCO: datos distintos del cartucho (datos colores_de_la_mesa_comprimidos) (desde 0x4C4B, 2 bytes)

; ----------------------------------------------------------------------
; DATOS colores_de_la_mesa_comprimidos: Bloque formato B que 0x4A30 del
;   cartucho descomprime en VRAM 0x0400 de los tres tercios: los colores de
;   los tiles de la mesa. Sus ocho primeros bytes son tambien el final de los
;   patrones de arriba (el solape esta contado alli).
;   0x4c4d..0x4c66  (25 bytes)
DATA_colores_de_la_mesa_comprimidos:
	defb 050h,06ch,048h,06ch,020h,01ch,008h,041h,020h,0f0h,020h,080h,020h,090h,020h,0e0h	; 4c4d  PlHl ..A . . . .
	defb 020h,0a0h,020h,070h,020h,0b0h,030h,0f0h,000h	; 4c5d   . p .0..

; ----------------------------------------------------------------------
; DATOS plano_de_la_mesa: El dibujo de la mesa en la tabla de nombres, tal
;   como lo consume 0x4A39 del cartucho: una secuencia de [contador][bloque
;   formato B sin destino], donde cada bloque es una fila de tiles que se
;   repite [contador] filas seguidas desde VRAM 0x38E2 bajando de 0x20 en
;   0x20. Cierra exacto en el 0x00 final: 7 grupos que cubren 16 filas, de la
;   7 a la 22.
;   0x4c66..0x4cb5  (79 bytes)
DATA_plano_de_la_mesa:
	defb 001h,083h,000h,096h,087h,009h,089h,081h,082h,002h,090h,081h,083h,009h,089h,082h	; 4c66  ................
	defb 08bh,093h,000h,001h,081h,096h,01ah,090h,081h,093h,000h,001h,081h,088h,01ah,090h	; 4c76  ................
	defb 081h,08ah,000h,00ah,081h,08dh,01ah,090h,081h,086h,000h,001h,081h,085h,01ah,090h	; 4c86  ................
	defb 081h,084h,000h,001h,081h,094h,01ah,090h,081h,095h,000h,001h,083h,000h,094h,080h	; 4c96  ................
	defb 009h,08eh,081h,091h,002h,090h,081h,092h,009h,08eh,082h,081h,095h,000h,000h	; 4ca6  ...............

; ======================================================================
; CODIGO 0x4cb5..0x52dc  (1575 bytes)
; ======================================================================


calcula_el_tiro:		; Convierte la mira en velocidad. Resta la posicion de la bola blanca (0xE104/0xE106) a la de la OCTAVA entrada de la tabla de bolas (0xE174/0xE176), que no es una bola sino el punto al que se apunta, y guarda las dos diferencias con signo en 0xE188 (dY) y 0xE18A (dX). Con ellas saca la distancia por Pitagoras -dos cuadrados, una suma y la raiz de 0x5366- y divide cada componente por ella para tener el vector unidad escalado a 256 (0xE18E, 0xE190). Ese vector, multiplicado (0xE1A0)+1 veces, es la velocidad inicial de la blanca; ademas deja su energia en el +1, su angulo en el +2 y limpia las banderas de las otras seis bolas antes de pedir el sonido 3, el golpe del taco.
	ld a,001h		;4cb5
	ld (0e19fh),a		;4cb7   ; 0xE19F: hay tiro en marcha
	ld hl,0e104h		;4cba   ; la Y de la bola blanca
	ld de,0e174h		;4cbd   ; la Y de la OCTAVA entrada, que no es una bola: es el punto al que se apunta
	ld a,(de)			;4cc0   ; dY = mira - blanca
	sub (hl)			;4cc1
	ld b,000h		;4cc2   ; y el signo se extiende a mano a 16 bits
	jr nc,guarda_la_diferencia_de_y		;4cc4
	dec b			;4cc6
guarda_la_diferencia_de_y:
	ld c,a			;4cc7
	ld (0e188h),bc		;4cc8   ; 0xE188 = dY
	inc l			;4ccc   ; a la X de la blanca
	inc l			;4ccd
	inc e			;4cce   ; y a la X de la mira
	inc e			;4ccf
	ld a,(de)			;4cd0
	sub (hl)			;4cd1
	ld b,000h		;4cd2
	jr nc,guarda_la_diferencia_de_x		;4cd4
	dec b			;4cd6
guarda_la_diferencia_de_x:
	ld c,a			;4cd7
	ld (0e18ah),bc		;4cd8   ; 0xE18A = dX
	inc b			;4cdc   ; B a 0xFF significa que dX es negativo
	jr nz,eleva_dx_al_cuadrado		;4cdd
	neg		;4cdf   ; y entonces se le da la vuelta: para el cuadrado da igual el signo
eleva_dx_al_cuadrado:
	ld h,a			;4ce1   ; el mismo valor en los dos: H * E es dX al cuadrado
	ld e,a			;4ce2
	call multiplica_h_por_e		;4ce3
	ld (0e18ch),hl		;4ce6   ; guardado
	ld hl,(0e188h)		;4ce9
	inc h			;4cec   ; ahora el signo de dY
	ld a,l			;4ced
	jr nz,eleva_dy_al_cuadrado		;4cee
	neg		;4cf0
eleva_dy_al_cuadrado:
	ld h,a			;4cf2
	ld e,a			;4cf3
	call multiplica_h_por_e		;4cf4   ; dY al cuadrado
	ld bc,(0e18ch)		;4cf7   ; y se le suma el de dX
	add hl,bc			;4cfb
	call raiz_cuadrada		;4cfc   ; la raiz: BC sale con la distancia entre la bola y la mira
	ld hl,(0e188h)		;4cff
	xor a			;4d02   ; A hara de bandera de signo
	inc h			;4d03   ; dY negativo?
	jr nz,divide_la_componente_y		;4d04
	dec a			;4d06   ; se apunta el signo en el juego alterno
	ex af,af'			;4d07
	ld a,l			;4d08
	neg		;4d09   ; y se trabaja con el valor absoluto
	ld l,a			;4d0b
	ex af,af'			;4d0c
divide_la_componente_y:
	ex af,af'			;4d0d
	ld h,l			;4d0e   ; dY pasa al byte ALTO: dividir asi da el cociente con ocho bits de fraccion
	ld l,000h		;4d0f
	ld e,c			;4d11   ; C, el byte bajo de la distancia
	call L_5352		;4d12   ; dY * 256 / distancia: la componente Y del vector unidad
	ex af,af'			;4d15
	and a			;4d16   ; habia que darle la vuelta?
	ld h,000h		;4d17
	jr z,guarda_la_componente_y		;4d19
	dec h			;4d1b   ; complemento a dos de HL
	ld a,l			;4d1c
	cpl			;4d1d
	ld l,a			;4d1e
	inc hl			;4d1f
guarda_la_componente_y:
	ld (0e18eh),hl		;4d20   ; 0xE18E = componente Y, con signo
	ld hl,(0e18ah)		;4d23   ; y lo mismo con dX
	xor a			;4d26
	inc h			;4d27
	jr nz,divide_la_componente_x		;4d28
	dec a			;4d2a
	ex af,af'			;4d2b
	ld a,l			;4d2c
	neg		;4d2d
	ld l,a			;4d2f
	ex af,af'			;4d30
divide_la_componente_x:
	ex af,af'			;4d31   ; el mismo tratamiento para dX
	ld h,l			;4d32   ; el byte alto, que es dividir despues con ocho bits de fraccion
	ld l,000h		;4d33
	ld e,c			;4d35   ; el byte bajo de la distancia
	call L_5352		;4d36   ; dX * 256 / distancia
	ex af,af'			;4d39
	and a			;4d3a   ; habia que darle la vuelta?
	ld h,000h		;4d3b
	jr z,guarda_la_componente_x		;4d3d
	dec h			;4d3f   ; pues complemento a dos
	ld a,l			;4d40
	cpl			;4d41
	ld l,a			;4d42
	inc hl			;4d43
guarda_la_componente_x:
	ld (0e190h),hl		;4d44   ; 0xE190 = componente X
	ld a,(0e1a0h)		;4d47   ; 0xE1A0: la fuerza que se eligio
	inc a			;4d4a   ; una unidad mas, que la fuerza cero tambien mueve
	ld b,a			;4d4b
	ld e,l			;4d4c
	ld d,h			;4d4d
	ld hl,00000h		;4d4e   ; multiplicar sumando: son pocas vueltas
multiplica_la_x_por_la_fuerza:
	add hl,de			;4d51
	djnz multiplica_la_x_por_la_fuerza		;4d52
	ld (0e109h),hl		;4d54   ; el +9 de la bola blanca: su velocidad X, de 16 bits
	ld de,(0e18eh)		;4d57   ; y la componente Y
	ld b,a			;4d5b
	ld hl,00000h		;4d5c
multiplica_la_y_por_la_fuerza:
	add hl,de			;4d5f
	djnz multiplica_la_y_por_la_fuerza		;4d60
	ld (0e107h),hl		;4d62   ; el +7: su velocidad Y
	ld b,a			;4d65
	ld c,020h		;4d66   ; 0x20 por cada unidad de fuerza
	xor a			;4d68
multiplica_la_energia:
	add a,c			;4d69
	djnz multiplica_la_energia		;4d6a
	ld (0e101h),a		;4d6c   ; el +1: la energia que le queda a la bola, y la bandera de que se mueve
	ld hl,0e100h		;4d6f
	call saca_la_pendiente_del_vector		;4d72   ; de la velocidad recien puesta saca la pendiente y el angulo
	ld a,(0e1a5h)		;4d75   ; 0xE1A5, la componente que dejo el paso anterior
	ld e,a			;4d78
	ld h,018h		;4d79   ; escalada a 24/256
	call multiplica_h_por_e		;4d7b
	ld a,h			;4d7e
	ld (0e10dh),a		;4d7f   ; al +13 de la bola
	ld a,(0e1a6h)		;4d82
	ld e,a			;4d85
	ld h,018h		;4d86
	call multiplica_h_por_e		;4d88
	ld a,h			;4d8b
	ld (0e10eh),a		;4d8c   ; y al +14
	ld a,(0e1a1h)		;4d8f   ; 0xE1A1, el angulo del tiro
	ld (0e102h),a		;4d92   ; al +2 de la bola
	ld hl,0e10fh		;4d95   ; el +15 de cada bola
	ld b,007h		;4d98
limpia_el_mas_quince_de_cada_bola:
	ld (hl),000h		;4d9a
	ld a,010h		;4d9c   ; de dieciseis en dieciseis: las siete bolas
	add a,l			;4d9e
	ld l,a			;4d9f
	djnz limpia_el_mas_quince_de_cada_bola		;4da0
	ld hl,0e1d0h		;4da2   ; y los siete bytes de 0xE1D0
	ld b,007h		;4da5
limpia_la_lista_de_embocadas:
	ld (hl),000h		;4da7
	inc hl			;4da9
	djnz limpia_la_lista_de_embocadas		;4daa
	ld a,003h		;4dac   ; sonido 3: el golpe del taco
	call 0c82ch		;4dae   ; DISCO: al gancho (suena) en vez de `call pide_un_sonido`
	xor a			;4db1
	ld (0e17ch),a		;4db2   ; se acabo de apuntar
	ld (0e202h),a		;4db5
	ld a,020h		;4db8   ; 0xE1F6: la cuenta atras que corre cuando todo se para
	ld (0e1f6h),a		;4dba
	ret			;4dbd
paso_de_la_fisica:		; Un cuadro de mesa: recorre las siete bolas dos veces -primero moviendolas (0x4E78) y luego resolviendo lo que se toca (0x53CD)-, y si al acabar ninguna conserva energia, deja pasar la cuenta atras de 0xE1F6 y decide como termina la tacada.
	ld hl,0e100h		;4dbe   ; primera vuelta: mover
mueve_la_bola_siguiente:
	ld a,(hl)			;4dc1   ; el +0 dice si la bola sigue en la mesa
	inc hl			;4dc2
	and (hl)			;4dc3   ; y el +1 si le queda energia: hacen falta las dos
	dec hl			;4dc4
	ld (0e194h),hl		;4dc5   ; la rutina de mover trabaja con 0xE194
	call nz,mueve_una_bola		;4dc8   ; quieta o embocada, no se toca
	ld hl,(0e194h)		;4dcb
	ld a,010h		;4dce   ; la bola siguiente, dieciseis bytes mas alla
	add a,l			;4dd0
	ld l,a			;4dd1
	ld a,06fh		;4dd2   ; hasta 0xE16F: SIETE bolas, que la octava es la mira
	cp l			;4dd4
	jr nc,mueve_la_bola_siguiente		;4dd5
	ld hl,0e100h		;4dd7   ; segunda vuelta: los choques
resuelve_los_choques_de_la_siguiente:
	ld (0e194h),hl		;4dda
	ld a,(hl)			;4ddd
	inc hl			;4dde
	and (hl)			;4ddf
	dec hl			;4de0
	call nz,frena_una_bola		;4de1
	ld hl,(0e194h)		;4de4
	ld a,010h		;4de7
	add a,l			;4de9
	ld l,a			;4dea
	ld a,06fh		;4deb
	cp l			;4ded
	jr nc,resuelve_los_choques_de_la_siguiente		;4dee
	ld hl,0e101h		;4df0   ; el +1 de la primera bola
	ld de,00010h		;4df3   ; el salto de un registro de bola al siguiente
	ld b,007h		;4df6
	xor a			;4df8
junta_la_energia_de_todas:
	or (hl)			;4df9   ; junta la energia de las siete
	add hl,de			;4dfa
	djnz junta_la_energia_de_todas		;4dfb
	and a			;4dfd
	ret nz			;4dfe   ; mientras quede alguna rodando, no hay nada que decidir
	ld hl,0e1f6h		;4dff
	dec (hl)			;4e02   ; todo parado: corre la cuenta atras
	ret nz			;4e03
	inc (hl)			;4e04   ; al llegar a cero se queda clavada ahi
	ld (0e19fh),a		;4e05   ; se acabo el tiro
	ld a,010h		;4e08
	ld (0e1aah),a		;4e0a
	ld a,(0e1adh)		;4e0d   ; 0xE1AD: se ha embocado algo en esta tacada
	and a			;4e10
	jr z,mira_si_hay_recuento		;4e11
	xor a			;4e13
	ld (0e1aeh),a		;4e14
	inc a			;4e17
	ld (0e00ch),a		;4e18   ; y entonces la tacada termina bien
mira_si_hay_recuento:
	ld a,(0e1d0h)		;4e1b   ; 0xE1D0: la primera bola embocada de la tanda
	and a			;4e1e
	ld (0e1afh),a		;4e1f
	jr nz,arranca_el_recuento		;4e22   ; hay recuento pendiente, asi que a la animacion del multiplicador
	xor a			;4e24
	ld (0e1aeh),a		;4e25
	ld a,(0e00ch)		;4e28   ; la tacada ya esta dada por terminada
	and a			;4e2b
	ret nz			;4e2c
	ld hl,0e053h		;4e2d   ; 0xE053: los intentos que quedan con esta bola
	dec (hl)			;4e30
	jp p,pasa_el_turno_si_hay_a_quien		;4e31   ; aun queda alguno
	ld a,006h		;4e34   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | sonido 6: se agotaron los intentos
	call 0c82ch		;4e36
	ld a,001h		;4e39
	ld (0e00ch),a		;4e3b   ; y la tacada termina
	ret			;4e3e
pasa_el_turno_si_hay_a_quien:
	ld hl,0e080h		;4e3f   ; el otro jugador conserva algo?
	ld a,(hl)			;4e42
	inc hl			;4e43
	inc hl			;4e44
	or (hl)			;4e45
	ret z			;4e46   ; no hay a quien pasarle el turno
	ld hl,0e050h		;4e47
	inc (hl)			;4e4a   ; le devuelve la bola gastada
	ld a,00dh		;4e4b
	ld (0e000h),a		;4e4d   ; estado 13: cambio de jugador
	ld (0e1b6h),a		;4e50   ; y que no se recoloquen las bolas al entrar
	ret			;4e53
arranca_el_recuento:
	xor a			;4e54
	ld (0e1b0h),a		;4e55
restablece_los_intentos:		; No toca ninguna bola: lo unico que hace es poner 0xE053 a 2, los intentos con los que entra la bola siguiente. Cada tacada que no emboca gasta uno (0x4E30), y al agotarse se acaba la bola. La llaman los estados 12 y 15 antes de volver a sacar.
	ld a,002h		;4e58   ; los dos intentos de la bola siguiente
	ld (0e053h),a		;4e5a
	ret			;4e5d
mira_si_la_mesa_esta_limpia:		; Junta el byte +0 de las seis bolas de color: si ninguna sigue en la mesa, pide el sonido 8 y pone el estado 15, el de mesa completada.
	ld hl,0e110h		;4e5e   ; el +0 de la primera bola de color
	xor a			;4e61
	ld b,006h		;4e62   ; las seis de color, que la blanca no cuenta
	ld de,00010h		;4e64
junta_el_mas_cero_de_las_de_color:
	or (hl)			;4e67
	add hl,de			;4e68
	djnz junta_el_mas_cero_de_las_de_color		;4e69
	and a			;4e6b
	ret nz			;4e6c   ; queda alguna en la mesa
	ld a,088h		;4e6d   ; sonido 8: la mesa esta limpia
	call 0c82ch		;4e6f   ; DISCO: al gancho (suena) en vez de `call pide_un_sonido`
	ld a,00fh		;4e72   ; y el estado 15
	ld (0e000h),a		;4e74
	ret			;4e77
mueve_una_bola:		; Un paso de una bola: le suma la velocidad a la posicion -las dos de 16 bits, con el byte bajo haciendo de fraccion-, mira si se ha salido de las bandas y, si se ha salido por donde hay tronera, se va a la rutina que la emboca; si no, la rebota reflejandola contra la banda y le da la vuelta a la velocidad. La mesa va de X=0x14 a X=0xD8 y de Y=0x3E a Y=0xA1. Al terminar busca choques con las otras bolas (0x4F32).
	push hl			;4e78   ; IX es la base del registro de esta bola
	pop ix		;4e79
	inc hl			;4e7b   ; al +3: el byte bajo de la Y
	inc hl			;4e7c
	inc hl			;4e7d
	ld e,l			;4e7e   ; DE recorre la posicion
	ld d,h			;4e7f
	ld a,004h		;4e80   ; y HL la velocidad, en el +7
	add a,l			;4e82
	ld l,a			;4e83
	ld a,(de)			;4e84   ; la posicion es de 16 bits y el byte bajo es la fraccion de pixel
	add a,(hl)			;4e85
	ld (de),a			;4e86
	inc hl			;4e87
	inc de			;4e88
	ld a,(de)			;4e89
	adc a,(hl)			;4e8a   ; el acarreo sube al byte entero, que es el que ve el sprite
	ld (de),a			;4e8b
	inc hl			;4e8c
	inc de			;4e8d
	ld a,(de)			;4e8e
	add a,(hl)			;4e8f   ; y lo mismo con la X
	ld (de),a			;4e90
	inc de			;4e91
	inc hl			;4e92
	ld a,(de)			;4e93
	adc a,(hl)			;4e94
	ld (de),a			;4e95
	call busca_choques		;4e96   ; movida, a ver si ha chocado con alguna
	ld hl,(0e194h)		;4e99
	ld d,h			;4e9c
	ld e,l			;4e9d
	ld a,006h		;4e9e   ; DE al +6: la X entera
	add a,e			;4ea0
	ld e,a			;4ea1
	ld a,00ah		;4ea2   ; y HL al +10
	add a,l			;4ea4
	ld l,a			;4ea5
	ld a,(de)			;4ea6
	ld c,a			;4ea7
	sub 014h		;4ea8   ; la banda izquierda esta en X=0x14
	sub 0c5h		;4eaa   ; y hay 0xC5 pixeles hasta la derecha
	jr c,mira_las_bandas_de_arriba_y_abajo		;4eac   ; dentro de la mesa a lo ancho: pasa a mirar la Y
	dec de			;4eae   ; se ha salido; DE al +4 para ver por donde
	dec de			;4eaf
	ex af,af'			;4eb0
	ld a,(de)			;4eb1
	ld b,a			;4eb2
	cp 045h		;4eb3   ; por encima de la banda de arriba de la mesa
	jp c,boca_de_la_banda_izquierda		;4eb5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | esa es la tronera de una esquina de arriba
	cp 09dh		;4eb8   ; o por debajo de la de abajo
	jp nc,boca_de_la_banda_derecha		;4eba   ; y la de una esquina de abajo
	ex af,af'			;4ebd
	inc de			;4ebe
	inc de			;4ebf
	cp 010h		;4ec0   ; cuanto se ha pasado por la derecha
	jr c,refleja_la_x_contra_la_banda		;4ec2
	add a,0c5h		;4ec4   ; o, si fue por la izquierda, cuanto por alli
refleja_la_x_contra_la_banda:
	add a,a			;4ec6   ; el doble: lo que hay que devolverla para reflejarla
	jr nz,resta_el_doble_a_la_x		;4ec7   ; justo encima de la banda, se la empuja un pixel
	inc a			;4ec9
resta_el_doble_a_la_x:
	ld b,a			;4eca
	ld a,(de)			;4ecb
	sub b			;4ecc   ; la X se refleja contra la banda
	ld (de),a			;4ecd
	call niega_la_velocidad		;4ece   ; y la velocidad cambia de sentido
	push hl			;4ed1   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	push de			;4ed2
	call olvida_con_quien_choco		;4ed3   ; el rebote cuenta como choque nuevo
	call rehace_el_angulo_tras_el_rebote		;4ed6
	pop de			;4ed9
	pop hl			;4eda
mira_las_bandas_de_arriba_y_abajo:
	dec hl			;4edb   ; HL al +8 y DE al +4: ahora la Y
	dec hl			;4edc
	dec de			;4edd
	dec de			;4ede
	ld a,(de)			;4edf
	ld b,a			;4ee0
	sub 03eh		;4ee1   ; la banda de arriba esta en Y=0x3E
	sub 064h		;4ee3   ; y hay 0x64 pixeles hasta la de abajo
	ret c			;4ee5   ; dentro: no hay nada que hacer
	inc de			;4ee6
	inc de			;4ee7
	ex af,af'			;4ee8
	ld a,(de)			;4ee9
	ld c,a			;4eea
	cp 01fh		;4eeb   ; pegada a la banda izquierda: tronera de esquina
	jp c,boca_de_la_banda_de_arriba		;4eed   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	cp 0d5h		;4ef0   ; o a la derecha
	jp nc,boca_de_la_banda_de_abajo		;4ef2
	sub 070h		;4ef5   ; y el centro de la banda
	cp 010h		;4ef7
	jp c,boquilla_de_la_tronera_central		;4ef9   ; la tronera del medio: la mesa tiene SEIS
	dec de			;4efc
	dec de			;4efd
	ex af,af'			;4efe
	jp p,refleja_la_y_contra_la_banda		;4eff   ; se salio por abajo
	add a,064h		;4f02   ; o por arriba
refleja_la_y_contra_la_banda:
	add a,a			;4f04   ; el doble de lo que se paso
	jr nz,resta_el_doble_a_la_y		;4f05
	inc a			;4f07
resta_el_doble_a_la_y:
	ld b,a			;4f08
	ld a,(de)			;4f09
	sub b			;4f0a   ; la Y, reflejada
	ld (de),a			;4f0b
	call niega_la_velocidad		;4f0c   ; y la velocidad Y del reves
	call olvida_con_quien_choco		;4f0f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
rehace_el_angulo_tras_el_rebote:
	call rehace_el_angulo		;4f12   ; la direccion ha cambiado: hay que rehacer pendiente y angulo
	ld a,(0e1a1h)		;4f15   ; 0xE1A1, el angulo recien calculado
	ld hl,(0e194h)		;4f18
	inc hl			;4f1b
	inc hl			;4f1c
	ld (hl),a			;4f1d   ; al +2 de la bola
	jp busca_choques		;4f1e   ; y a ver si el rebote la ha metido encima de otra
olvida_con_quien_choco:		; Pone a cero el +15 de la bola: el rebote en banda borra la marca del ultimo choque, para que el siguiente contacto con la misma bola vuelva a contar.
	ld (ix+00fh),000h		;4f21
	ret			;4f25
niega_la_velocidad:		; Complemento a dos de la palabra que hay en HL-1/HL: la que le da la vuelta a una componente de la velocidad al rebotar.
	ld a,(hl)			;4f26   ; el byte alto
	cpl			;4f27
	ld b,a			;4f28
	dec hl			;4f29
	ld a,(hl)			;4f2a   ; y el bajo
	cpl			;4f2b
	ld c,a			;4f2c
	inc bc			;4f2d   ; complemento a dos: +1 tras invertir
	ld (hl),c			;4f2e
	inc hl			;4f2f
	ld (hl),b			;4f30
	ret			;4f31
busca_choques:		; Recorre las siete bolas comparando con la que se acaba de mover: si las dos coordenadas se diferencian en menos de 12 pixeles hay contacto posible, y entonces lo confirma 0x4F70 con la distancia de verdad.
	ld hl,(0e194h)		;4f32   ; el +4 de la bola que se acaba de mover
	ld a,004h		;4f35
	add a,l			;4f37
	ld l,a			;4f38
	ld de,0e104h		;4f39   ; la Y de la primera bola
	ld b,(hl)			;4f3c   ; su Y
	inc l			;4f3d
	inc l			;4f3e
	ld c,(hl)			;4f3f   ; y su X
	dec l			;4f40
	dec l			;4f41
compara_con_la_bola_siguiente:
	ld a,l			;4f42   ; comparando los punteros
	cp e			;4f43
	jr z,pasa_a_la_bola_siguiente		;4f44   ; es ella misma: no choca consigo
	ld a,(de)			;4f46
	inc e			;4f47
	inc e			;4f48
	sub b			;4f49   ; la diferencia de Y
	jr nc,criba_por_la_distancia_en_y		;4f4a
	neg		;4f4c
criba_por_la_distancia_en_y:
	cp 00ch		;4f4e   ; doce pixeles: el diametro de una bola
	jr nc,devuelve_de_al_mas_cuatro		;4f50   ; demasiado lejos en Y, ni se mira la X
	ld a,(de)			;4f52
	sub c			;4f53   ; y la diferencia de X
	jr nc,criba_por_la_distancia_en_x		;4f54
	neg		;4f56
criba_por_la_distancia_en_x:
	cp 00ch		;4f58
	jr nc,devuelve_de_al_mas_cuatro		;4f5a
	push hl			;4f5c
	push bc			;4f5d
	push de			;4f5e
	call c,resuelve_el_choque		;4f5f   ; cerca en las dos: ahora la distancia de verdad
	pop de			;4f62
	pop bc			;4f63
	pop hl			;4f64
devuelve_de_al_mas_cuatro:
	dec e			;4f65   ; DE vuelve al +4
	dec e			;4f66
pasa_a_la_bola_siguiente:
	ld a,010h		;4f67   ; la bola siguiente
	add a,e			;4f69
	ld e,a			;4f6a
	cp 070h		;4f6b   ; hasta la septima
	jr c,compara_con_la_bola_siguiente		;4f6d
	ret			;4f6f
resuelve_el_choque:		; Mide la distancia entre las dos bolas de verdad (los dos cuadrados sumados, comparados con 0x9000, que a esta escala son 12 pixeles) y, si se tocan, reparte el movimiento. Si las dos ruedan, se intercambian velocidades (0x5192); si una estaba parada, la que llega le cede la parte de su energia que cae sobre la linea que une los dos centros -de ahi el coseno- y se queda con el resto.
	ld a,e			;4f70   ; E, al principio del registro de la otra bola
	and 0f0h		;4f71
	ld e,a			;4f73
	ld (0e19ch),de		;4f74   ; 0xE19C guarda con quien se esta chocando
	push de			;4f78
	pop iy		;4f79
	ld a,(ix+003h)		;4f7b   ; la Y de las dos, en 16 bits
	sub (iy+003h)		;4f7e
	ld l,a			;4f81
	ld a,(ix+004h)		;4f82
	sbc a,(iy+004h)		;4f85
	ld h,a			;4f88
	add hl,hl			;4f89   ; por dieciseis, para que el cuadrado no se quede sin precision
	add hl,hl			;4f8a
	add hl,hl			;4f8b
	add hl,hl			;4f8c
	call c,niega_hl		;4f8d   ; el signo da igual para elevar al cuadrado
	ld e,h			;4f90   ; el byte alto al cuadrado
	call multiplica_h_por_e		;4f91
	push hl			;4f94
	ld a,(ix+005h)		;4f95   ; y lo mismo con la X
	sub (iy+005h)		;4f98
	ld l,a			;4f9b
	ld a,(ix+006h)		;4f9c
	sbc a,(iy+006h)		;4f9f
	ld h,a			;4fa2
	add hl,hl			;4fa3
	add hl,hl			;4fa4
	add hl,hl			;4fa5
	add hl,hl			;4fa6
	call c,niega_hl		;4fa7
	ld e,h			;4faa
	call multiplica_h_por_e		;4fab
	pop de			;4fae
	add hl,de			;4faf   ; la suma de los dos cuadrados
	and a			;4fb0
	ld de,09000h		;4fb1   ; 0x9000 a esta escala son doce pixeles al cuadrado
	sbc hl,de		;4fb4
	ret nc			;4fb6   ; no se llegan a tocar
	ld hl,(0e194h)		;4fb7
	ld de,(0e19ch)		;4fba
	ld a,l			;4fbe
	add a,010h		;4fbf   ; la base de cada bola mas 0x10 le sirve de nombre
	ld b,a			;4fc1
	ld a,e			;4fc2
	add a,010h		;4fc3
	ld c,a			;4fc5
	ld a,00fh		;4fc6   ; el +15 de esta
	add a,l			;4fc8
	ld l,a			;4fc9
	ld a,00fh		;4fca   ; y el +15 de la otra
	add a,e			;4fcc
	ld e,a			;4fcd
	ld a,(hl)			;4fce
	and a			;4fcf   ; esta no viene de chocar con nadie
	jr z,resuelve_un_contacto_nuevo		;4fd0
	cp c			;4fd2   ; se acuerda de la otra?
	jr nz,resuelve_un_contacto_nuevo		;4fd3
	ld a,(de)			;4fd5
	and a			;4fd6
	jr z,resuelve_un_contacto_nuevo		;4fd7
	cp b			;4fd9
	jp z,deshace_el_paso		;4fda   ; y la otra de esta: entonces es el mismo contacto de antes y no se repite
resuelve_un_contacto_nuevo:
	call marca_el_par_que_choco		;4fdd   ; contacto nuevo: que cada una se acuerde de la otra
	ld a,003h		;4fe0   ; sonido 3: el chasquido de las bolas
	call 0c86fh		;4fe2   ; DISCO: al gancho (suena_2) en vez de `call pide_un_sonido_sin_mirar_la_partida`
	call deshace_el_paso		;4fe5   ; y se retrocede el paso, que estan encajadas
	ld de,(0e19ch)		;4fe8
	inc de			;4fec   ; el +1 de la otra
	ld a,(de)			;4fed
	and a			;4fee
	jp nz,intercambia_las_velocidades		;4fef   ; la otra tambien rueda: se cambian las velocidades y listo
reparte_contra_una_bola_parada:
	ld a,005h		;4ff2   ; DE al +5 de la otra y HL al +6 de esta
	add a,e			;4ff4
	ld e,a			;4ff5
	ld hl,(0e194h)		;4ff6
	ld a,006h		;4ff9
	add a,l			;4ffb
	ld l,a			;4ffc
	call resta_coordenadas		;4ffd   ; la diferencia de X entre las dos
	ld (0e198h),hl		;5000   ; puesta donde 0x5420 espera una velocidad X
	exx			;5003   ; y devuelve el juego de registros a su sitio
	call resta_coordenadas		;5004   ; la diferencia de Y
	ld (0e196h),hl		;5007
	ld hl,0e18fh		;500a   ; 0xE18F hace de bola falsa: su +7 y su +9 son las dos diferencias
	call saca_la_pendiente_del_vector		;500d   ; asi la misma rutina saca el angulo de la LINEA DE CENTROS
	ld b,(ix+002h)		;5010   ; el angulo con el que venia la bola
	ld a,(0e1a1h)		;5013
	sub b			;5016   ; cuanto se desvia el golpe de la linea de centros
	jp p,satura_el_desvio		;5017
	neg		;501a
satura_el_desvio:
	cp 03ch		;501c   ; saturado a 0x3C: casi un angulo recto
	jr c,reparte_la_energia_por_el_coseno		;501e
	ld a,03ch		;5020
reparte_la_energia_por_el_coseno:
	call coseno_de_la_fuerza		;5022   ; la tabla devuelve el coseno en A y el seno en C
	ld (0e1ach),a		;5025
	ld a,c			;5028
	ld e,a			;5029
	ld h,(ix+001h)		;502a   ; la energia de la que llega
	push hl			;502d
	call multiplica_h_por_e		;502e   ; por el seno del desvio
	ld a,h			;5031
	ld (0e1a7h),a		;5032   ; la parte que se lleva la golpeada
	ld (iy+001h),a		;5035   ; y se la queda
	pop hl			;5038
	ld a,(0e1ach)		;5039
	ld e,a			;503c
	call multiplica_h_por_e		;503d   ; y por el coseno
	ld (ix+001h),h		;5040   ; la parte que conserva la que golpea
	ld a,(0e1a5h)		;5043   ; la componente Y de la linea de centros
	ld e,a			;5046
	ld a,(0e1a7h)		;5047
	ld h,a			;504a
	call multiplica_h_por_e		;504b   ; por la energia cedida
	xor a			;504e
	add hl,hl			;504f   ; tres desplazamientos con A recogiendo lo que se sale
	rla			;5050
	add hl,hl			;5051
	rla			;5052
	add hl,hl			;5053
	rla			;5054
	ld l,h			;5055   ; el resultado es el producto dividido entre 32
	ld h,a			;5056
	ld a,(0e1a2h)		;5057
	rra			;505a   ; el bit 0 de 0xE1A2: la Y iba hacia arriba
	call c,niega_hl		;505b
	ld (0e1a8h),hl		;505e   ; la velocidad Y de la golpeada
	ld a,(0e1a6h)		;5061
	ld e,a			;5064
	ld a,(0e1a7h)		;5065
	ld h,a			;5068
	call multiplica_h_por_e		;5069
	xor a			;506c
	add hl,hl			;506d
	rla			;506e
	add hl,hl			;506f
	rla			;5070
	add hl,hl			;5071
	rla			;5072
	ld l,h			;5073
	ld h,a			;5074
	ld a,(0e1a2h)		;5075
	and 002h		;5078   ; y el bit 1 para la X
	call nz,niega_hl		;507a
	ld (0e1aah),hl		;507d
	ex de,hl			;5080   ; las dos componentes al registro de la otra bola
	ld hl,(0e19ch)		;5081
	ld a,00ah		;5084   ; su +10
	add a,l			;5086
	ld l,a			;5087
	ld (hl),d			;5088
	dec hl			;5089
	ld (hl),e			;508a
	dec hl			;508b
	ld de,(0e1a8h)		;508c
	ld (hl),d			;5090
	dec hl			;5091
	ld (hl),e			;5092
	ld a,(0e1a1h)		;5093   ; el angulo de la linea de centros
	ld (iy+002h),a		;5096   ; es el angulo con el que sale la golpeada
	ld a,(0e1a5h)		;5099
	ld e,a			;509c
	ld h,018h		;509d   ; las componentes escaladas a 24/256
	call multiplica_h_por_e		;509f
	ld (iy+00dh),h		;50a2
	ld a,(0e1a6h)		;50a5
	ld e,a			;50a8
	ld h,018h		;50a9
	call multiplica_h_por_e		;50ab
	ld (iy+00eh),h		;50ae
	ld h,(ix+001h)		;50b1
	push hl			;50b4
	ld a,(0e1a6h)		;50b5
	ld e,a			;50b8
	call multiplica_h_por_e		;50b9
	xor a			;50bc
	add hl,hl			;50bd
	rla			;50be
	add hl,hl			;50bf
	rla			;50c0
	add hl,hl			;50c1   ; el tercer desplazamiento
	rla			;50c2
	ld l,h			;50c3
	ld h,a			;50c4   ; otra vez el producto entre 32
	ld (0e1a8h),hl		;50c5   ; la componente X de la que golpea sale de la Y de la linea de centros...
	pop hl			;50c8
	ld a,(0e1a5h)		;50c9
	ld e,a			;50cc
	call multiplica_h_por_e		;50cd   ; ...y la Y de la X: cambiarlas de sitio es girar el vector un angulo recto
	xor a			;50d0
	add hl,hl			;50d1
	rla			;50d2
	add hl,hl			;50d3
	rla			;50d4
	add hl,hl			;50d5
	rla			;50d6
	ld l,h			;50d7
	ld h,a			;50d8
	ld (0e1aah),hl		;50d9   ; porque la que golpea sale por la PERPENDICULAR a la linea de centros
	ld a,(0e1a1h)		;50dc   ; el angulo de la linea de centros
	ld b,(ix+002h)		;50df   ; y el que traia la bola
	cp 040h		;50e2   ; 0x40 es un cuarto de vuelta
	jr c,signos_con_el_angulo_bajo_0x40		;50e4   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	cp 080h		;50e6   ; la mitad
	jr c,signos_entre_0x40_y_0x80		;50e8
	cp 0c0h		;50ea   ; y tres cuartos
	jp c,signos_entre_0x80_y_0xC0		;50ec
	sub 060h		;50ef   ; el cuarto cuadrante: los dos angulos se giran 0x60 para que la comparacion no cruce el cero
	ex af,af'			;50f1
	ld a,b			;50f2
	sub 060h		;50f3
	ld b,a			;50f5
	ex af,af'			;50f6
	cp b			;50f7   ; quien va por delante de quien decide el lado
	ld hl,(0e1a8h)		;50f8
	call nc,niega_hl		;50fb   ; y con eso se le da la vuelta a las dos componentes, o a ninguna
	ld (0e1a8h),hl		;50fe
	ld hl,(0e1aah)		;5101
	call nc,niega_hl		;5104
L_5107:
	ex de,hl			;5107   ; DISCO: 1 bytes distintos del cartucho, con bytes de mas o de menos (tras guarda_la_componente_y_del_golpeado)
guarda_la_velocidad_del_golpeador:		; Escribe en el +7 al +10 de la bola que ha golpeado las dos componentes que quedaron en 0xE1A8 y 0xE1AA, y rehace su pendiente, su angulo (+2) y las dos componentes escaladas del +13 y el +14.
	ld hl,(0e194h)		;5108
	ld a,007h		;510b
	add a,l			;510d
	ld l,a			;510e
	ld bc,(0e1a8h)		;510f   ; las dos componentes recien calculadas
	ld (hl),c			;5113   ; su velocidad Y
	inc hl			;5114
	ld (hl),b			;5115
	inc hl			;5116
	ld (hl),e			;5117   ; y su velocidad X
	inc hl			;5118
	ld (hl),d			;5119
	call rehace_el_angulo		;511a   ; con la velocidad nueva, angulo nuevo
	ld a,(0e1a5h)		;511d
	ld e,a			;5120
	ld h,018h		;5121
	call multiplica_h_por_e		;5123
	ld a,(0e1a1h)		;5126
	ld (ix+002h),a		;5129   ; al +2
	ld (ix+00dh),h		;512c   ; y las componentes escaladas al +13 y el +14
	ld a,(0e1a6h)		;512f
	ld e,a			;5132
	ld h,018h		;5133
	call multiplica_h_por_e		;5135
	ld (ix+00eh),h		;5138
	ret			;513b
signos_con_el_angulo_bajo_0x40:		; Una de las cuatro ramas que deciden hacia que lado sale la bola que golpea. Compara el angulo de la linea de centros con el de la bola, los dos girados 0x60 para que la comparacion no cruce el cero, y niega una componente, la otra o ninguna.
	add a,060h		;513c   ; primer cuadrante: el mismo giro de 0x60
	ex af,af'			;513e
	ld a,b			;513f
	add a,060h		;5140
	ld b,a			;5142
	ex af,af'			;5143
	cp b			;5144   ; y aqui una componente se niega y la otra no
	ld hl,(0e1a8h)		;5145
	call nc,niega_hl		;5148
	ld (0e1a8h),hl		;514b
	ld hl,(0e1aah)		;514e
	call c,niega_hl		;5151
	jr L_5107		;5154   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `jr $-84` -> `jr L_5107`
signos_entre_0x40_y_0x80:		; La rama del segundo cuadrante: con el mismo acarreo niega las dos componentes o ninguna.
	cp b			;5156   ; segundo cuadrante: sin girar nada
	ld hl,(0e1a8h)		;5157
	call c,niega_hl		;515a   ; las dos a la vez, o ninguna
	ld (0e1a8h),hl		;515d
	ld hl,(0e1aah)		;5160
	call c,niega_hl		;5163
	jr L_5107		;5166   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `jr $-102` -> `jr L_5107`
signos_entre_0x80_y_0xC0:		; La rama del tercer cuadrante: niega una componente y deja la otra, al reves que 0x513C.
	cp b			;5168   ; tercer cuadrante
	ld hl,(0e1a8h)		;5169
	call c,niega_hl		;516c   ; una si y la otra no, al reves que en el primero
	ld (0e1a8h),hl		;516f
	ld hl,(0e1aah)		;5172
	call nc,niega_hl		;5175
	jp L_5107		;5178
resta_coordenadas:		; La resta de 16 bits entre la misma coordenada de dos bolas, hecha en el juego alterno de registros para no gastar los de fuera. Devuelve por HL, PERO deja el juego alterno puesto: el `exx` de 0x5003 es lo que lo devuelve a su sitio.
	ld a,(de)			;517b   ; el byte alto de una
	dec de			;517c
	exx			;517d
	ld h,a			;517e
	exx			;517f
	ld a,(de)			;5180   ; y el bajo
	dec de			;5181
	exx			;5182
	ld l,a			;5183
	exx			;5184
	ld a,(hl)			;5185   ; los mismos dos de la otra
	dec hl			;5186
	exx			;5187
	ld b,a			;5188
	exx			;5189
	ld a,(hl)			;518a
	dec hl			;518b
	exx			;518c
	ld c,a			;518d
	and a			;518e   ; y la resta, en el juego alterno
	sbc hl,bc		;518f
	ret			;5191
intercambia_las_velocidades:		; El choque entre dos bolas que se mueven las dos: intercambia el +1 y el +2 (energia y angulo), el +7 al +10 (las dos velocidades) y el +13 y el +14. Es el choque frontal entre masas iguales, resuelto sin una sola multiplicacion.
	ld hl,(0e19ch)		;5192   ; la otra bola
	ld de,(0e194h)		;5195   ; y esta
	inc hl			;5199
	inc de			;519a
	ld b,002h		;519b   ; el +1 y el +2: energia y angulo
	call intercambia_n_bytes		;519d
	ld a,004h		;51a0   ; al +7
	add a,l			;51a2
	ld l,a			;51a3
	ld a,004h		;51a4
	add a,e			;51a6
	ld e,a			;51a7
	ld b,004h		;51a8   ; las cuatro componentes de velocidad
	call intercambia_n_bytes		;51aa
	inc hl			;51ad
	inc hl			;51ae
	inc de			;51af
	inc de			;51b0
	ld b,002h		;51b1   ; y el +13 con el +14
intercambia_n_bytes:
	ld c,(hl)			;51b3   ; el intercambio byte a byte
	ld a,(de)			;51b4
	ld (hl),a			;51b5
	ld a,c			;51b6
	ld (de),a			;51b7
	inc de			;51b8
	inc hl			;51b9
	djnz intercambia_n_bytes		;51ba
	ret			;51bc
niega_hl:		; Complemento a dos de HL.
	ld a,l			;51bd   ; el byte bajo
	cpl			;51be
	ld l,a			;51bf
	ld a,h			;51c0   ; y el alto
	cpl			;51c1
	ld h,a			;51c2
	inc hl			;51c3   ; mas uno: complemento a dos
	ret			;51c4
deshace_el_paso:		; Le resta a la posicion de la bola (+3 y +5, las dos de 16 bits) su propia velocidad: retrocede el paso que acaba de dar, para que las dos bolas que han chocado no se queden encajadas una dentro de la otra.
	ld de,(0e194h)		;51c5   ; DE a la posicion y HL a la velocidad
	ld l,e			;51c9
	ld h,d			;51ca
	ld a,007h		;51cb
	add a,l			;51cd
	ld l,a			;51ce
	inc de			;51cf
	inc de			;51d0
	inc de			;51d1
	ld a,(de)			;51d2
	sub (hl)			;51d3   ; restarla es volver a donde estaba antes del paso
	ld (de),a			;51d4
	inc hl			;51d5   ; el byte alto de la Y
	inc de			;51d6
	ld a,(de)			;51d7
	sbc a,(hl)			;51d8
	ld (de),a			;51d9
	inc hl			;51da
	inc de			;51db   ; al +5, la X
	ld a,(de)			;51dc
	sub (hl)			;51dd
	ld (de),a			;51de
	inc hl			;51df
	inc de			;51e0
	ld a,(de)			;51e1   ; y su byte alto
	sbc a,(hl)			;51e2
	ld (de),a			;51e3
	ret			;51e4
marca_el_par_que_choco:		; Cada una de las dos bolas se queda en su +15 con la base de la otra mas 0x10, que le sirve de nombre. Mientras las dos se apunten mutuamente, 0x4FD2 no vuelve a resolver el mismo contacto.
	ld hl,(0e194h)		;51e5
	ld de,(0e19ch)		;51e8
	ld b,l			;51ec
	ld c,e			;51ed
	ld a,00fh		;51ee   ; el +15 de esta
	add a,l			;51f0
	ld l,a			;51f1
	ld a,00fh		;51f2   ; y el +15 de la otra
	add a,e			;51f4
	ld e,a			;51f5
	ld a,b			;51f6
	add a,010h		;51f7   ; cada una guarda el nombre de la otra
	ld (de),a			;51f9
	ld a,c			;51fa
	add a,010h		;51fb
	ld (hl),a			;51fd
	ret			;51fe
paso_de_la_partida:		; El paso que corre mientras la mesa esta viva, llamado desde el refresco de sprites. Si hay un tiro en marcha le cede el turno a la fisica; si hay recuento de puntos pendiente, a la animacion del multiplicador; y si no, es el turno del jugador: cada 64 cuadros mueve la barra de SPEED, mueve la mira con las teclas y, con el boton, dispara.
	call pinta_las_bolas_embocadas		;51ff   ; los rotulos que se repintan siempre
	call pinta_los_intentos		;5202
	ld a,(0e19fh)		;5205   ; 0xE19F: hay un tiro rodando
	and a			;5208
	jp nz,paso_de_la_fisica		;5209   ; entonces manda la fisica y el jugador no toca nada
	ld a,(0e1afh)		;520c   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | 0xE1AF: queda recuento de puntos
	and a			;520f
	jp nz,animacion_del_recuento		;5210   ; y entonces manda la animacion del multiplicador
	ld a,00fh		;5213
	ld (0e17ch),a		;5215   ; 0xE17C, a 0x0F mientras se apunta
	ld a,(0e003h)		;5218
	and 03fh		;521b   ; uno de cada 64 cuadros
	call z,pinta_la_barra_de_fuerza		;521d   ; y ahi es donde la barra de fuerza avanza un paso
	ld a,(0e008h)		;5220   ; las teclas del cuadro anterior
	cpl			;5223   ; invertidas
	ld b,a			;5224
	ld a,(0e009h)		;5225   ; contra las de ahora
	ld c,a			;5228
	and b			;5229   ; el flanco: las que se acaban de pulsar
	bit 4,a		;522a   ; el bit 4, el boton de tiro
	jp nz,calcula_el_tiro		;522c   ; y se dispara
	exx			;522f   ; el juego alterno, que BC lleva las teclas
	ld hl,0e202h		;5230   ; 0xE202: el reloj de abandono
	and a			;5233
	jr nz,reinicia_el_reloj_de_abandono		;5234   ; con cualquier tecla vuelve a cero
	ld a,(0e003h)		;5236   ; y sin ninguna, solo corre un cuadro de cada 256
	and 0ffh		;5239
	jr nz,apunta_y_mueve_la_mira		;523b
	dec (hl)			;523d   ; 256 pasadas de 256 cuadros: mas de un cuarto de hora sin tocar nada
	jr nz,apunta_y_mueve_la_mira		;523e
	ld a,001h		;5240
	ld (0e00ch),a		;5242   ; y la tacada se da por perdida
	ret			;5245
reinicia_el_reloj_de_abandono:
	ld (hl),000h		;5246
apunta_y_mueve_la_mira:
	ld a,(0e174h)		;5248   ; donde esta la mira ahora
	ld h,a			;524b
	ld a,(0e176h)		;524c
	ld l,a			;524f
	push hl			;5250
	call pinta_el_rate		;5251   ; el cartel del multiplicador
	call mueve_la_mira		;5254   ; y la mira se mueve con las teclas
	ld a,(0e174h)		;5257   ; donde ha quedado
	ld d,a			;525a
	ld a,(0e176h)		;525b
	ld e,a			;525e
	pop hl			;525f
	and a			;5260
	sbc hl,de		;5261   ; se ha movido?
	jr z,gasta_el_contador_de_pulsacion		;5263
	ld a,(0e024h)		;5265
	and a			;5268   ; y el canal esta libre?
	ld a,001h		;5269
	call z,0c82ch		;526b   ; DISCO: al gancho (suena) en vez de `call z,pide_un_sonido` | sonido 1: el tic de mover la mira
gasta_el_contador_de_pulsacion:
	exx			;526e   ; vuelta al juego principal, donde C lleva las teclas
	ld hl,0e1aah		;526f
	ld a,c			;5272
	and a			;5273   ; se esta pulsando algo?
	jr nz,baja_el_contador_sin_pasar_de_cero		;5274
	ld (hl),010h		;5276   ; nada pulsado: 0xE1AA vuelve a 0x10
	ret			;5278
baja_el_contador_sin_pasar_de_cero:
	dec (hl)			;5279   ; y pulsando va bajando, sin pasar de cero
	ret p			;527a
	inc (hl)			;527b
mueve_la_mira:		; Mueve el punto al que se apunta (0xE174 la Y, 0xE176 la X) con las cuatro direcciones. Solo se mueve en UN eje por llamada, el que diga el bit 0 de 0xE1F9, y ese bit se conmuta al llegar a los topes de ese eje: X entre 0x0E y 0xE1, Y entre 0x36 y 0xA9. Con esas dos reglas, las posiciones que la mira puede alcanzar son el PERIMETRO de ese rectangulo, que rodea a la mesa entera.
	ld de,(0e1f7h)		;527c   ; 0xE1F7: cuanto se mueve la mira en cada eje
	ld hl,(0e174h)		;5280   ; donde esta
	ld a,(0e176h)		;5283   ; la X en H y la Y en L
	ld h,a			;5286
	ld a,(0e009h)		;5287   ; las teclas de este cuadro
	and a			;528a   ; sin ninguna, la mira se queda quieta
	jr nz,mira_la_tecla_de_arriba		;528b
	ld d,a			;528d
	ld e,a			;528e
mira_la_tecla_de_arriba:
	rra			;528f   ; el bit 0: arriba
	jr nc,mira_la_tecla_de_abajo		;5290
	ld e,0ffh		;5292   ; la Y, un pixel menos
mira_la_tecla_de_abajo:
	rra			;5294
	jr nc,mira_la_tecla_de_la_izquierda		;5295
	ld e,001h		;5297
mira_la_tecla_de_la_izquierda:
	rra			;5299
	jr nc,mira_la_tecla_de_la_derecha		;529a
	ld d,0ffh		;529c
mira_la_tecla_de_la_derecha:
	rra			;529e
	jr nc,aplica_el_movimiento_a_la_mira		;529f
	ld d,001h		;52a1
aplica_el_movimiento_a_la_mira:
	ld (0e1f7h),de		;52a3   ; el movimiento, guardado para la proxima
	ld a,h			;52a7
	add a,d			;52a8   ; la X con lo suyo
	ld d,a			;52a9
	ld a,l			;52aa
	add a,e			;52ab   ; y la Y con lo suyo
	ld e,a			;52ac
	ld hl,0e1f9h		;52ad   ; 0xE1F9: en que eje se puede mover ahora
	bit 0,(hl)		;52b0   ; el bit 0 reparte entre las bandas de arriba y abajo y las de los lados
	jr z,mueve_la_mira_en_vertical		;52b2   ; el eje vertical
	ld a,d			;52b4
	sub 00eh		;52b5   ; pegada al tope izquierdo?
	jr nz,mira_el_tope_derecho		;52b7
	inc (hl)			;52b9   ; entonces conmuta el eje: la mira dobla la esquina
mira_el_tope_derecho:
	sub 0d4h		;52ba   ; y el mismo control contra el tope derecho
	jr nc,cambia_de_eje_sin_moverse		;52bc   ; pasado el tope: no se mueve
	inc a			;52be   ; justo en el tope
	jr nz,guarda_la_x_de_la_mira		;52bf
	inc (hl)			;52c1
guarda_la_x_de_la_mira:
	ld a,d			;52c2
	ld (0e176h),a		;52c3   ; la X, ya movida
	ret			;52c6
mueve_la_mira_en_vertical:
	ld a,e			;52c7
	sub 036h		;52c8   ; el tope de arriba
	jr nz,mira_el_tope_de_abajo		;52ca
	inc (hl)			;52cc
mira_el_tope_de_abajo:
	sub 074h		;52cd   ; y el de abajo, 0x74 pixeles mas alla
	jr nc,cambia_de_eje_sin_moverse		;52cf
	inc a			;52d1
	jr nz,guarda_la_y_de_la_mira		;52d2
	inc (hl)			;52d4
guarda_la_y_de_la_mira:
	ld a,e			;52d5
	ld (0e174h),a		;52d6   ; la Y, ya movida
	ret			;52d9
cambia_de_eje_sin_moverse:
	inc (hl)			;52da   ; en el tope de todo, cambia de eje y se queda
	ret			;52db

; ----------------------------------------------------------------------
; DATOS rotulo_speed: Los cinco tiles ASCII "SPEED" que 0x5317 copia a VRAM,
;   delante del indicador de fuerza del tiro.
;   0x52dc..0x52e1  (5 bytes)
DATA_rotulo_speed:
	defb 053h,050h,045h,045h,044h	; 52dc

; ----------------------------------------------------------------------
; DATOS rotulo_rest: Los cuatro tiles ASCII "REST" que 0x52E8 copia a VRAM.
;   0x52e1..0x52e5  (4 bytes)
DATA_rotulo_rest:
	defb 052h,045h,053h,054h	; 52e1

; ======================================================================
; CODIGO 0x52e5..0x538c  (167 bytes)
; ======================================================================


pinta_los_intentos:		; El rotulo REST de la fila 2 columna 24 y, detras, un rombo (tile 0x5E) por cada intento que le queda a esta bola (0xE053), hasta cuatro, rellenando de huecos lo que sobra.
	ld de,03858h		;52e5   ; fila 2, columna 24
	ld hl,052e1h		;52e8   ; los cuatro tiles del REST
	ld bc,00004h		;52eb
	call L_46DB		;52ee
	ld a,(0e053h)		;52f1   ; los intentos que quedan
	ld b,a			;52f4
	ld a,004h		;52f5   ; y los huecos que sobran hasta cuatro
	sub b			;52f7
	ld c,a			;52f8
	ld de,0785ch		;52f9   ; DISCO: 0x785C en vez de 0x385C, pero es la misma: SETWRT de la BIOS se queda con los 14 bits bajos; y la marca de intento es el caracter 0xEF (en el cartucho, 0x5E)
	call L_4061		;52fc
pinta_un_rombo_de_intento:
	ld a,b			;52ff   ; quedan intentos por pintar?
	and a			;5300
	jr z,borra_los_huecos_que_sobran		;5301
	ld a,0efh		;5303
	exx			;5305
	out (c),a		;5306
	exx			;5308
	djnz pinta_un_rombo_de_intento		;5309
borra_los_huecos_que_sobran:
	xor a			;530b   ; y lo que sobra, en blanco
	exx			;530c
	out (c),a		;530d
	exx			;530f
	dec c			;5310   ; hasta completar los cuatro huecos
	jr nz,borra_los_huecos_que_sobran		;5311
	ret			;5313
pinta_la_barra_de_fuerza:		; El rotulo SPEED de la fila 6 columna 4 y, detras, la barra: 0xE1A0 tiles 0x97 y el resto en blanco hasta cuatro. Y de paso ADELANTA la propia barra, que cicla sola 1, 2, 3, 1, 2, 3... El jugador no la ajusta: la llamada de 0x521D entra una vez cada 64 cuadros y hay que disparar cuando la barra este donde interesa.
	ld de,038c4h		;5314   ; fila 6, columna 4
	ld hl,052dch		;5317   ; los cinco tiles del SPEED
	ld bc,00005h		;531a
	call L_46DB		;531d
	ld hl,0e1a0h		;5320   ; 0xE1A0: la fuerza
	ld a,(hl)			;5323
	inc a			;5324   ; sube una
	cp 004h		;5325   ; y al llegar a cuatro
	jr c,guarda_la_fuerza_y_reparte		;5327
	ld a,001h		;5329   ; vuelve a empezar por uno: la barra va y viene sola
guarda_la_fuerza_y_reparte:
	ld (hl),a			;532b
	ld b,a			;532c   ; lo que hay que pintar
	ld a,004h		;532d   ; y lo que hay que borrar
	sub b			;532f
	ld h,a			;5330
	ld de,038c9h		;5331   ; fila 6, columna 9
	ld a,097h		;5334   ; 0x97: el trozo de barra
pinta_un_trozo_de_barra:
	call escribe_en_vram		;5336
	inc de			;5339
	djnz pinta_un_trozo_de_barra		;533a
	ld a,000h		;533c   ; y el resto, en blanco
borra_lo_que_sobra_de_barra:
	dec h			;533e
	ret m			;533f   ; hasta los cuatro huecos
	call escribe_en_vram		;5340
	inc de			;5343
	jr borra_lo_que_sobra_de_barra		;5344
multiplica_h_por_e:		; El producto 8x8 del juego: HL = H * E, por desplazamientos y sumas, ocho vueltas.
	ld d,000h		;5346   ; el multiplicando entra en H y el multiplicador en E
	ld l,d			;5348   ; HL empieza a cero, con H haciendo de registro de desplazamiento
	ld b,008h		;5349   ; ocho bits
bucle_de_multiplicacion:
	add hl,hl			;534b   ; saca el bit de arriba de H y a la vez hace hueco abajo
	jr nc,cierra_el_bucle_de_multiplicacion		;534c
	add hl,de			;534e   ; si el bit sale a uno, suma
cierra_el_bucle_de_multiplicacion:
	djnz bucle_de_multiplicacion		;534f
	ret			;5351
L_5352:
	ld b,008h		;5352   ; DISCO: 19 bytes distintos del cartucho, con bytes de mas o de menos (tras divide_hl_entre_bc)
	xor a			;5354
L_5355:
	adc hl,hl		;5355
	ld a,h			;5357
	jr c,L_535D		;5358
	cp e			;535a
	jr c,L_5360		;535b
L_535D:
	sub e			;535d
	ld h,a			;535e
	xor a			;535f
L_5360:
	ccf			;5360
	djnz L_5355		;5361
	rl l		;5363
	ret			;5365
raiz_cuadrada:		; La raiz cuadrada de HL, por el metodo de los impares: resta 1, luego 0, luego 2 y 2, luego 4 y 4... y devuelve en BC cuantas vueltas ha aguantado. Comprobado sobre los 65536 valores posibles: devuelve exactamente round(sqrt(HL)), la raiz redondeada al entero mas cercano, nunca truncada.
	ld bc,00000h		;5366   ; BC cuenta los impares
	scf			;5369   ; el primer impar es el 1, y el acarreo lo pone
resta_el_impar_siguiente:
	sbc hl,bc		;536a   ; los impares se restan de dos en dos: 2k+1 = k + (k+1)
	ret c			;536c   ; se paso: BC es la raiz
	sbc hl,bc		;536d
	ret c			;536f
	inc bc			;5370   ; el impar siguiente
	jr resta_el_impar_siguiente		;5371
coseno_de_la_fuerza:		; Lee la tabla de 0x538C dos veces: con el indice saturado a 0x40 devuelve el coseno en C y, con 0x40 menos el indice, el seno en A. Una sola tabla de cuarto de vuelta para las dos funciones.
	cp 040h		;5373   ; la tabla llega hasta un cuarto de vuelta
	jr c,lee_las_dos_entradas_de_la_tabla		;5375
	ld a,040h		;5377   ; y de ahi no pasa
lee_las_dos_entradas_de_la_tabla:
	ld b,a			;5379
	ld hl,0538ch		;537a   ; el indice guardado
	call suma_a_a_hl		;537d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld c,(hl)			;5380   ; C se queda con el coseno
	ld a,040h		;5381   ; y el complemento del indice
	sub b			;5383
	ld hl,0538ch		;5384
	call suma_a_a_hl		;5387
	ld a,(hl)			;538a   ; da el seno con la misma tabla
	ret			;538b

; ----------------------------------------------------------------------
; DATOS tabla_de_coseno_de_la_fuerza: Los 65 valores 255*cos(i*90/64 grados),
;   i=0..64 (comprobado numericamente: error maximo 1). La lee 0x5373 con el
;   indice saturado a 0x40, dos veces (i y 64-i), para sacar el coseno y el
;   seno con una sola tabla.
;   0x538c..0x53cd  (65 bytes)
DATA_tabla_de_coseno_de_la_fuerza:
	defb 0ffh,0ffh,0ffh,0ffh,0feh,0feh,0fdh,0fch,0fbh,0f9h,0f8h,0f6h,0f4h,0f3h,0f1h,0eeh	; 538c  ................
	defb 0ech,0eah,0e7h,0e4h,0e1h,0deh,0dbh,0d8h,0d4h,0d1h,0cdh,0c9h,0c5h,0c1h,0bdh,0b9h	; 539c  ................
	defb 0b5h,0b0h,0abh,0a7h,0a2h,09dh,098h,093h,08eh,088h,083h,07eh,078h,073h,06dh,067h	; 53ac  ...........~xsmg
	defb 061h,05ch,056h,050h,04ah,044h,03eh,038h,031h,02bh,025h,01fh,019h,012h,00ch,006h	; 53bc  a\VPJD>81+%.....
	defb 000h	; 53cc

; ======================================================================
; CODIGO 0x53cd..0x54d6  (265 bytes)
; ======================================================================


frena_una_bola:		; El rozamiento del pano, una vez de cada ocho cuadros: le quita 3 a la energia de la bola (+1) sin bajar de cero, y a cada componente de la velocidad le suma el frenado que lleva guardado en el +13 y el +14, siempre con el signo contrario al del movimiento. Como esos dos bytes son las componentes del vector unidad escaladas a 24/256, la bola frena EN SU PROPIA LINEA y no se tuerce al pararse.
	ld a,(0e003h)		;53cd   ; una vez de cada ocho cuadros
	and 007h		;53d0
	ret nz			;53d2
frena_sin_esperar:		; La entrada que se salta la espera de ocho cuadros: la usa el rebote.
	ld hl,(0e194h)		;53d3   ; la entrada sin esperar, la que usa el recuento
	inc hl			;53d6   ; el +1: la energia
	ld a,(hl)			;53d7
	sub 003h		;53d8   ; tres unidades menos por pasada
	jr nc,aplica_el_frenado_a_las_dos		;53da
	xor a			;53dc   ; sin pasarse de cero
aplica_el_frenado_a_las_dos:
	ld (hl),a			;53dd
	ld a,00ch		;53de   ; al +13
	call suma_a_a_hl		;53e0
	ld c,(hl)			;53e3   ; BC: el frenado, ya repartido por componentes
	inc hl			;53e4
	ld b,(hl)			;53e5
	ld hl,(0e194h)		;53e6
	ld a,007h		;53e9
	call suma_a_a_hl		;53eb   ; y HL al +7
	ld e,(hl)			;53ee   ; la velocidad Y
	inc hl			;53ef
	ld d,(hl)			;53f0
	ex de,hl			;53f1
	ld a,b			;53f2   ; A guarda el +14 para la otra componente
	ld b,000h		;53f3
	bit 7,h		;53f5   ; la velocidad va hacia abajo?
	push af			;53f7
	call z,niega_bc		;53f8   ; si va hacia arriba, el frenado tira al reves
	pop af			;53fb
	add hl,bc			;53fc   ; y se le suma
	ex de,hl			;53fd
	ld (hl),d			;53fe   ; la velocidad Y, frenada
	dec hl			;53ff
	ld (hl),e			;5400
	inc hl			;5401
	inc hl			;5402
	ld e,(hl)			;5403   ; ahora la X
	inc hl			;5404
	ld d,(hl)			;5405
	ex de,hl			;5406
	ld b,000h		;5407
	ld c,a			;5409   ; con el +14 que se habia guardado
	bit 7,h		;540a   ; el mismo criterio de signo
	call z,niega_bc		;540c
	add hl,bc			;540f
	ex de,hl			;5410
	ld (hl),d			;5411   ; y la X, frenada
	dec hl			;5412
	ld (hl),e			;5413
	ret			;5414
niega_bc:		; Complemento a dos de BC.
	ld a,c			;5415   ; el byte bajo
	cpl			;5416
	ld c,a			;5417
	ld a,b			;5418   ; y el alto
	cpl			;5419
	ld b,a			;541a
	inc bc			;541b   ; complemento a dos
	ret			;541c
rehace_el_angulo:		; Vuelve a sacar pendiente, componentes y angulo de la bola que apunta 0xE194, a partir de su velocidad: la llamada de despues de cada rebote y de cada choque.
	ld hl,(0e194h)		;541d
saca_la_pendiente_del_vector:		; Toma la velocidad de la bola que apunta HL (+7 la componente Y, +9 la X, las dos de 16 bits con signo), se queda con los valores absolutos y apunta los dos espejos en 0xE1A2 (bit 0 = la Y iba hacia arriba, bit 1 = la X hacia la izquierda), divide las dos por 32 y compara: la mayor pasa a ser el divisor y la menor el dividendo, de modo que la pendiente que sale de la division siempre cae entre 0 y 255. Asi el juego guarda una direccion como un octante mas una pendiente, y le basta con tablas de 256 entradas.
	ld a,007h		;5420   ; al +7 del registro que llegue en HL
	call suma_a_a_hl		;5422
	ld e,(hl)			;5425   ; la velocidad Y
	inc hl			;5426
	ld d,(hl)			;5427
	inc hl			;5428
	ld c,(hl)			;5429   ; y la X
	inc hl			;542a
	ld b,(hl)			;542b
	xor a			;542c   ; A ira juntando los dos espejos
	bit 7,d		;542d   ; la Y va hacia arriba?
	jr z,espejo_de_la_x		;542f
	ex de,hl			;5431   ; entonces se le da la vuelta
	ex af,af'			;5432
	call niega_hl		;5433
	ex de,hl			;5436
	ex af,af'			;5437
	inc a			;5438   ; y queda apuntado en el bit 0
espejo_de_la_x:		; La segunda mitad de 0x5420: si la velocidad X va hacia la izquierda, la niega y lo apunta en el bit 1 de 0xE1A2.
	bit 7,b		;5439   ; y lo mismo con la X
	jr z,reduce_las_dos_componentes		;543b
	ex af,af'			;543d
	call niega_bc		;543e   ; negada por BC, que es donde esta
	ex af,af'			;5441
	or 002h		;5442   ; en el bit 1
reduce_las_dos_componentes:		; Divide las dos velocidades entre 32 a base de rotarlas cinco veces, y compara: la mayor sera el divisor y la menor el dividendo, que es lo que mantiene la pendiente dentro de un octante.
	ld (0e1a2h),a		;5444   ; los dos espejos, guardados
	rr d		;5447   ; cinco rotaciones: la velocidad entre 32
	rr e		;5449
	rr d		;544b
	rr e		;544d
	rr d		;544f
	rr e		;5451
	rr d		;5453
	rr e		;5455
	rr d		;5457
	rr e		;5459
	ld a,c			;545b   ; y las mismas cinco para la X, que acaba en A
	rr b		;545c
	rra			;545e
	rr b		;545f
	rra			;5461
	rr b		;5462
	rra			;5464
	rr b		;5465
	rra			;5467
	rr b		;5468
	rra			;546a
	cp e			;546b   ; cual de las dos es la mayor
	jr c,pendiente_con_la_x_mayor		;546c   ; manda la X: se cambian los papeles
	ld h,e			;546e   ; la Y arriba, la X abajo
	ld e,a			;546f
	xor a			;5470   ; y con el byte bajo a cero, la division sale con ocho bits de fraccion
	ld l,a			;5471
convierte_pendiente_en_vector:		; Con la pendiente (0xE1A3/0xE1A4) lee las cuatro tablas de 0x54D6: deja las componentes en 0xE1A5/0xE1A6 y el angulo del tiro en 0xE1A1, con los reflejos de 0xE1A2
	ld (0e1a4h),a		;5472
	call L_5352		;5475
	ld a,r		;5478   ; el registro de refresco de la RAM, que va cambiando solo: sirve de numero al azar
	and 001h		;547a   ; se queda con su bit de abajo
	xor l			;547c   ; y con el le da la vuelta al bit 0 de la pendiente: cada tiro sale con una unidad de ruido
	ld (0e1a3h),a		;547d
	ld a,(0e1a4h)		;5480
	ld d,a			;5483
	ld hl,054d6h		;5484
	add a,h			;5487
	ld h,a			;5488
	ld a,(0e1a3h)		;5489
	ld e,a			;548c
	call suma_a_a_hl		;548d   ; la tabla, indexada por la pendiente
	ld a,(hl)			;5490   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld (0e1a5h),a		;5491   ; 0xE1A5: la componente del eje mayor
	ld a,d			;5494   ; el eje que salio mayor
	ld hl,055d6h		;5495   ; y la tabla se cruza con la otra
	rra			;5498
	jr nc,lee_la_componente_menor		;5499
	ld hl,054d6h		;549b
lee_la_componente_menor:
	ld a,e			;549e
	call suma_a_a_hl		;549f
	ld a,(hl)			;54a2
	ld (0e1a6h),a		;54a3   ; 0xE1A6: la componente del eje menor
	ld a,d			;54a6
	ld hl,056d6h		;54a7
	rra			;54aa
	jr nc,lee_el_angulo_del_octante		;54ab
	ld hl,05716h		;54ad
lee_el_angulo_del_octante:
	ld a,e			;54b0
	srl a		;54b1   ; esa tabla solo tiene 64 entradas, asi que la pendiente se divide entre cuatro
	srl a		;54b3
	call suma_a_a_hl		;54b5
	ld b,(hl)			;54b8   ; el angulo dentro del octante
	ld a,(0e1a2h)		;54b9   ; los dos espejos
	ld c,000h		;54bc
	bit 1,a		;54be
	jr z,combina_los_dos_espejos		;54c0
	ld c,080h		;54c2   ; espejo en X: media vuelta
combina_los_dos_espejos:
	and a			;54c4   ; la PARIDAD de los dos espejos
	ld a,b			;54c5
	jp pe,monta_el_angulo_final		;54c6   ; con los dos puestos, o con ninguno, el angulo va tal cual
	neg		;54c9   ; con uno solo, del reves
monta_el_angulo_final:
	add a,c			;54cb
	ld (0e1a1h),a		;54cc   ; 0xE1A1: el angulo, ya en la vuelta entera
	ret			;54cf
pendiente_con_la_x_mayor:		; La otra rama de 0x5420: cuando la componente X es la mayor, el dividendo es la Y y 0xE1A4 sale a 1, que es lo que luego cruza las dos tablas.
	ld h,a			;54d0   ; la componente mayor pasa a ser el dividendo
	xor a			;54d1
	ld l,a			;54d2
	inc a			;54d3   ; y 0xE1A4 a uno: es la X la que manda
	jr convierte_pendiente_en_vector		;54d4

; ----------------------------------------------------------------------
; DATOS tabla_de_seno_por_pendiente: 256 valores: 255*sin(atan(p)) con p=i/255
;   (error maximo 1, comprobado). El movimiento guarda la direccion como
;   PENDIENTE dentro de un octante (el cociente dy/dx que saca la division de
;   0x5352 del cartucho) mas los reflejos en 0xE1A2; esta tabla da la
;   componente mayor del vector unidad, escalada a 255.
;   0x54d6..0x55d6  (256 bytes)
DATA_tabla_de_seno_por_pendiente:
	defb 000h,001h,002h,003h,004h,005h,006h,007h,008h,009h,00ah,00bh,00ch,00dh,00eh,00fh	; 54d6  ................
	defb 010h,011h,012h,013h,014h,015h,016h,017h,018h,019h,01ah,01bh,01ch,01dh,01eh,01fh	; 54e6  ................
	defb 020h,021h,022h,023h,024h,025h,026h,027h,028h,029h,029h,02ah,02bh,02ch,02dh,02eh	; 54f6   !"#$%&'())*+,-.
	defb 02fh,030h,031h,032h,032h,033h,034h,035h,036h,037h,038h,039h,03ah,03bh,03ch,03dh	; 5506  /01223456789:.<=
	defb 03eh,03fh,03fh,040h,041h,042h,043h,044h,045h,046h,047h,047h,048h,049h,04ah,04bh	; 5516  >??@ABCDEFGGHIJK
	defb 04ch,04dh,04eh,04eh,04fh,050h,051h,052h,053h,054h,054h,055h,056h,057h,058h,059h	; 5526  LMNNOPQRSTTUVWXY
	defb 059h,05ah,05bh,05ch,05dh,05dh,05eh,05fh,060h,061h,061h,062h,063h,064h,065h,065h	; 5536  YZ[\]]^_`aabcdee
	defb 066h,067h,068h,068h,069h,06ah,06bh,06bh,06ch,06dh,06eh,06eh,06fh,070h,071h,071h	; 5546  fghhijkklmnnopqq
	defb 072h,073h,073h,074h,075h,076h,076h,077h,078h,078h,079h,07ah,07ah,07bh,07ch,07ch	; 5556  rsstuvvwxxyzz{||
	defb 07dh,07eh,07eh,07fh,080h,080h,081h,082h,082h,083h,083h,084h,085h,085h,086h,087h	; 5566  }~~.............
	defb 087h,088h,088h,089h,08ah,08ah,08bh,08bh,08ch,08dh,08dh,08eh,08eh,08fh,08fh,090h	; 5576  ................
	defb 091h,091h,092h,092h,093h,093h,094h,094h,095h,095h,096h,097h,097h,098h,098h,099h	; 5586  ................
	defb 099h,09ah,09ah,09bh,09bh,09ch,09ch,09dh,09dh,09eh,09eh,09fh,09fh,0a0h,0a0h,0a0h	; 5596  ................
	defb 0a1h,0a1h,0a2h,0a2h,0a3h,0a3h,0a4h,0a4h,0a5h,0a5h,0a5h,0a6h,0a6h,0a7h,0a7h,0a8h	; 55a6  ................
	defb 0a8h,0a9h,0a9h,0a9h,0aah,0aah,0abh,0abh,0abh,0ach,0ach,0adh,0adh,0adh,0aeh,0aeh	; 55b6  ................
	defb 0afh,0afh,0afh,0b0h,0b0h,0b1h,0b1h,0b1h,0b2h,0b2h,0b2h,0b3h,0b3h,0b3h,0b4h,0b4h	; 55c6  ................

; ----------------------------------------------------------------------
; DATOS tabla_de_coseno_por_pendiente: 256 valores: 255*cos(atan(p)) con
;   p=i/255 (error maximo 1). La pareja de la anterior: 0x5472 lee las dos
;   para montar (0xE1A5, 0xE1A6), las componentes del vector de velocidad.
;   0x55d6..0x56d6  (256 bytes)
DATA_tabla_de_coseno_por_pendiente:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 55d6  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 55e6  ................
	defb 0feh,0fdh,0fdh,0fdh,0fdh,0fdh,0fdh,0fdh,0fch,0fch,0fch,0fch,0fch,0fch,0fbh,0fbh	; 55f6  ................
	defb 0fbh,0fbh,0fbh,0fbh,0fah,0fah,0fah,0fah,0fah,0f9h,0f9h,0f9h,0f9h,0f9h,0f8h,0f8h	; 5606  ................
	defb 0f8h,0f8h,0f7h,0f7h,0f7h,0f7h,0f6h,0f6h,0f6h,0f6h,0f5h,0f5h,0f5h,0f5h,0f4h,0f4h	; 5616  ................
	defb 0f4h,0f4h,0f3h,0f3h,0f3h,0f2h,0f2h,0f2h,0f2h,0f1h,0f1h,0f1h,0f0h,0f0h,0f0h,0f0h	; 5626  ................
	defb 0efh,0efh,0efh,0eeh,0eeh,0eeh,0edh,0edh,0edh,0ech,0ech,0ech,0ebh,0ebh,0ebh,0eah	; 5636  ................
	defb 0eah,0eah,0e9h,0e9h,0e9h,0e8h,0e8h,0e8h,0e7h,0e7h,0e7h,0e6h,0e6h,0e6h,0e5h,0e5h	; 5646  ................
	defb 0e4h,0e4h,0e4h,0e3h,0e3h,0e3h,0e2h,0e2h,0e2h,0e1h,0e1h,0e0h,0e0h,0e0h,0dfh,0dfh	; 5656  ................
	defb 0dfh,0deh,0deh,0deh,0ddh,0ddh,0dch,0dch,0dch,0dbh,0dbh,0dah,0dah,0dah,0d9h,0d9h	; 5666  ................
	defb 0d9h,0d8h,0d8h,0d7h,0d7h,0d7h,0d6h,0d6h,0d6h,0d5h,0d5h,0d4h,0d4h,0d4h,0d3h,0d3h	; 5676  ................
	defb 0d2h,0d2h,0d2h,0d1h,0d1h,0d1h,0d0h,0d0h,0cfh,0cfh,0cfh,0ceh,0ceh,0cdh,0cdh,0cdh	; 5686  ................
	defb 0cbh,0cch,0cch,0cbh,0cbh,0cah,0cah,0cah,0c9h,0c9h,0c8h,0c8h,0c8h,0c7h,0c7h,0c7h	; 5696  ................
	defb 0c6h,0c6h,0c5h,0c5h,0c5h,0c4h,0c4h,0c4h,0c3h,0c3h,0c2h,0c2h,0c2h,0c1h,0c1h,0c1h	; 56a6  ................
	defb 0c0h,0c0h,0bfh,0bfh,0bfh,0beh,0beh,0beh,0bdh,0bdh,0bch,0bch,0bch,0bbh,0bbh,0bbh	; 56b6  ................
	defb 0bah,0bah,0bah,0b9h,0b9h,0b8h,0b8h,0b8h,0b7h,0b7h,0b7h,0b6h,0b6h,0b6h,0b5h,0b5h	; 56c6  ................

; ----------------------------------------------------------------------
; DATOS tabla_de_angulo_por_pendiente: 64 valores: atan(i*4/255) en 1/256 de
;   vuelta (0x00-0x20, error maximo 1). Convierte la pendiente en el angulo
;   que se guarda en 0xE1A1 (con los bits de espejo encima): el angulo
;   redondeado del tiro.
;   0x56d6..0x5716  (64 bytes)
DATA_tabla_de_angulo_por_pendiente:
	defb 000h,001h,001h,002h,003h,003h,004h,004h,005h,006h,006h,007h,008h,008h,009h,009h	; 56d6  ................
	defb 00ah,00bh,00bh,00ch,00ch,00dh,00dh,00eh,00fh,00fh,010h,010h,011h,011h,012h,012h	; 56e6  ................
	defb 013h,013h,014h,014h,015h,015h,016h,016h,017h,017h,018h,018h,019h,019h,019h,01ah	; 56f6  ................
	defb 01ah,01bh,01bh,01bh,01ch,01ch,01dh,01dh,01dh,01eh,01eh,01eh,01fh,01fh,01fh,020h	; 5706  ...............

; ----------------------------------------------------------------------
; DATOS tabla_de_angulo_complementario: Los mismos 64 valores restados de
;   0x40: el angulo cuando la pendiente se midio contra el otro eje (la rama
;   de 0x54BD del cartucho).
;   0x5716..0x5756  (64 bytes)
DATA_tabla_de_angulo_complementario:
	defb 040h,03fh,03eh,03dh,03ch,03ch,03ch,03bh,03ah,03ah,039h,038h,038h,037h,037h,036h	; 5716  @?>=<<<.::988776
	defb 035h,035h,034h,034h,033h,033h,032h,031h,031h,030h,030h,02fh,02fh,02eh,02eh,02dh	; 5726  55443321100//..-
	defb 02dh,02ch,02ch,02bh,02bh,02ah,02ah,029h,029h,028h,028h,027h,027h,027h,026h,026h	; 5736  -,,++**))(('''&&
	defb 025h,025h,025h,024h,024h,023h,023h,023h,022h,022h,022h,021h,021h,021h,020h,020h	; 5746  %%%$$###"""!!!

; ======================================================================
; CODIGO 0x5756..0x576e  (24 bytes)
; ======================================================================


carga_el_rotulo_grande:		; DISCO: NUEVO, en vez de carga_los_tiles_del_rotulo_grande: pinta la lista de 0x576E (formato B) y pone a 0xF0 0x280 bytes de colores desde 0x0600
	ld hl,0576eh		;5756   ; DISCO: 265 bytes distintos del cartucho, con bytes de mas o de menos (tras carga_los_tiles_del_rotulo_grande) | la lista del rotulo
	call pinta_lista_formato_b		;5759
	ld de,04600h		;575c   ; los colores desde 0x0600 (0x4600 con el bit de escritura)...
	ld bc,00280h		;575f
	ld a,0f0h		;5762   ; ...0xF0
L_5764:
	call escribe_en_vram		;5764
	inc de			;5767
	dec c			;5768
	jr nz,L_5764		;5769
	djnz L_5764		;576b
	ret			;576d

; ----------------------------------------------------------------------
; DATOS rotulo_grande: La lista formato B del rotulo grande nuevo del disco,
;   "VIDEO HUSTLER" (el nombre japones del juego; el cartucho ponia el suyo):
;   la pinta carga_el_rotulo_grande (0x5756) y despues pone los colores de
;   0x0600 a 0xF0
;   0x576e..0x5868  (250 bytes)
DATA_rotulo_grande:
	defb 000h,066h,089h,0f0h,0f8h,0f8h,07ch,07ch,07ch,03ch,03eh,03eh,003h,01fh,003h,00fh	; 576e  .f....|||<>>....
	defb 08ah,007h,01eh,03eh,03eh,07ch,07ch,07ch,078h,0f8h,0f8h,003h,0f0h,003h,0e0h,081h	; 577e  ...>>|||x.......
	defb 0c0h,010h,0fbh,004h,0ffh,082h,0e3h,0e1h,004h,0e0h,082h,0e1h,0e3h,004h,0ffh,085h	; 578e  ................
	defb 003h,0c3h,0e3h,0f3h,0f3h,006h,0fbh,002h,0f3h,083h,0e3h,0c3h,003h,004h,0ffh,002h	; 579e  ................
	defb 0e0h,004h,0ffh,002h,0e0h,004h,0ffh,0a4h,081h,087h,08fh,09fh,03fh,03fh,0bfh,0beh	; 57ae  ............??..
	defb 0beh,0bfh,03fh,03fh,09fh,08fh,087h,081h,0fch,0ffh,0ffh,0ffh,08fh,007h,007h,003h	; 57be  ..??............
	defb 003h,007h,007h,08fh,0ffh,0ffh,0ffh,0fch,000h,000h,080h,0c0h,008h,0e0h,084h,0c0h	; 57ce  ................
	defb 080h,000h,000h,020h,000h,005h,0f0h,004h,0ffh,007h,0f0h,005h,07bh,004h,0fbh,003h	; 57de  ... ........{...
	defb 07bh,002h,079h,002h,078h,00bh,0e1h,087h,0f3h,0ffh,0ffh,0ffh,03fh,0f0h,0f3h,005h	; 57ee  {.y.x.......?...
	defb 0f7h,099h,0f3h,0f1h,0f0h,0f0h,0f7h,0e7h,0e7h,0c7h,001h,0feh,0feh,0feh,0e6h,0c0h	; 57fe  ................
	defb 0e0h,0feh,0ffh,0ffh,01fh,00fh,01fh,0ffh,0ffh,0feh,0fch,004h,07fh,004h,007h,005h	; 580e  ................
	defb 087h,003h,007h,004h,0fdh,00ch,0c1h,00ch,0f0h,004h,0ffh,00ch,01fh,004h,0dfh,004h	; 581e  ................
	defb 0fdh,002h,001h,004h,0fdh,002h,001h,004h,0fdh,0a2h,0ffh,0ffh,0ffh,0f7h,0e3h,0f7h	; 582e  ................
	defb 0ffh,0ffh,0ffh,0f7h,0f3h,0f3h,0f1h,0f1h,0f0h,0f0h,000h,0c0h,0c0h,0e0h,0e0h,0c0h	; 583e  ................
	defb 0c0h,080h,080h,0c0h,0c0h,0e0h,0e0h,0f0h,0f0h,0f8h,038h,07ch,004h,0feh,08ah,07ch	; 584e  ..........8|...|
	defb 038h,000h,008h,01ch,03eh,07fh,03eh,01ch,008h,000h	; 585e  8...>.>...

; ======================================================================
; CODIGO 0x5868..0x5ab5  (589 bytes)
; ======================================================================


boca_de_la_banda_izquierda:		; Adonde va la bola que se sale por la banda izquierda a la altura de una tronera. Aqui no se decide con la X y la Y por separado, sino con su SUMA y su RESTA: las boquillas estan achaflanadas a 45 grados, y una diagonal de 45 grados es justo el sitio donde X+Y o X-Y valen lo mismo. Segun el tramo, la bola entra (0x5968) o rebota en el chaflan (0x590B y 0x5923).
	ld a,c			;5868   ; DISCO: 25 bytes distintos del cartucho, con bytes de mas o de menos (tras datos fuente)
	cp 076h		;5869   ; la mitad de arriba de la banda o la de abajo
	jp c,esquina_de_arriba_a_la_izquierda		;586b
tramos_de_la_mitad_de_abajo:
	ld a,b			;586e
	sub c			;586f   ; la RESTA de las dos coordenadas: la diagonal de un chaflan
	cp 058h		;5870
	jp c,emboca_la_bola		;5872   ; por dentro del chaflan: la bola entra
	ld a,b			;5875
	add a,c			;5876   ; y la SUMA: la otra diagonal
	cp 00dh		;5877
	jp c,rebota_en_el_chaflan_contrario		;5879   ; rebote en el chaflan
	cp 01eh		;587c
	jp nc,rebota_en_el_chaflan_contrario		;587e   ; y por el otro lado, tambien
	ret			;5881   ; entremedias esta la boca, y por ahi no se toca nada
boca_de_la_banda_derecha:		; La simetrica de 0x5868 para la banda derecha, con los mismos tramos de suma y resta corridos al otro lado.
	ld a,c			;5882
	cp 076h		;5883
	jr c,tramos_de_la_banda_de_arriba		;5885
tramos_de_la_banda_derecha:
	ld a,b			;5887   ; la suma de las dos coordenadas
	add a,c			;5888
	cp 088h		;5889
	jp nc,emboca_la_bola		;588b   ; dentro: la bola entra
	ld a,b			;588e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	sub c			;588f   ; y la resta
	cp 0c4h		;5890
	jp c,rebota_en_el_chaflan		;5892   ; rebote en el chaflan
	cp 0d3h		;5895
	jp nc,rebota_en_el_chaflan		;5897   ; y en el otro
	ret			;589a   ; en medio esta la boca
boca_de_la_banda_de_arriba:		; La banda de arriba: si la X no llega a 0x70 lo resuelve la esquina de la izquierda (0x58F9), y si no, los chaflanes de este lado.
	ld a,b			;589b
	cp 070h		;589c
	jp c,esquina_de_arriba_a_la_izquierda		;589e
tramos_de_la_banda_de_arriba:
	ld a,b			;58a1   ; la resta de las dos
	sub c			;58a2
	cp 098h		;58a3
	jp nc,emboca_la_bola		;58a5   ; por dentro del chaflan: entra
	ld a,b			;58a8
	add a,c			;58a9   ; y la suma
	cp 0b1h		;58aa
	jp c,rebota_en_el_chaflan_contrario		;58ac   ; chaflan
	cp 0c1h		;58af
	jp nc,rebota_en_el_chaflan_contrario		;58b1   ; el otro chaflan
	ret			;58b4   ; y entremedias, la boca
boquilla_de_la_tronera_central:		; Las dos troneras del centro, que no tienen chaflan sino dos paredes verticales. Si la bola se ha metido lo bastante (Y fuera de 0x2E-0xB1) entra; si no, y viene contra una de las dos paredes, se le da la vuelta a la velocidad X y sigue rodando dentro de la boquilla.
	ld a,b			;58b5   ; la Y, contada desde arriba del todo
	sub 02eh		;58b6
	cp 084h		;58b8   ; 0x84 pixeles de boquilla: mas alla, la bola ya esta dentro
	jp nc,emboca_la_bola		;58ba
	ld a,c			;58bd
	ld l,(ix+009h)		;58be   ; su velocidad X
	ld h,(ix+00ah)		;58c1
	cp 074h		;58c4   ; la pared izquierda de la boquilla
	jr nc,mira_la_pared_derecha_de_la_boquilla		;58c6
	ex af,af'			;58c8
	ld a,(ix+00ah)		;58c9   ; el byte alto de la velocidad X
	and a			;58cc
	ret p			;58cd   ; va hacia la derecha, o sea alejandose: no hay rebote
	jr rebota_en_la_pared_de_la_boquilla		;58ce
mira_la_pared_derecha_de_la_boquilla:
	cp 07ch		;58d0   ; la pared derecha
	ret c			;58d2   ; entre las dos, campo libre
	ld a,(ix+00ah)		;58d3   ; el signo de la velocidad
	and a			;58d6
	ret m			;58d7   ; va hacia la izquierda: tampoco choca
rebota_en_la_pared_de_la_boquilla:
	call niega_hl		;58d8   ; contra la pared: la X del reves
	ld (ix+009h),l		;58db
	ld (ix+00ah),h		;58de
	call rehace_el_angulo		;58e1   ; y angulo nuevo
	ld a,(0e1a1h)		;58e4
	ld (ix+002h),a		;58e7
	call frena_sin_esperar		;58ea   ; el rebote tambien frena
	jp olvida_con_quien_choco		;58ed   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y cuenta como choque nuevo
boca_de_la_banda_de_abajo:		; La banda de abajo: reparte entre la mitad de arriba (0x586E) y la de abajo (0x5887) segun la Y.
	ld a,b			;58f0
	cp 070h		;58f1
	jp c,tramos_de_la_mitad_de_abajo		;58f3
	jp tramos_de_la_banda_derecha		;58f6
esquina_de_arriba_a_la_izquierda:		; El cuarto juego de tramos, el de la esquina que queda entre las dos bandas que ya se han mirado.
	ld a,b			;58f9   ; la suma de las dos
	add a,c			;58fa
	cp 048h		;58fb
	jp c,emboca_la_bola		;58fd   ; dentro: entra
	ld a,b			;5900
	sub c			;5901   ; y la resta
	cp 01fh		;5902
	jr c,rebota_en_el_chaflan		;5904
	cp 031h		;5906
	jr nc,rebota_en_el_chaflan		;5908
	ret			;590a
rebota_en_el_chaflan:		; Rebote contra una diagonal de 45 grados: intercambia las dos componentes de la velocidad, que es exactamente lo que hace un espejo puesto a 45 grados. Ni una multiplicacion.
	ld hl,(0e194h)		;590b   ; el +7 de la bola
	ld a,007h		;590e
	call suma_a_a_hl		;5910
	ld b,(hl)			;5913
	inc hl			;5914
	ld c,(hl)			;5915
	inc hl			;5916
	ld d,(hl)			;5917
	ld (hl),b			;5918   ; la velocidad Y pasa a ser la X
	inc hl			;5919
	ld e,(hl)			;591a
	ld (hl),c			;591b   ; y la X pasa a ser la Y
	dec hl			;591c
	dec hl			;591d
	ld (hl),e			;591e
	dec hl			;591f
	ld (hl),d			;5920
	jr rehace_la_bola_tras_el_chaflan		;5921
rebota_en_el_chaflan_contrario:		; La otra diagonal: intercambia las dos componentes Y ADEMAS les da la vuelta a las dos.
	ld l,(ix+007h)		;5923   ; la velocidad Y
	ld h,(ix+008h)		;5926
	ld c,(ix+009h)		;5929   ; y la X
	ld b,(ix+00ah)		;592c
	call niega_hl		;592f   ; las dos del reves
	call niega_bc		;5932
	ld (ix+007h),c		;5935   ; y ademas cruzadas: el espejo de la otra diagonal
	ld (ix+008h),b		;5938
	ld (ix+009h),l		;593b
	ld (ix+00ah),h		;593e
rehace_la_bola_tras_el_chaflan:		; Comun a los dos rebotes de chaflan: angulo nuevo en el +2 y frenado nuevo en el +13 y el +14.
	call rehace_el_angulo		;5941
	ld a,(0e1a1h)		;5944
	ld (ix+002h),a		;5947   ; el angulo nuevo
	ld (ix+002h),a		;594a   ; escrito DOS veces con el mismo valor: tres bytes que no hacen nada
	ld a,(0e1a5h)		;594d
	ld e,a			;5950
	ld h,018h		;5951
	call multiplica_h_por_e		;5953   ; el frenado, otra vez repartido
	ld (ix+00dh),h		;5956
	ld a,(0e1a6h)		;5959
	ld e,a			;595c
	ld h,018h		;595d
	call multiplica_h_por_e		;595f
	ld (ix+00eh),h		;5962
	jp olvida_con_quien_choco		;5965
emboca_la_bola:		; La bola entra en la tronera: pide el sonido 4 (y el 5 ademas si la que cae es la blanca), sube el multiplicador de 0xE1AE, la saca de la mesa poniendo su +0 y su +1 a cero y su Y a 0xE0 -fuera de la pantalla-, y la apunta en las dos listas: 0xE1D0, la de esta tacada, y 0xE1D7, la de las que ya se ven arriba. La blanca no se apunta en ninguna: solo levanta la bandera 0xE1AD.
	ld a,(0e1adh)		;5968   ; 0xE1AD: ya se habia embocado algo?
	and a			;596b
	ld a,004h		;596c   ; sonido 4: la bola cae
	call z,0c82ch		;596e   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,(0e194h)		;5971   ; el byte bajo del puntero: a cero solo la blanca
	and a			;5974
	ld a,005h		;5975   ; sonido 5: y ademas el aviso de que la que ha caido es la blanca
	call z,0c82ch		;5977
	ld hl,0e1aeh		;597a   ; 0xE1AE: cuantas seguidas llevan
	ld a,(hl)			;597d
	cp 005h		;597e   ; el multiplicador se queda en cinco
	jr z,saca_la_bola_de_la_mesa		;5980
	inc (hl)			;5982
saca_la_bola_de_la_mesa:
	ld hl,(0e194h)		;5983
	xor a			;5986
	ld (hl),a			;5987   ; el +0: fuera de la mesa
	inc hl			;5988
	ld (hl),a			;5989   ; y el +1: parada
	inc hl			;598a
	inc hl			;598b
	inc hl			;598c
	ld (hl),0e0h		;598d   ; la Y a 0xE0, que es fuera de la pantalla: el sprite deja de verse
	ld hl,0e1d7h		;598f   ; 0xE1D7: las bolas cobradas, las que se ven arriba
	ld de,0e1d0h		;5992   ; y 0xE1D0: las de esta tacada, las que van a puntuar
busca_hueco_en_la_lista:
	ld a,(de)			;5995   ; busca el primer hueco de la lista
	and a			;5996
	jr z,mira_si_la_que_cayo_es_la_blanca		;5997
	inc de			;5999
	jr busca_hueco_en_la_lista		;599a
mira_si_la_que_cayo_es_la_blanca:
	ld a,(0e194h)		;599c
	and a			;599f   ; la blanca no se cobra
	jr nz,apunta_la_bola_en_las_dos_listas		;59a0
	inc a			;59a2
	ld (0e1adh),a		;59a3   ; solo levanta la bandera de bola perdida
	ret			;59a6
apunta_la_bola_en_las_dos_listas:
	ld (de),a			;59a7   ; apunta la bola en la lista de la tacada
	ld b,a			;59a8
busca_hueco_en_la_lista_de_arriba:
	ld a,(hl)			;59a9   ; y busca hueco en la de arriba
	and a			;59aa
	inc hl			;59ab
	jr nz,busca_hueco_en_la_lista_de_arriba		;59ac
	dec hl			;59ae
	ld (hl),b			;59af   ; donde tambien se apunta
pinta_las_bolas_embocadas:		; Pinta la fila de bolas cobradas de 0xE1D7 en la fila 4 columna 19, cada una en un bloque de dos por dos tiles: el numero de tile sale del byte que la identifica dividido entre cuatro mas 0x98, y las cuatro casillas van con los tiles seguidos.
	ld de,07893h		;59b0   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | fila 4, columna 19
	ld bc,0e1d7h		;59b3   ; la lista de bolas cobradas
	ld a,(00007h)		;59b6
	exx			;59b9
	ld c,a			;59ba
	ld b,006h		;59bb   ; caben seis
pinta_una_bola_cobrada:
	exx			;59bd
	ld a,(bc)			;59be
	and a			;59bf
	jr z,borra_lo_que_sobra_de_la_fila		;59c0   ; un cero cierra la lista
	inc bc			;59c2
	rrca			;59c3   ; el identificador entre cuatro
	rrca			;59c4
	add a,098h		;59c5   ; y da el primero de los cuatro tiles de esa bola
	ld h,a			;59c7
	call L_4061		;59c8
	ld a,h			;59cb
	exx			;59cc
	out (c),a		;59cd   ; la casilla de arriba a la izquierda
	exx			;59cf
	push hl			;59d0   ; dos instrucciones que no hacen nada: son el respiro que el VDP necesita entre dos escrituras
	pop hl			;59d1
	inc a			;59d2
	inc a			;59d3   ; el tile de dos mas alla
	exx			;59d4
	out (c),a		;59d5   ; arriba a la derecha, aprovechando el autoincremento
	exx			;59d7
	dec a			;59d8
	ld hl,00020h		;59d9   ; la fila de abajo
	add hl,de			;59dc
	ex de,hl			;59dd
	ld h,a			;59de
	call L_4061		;59df
	ld a,h			;59e2
	exx			;59e3
	out (c),a		;59e4   ; abajo a la izquierda
	exx			;59e6
	inc a			;59e7
	inc a			;59e8
	push hl			;59e9
	pop hl			;59ea
	exx			;59eb
	out (c),a		;59ec   ; y abajo a la derecha
	exx			;59ee
	ld hl,0ffe2h		;59ef   ; sube una fila y avanza dos columnas: la bola siguiente
	add hl,de			;59f2
	ex de,hl			;59f3
	exx			;59f4
	djnz pinta_una_bola_cobrada		;59f5
	ret			;59f7
borra_lo_que_sobra_de_la_fila:		; Apaga los bloques de dos por dos que quedan libres en la fila de bolas cobradas, con los mismos respiros para el VDP que usa la rutina que los pinta.
	ld a,(00007h)		;59f8   ; el puerto del VDP
	ld c,a			;59fb
	ld b,000h		;59fc   ; y el tile en blanco
	di			;59fe   ; la fila entera de un tiron
borra_un_bloque_de_dos_por_dos:
	call L_4061		;59ff
	out (c),b		;5a02
	push hl			;5a04   ; el respiro que el VDP necesita
	pop hl			;5a05
	out (c),b		;5a06
	ld hl,00020h		;5a08   ; la fila de abajo
	add hl,de			;5a0b
	ex de,hl			;5a0c
	call L_4061		;5a0d
	out (c),b		;5a10
	push hl			;5a12
	pop hl			;5a13
	out (c),b		;5a14
	ld hl,0ffe2h		;5a16   ; y de vuelta arriba, dos columnas mas alla
	add hl,de			;5a19
	ex de,hl			;5a1a
	exx			;5a1b
	dec b			;5a1c   ; el contador va en el juego alterno
	exx			;5a1d
	jr nz,borra_un_bloque_de_dos_por_dos		;5a1e
	ei			;5a20
	ret			;5a21
devuelve_las_bolas_a_la_mesa:		; El castigo por embocar la blanca, y por eso solo lo llama 0x44BB cuando 0xE1AD esta levantado: TODAS las bolas que habian caido en esa tacada vuelven al pano. Las borra de la lista de bolas cobradas de arriba, y a cada una le busca sitio con 0x5A81 antes de devolverle el +0 a 0xFF; la blanca vuelve a su Y=0x70 X=0x40 de siempre. Como no pasa por el recuento, esas bolas no se cobran.
	ld hl,0e1d0h		;5a22   ; las bolas embocadas en esta tacada
	ld de,0e1d7h		;5a25   ; y las que se ven arriba
	ld c,(hl)			;5a28   ; la primera de la tacada
	ld b,007h		;5a29
busca_la_bola_en_la_lista_de_arriba:
	ld a,(de)			;5a2b   ; se busca en la lista de arriba
	inc de			;5a2c
	dec b			;5a2d
	cp c			;5a2e
	jr nz,busca_la_bola_en_la_lista_de_arriba		;5a2f
	dec de			;5a31   ; y desde ahi
	xor a			;5a32
borra_el_resto_de_la_lista:
	ld (de),a			;5a33   ; se borra el resto: todo lo de esta tacada deja de estar cobrado
	inc de			;5a34
	djnz borra_el_resto_de_la_lista		;5a35
	ld a,(hl)			;5a37   ; quedaba alguna?
	and a			;5a38
	jr z,devuelve_la_blanca_a_su_sitio		;5a39
devuelve_una_bola:
	exx			;5a3b
	ld bc,07090h		;5a3c   ; Y=0x70, X=0x90: por donde se empieza a buscar sitio
	call busca_hueco_en_la_mesa		;5a3f   ; el hueco sale en BC
	ld a,b			;5a42
	exx			;5a43
	ld b,a			;5a44
	exx			;5a45
	ld a,c			;5a46
	exx			;5a47
	ld c,a			;5a48
	ld a,(hl)			;5a49   ; la bola, y se la saca de la lista
	ld (hl),000h		;5a4a
	ld d,0e1h		;5a4c   ; el identificador ES el byte bajo de su registro
	ld e,a			;5a4e
	ex de,hl			;5a4f
	ld (hl),0ffh		;5a50   ; el +0 a 0xFF: vuelve a la mesa
	add a,004h		;5a52   ; al +4
	ld l,a			;5a54
	ld (hl),b			;5a55   ; su Y
	inc hl			;5a56
	inc hl			;5a57
	ld (hl),c			;5a58   ; y su X
	ex de,hl			;5a59
	inc hl			;5a5a   ; la siguiente de la lista
	ld a,(hl)			;5a5b
	and a			;5a5c
	jr nz,devuelve_una_bola		;5a5d
devuelve_la_blanca_a_su_sitio:
	ld bc,07040h		;5a5f
	ld hl,0e100h		;5a62
	ld (hl),0ffh		;5a65   ; tambien a la mesa
	call busca_hueco_en_la_mesa		;5a67
	ld (hl),b			;5a6a
	inc hl			;5a6b
	inc hl			;5a6c
	ld (hl),c			;5a6d
	xor a			;5a6e
	ld (0e1adh),a		;5a6f   ; y se olvida que se habia perdido
	ret			;5a72
prueba_el_hueco_siguiente:		; El sitio no valia: se corre ocho pixeles a la derecha y, si se sale por 0xC1, vuelve al margen izquierdo dos pixeles mas abajo. Y a probar otra vez.
	ld a,c			;5a73
	add a,008h		;5a74   ; ocho pixeles mas a la derecha
	ld c,a			;5a76
	cp 0c1h		;5a77   ; y si se pasa del borde
	jr c,vuelve_a_comprobar_el_hueco		;5a79
	ld c,090h		;5a7b   ; al margen, dos pixeles mas abajo
	inc b			;5a7d
	inc b			;5a7e
vuelve_a_comprobar_el_hueco:
	jr recorre_las_bolas_del_pano		;5a7f
busca_hueco_en_la_mesa:		; Busca donde dejar una bola que vuelve al pano: recorre las otras seis y, con el mismo criterio de doce pixeles que usa el choque, acepta el sitio o pide el siguiente. Empieza en Y=0x70 X=0x90 y devuelve la posicion en BC.
	add a,004h		;5a81   ; la Y de la bola que se esta colocando
	ld l,a			;5a83
recorre_las_bolas_del_pano:
	ld de,0e104h		;5a84   ; contra la Y de la primera
compara_con_una_bola:
	ld a,l			;5a87
	cp e			;5a88   ; menos contra si misma
	jr z,pasa_a_la_bola_siguiente_del_hueco		;5a89
	ld a,(de)			;5a8b
	inc e			;5a8c
	inc e			;5a8d
	sub b			;5a8e   ; la distancia en Y
	jr nc,criba_el_hueco_por_la_y		;5a8f
	neg		;5a91
criba_el_hueco_por_la_y:
	cp 00ch		;5a93   ; doce pixeles, el mismo criterio que el choque
	jr nc,devuelve_de_al_mas_cuatro_del_hueco		;5a95
	ld a,(de)			;5a97
	sub c			;5a98   ; y la distancia en X
	jr nc,criba_el_hueco_por_la_x		;5a99
	neg		;5a9b
criba_el_hueco_por_la_x:
	cp 00ch		;5a9d
	jr c,prueba_el_hueco_siguiente		;5a9f   ; demasiado cerca: hay que probar otro sitio
devuelve_de_al_mas_cuatro_del_hueco:
	dec e			;5aa1
	dec e			;5aa2
pasa_a_la_bola_siguiente_del_hueco:
	ld a,010h		;5aa3   ; la bola siguiente
	add a,e			;5aa5
	ld e,a			;5aa6
	cp 070h		;5aa7   ; las siete
	jr c,compara_con_una_bola		;5aa9
	ret			;5aab
animacion_del_recuento:		; El segundo despachador de la partida: las tres fases del cartel que va cobrando, una por una, las bolas embocadas en la tacada. El indice esta en 0xE1B0 y la tabla va detras del `call`.
	ld a,(0e1b0h)		;5aac   ; 0xE1B0: en que fase va el recuento
	ld hl,05ab5h		;5aaf   ; DISCO: la tabla del despachador va detras del `call`, en 0x5AB5 (en el cartucho, 0x5ACD): recolocada
	call despachador		;5ab2

; ----------------------------------------------------------------------
; DATOS tabla_del_recuento: Las tres fases del recuento (0xE1B0) que reparte
;   el despachador de 0x5AB2: recuento_arranca, recuento_cobra_una_bola y
;   recuento_borra_el_cartel
;   0x5ab5..0x5abb  (6 bytes)
DATA_tabla_del_recuento:
	defb 0bbh,05ah,0c7h,05ah,05bh,05bh	; 5ab5

; ======================================================================
; CODIGO 0x5abb..0x5b6d  (178 bytes)
; ======================================================================


recuento_arranca:		; Fase 0: pone el puntero de lectura al principio de la lista de bolas de esta tacada y pasa a la fase 1.
	ld hl,0e1d0h		;5abb
	ld (0e1b2h),hl		;5abe   ; 0xE1B2 recorre la lista
	ld a,001h		;5ac1
	ld (0e1b0h),a		;5ac3   ; y a la fase 1
	ret			;5ac6
recuento_cobra_una_bola:		; Fase 1: coge la siguiente bola de la lista, la puntua y ensena el cartel. Los puntos son el NUMERO de la bola por cien, doblado una vez por cada bola que se lleve embocada seguida: con el multiplicador a 5 son dieciseis veces. Cuando la lista se acaba, mira si la mesa se ha quedado limpia.
	ld hl,(0e1b2h)		;5ac7   ; por donde iba
	ld a,(0e1aeh)		;5aca   ; las bolas seguidas que lleva
	ld b,a			;5acd
	ld a,(hl)			;5ace
	and a			;5acf   ; la lista se ha acabado?
	jr nz,saca_el_numero_de_la_bola		;5ad0
	ld (0e1afh),a		;5ad2   ; entonces no queda recuento pendiente
	jp mira_si_la_mesa_esta_limpia		;5ad5   ; y a ver si la mesa se quedo limpia
saca_el_numero_de_la_bola:
	rrca			;5ad8   ; el identificador entre dieciseis: el NUMERO de la bola
	rrca			;5ad9
	rrca			;5ada
	rrca			;5adb
	ld c,a			;5adc
	add a,030h		;5add   ; y su ASCII, que tambien es su tile
	ld (0e1b4h),a		;5adf
	ld a,c			;5ae2
	inc hl			;5ae3   ; la siguiente, para la proxima vuelta
	ld (0e1b2h),hl		;5ae4
dobla_por_cada_bola_seguida:
	dec b			;5ae7   ; una vez menos que el multiplicador
	jr z,suma_los_puntos_y_pinta_el_cartel		;5ae8
	add a,a			;5aea   ; dobla
	daa			;5aeb   ; sin salirse del BCD
	jr dobla_por_cada_bola_seguida		;5aec
suma_los_puntos_y_pinta_el_cartel:
	ld (0e1b5h),a		;5aee   ; lo que vale esta bola, en centenas
	ld d,a			;5af1
	ld e,000h		;5af2   ; las unidades no cuentan: son n x 100
	call suma_al_marcador		;5af4   ; y al marcador
	ld a,(0e1b4h)		;5af7   ; DISCO: 0x786A en vez de 0x386A, la misma (WRTVRM quita el bit 14); el resto del cartel en 0x5B6D, recolocado
	ld de,0786ah		;5afa   ; fila 3, columna 10
	call escribe_en_vram		;5afd
	inc de			;5b00
	ld hl,05b6dh		;5b01   ; el resto del cartel
	ld bc,00005h		;5b04
	call L_46DB		;5b07
	exx			;5b0a   ; el puerto del VDP, que sigue autoincrementando detras del cartel
	ld a,c			;5b0b
	exx			;5b0c
	ld c,a			;5b0d
	ld a,(0e1aeh)		;5b0e   ; el multiplicador
	ld hl,05b71h		;5b11
	call suma_a_a_hl		;5b14   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;5b17
	ld b,a			;5b18
	rra			;5b19   ; su digito de las decenas
	rra			;5b1a
	rra			;5b1b
	rra			;5b1c
	and 00fh		;5b1d
	jr z,pinta_la_unidad_del_multiplicador		;5b1f   ; si es cero no se pinta: nada de un 01
	add a,030h		;5b21
	out (c),a		;5b23
pinta_la_unidad_del_multiplicador:
	ld a,b			;5b25
	and 00fh		;5b26   ; y el de las unidades
	add a,030h		;5b28
	out (c),a		;5b2a
	ld a,0b8h		;5b2c   ; 0xB8: el signo de multiplicar
	nop			;5b2e   ; hueco para el VDP
	out (c),a		;5b2f
	ld a,(0e1b5h)		;5b31   ; y los puntos que se acaban de sumar
	rra			;5b34
	rra			;5b35
	rra			;5b36
	rra			;5b37
	and 00fh		;5b38
	jr z,pinta_las_cifras_de_los_puntos		;5b3a
	add a,030h		;5b3c
pinta_las_cifras_de_los_puntos:
	out (c),a		;5b3e
	ld a,(0e1b5h)		;5b40
	and 00fh		;5b43
	add a,030h		;5b45
	out (c),a		;5b47
	ld a,030h		;5b49   ; los dos ceros del final
	nop			;5b4b
	out (c),a		;5b4c
	push hl			;5b4e   ; otro respiro
	pop hl			;5b4f
	out (c),a		;5b50
	ld hl,0e1b0h		;5b52
	inc (hl)			;5b55   ; a la fase 2
	inc hl			;5b56
	ld a,080h		;5b57   ; y 0x80 cuadros de cartel
	ld (hl),a			;5b59
	ret			;5b5a
recuento_borra_el_cartel:		; Fase 2: espera los 0x80 cuadros que le dejo la fase anterior y borra los trece tiles del cartel.
	ld hl,0e1b1h		;5b5b
	dec (hl)			;5b5e   ; mientras dure la espera
	ret nz			;5b5f
	dec hl			;5b60
	dec (hl)			;5b61   ; agotada, se vuelve a la fase 1 a por la bola siguiente
	ld de,0386ah		;5b62   ; los trece tiles del cartel
	ld bc,0000dh		;5b65
	ld a,000h		;5b68
	jp rellena_vram		;5b6a

; ----------------------------------------------------------------------
; DATOS rotulo_x100: Los cinco tiles "|100|" (0xB9 "1" "0" "0" 0xB9) que
;   0x5B19 del cartucho copia a la fila 3 tras el tile del multiplicador: el
;   cartel "n x 100" de los puntos de la bola embocada.
;   0x5b6d..0x5b72  (5 bytes)
DATA_rotulo_x100:
	defb 0b9h,031h,030h,030h,0b9h	; 5b6d

; ----------------------------------------------------------------------
; DATOS multiplicadores_del_rate: Los seis valores BCD del multiplicador de
;   puntos, indexados por (0xE1AE): 1, 2, 4, 8, 16 y 16. Los lee 0x5B11 para
;   el cartel y 0x5B9F del cartucho para la pantalla de RATE. El byte anterior
;   (0xB9, el final del rotulo) hace de tope.
;   0x5b72..0x5b78  (6 bytes)
DATA_multiplicadores_del_rate:
	defb 001h,002h,004h,008h,016h,016h	; 5b72

; ======================================================================
; CODIGO 0x5b78..0x5ba7  (47 bytes)
; ======================================================================


pinta_el_rate:		; El rotulo RATE de la fila 5 columna 4 y, detras, el multiplicador que se cobrara por la SIGUIENTE bola: aqui la tabla se indexa desde 0x5B72, mientras que el cartel del recuento (0x5B11) la indexa desde 0x5B71, un byte antes, y por eso ensena el que se acaba de aplicar.
	ld hl,05ba7h		;5b78
	ld bc,00005h		;5b7b
	ld de,038a4h		;5b7e   ; fila 5, columna 4
	call L_46DB		;5b81
	ld a,(0e1aeh)		;5b84   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,05b72h		;5b87   ; la tabla desde su primer valor, no desde el byte de antes
	call suma_a_a_hl		;5b8a
	ld a,(hl)			;5b8d
	ld c,a			;5b8e
	rra			;5b8f   ; la decena del multiplicador
	rra			;5b90
	rra			;5b91
	rra			;5b92
	and 00fh		;5b93
	jr z,pinta_el_multiplicador_vigente		;5b95   ; y si es cero no se pinta
	add a,030h		;5b97
pinta_el_multiplicador_vigente:
	exx			;5b99
	out (c),a		;5b9a
	exx			;5b9c
	ld a,c			;5b9d
	and 00fh		;5b9e   ; la unidad
	add a,030h		;5ba0
	exx			;5ba2
	out (c),a		;5ba3
	exx			;5ba5
	ret			;5ba6

; ----------------------------------------------------------------------
; DATOS rotulo_rate: Los cuatro tiles ASCII "RATE" mas un tile 0x00 que 0x5B78
;   copia a la fila 5 columna 4, delante del multiplicador vigente.
;   0x5ba7..0x5bac  (5 bytes)
DATA_rotulo_rate:
	defb 052h,041h,054h,045h,000h	; 5ba7

; ======================================================================
; CODIGO 0x5bac..0x5cf6  (330 bytes)
; ======================================================================


pide_un_sonido:		; Encola el numero A si su canal esta libre o suena algo menos prioritario: canal de 0xE024 para numeros bajos, 0xE012 para 0x87-0x89, y el tercero para el resto; el puntero sale de la tabla de 0x5D1C del cartucho
	ld hl,0e002h		;5bac
	bit 6,(hl)		;5baf   ; el bit 6 de 0xE002: solo hay sonido con partida de verdad
	ret z			;5bb1   ; en el attract no suena nada
pide_un_sonido_sin_mirar_la_partida:		; La entrada que se salta la comprobacion del bit 6: la usan el arranque y el choque de bolas.
	ld b,002h		;5bb2   ; la entrada que se salta esa comprobacion: la usan el arranque y el choque de bolas
	ld hl,0e012h		;5bb4   ; de entrada, dos canales desde el primero
	cp 087h		;5bb7   ; por debajo de 0x87 es un efecto
	jr c,un_solo_canal		;5bb9
	cp 08ah		;5bbb   ; de 0x87 a 0x89, dos canales
	jr c,mira_la_prioridad		;5bbd
	inc b			;5bbf   ; y de 0x8A en adelante, los TRES
	jr mira_la_prioridad		;5bc0
un_solo_canal:
	dec b			;5bc2   ; un solo canal
	ld hl,0e024h		;5bc3   ; y el tercero, 0xE022
mira_la_prioridad:
	cp (hl)			;5bc6   ; el numero que suena ahora en ese canal
	jr c,no_entra_el_sonido		;5bc7   ; lo que suena pesa mas: el nuevo se pierde
	ld c,a			;5bc9
	and 03fh		;5bca   ; los seis bits de abajo son el numero de partitura
	add a,a			;5bcc   ; dos bytes por puntero
	ld de,05d09h		;5bcd   ; 0x5D09, dos antes de la tabla: el numero 1 es el primero
	call suma_a_a_de		;5bd0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
arma_los_canales:
	dec hl			;5bd3   ; del +2 al +0 del canal
	dec hl			;5bd4
	ld (hl),001h		;5bd5   ; el contador, a uno: la primera nota entra en el cuadro siguiente
	inc hl			;5bd7
	ld (hl),001h		;5bd8
	inc hl			;5bda
	ld a,c			;5bdb
	ld (hl),a			;5bdc   ; el numero de sonido, que tambien es su prioridad
	inc hl			;5bdd
	ld a,(de)			;5bde
	ld (hl),a			;5bdf   ; y el puntero a la partitura
	inc hl			;5be0
	inc de			;5be1
	ld a,(de)			;5be2
	ld (hl),a			;5be3
	ld a,007h		;5be4
	call suma_a_a_hl		;5be6   ; el canal siguiente, nueve bytes mas alla
	inc de			;5be9   ; con el puntero siguiente de la tabla: un sonido de tres canales se lleva tres seguidos
	djnz arma_los_canales		;5bea
no_entra_el_sonido:
	ret			;5bec
repite_la_partitura:		; El 0xFE de una partitura: vuelve a pedir el mismo numero de sonido que hay en el +2 del canal, y con eso empieza otra vez desde el principio.
	ld a,(ix+002h)		;5bed
	push bc			;5bf0
	call pide_un_sonido		;5bf1
	pop bc			;5bf4   ; DISCO: 9 bytes distintos del cartucho, con bytes de mas o de menos (tras repite_la_partitura)
	ret			;5bf5
motor_de_sonido_de_la_rom:		; El motor de sonido del cartucho, por el PSG: el gancho salta aqui (jp z,0x5BF6 en 0xC8B8) cuando no hay cartucho SCC
	ld e,0b8h		;5bf6   ; 0xB8 al mezclador: tono en los tres canales, ruido en ninguno
	ld a,007h		;5bf8   ; el registro 7 del PSG
	call 00093h		;5bfa   ; BIOS WRTPSG - Writes data to PSG-register
toca_el_sonido:		; El paso del driver en cada interrupcion: tres canales de 9 bytes desde 0xE010, con 0xFD para los parametros, 0xFE para repetir y 0xFF de fin
	ld c,001h		;5bfd   ; C es el registro alto del par de tono del canal A
	ld ix,0e010h		;5bff   ; el primer canal
	exx			;5c03
	ld b,003h		;5c04   ; los tres
	ld de,00009h		;5c06   ; de nueve en nueve bytes
paso_del_canal_siguiente:
	exx			;5c09
	ld a,(ix+002h)		;5c0a   ; el numero de sonido: cero es canal libre
	or a			;5c0d
	call nz,paso_de_un_canal		;5c0e
	inc c			;5c11   ; los registros de tono van de dos en dos
	inc c			;5c12
	exx			;5c13
	add ix,de		;5c14   ; y el canal, de nueve en nueve
	djnz paso_del_canal_siguiente		;5c16
	exx			;5c18
	ret			;5c19
paso_de_un_canal:		; Un cuadro de un canal: si el numero de sonido lleva el bit 7 es musica y pasa por la envolvente (0x5C71); si no, es un efecto y solo cuenta la duracion.
	jp m,decae_el_volumen		;5c1a   ; el bit 7 del numero separa la musica de los efectos
	dec (ix+000h)		;5c1d   ; la nota en curso
	ret nz			;5c20   ; mientras dure, nada que hacer
lee_la_orden_siguiente:		; Coge el byte siguiente de la partitura: 0xFF calla el canal, 0xFE lo hace repetir, y cualquier otro es una nota.
	ld l,(ix+003h)		;5c21   ; el puntero a la partitura
	ld h,(ix+004h)		;5c24
	ld a,(hl)			;5c27
	cp 0feh		;5c28   ; 0xFE: volver al principio
	jr z,repite_la_partitura		;5c2a   ; DISCO: el mismo salto a repite_la_partitura; cambia la distancia porque el codigo se movio
	jr nc,calla_el_canal		;5c2c
	bit 7,(ix+002h)		;5c2e   ; y el modo musica va por otro lado
	jp nz,nota_del_modo_musica		;5c32
	and 0f0h		;5c35   ; el nibble alto de la orden
	cp 020h		;5c37   ; 0x20: la orden trae duracion nueva
	jr nz,lee_el_tono_y_el_volumen		;5c39
	ld a,(hl)			;5c3b
	and 00fh		;5c3c
	ld (ix+001h),a		;5c3e   ; que se guarda en el +1
	inc hl			;5c41
lee_el_tono_y_el_volumen:
	ld a,(hl)			;5c42   ; el nibble alto es el volumen
	and 0f0h		;5c43
	ld b,a			;5c45
	xor (hl)			;5c46   ; y el bajo, el byte alto del tono
	ld d,a			;5c47
	inc hl			;5c48
	ld e,(hl)			;5c49   ; con el byte que sigue completa el divisor
	inc hl			;5c4a
	ld (ix+003h),l		;5c4b   ; el puntero, ya adelantado
	ld (ix+004h),h		;5c4e
	ex de,hl			;5c51
	call escribe_el_tono		;5c52   ; y el tono al PSG
	ld a,b			;5c55
	rrca			;5c56   ; el volumen baja a los cuatro bits de abajo
	rrca			;5c57
	rrca			;5c58
	rrca			;5c59
	and 00fh		;5c5a
pon_volumen_y_duracion:		; Recarga el contador de la nota (+0), arma la cuenta de la envolvente (+8) y escribe el volumen. El registro de volumen sale de rotar C -que vale 1, 3 o 5- y sumarle 0x88: da 8, 9 y 10, que son justo los tres registros de volumen del PSG.
	ld h,a			;5c5c   ; el volumen que toca
	ld a,(ix+001h)		;5c5d   ; la duracion de la nota
	ld (ix+000h),a		;5c60   ; al contador que la va gastando
	add a,003h		;5c63   ; tres mas para la envolvente
	ld (ix+008h),a		;5c65
	jr escribe_el_volumen		;5c68
calla_el_canal:		; El 0xFF de fin: borra el numero de sonido, con lo que el canal queda libre, y pone el volumen a cero.
	xor a			;5c6a   ; el canal queda libre
	ld (ix+002h),a		;5c6b
	ld h,a			;5c6e   ; y a volumen cero
	jr escribe_el_volumen		;5c6f
decae_el_volumen:		; La envolvente por programa del modo musica: mientras dura la nota, va bajando el volumen de uno en uno a un ritmo que sale de comparar los dos contadores.
	dec (ix+000h)		;5c71   ; la nota en curso
	jr z,lee_la_orden_siguiente		;5c74   ; agotada: a por la siguiente
	dec (ix+008h)		;5c76   ; el contador de la envolvente
	ld a,(ix+008h)		;5c79
	cp (ix+000h)		;5c7c   ; cuando los dos coinciden toca bajar el volumen
	jr nz,adelanta_la_envolvente		;5c7f
	cp 003h		;5c81   ; al final de la nota, mas deprisa
	jr c,baja_el_volumen_una_unidad		;5c83
	ret			;5c85
adelanta_la_envolvente:
	dec (ix+008h)		;5c86   ; y si no, se adelanta otra unidad
baja_el_volumen_una_unidad:
	ld a,(ix+007h)		;5c89   ; el volumen de ahora
	dec a			;5c8c
	ret m			;5c8d   ; a cero no se baja mas
	ld (ix+007h),a		;5c8e
	ld h,a			;5c91
escribe_el_volumen:
	ld a,c			;5c92
	rrca			;5c93   ; C vale 1, 3 o 5 y la rotacion lo deja en 0x80, 0x81 o 0x82
	add a,088h		;5c94   ; que mas 0x88 dan los registros 8, 9 y 10: los tres volumenes
	ld e,h			;5c96
	jp 00093h		;5c97   ; BIOS WRTPSG - Writes data to PSG-register
nota_del_modo_musica:		; Una orden del modo musica: el 0xFD trae parametros -la octava en los tres bits de abajo y el volumen en los de arriba-, y una nota normal trae la duracion en el nibble alto y el semitono en el bajo, con el 12 haciendo de silencio.
	cp 0fdh		;5c9a   ; 0xFD: la orden trae parametros
	jr nz,lee_la_duracion_y_el_semitono		;5c9c
	inc hl			;5c9e
	ld a,(hl)			;5c9f
	and 007h		;5ca0   ; los tres bits de abajo: cuantas octavas se baja
	ld (ix+005h),a		;5ca2
	xor (hl)			;5ca5
	rrca			;5ca6
	rrca			;5ca7
	rrca			;5ca8
	ld (ix+006h),a		;5ca9   ; y los de arriba, el volumen de ataque
	inc hl			;5cac
	ld a,(hl)			;5cad
lee_la_duracion_y_el_semitono:
	and 00fh		;5cae   ; el nibble bajo: el semitono
	ld b,a			;5cb0
	xor (hl)			;5cb1   ; y el alto, la duracion
	inc hl			;5cb2
	ld (ix+003h),l		;5cb3
	ld (ix+004h),h		;5cb6
	rrca			;5cb9
	rrca			;5cba
	rrca			;5cbb
	rrca			;5cbc
	ld hl,05d03h		;5cbd   ; la tabla de las ocho duraciones
	call suma_a_a_hl		;5cc0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;5cc3
	ld (ix+001h),a		;5cc4   ; al +1 del canal
	ld a,b			;5cc7
	sub 00ch		;5cc8   ; el semitono 12 es un silencio
	jr z,arma_la_nota		;5cca
	ld a,(ix+006h)		;5ccc
	ld (ix+007h),a		;5ccf   ; y en los demas el volumen vuelve al de ataque
arma_la_nota:
	call pon_volumen_y_duracion		;5cd2
	ld a,b			;5cd5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,05cf7h		;5cd6   ; la tabla de semitonos
	call suma_a_a_hl		;5cd9
	ld l,(hl)			;5cdc   ; el divisor de la octava mas aguda
	ld h,000h		;5cdd
	ld a,(ix+005h)		;5cdf   ; y cuantas octavas hay que bajar
	or a			;5ce2
	jr z,escribe_el_tono		;5ce3
	ld b,a			;5ce5
baja_una_octava:
	add hl,hl			;5ce6   ; doblar el divisor es bajar una octava
	djnz baja_una_octava		;5ce7
escribe_el_tono:		; Escribe HL en el par de registros de tono del canal, el alto primero y el bajo despues.
	ld a,c			;5ce9
	ld e,h			;5cea
	call 00093h		;5ceb   ; BIOS WRTPSG - Writes data to PSG-register | el byte alto del tono
	dec c			;5cee   ; y el registro de al lado, el bajo
	ld a,c			;5cef
	ld e,l			;5cf0
	call 00093h		;5cf1   ; BIOS WRTPSG - Writes data to PSG-register
	inc c			;5cf4
	ret			;5cf5

; ----------------------------------------------------------------------
; DATOS partitura_vacia: Un solo 0xFF (el terminador del driver): es la
;   partitura a la que apuntan los numeros de sonido 16-18 de la tabla de
;   abajo, los huecos sin musica.
;   0x5cf6..0x5cf7  (1 bytes)
DATA_partitura_vacia:
	defb 0ffh	; 5cf6

; ----------------------------------------------------------------------
; DATOS semitonos: Los doce divisores de frecuencia del PSG de una octava (6A
;   64 5F ... 38), la misma tabla de semitonos que lleva toda la familia
;   Konami de 1984. La lee 0x5CE7 del cartucho al traducir cada nota.
;   0x5cf7..0x5d03  (12 bytes)
DATA_semitonos:
	defb 06ah,064h,05fh,059h,054h,050h,04bh,047h,043h,03fh,03ch,038h	; 5cf7  jd_YTPKGC?<8

; ----------------------------------------------------------------------
; DATOS duraciones_de_nota: Las ocho duraciones en interrupciones que indexa
;   el nibble alto del byte de nota en el modo efecto (0x5CBD): 4, 6, 8, 12,
;   14, 22, 44 y 84 (0x54). Las dos ultimas comparten sus bytes con el hueco
;   del puntero 0 de la tabla siguiente: Konami empalmo las dos tablas.
;   0x5d03..0x5d0b  (8 bytes)
DATA_duraciones_de_nota:
	defb 004h,006h,008h,00ch,00eh,016h,02ch,054h	; 5d03  ......,T

; ----------------------------------------------------------------------
; DATOS tabla_de_sonidos: Dieciocho punteros a los sonidos 1 a 18
;   (DATA_sonido_01... y la partitura vacia); 0x5BCD la indexa desde 0x5D09,
;   dos antes, porque el numero 1 es el primero
;   0x5d0b..0x5d2f  (36 bytes)
DATA_tabla_de_sonidos:
	defb 074h,05eh,07eh,05eh,07eh,05eh,0dfh,05dh,038h,05eh,048h,05eh,090h,05eh,02fh,05dh	; 5d0b  t^~^~^.]8^H^.^/]
	defb 042h,05dh,089h,05dh,0b8h,05dh,0cbh,05dh,055h,05dh,06ah,05dh,07dh,05dh,0f6h,05ch	; 5d1b  B].].].]U]j]}].\
	defb 0f6h,05ch,0f6h,05ch	; 5d2b

; ----------------------------------------------------------------------
; DATOS sonido_08: Partitura del numero 8: la pide 0x4E6D con A=0x88.
;   0x5d2f..0x5d42  (19 bytes)
DATA_sonido_08:
	defb 0fdh,068h,030h,030h,0fdh,069h,03bh,03bh,039h,039h,037h,037h,037h,039h,03bh,0fdh	; 5d2f  .h00.i..997779..
	defb 068h,030h,0ffh	; 5d3f

; ----------------------------------------------------------------------
; DATOS sonido_09: Partitura del numero 9.
;   0x5d42..0x5d55  (19 bytes)
DATA_sonido_09:
	defb 0fdh,069h,034h,034h,032h,032h,030h,030h,0fdh,06ah,03bh,03bh,03bh,0fdh,069h,030h	; 5d42  .i442200.j....i0
	defb 032h,034h,0ffh	; 5d52

; ----------------------------------------------------------------------
; DATOS sonido_13: Partitura del numero 13: la pide el menu al confirmar la
;   seleccion (0x4408, A=0x8D): el jingle de empezar la partida.
;   0x5d55..0x5d6a  (21 bytes)
DATA_sonido_13:
	defb 0fdh,069h,034h,034h,034h,0fdh,06ah,039h,039h,039h,039h,0fdh,069h,039h,039h,039h	; 5d55  .i444.j9999.i999
	defb 039h,037h,037h,039h,0ffh	; 5d65

; ----------------------------------------------------------------------
; DATOS sonido_14: Partitura del numero 14.
;   0x5d6a..0x5d7d  (19 bytes)
DATA_sonido_14:
	defb 0fdh,06ah,034h,034h,034h,034h,034h,034h,034h,0fdh,069h,034h,034h,034h,034h,032h	; 5d6a  .j4444444.i44442
	defb 032h,036h,0ffh	; 5d7a

; ----------------------------------------------------------------------
; DATOS sonido_15: Partitura del numero 15.
;   0x5d7d..0x5d89  (12 bytes)
DATA_sonido_15:
	defb 07ch,0fdh,069h,031h,031h,031h,031h,0fdh,06ah,03bh,03bh,0ffh	; 5d7d  |.i1111.j...

; ----------------------------------------------------------------------
; DATOS sonido_10: Partitura del numero 10: la escala que pide 0x44D4 con
;   A=0x8A al quedarse sin bolas de reserva: la musica del GAME OVER.
;   0x5d89..0x5db8  (47 bytes)
DATA_sonido_10:
	defb 0fdh,06ah,014h,012h,015h,014h,017h,015h,019h,017h,01bh,019h,0fdh,069h,010h,0fdh	; 5d89  .j...........i..
	defb 06ah,01bh,0fdh,069h,012h,010h,014h,012h,015h,014h,017h,015h,019h,017h,01bh,019h	; 5d99  j..i............
	defb 0fdh,068h,010h,0fdh,069h,01bh,0fdh,068h,012h,010h,014h,012h,015h,014h,0ffh	; 5da9  .h..i..h.......

; ----------------------------------------------------------------------
; DATOS sonido_11: Partitura del numero 11.
;   0x5db8..0x5dcb  (19 bytes)
DATA_sonido_11:
	defb 0fdh,06ah,032h,035h,032h,035h,032h,035h,032h,035h,032h,035h,032h,035h,032h,035h	; 5db8  .j25252525252525
	defb 032h,035h,0ffh	; 5dc8

; ----------------------------------------------------------------------
; DATOS sonido_12: Partitura del numero 12.
;   0x5dcb..0x5ddf  (20 bytes)
DATA_sonido_12:
	defb 0fdh,06bh,057h,04ch,027h,00ch,057h,04ch,027h,00ch,067h,00ch,027h,00ch,027h,00ch	; 5dcb  .kWL'.WL'.g.'.'.
	defb 027h,00ch,027h,0ffh	; 5ddb

; ----------------------------------------------------------------------
; DATOS sonido_04: Partitura del numero 4, la mas larga (89 bytes).
;   0x5ddf..0x5e38  (89 bytes)
DATA_sonido_04:
	defb 024h,0e0h,025h,022h,0d0h,025h,0a0h,025h,070h,025h,060h,024h,02ah,000h,000h,000h	; 5ddf  $.%".%.%p%`$*...
	defb 000h,022h,0d6h,0aeh,0d5h,0f4h,0d6h,0aeh,0d5h,0f4h,0d5h,09eh,0d5h,002h,0d5h,09eh	; 5def  ."..............
	defb 0d5h,002h,0d4h,0bah,0d4h,036h,0d4h,0bah,0d4h,036h,0d3h,0fah,0d3h,08ah,0d3h,0fah	; 5dff  .....6...6......
	defb 0d3h,08ah,0d3h,057h,0d2h,0fah,0d3h,057h,0d2h,0fah,0d2h,0cfh,0d2h,081h,0d2h,0cfh	; 5e0f  ...W...W........
	defb 0d2h,081h,0d2h,05dh,0d2h,01bh,0d2h,05dh,0d2h,01bh,0d1h,0fdh,0d1h,0c5h,0d1h,0fdh	; 5e1f  ...]...]........
	defb 0d1h,0c5h,0d1h,0abh,0d1h,07dh,0d1h,053h,0ffh	; 5e2f  .....}.S.

; ----------------------------------------------------------------------
; DATOS sonido_05: Partitura del numero 5.
;   0x5e38..0x5e48  (16 bytes)
DATA_sonido_05:
	defb 023h,0e4h,0a8h,0d4h,0a8h,0b4h,0a8h,084h,0a8h,064h,0a8h,02ah,000h,000h,000h,000h	; 5e38  #........d.*....

; ----------------------------------------------------------------------
; DATOS sonido_06: Partitura del numero 6: la pide 0x4E27 del cartucho
;   (A=0x06, con prioridad de efecto).
;   0x5e48..0x5e74  (44 bytes)
DATA_sonido_06:
	defb 024h,0c1h,01dh,0c1h,040h,0c1h,053h,0c1h,07dh,0c1h,0abh,0c1h,0c5h,0c1h,0fdh,0d2h	; 5e48  $...@.S.}.......
	defb 03bh,0d2h,081h,0d2h,0a7h,0d2h,0fah,0d3h,057h,0d3h,08ah,0d3h,0fah,0d4h,076h,0d5h	; 5e58  ........W.....v.
	defb 002h,0d5h,04eh,0d5h,0f4h,0d6h,0aeh,0d7h,014h,0d7h,0e8h,0ffh	; 5e68  ..N.........

; ----------------------------------------------------------------------
; DATOS sonido_01: Partitura del numero 1 (y con sus mismos bytes empieza la
;   2).
;   0x5e74..0x5e7e  (10 bytes)
DATA_sonido_01:
	defb 021h,0e0h,025h,0c0h,025h,090h,025h,060h,025h,0ffh	; 5e74  !.%.%.%`%.

; ----------------------------------------------------------------------
; DATOS sonido_02_y_03: Partitura de los numeros 2 y 3 (los dos punteros
;   apuntan aqui): la pide 0x4DAC con A=0x03, dentro de la fisica de las
;   bolas.
;   0x5e7e..0x5e90  (18 bytes)
DATA_sonido_02_y_03:
	defb 021h,0f0h,048h,0f0h,049h,0e0h,048h,0d0h,049h,090h,048h,080h,049h,070h,048h,060h	; 5e7e  !.H.I.H.I.H.IpH`
	defb 049h,0ffh	; 5e8e

; ----------------------------------------------------------------------
; DATOS sonido_07: Partitura del numero 7: la fanfarria de la bola de reserva
;   extra que pide 0x47CA del cartucho (A=0x07) al cruzar el marcador el
;   umbral de 0xE052.
;   0x5e90..0x5ea2  (18 bytes)
DATA_sonido_07:
	defb 024h,0d1h,01dh,0d0h,0d5h,0d0h,0a9h,0d0h,08eh,0d1h,01dh,0d0h,0d5h,0d0h,0a9h,0d0h	; 5e90  $...............
	defb 08eh,0ffh	; 5ea0

; ======================================================================
; CODIGO 0x5ea2..0x5ea8  (6 bytes)
; ======================================================================


modulo_de_la_mesa:		; El otro punto con despachador del juego: salta por la tabla de 0x5EB9 del cartucho con el indice de 0xE1F0
	ld a,(0e1f0h)		;5ea2
	call despachador		;5ea5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_del_despachador_5EB6: Las cuatro palabras del despachador,
;   detras del `call` de 0x5EA5 (el indice esta en 0xE1F0).
;   0x5ea8..0x5eb0  (8 bytes)
DATA_tabla_del_despachador_5EB6:
	defb 0b0h,05eh,0b9h,05eh,0c2h,05eh,0dbh,05eh	; 5ea8  .^.^.^.^

; ======================================================================
; CODIGO 0x5eb0..0x5fa2  (242 bytes)
; ======================================================================


attract_prepara_la_partida:
	xor a			;5eb0   ; DISCO: igual que en el cartucho; L_4441 es el arranque de partida, en otra direccion
	ld (0e002h),a		;5eb1
	call L_4441		;5eb4   ; el mismo arranque de partida que usa el estado 8
	jr attract_pasa_de_submodo		;5eb7
attract_corre_la_cortina:
	call cortina_de_borrado		;5eb9   ; la cortina, otra vez desde el principio
	ret p			;5ebc
	call gasta_la_bandera_de_cortina		;5ebd   ; y lo que hace el estado 9 sin la parte del marcador
	jr attract_pasa_de_submodo		;5ec0
attract_coloca_las_bolas:
	ld hl,0e004h		;5ec2
	dec (hl)			;5ec5
	ret nz			;5ec6
	call borra_el_aviso_y_coloca		;5ec7   ; y lo que hace el estado 10
	ld a,021h		;5eca   ; 0x21: la direccion de arranque de la mira, con dos bits puestos para que las rotaciones ciclen
	ld (0e1fah),a		;5ecc
	jr attract_pasa_de_submodo		;5ecf
attract_pasa_de_submodo:
	ld hl,0e1f0h		;5ed1   ; al submodo siguiente
	inc (hl)			;5ed4
attract_vuelve_por_el_estado_7:
	ld a,007h		;5ed5   ; y el estado global vuelve al 7, que es quien llama aqui: el bucle del attract
	ld (0e000h),a		;5ed7
	ret			;5eda
attract_apunta_y_tira:		; La maquina jugando: busca la primera bola de color que siga en la mesa, mide el angulo que hay de la blanca a esa bola y el que hay de la blanca a la mira, y si no coinciden mueve la mira. Cuando coinciden -y solo con la barra de fuerza en 3- ESCRIBE EL BOTON DE TIRO en 0xE008/0xE009, las mismas variables donde deja las teclas el jugador. No hay codigo de juego aparte: el attract se pilota a si mismo por la puerta del teclado, y usa la misma trigonometria que la partida.
	ld a,(0e19fh)		;5edb   ; hay un tiro rodando?
	and a			;5ede
	jr nz,corre_la_tacada_del_attract		;5edf
	ld de,0e100h		;5ee1   ; desde la bola siguiente a la blanca
busca_bola_que_siga_en_la_mesa:
	ld a,010h		;5ee4   ; de dieciseis en dieciseis
	call suma_a_a_de		;5ee6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(de)			;5ee9   ; la primera que siga en la mesa
	and a			;5eea
	jr z,busca_bola_que_siga_en_la_mesa		;5eeb
	ld a,003h		;5eed
	call suma_a_a_de		;5eef   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | su posicion
	call angulo_desde_la_blanca		;5ef2   ; el angulo de la blanca a esa bola
	push af			;5ef5
	ld de,0e173h		;5ef6   ; y el de la blanca a la mira
	call angulo_desde_la_blanca		;5ef9
	ld b,a			;5efc
	pop af			;5efd
	sub b			;5efe   ; cuanto se diferencian
	inc a			;5eff
	cp 002h		;5f00   ; con uno de margen, ya se puede tirar
	ld a,001h		;5f02
	ld hl,0e008h		;5f04   ; las variables donde el jugador deja sus teclas
	jr nc,mira_si_la_mira_esta_en_una_esquina		;5f07   ; todavia no apunta: hay que mover la mira
	ld a,(0e1a0h)		;5f09   ; la barra de fuerza
	sub 003h		;5f0c   ; la maquina solo tira con la barra al maximo
	jr nz,no_pulsa_nada_este_cuadro		;5f0e
	ld (hl),a			;5f10   ; sin tecla en el cuadro anterior...
	ld a,010h		;5f11   ; ...y el boton de tiro en este: el flanco que 0x5229 espera
escribe_la_tecla_fingida:
	inc hl			;5f13
	ld (hl),a			;5f14
corre_la_tacada_del_attract:
	call estado_11_la_tacada		;5f15   ; y a partir de aqui, la partida normal
	ld a,(0e000h)		;5f18
	cp 00fh		;5f1b   ; estado 15: mesa completada
	jr z,cierra_el_attract		;5f1d
	ld a,(0e00ch)		;5f1f   ; o la tacada se ha terminado
	and a			;5f22
	ret z			;5f23
cierra_el_attract:
	xor a			;5f24
	ld (0e00dh),a		;5f25
	inc a			;5f28
	ld (0e00bh),a		;5f29   ; 0xE00B a uno: la vuelta al titulo ya no arranca otro attract
	jr attract_vuelve_por_el_estado_7		;5f2c
no_pulsa_nada_este_cuadro:
	xor a			;5f2e   ; fuera del flanco no se pulsa nada
	jr escribe_la_tecla_fingida		;5f2f
mira_si_la_mira_esta_en_una_esquina:
	ld c,000h		;5f31
	ld a,(0e176h)		;5f33   ; la X de la mira
	cp 0e1h		;5f36   ; pegada al tope derecho?
	jr nz,mira_el_tope_izquierdo		;5f38
	inc c			;5f3a
mira_el_tope_izquierdo:
	cp 00eh		;5f3b   ; o al izquierdo
	jr nz,mira_el_tope_de_arriba		;5f3d
	inc c			;5f3f
mira_el_tope_de_arriba:
	ld a,(0e174h)		;5f40
	cp 036h		;5f43   ; la Y contra el tope de arriba
	jr nz,mira_el_tope_de_abajo_de_la_mira		;5f45
	inc c			;5f47
mira_el_tope_de_abajo_de_la_mira:
	cp 0a9h		;5f48   ; y contra el de abajo
	jr nz,decide_si_cambia_de_direccion		;5f4a
	inc c			;5f4c
decide_si_cambia_de_direccion:
	dec c			;5f4d   ; ninguno de los cuatro: se sigue en la misma direccion
	ld a,(0e1fah)		;5f4e
	jr z,saca_la_direccion_de_la_mira		;5f51
	rlca			;5f53   ; en una esquina, dos rotaciones cambian de direccion
	rlca			;5f54
	ld (0e1fah),a		;5f55
saca_la_direccion_de_la_mira:
	and 00fh		;5f58   ; los cuatro bits de abajo son las cuatro direcciones
	jr escribe_la_tecla_fingida		;5f5a
angulo_desde_la_blanca:		; El angulo que hay de la bola blanca al punto que trae DE: resta las dos coordenadas de 16 bits, las divide entre ocho para que quepan, las deja donde 0x5420 espera una velocidad -0xE1EA hace de bola falsa- y devuelve el angulo en A.
	ld hl,0e103h		;5f5c   ; 0xE103: la posicion de la blanca en 16 bits
	ld a,(de)			;5f5f
	sub (hl)			;5f60   ; la resta, byte a byte
	ld c,a			;5f61
	inc hl			;5f62
	inc de			;5f63
	ld a,(de)			;5f64
	sbc a,(hl)			;5f65
	ld b,a			;5f66
	ld a,000h		;5f67   ; y el signo se extiende a un tercer byte
	jr nc,divide_y_guarda_la_diferencia_de_y		;5f69
	dec a			;5f6b
divide_y_guarda_la_diferencia_de_y:
	inc hl			;5f6c
	inc de			;5f6d
	call divide_abc_entre_ocho		;5f6e   ; entre ocho, que si no se sale de rango
	ld (0e1f1h),bc		;5f71   ; donde 0x5420 espera la velocidad Y
	ld a,(de)			;5f75
	sub (hl)			;5f76
	ld c,a			;5f77
	inc hl			;5f78
	inc de			;5f79
	ld a,(de)			;5f7a
	sbc a,(hl)			;5f7b
	ld b,a			;5f7c
	ld a,000h		;5f7d
	jr nc,divide_y_guarda_la_diferencia_de_x		;5f7f
	dec a			;5f81
divide_y_guarda_la_diferencia_de_x:
	call divide_abc_entre_ocho		;5f82
	ld (0e1f3h),bc		;5f85   ; y la X
	ld hl,0e1eah		;5f89   ; 0xE1EA hace de bola: su +7 y su +9 son las dos diferencias
	call saca_la_pendiente_del_vector		;5f8c
	ld a,(0e1a1h)		;5f8f   ; y el angulo sale por A
	ret			;5f92
divide_abc_entre_ocho:		; Tres desplazamientos aritmeticos del numero de 24 bits A:BC, conservando el signo.
	ex af,af'			;5f93
	ld a,003h		;5f94   ; tres desplazamientos
un_desplazamiento_de_24_bits:
	ex af,af'			;5f96
	sra a		;5f97   ; el aritmetico conserva el signo
	rr b		;5f99
	rr c		;5f9b
	ex af,af'			;5f9d
	dec a			;5f9e
	jr nz,un_desplazamiento_de_24_bits		;5f9f
	ret			;5fa1

; ----------------------------------------------------------------------
; DATOS ceros_del_final: Ceros hasta el final de la imagen que carga el disco
;   (0x8000)
;   0x5fa2..0x8000  (8286 bytes)
DATA_ceros_del_final:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fa2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fe2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 5ff2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6002  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6012  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6022  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6032  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6042  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6052  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6062  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6072  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6082  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6092  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 60f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6102  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6112  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6122  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6132  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6142  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6152  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6162  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6172  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6182  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6192  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 61f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6202  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6212  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6222  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6232  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6242  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6252  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6262  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6272  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6282  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6292  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 62f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6302  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6312  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6322  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6332  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6342  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6352  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6362  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6372  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6382  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6392  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 63f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6402  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6412  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6422  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6432  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6442  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6452  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6462  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6472  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6482  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6492  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 64f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6502  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6512  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6522  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6532  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6542  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6552  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6562  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6572  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6582  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6592  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 65f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6602  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6612  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6622  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6632  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6642  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6652  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6662  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6672  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6682  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6692  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 66f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6702  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6712  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6722  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6732  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6742  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6752  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6762  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6772  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6782  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6792  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 67f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6802  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6812  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6822  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6832  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6842  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6852  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6862  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6872  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6882  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6892  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 68f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6902  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6912  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6922  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6932  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6942  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6952  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6962  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6972  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6982  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6992  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 69f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6a92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6aa2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ab2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ac2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ad2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ae2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6af2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6b92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ba2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6bb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6bc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6bd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6be2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6bf2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6c92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ca2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6cb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6cc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6cd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ce2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6cf2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6da2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6db2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6dc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6dd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6de2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6df2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6e92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ea2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6eb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ec2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ed2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ee2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ef2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6f92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6fa2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6fb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6fc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6fd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6fe2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6ff2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7002  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7012  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7022  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7032  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7042  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7052  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7062  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7072  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7082  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7092  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 70f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7102  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7112  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7122  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7132  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7142  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7152  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7162  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7172  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7182  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7192  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 71f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7202  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7212  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7222  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7232  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7242  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7252  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7262  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7272  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7282  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7292  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 72f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7302  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7312  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7322  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7332  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7342  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7352  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7362  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7372  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7382  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7392  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 73f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7402  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7412  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7422  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7432  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7442  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7452  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7462  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7472  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7482  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7492  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 74f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7502  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7512  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7522  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7532  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7542  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7552  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7562  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7572  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7582  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7592  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 75f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7602  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7612  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7622  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7632  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7642  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7652  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7662  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7672  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7682  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7692  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 76f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7702  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7712  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7722  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7732  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7742  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7752  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7762  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7772  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7782  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7792  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 77f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7802  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7812  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7822  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7832  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7842  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7852  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7862  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7872  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7882  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7892  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 78f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7902  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7912  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7922  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7932  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7942  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7952  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7962  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7972  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7982  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7992  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79a2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79b2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79e2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 79f2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7a92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7aa2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ab2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ac2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ad2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ae2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7af2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7b92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ba2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7bb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7bc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7bd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7be2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7bf2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7c92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ca2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7cb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7cc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7cd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ce2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7cf2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7d92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7da2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7db2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7dc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7dd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7de2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7df2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7e92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ea2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7eb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ec2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ed2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ee2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ef2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f32  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f62  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f72  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7f92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fa2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fb2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fe2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ff2  ..............
