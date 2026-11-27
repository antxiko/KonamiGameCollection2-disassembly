; ==========================================================================
; Konami Game Collection - vol2 - juego_j4 (se ejecuta en 0x4000)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Etiquetas que no caen en ninguna posicion emitida del listado
; (destinos fuera del binario o dentro de una instruccion).
; ----------------------------------------------------------------------
L_5CDB:	equ 0x05cdb
L_7723:	equ 0x07723
L_77E1:	equ 0x077e1

; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l5a6fh:	equ 0x05a6f
l5ad4h:	equ 0x05ad4

; ======================================================================
; CODIGO 0x4000..0x4041  (65 bytes)
; ======================================================================


L_4000:
	di			;4000   ; DISCO: 6 bytes distintos del cartucho, con bytes de mas o de menos
	ld a,0c9h		;4001
	ld (0fd9ah),a		;4003
	ld hl,0e000h		;4006
	ld de,0e001h		;4009
	ld bc,003ffh		;400c
	ld (hl),l			;400f   ; `ld (hl),l` con HL en 0xE000 escribe un cero: un byte menos que `ld (hl),0`
	ldir		;4010
	ld a,001h		;4012   ; Candado echado mientras dura el arranque
	ld (0e005h),a		;4014
	call L_4435		;4017
	xor a			;401a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld (0e005h),a		;401b
	ld hl,04041h		;401e
	ld de,0e053h		;4021
	ld bc,0000ch		;4024
	ldir		;4027
	ld hl,0e080h		;4029
	dec (hl)			;402c   ; E080 arranca en 0xFF: la prueba, que el primer paso sube a 0
	call 0013eh		;402d   ; BIOS RDVDP - Reads VDP status register
	ei			;4030
	ld a,0c3h		;4031   ; DISCO: 14 bytes distintos del cartucho, con bytes de mas o de menos (tras ESPERA_ETERNA)
	ld (0fd9ah),a		;4033
	ld hl,0c800h		;4036
	ld (0fd9bh),hl		;4039
	ld sp,0e400h		;403c
L_403F:
	jr L_403F		;403f

; ----------------------------------------------------------------------
; DATOS valores_iniciales: Los bytes que 0x408D del cartucho copia a 0xE053
;   con un ldir de doce. OJO: la copia pide DOCE y aqui solo hay nueve, asi
;   que los tres ultimos los toma del codigo que empieza en 0x407A
;   0x4041..0x404a  (9 bytes)
DATA_valores_iniciales:
	defb 010h,002h,0f2h,000h,035h,000h,000h,043h,000h	; 4041  ....5..C.

; ======================================================================
; CODIGO 0x404a..0x4097  (77 bytes)
; ======================================================================


VPOKE:		; Escribe A en la VRAM DE
	call PREPARA_ESCRITURA		;404a   ; DISCO: 2 bytes distintos del cartucho, con bytes de mas o de menos (tras PASO_DEL_JUEGO) | Manda la direccion y deja el puerto en el C alternativo
	exx			;404d
	out (c),a		;404e   ; El byte, por el registro alternativo
	exx			;4050
	ret			;4051
HL_MAS_A:		; HL = HL + A, sin signo
	add a,l			;4052   ; El acarreo sube al byte alto
	ld l,a			;4053
	ret nc			;4054
	inc h			;4055
	ret			;4056
DE_MAS_A:		; DE = DE + A, sin signo
	add a,e			;4057   ; Lo mismo con DE
	ld e,a			;4058
	ret nc			;4059
	inc d			;405a
	ret			;405b
DESPACHA:		; Salta al destino A de la tabla que va detras del CALL
	add a,a			;405c   ; DISCO: 4 bytes distintos del cartucho, con bytes de mas o de menos (tras INTERRUPCION)
	pop hl			;405d   ; La direccion de retorno ES la tabla
	call HL_MAS_A		;405e
	ld e,(hl)			;4061
	inc hl			;4062
	ld d,(hl)			;4063
	ex de,hl			;4064
	jp (hl)			;4065
PINTA_LISTA:		; Pinta una lista de tiles: palabra de VRAM delante, 0xFE arranca otra y 0xFF acaba
	ex de,hl			;4066
	ld e,(hl)			;4067   ; Los dos primeros bytes son la casilla donde empieza
	inc hl			;4068
	ld d,(hl)			;4069
	ex de,hl			;406a
	inc de			;406b
PINTA_LISTA_TILE:		; Siguiente tile de la lista
	ld a,(de)			;406c
	inc de			;406d
	ld b,a			;406e
	inc b			;406f   ; 0xFF: se acabo
	ret z			;4070
	inc b			;4071   ; 0xFE: sigue en otra casilla
	jr z,PINTA_LISTA		;4072
	call VPOKE		;4074   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc hl			;4077
ESPERA_ETERNA:		; Aqui se queda el programa principal; el juego es la interrupcion
	jr PINTA_LISTA_TILE		;4078

; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; UN PASO DEL JUEGO. `ld bc,(0xE000)` trae de una sola vez el ESTADO en
; C y el SUBESTADO en B, y por eso los estados de abajo reparten con
; `djnz`: el subestado es la cuenta. Fuera del estado 3, y con el bit 6
; de E002 a cero, se empuja 0x44B0 para que corra detras del estado.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
PASO_DEL_JUEGO:		; Cuenta el fotograma y ejecuta el estado de E000 con su subestado en B
	ld hl,0e003h		;407a   ; E003, el contador de fotogramas
	inc (hl)			;407d
	ld bc,(0e000h)		;407e   ; C = E000 (el estado) y B = E001 (el subestado), de una sola lectura
	ld a,c			;4082
	cp 003h		;4083   ; En el estado 3 no se empuja nada
	jr z,L_4094		;4085
	ex af,af'			;4087
	ld a,(0e002h)		;4088
	and 040h		;408b
	ld hl,044b0h		;408d   ; La direccion que correra DESPUES del estado, empujada en la pila
	jr nz,L_4093		;4090   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `jr nz,$+3` -> `jr nz,L_4093`; `call 04046h` -> `call DESPACHA`
	push hl			;4092
L_4093:
	ex af,af'			;4093
L_4094:
	call DESPACHA		;4094   ; Y la tabla de once estados, justo detras

; ----------------------------------------------------------------------
; DATOS tabla_de_estados: Los once estados del juego que reparte DESPACHA
;   desde 0x4094: ESTADO_00_ESPERA... ESTADO_06_EN_JUEGO,
;   ESTADO_07_FIN_DE_INTENTO, ESTADO_08_FIN_DE_PRUEBA,
;   ESTADO_09_CAMBIA_DE_PRUEBA y ESTADO_10
;   0x4097..0x40ad  (22 bytes)
DATA_tabla_de_estados:
	defb 0adh,040h,0e1h,040h,0e8h,040h,001h,041h,026h,041h,031h,041h,045h,041h,05ah,041h	; 4097  .@.@.@.A&A1AEAZA	DISCO: datos distintos del cartucho (datos tabla_de_40C8) (desde 0x409F, 4 bytes)
	defb 076h,041h,0b1h,041h,0e0h,041h	; 40a7

; ======================================================================
; CODIGO 0x40ad..0x426f  (450 bytes)
; ======================================================================


ESTADO_00_ESPERA:		; Subestado 0: cada dos fotogramas mira si 0x4A4E ha terminado; luego pinta la lista de 0x47C0
	djnz ESTADO_00_SUB1		;40ad
	ld a,(0e003h)		;40af
	rra			;40b2   ; Uno de cada dos fotogramas
	ret nc			;40b3
	call SUBE_EL_LOGOTIPO		;40b4   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ret nz			;40b7
	ld de,047c0h		;40b8   ; La lista que toque, y a esperar
	call PINTA_LISTA		;40bb
	xor a			;40be
	jr ESPERA_A_Y_SIGUE		;40bf
ESTADO_00_SUB1:		; Subestado 1: espera a que E004 llegue a cero y apaga E007
	djnz ESTADO_00_SUB2		;40c1
	ld hl,0e004h		;40c3   ; E004, lo que queda de espera
	dec (hl)			;40c6
	ret nz			;40c7
	xor a			;40c8
	ld (0e007h),a		;40c9   ; E007 a cero
	jr SUBESTADO_SIGUIENTE		;40cc
ESTADO_00_SUB2:		; Subestado 2: 0x434D y al subestado siguiente
	djnz ESTADO_00_SUB3		;40ce   ; Al 3 si el subestado no es el 2
	call PINTA_LOS_ROTULOS		;40d0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	xor a			;40d3   ; Sin espera: al estado siguiente de golpe
	jr ESPERA_A_Y_ESTADO		;40d4
ESTADO_00_SUB3:		; Subestado 3: borra la pantalla, 0x41EA y los registros del VDP
	call BORRA_LA_PANTALLA		;40d6   ; Pantalla limpia, titulo montado y VDP puesto
	call MONTA_LA_PANTALLA		;40d9
	call MANDA_LOS_REGISTROS_DEL_VDP		;40dc
	jr SUBESTADO_SIGUIENTE		;40df
ESTADO_01_ESPERA:		; Espera los fotogramas de E004 y pasa de estado
	ld hl,0e004h		;40e1   ; E004, los fotogramas que quedan
	dec (hl)			;40e4
	ret nz			;40e5
	jr ESPERA_A_Y_ESTADO		;40e6
ESTADO_02:		; Subestado 0: 0x4DBE y, con E081 puesto, al estado 0
	djnz ESTADO_02_SUB1		;40e8   ; Al subestado 1 si no es el 0
	call FOTOGRAMA_CON_VUELTA		;40ea   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(0e081h)		;40ed   ; E081 lo pone la prueba al acabar el intento
	and a			;40f0
	ret z			;40f1
VUELVE_AL_ESTADO_0:		; E000 = 0 y el subestado a cero
	xor a			;40f2   ; El estado vuelve a cero
	jp L_4171		;40f3
ESTADO_02_SUB1:		; Subestado 1: 0x4D9A
	call CAMBIA_DE_PRUEBA		;40f6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
ESPERA_A_Y_SIGUE:		; Deja A en E004 y sube el subestado
	ld (0e004h),a		;40f9   ; E004 se carga con lo que traiga A
SUBESTADO_SIGUIENTE:		; E001 + 1
	ld hl,0e001h		;40fc   ; E001 es el subestado
	inc (hl)			;40ff
	ret			;4100
ESTADO_03:		; Subestado 0: agota E004 y llama a 0x423C
	djnz ESTADO_03_SUB1		;4101   ; Al subestado 1 si no es el 0
	ld hl,0e004h		;4103
	dec (hl)			;4106
	ret nz			;4107
	call PREPARA_LA_PARTIDA		;4108
ESPERA_A_Y_ESTADO:		; Deja A en E004 y pasa al estado siguiente
	ld (0e004h),a		;410b
ESTADO_SIGUIENTE:		; E000 + 1 y el subestado a cero
	ld hl,0e000h		;410e   ; E000 es el estado
	inc (hl)			;4111
SUBESTADO_A_CERO:		; E001 = 0
	xor a			;4112   ; Y el subestado arranca de cero
	ld (0e001h),a		;4113
	ret			;4116
ESTADO_03_SUB1:		; Sonido 0x9C, 80 fotogramas de espera y 0x434A
	ld a,09ch		;4117   ; El sonido de arranque de la prueba
	call 0c828h		;4119   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,050h		;411c   ; Ochenta fotogramas
	ld (0e004h),a		;411e
L_4121:
	call MONTA_EL_TITULO		;4121
	jr SUBESTADO_SIGUIENTE		;4124
ESTADO_04:		; Borra la pantalla, monta la prueba (0x4B12) y su marcador (0x42CC)
	call BORRA_LA_PANTALLA		;4126
	call MONTA_LA_PRUEBA		;4129
	call PINTA_EL_MARCADOR		;412c
	jr ESTADO_SIGUIENTE		;412f
ESTADO_05:		; Subestado 0: 0x4257 y al estado siguiente
	djnz ESTADO_05_SUB1		;4131
	call PINTA_EL_FONDO_DE_LA_PRUEBA		;4133
	jr ESTADO_SIGUIENTE		;4136
ESTADO_05_SUB1:		; Baja el intento (E072), 0x4B50 y apaga E081
	ld hl,0e072h		;4138   ; E072, los intentos que quedan
	dec (hl)			;413b
	call PREPARA_EL_INTENTO		;413c
	xor a			;413f
	ld (0e081h),a		;4140   ; E081 a cero: el intento arranca limpio
	jr SUBESTADO_SIGUIENTE		;4143
ESTADO_06_EN_JUEGO:		; El fotograma de la prueba: 0x431E y 0x4C92; cuando E081 avisa, se acaba el intento
	call PARPADEA_EL_INTENTO		;4145
	call UN_FOTOGRAMA_DE_LA_PRUEBA		;4148   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e081h		;414b   ; E081 lo pone la prueba cuando el intento ha terminado
	ld a,(hl)			;414e
	or a			;414f
	ret z			;4150
	dec (hl)			;4151
	call BORRA_LOS_INTENTOS		;4152
	call COBRA_LOS_PUNTOS		;4155   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jr ESPERA_A_Y_ESTADO		;4158
ESTADO_07_FIN_DE_INTENTO:		; Sin intentos que queden (E072 a cero) se va al estado 9; si quedan, al 5
	ld hl,0e072h		;415a   ; E072, los intentos que quedan
	ld a,(hl)			;415d
	dec hl			;415e
	dec hl			;415f
	and a			;4160
	jr nz,L_4167		;4161
	call MIRA_SI_SIGUE		;4163   ; Sin intentos, se mira si hay continuacion
	ret nz			;4166
L_4167:
	ld a,(0e072h)		;4167
	or a			;416a
	ld a,009h		;416b   ; Estado 9 si se acabaron los intentos...
	jr z,L_4171		;416d
	ld a,005h		;416f   ; ...y estado 5 si queda alguno
L_4171:
	ld (0e000h),a		;4171
	jr SUBESTADO_A_CERO		;4174
ESTADO_08_FIN_DE_PRUEBA:		; Limpia los dos bits altos de E002, deja la prueba en 2 y vuelve al estado 0
	ld hl,0e002h		;4176
	ld a,(hl)			;4179
	and 03fh		;417a   ; Se quedan los seis bits bajos de E002
	ld (hl),a			;417c
	ld a,002h		;417d
	ld (0e080h),a		;417f   ; E080, la prueba en curso
	jp VUELVE_AL_ESTADO_0		;4182
MIRA_SI_SIGUE:		; Con creditos y sin la otra bandera, gasta uno, pinta el rotulo y suena; si el sonido sigue, espera
	ld a,(hl)			;4185
	and a			;4186
	ret z			;4187   ; Sin creditos no hay nada que decidir
	inc hl			;4188
	ld a,(hl)			;4189
	and a			;418a
	jr nz,NO_SIGUE		;418b
	ld de,0e082h		;418d
	ex de,hl			;4190
	ld a,(hl)			;4191
	dec a			;4192
	jr z,ESPERA_AL_SONIDO		;4193
	inc (hl)			;4195
	ld de,047b4h		;4196   ; El rotulo de 0x47B4
	call PINTA_LISTA		;4199   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,0a2h		;419c   ; Su sonido
	call 0c828h		;419e
	xor a			;41a1
	inc a			;41a2   ; Devuelve NZ: hay que seguir esperando
	ret			;41a3
ESPERA_AL_SONIDO:		; Hasta que el canal de E012 calle, no se apaga la bandera
	ld a,(0e012h)		;41a4   ; Mientras el canal de E012 suene, se espera
	and a			;41a7
	ret nz			;41a8
	dec de			;41a9
	ld (de),a			;41aa   ; Las dos banderas a cero
	ld (0e082h),a		;41ab
	ret			;41ae
NO_SIGUE:		; Devuelve Z: no hay continuacion
	xor a			;41af
	ret			;41b0
ESTADO_09_CAMBIA_DE_PRUEBA:		; Con E070 a cero se va al estado 8; si no, espera al sonido y pasa a la prueba siguiente
	ld a,(0e070h)		;41b1
	or a			;41b4
	ld a,008h		;41b5   ; Sin nada en E070, al estado 8
	jr z,L_41D7		;41b7
	djnz ESTADO_09_SUB1		;41b9
	ld a,(0e012h)		;41bb   ; Con el canal sonando todavia, se espera
	and a			;41be
	ret nz			;41bf
	ld hl,0e080h		;41c0
	ld a,(hl)			;41c3
	and 003h		;41c4   ; Los dos bits bajos de E080: la prueba, de 0 a 3
	cp 003h		;41c6   ; Pasada la tercera se mira el bit 2, y si no esta puesto se cambia de estado
	jr nz,L_41D0		;41c8
	bit 2,(hl)		;41ca
	jp z,ESTADO_SIGUIENTE		;41cc
	inc (hl)			;41cf   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
L_41D0:
	ld a,0a5h		;41d0   ; El sonido de cambio de prueba
	call 0c828h		;41d2
AL_ESTADO_4:		; E000 = 4: a montar la prueba
	ld a,004h		;41d5   ; Estado 4: a montar la prueba
L_41D7:
	jr L_4171		;41d7
ESTADO_09_SUB1:		; Sube la prueba (E080) y pasa al subestado siguiente
	ld hl,0e080h		;41d9   ; E080, la prueba en curso
	inc (hl)			;41dc
	jp SUBESTADO_SIGUIENTE		;41dd
ESTADO_10:		; Un fotograma de 0x5433; cuando E081 avisa, al estado 4
	call FOTOGRAMA_DE_LA_TABLA_DE_RECORDS		;41e0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Un fotograma de la tabla de records
	ld a,(0e081h)		;41e3   ; Y E081 avisa de que ha terminado
	and a			;41e6
	ret z			;41e7
	jr AL_ESTADO_4		;41e8
MONTA_LA_PANTALLA:		; Los graficos comunes: la fuente, el flujo de 0x44EB, el color y el guion del titulo
	call PREPARA_LA_CORTINILLA		;41ea   ; La cortinilla y los patrones comunes
	call CARGA_LOS_PATRONES		;41ed   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
PINTA_EL_FONDO_DEL_TITULO:		; El flujo de 0x44EB, el cian de 0x180 casillas de color y, detras, el guion del logotipo
	ld de,044ebh		;41f0   ; El flujo comprimido de 0x44EB, con su direccion delante
	call DESCOMPRIME_CON_DIRECCION		;41f3
	ld a,070h		;41f6   ; 0x70 en 0x180 casillas de color: cyan sobre transparente
	ld hl,01600h		;41f8
	ld bc,00180h		;41fb
	call RELLENA_VRAM		;41fe
GUION_DEL_TITULO:		; Recorre el guion de 0x49F8: cada byte es una cuenta y, segun su bit 7, copia ocho bytes o rellena
	ld hl,04600h		;4201   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | La VRAM de destino la deja 0x4429
	ld de,049f8h		;4204
	call PREPARA_ESCRITURA		;4207
L_420A:
	inc de			;420a
L_420B:
	ld a,(de)			;420b
	or a			;420c   ; El 0x00 acaba el guion
	jr z,GUION_FIN		;420d
	ld b,a			;420f
	inc de			;4210
L_4211:
	push bc			;4211
	bit 7,b		;4212   ; Bit 7 de la cuenta: relleno en vez de copia
	ld bc,00008h		;4214   ; Ocho bytes por vuelta: un tile entero
	jr nz,GUION_RELLENA		;4217
	call COPIA_A_VRAM_BUCLE		;4219
	pop bc			;421c
	dec b			;421d
	jr z,L_420B		;421e
	ld a,e			;4220   ; Y la VRAM retrocede ocho: las copias van hacia atras
	sub 008h		;4221
	ld e,a			;4223
	jr nc,L_4227		;4224
	dec d			;4226
L_4227:
	jr L_4211		;4227
GUION_RELLENA:		; Rellena ocho casillas con el mismo byte
	ld a,(de)			;4229
	call RELLENA_SIN_PREPARAR		;422a
	pop bc			;422d
	dec b			;422e
	ld a,b			;422f
	cp 080h		;4230   ; La cuenta se pasa de 0x80: se acabo este tramo
	jr z,L_420A		;4232
	jr L_4211		;4234
GUION_FIN:		; Y al acabar, el flujo comprimido de 0x482C
	ld de,0482ch		;4236
	jp DESCOMPRIME_CON_DIRECCION		;4239   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
PREPARA_LA_PARTIDA:		; Carga los graficos, borra los 0x9C bytes de E063 y deja un intento
	call CARGA_LA_FUENTE		;423c
	ld hl,0e063h		;423f
	ld bc,0009ch		;4242   ; 0x9C bytes de E063 a cero, de un ldir que se copia a si mismo
	ld d,h			;4245
	ld e,l			;4246
	inc e			;4247
	ld (hl),000h		;4248
	ldir		;424a
	ld hl,00001h		;424c   ; E070 = 1 y E071 = 0
	ld (0e070h),hl		;424f
	ld a,l			;4252
	ld (0e072h),a		;4253   ; E072, los intentos que quedan
	ret			;4256
PINTA_EL_FONDO_DE_LA_PRUEBA:		; Descomprime en la tabla de nombres, desde la fila 8, el flujo que le toque a la prueba (los dos bits bajos de E080)
	ld a,(0e080h)		;4257
	and 003h		;425a   ; Los dos bits bajos: la prueba, de 0 a 3
	ld bc,00200h		;425c
	ld hl,0426fh		;425f   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | La tabla de tres palabras
	add a,a			;4262
	call HL_MAS_A		;4263
	ld e,(hl)			;4266
	inc hl			;4267
	ld d,(hl)			;4268
	ld hl,03900h		;4269   ; La tabla de nombres desde la fila 8; el bit de escritura lo pone SETWRT
	jp DESCOMPRIME_EN_HL		;426c

; ----------------------------------------------------------------------
; DATOS tres_flujos: Tres punteros a datos comprimidos (0x6C1C, 0x648F,
;   0x6CF5) que elige 0x425F y descomprime DESCOMPRIME_EN_HL
;   0x426f..0x4275  (6 bytes)
DATA_tres_flujos:
	defb 01ch,06ch,08fh,064h,0f5h,06ch	; 426f

; ======================================================================
; CODIGO 0x4275..0x441a  (421 bytes)
; ======================================================================


APAGA_EL_PRIMER_SPRITE:		; Pone 0xD0 en la primera Y de la tabla de sprites: en el MSX eso apaga ese sprite y todos los que van detras
	ld hl,03b00h		;4275   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,0d0h		;4278   ; 0xD0 en la Y: el VDP deja de dibujar desde ahi
	call VPOKE		;427a
	xor a			;427d
	ret			;427e
GUARDA_SI_ES_MAYOR:		; Compara los tres bytes y, si el de DE gana, lo copia sobre el de HL y repinta
	ld b,003h		;427f
	call COMPARA_N_BCD		;4281
	ret c			;4284   ; Con acarreo no gana: no se toca nada
	push af			;4285
	lddr		;4286   ; El lddr copia los tres bytes de una vez
	call PINTA_LOS_NUMEROS		;4288
	pop af			;428b
	ret			;428c
COMPARA_TRES_BCD:		; Tres bytes; 0x428F entra con la longitud ya en B
	ld b,003h		;428d
COMPARA_N_BCD:		; Resta (DE) menos (HL) byte a byte con acarreo: el acarreo final dice quien gana
	ld c,b			;428f
	xor a			;4290   ; El xor a deja el acarreo limpio para el primer sbc
	ex de,hl			;4291
L_4292:
	ld a,(de)			;4292   ; Byte a byte, restando con acarreo
	sbc a,(hl)			;4293
	inc hl			;4294
	inc de			;4295
	djnz L_4292		;4296   ; B bytes
	ex de,hl			;4298
	dec hl			;4299
	dec de			;429a
	ret nc			;429b
	ld a,(de)			;429c   ; Sin acarreo hay empate o gana DE; el add/ccf lo convierte en la respuesta
	add a,001h		;429d
	ccf			;429f
	ret			;42a0
COBRA_LOS_PUNTOS:		; Suma a los puntos lo que haya en E087
	ld de,0e087h		;42a1
SUMA_A_LOS_PUNTOS:		; Suma los tres bytes de DE a los de E063 y topa en 999999
	ld hl,0e063h		;42a4
	call SUMA_TRES_BCD		;42a7   ; Tres bytes en BCD
	dec hl			;42aa
	dec hl			;42ab
	dec hl			;42ac
	ld de,0e060h		;42ad
	jr nc,L_42BB		;42b0
	ld a,099h		;42b2   ; Al pasarse, los tres bytes se clavan en 0x99: 999999 es el tope
	ld (de),a			;42b4
	inc de			;42b5
	ld (de),a			;42b6
	inc de			;42b7
	ld (de),a			;42b8
	dec de			;42b9
	dec de			;42ba
L_42BB:
	call GUARDA_SI_ES_MAYOR		;42bb   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Y con el record, por si hay que cambiarlo
	jr PINTA_LOS_NUMEROS		;42be
SUMA_TRES_BCD:		; Tres bytes de DE sobre (HL), con daa: sigue siendo BCD
	ld b,003h		;42c0   ; Tres bytes
	xor a			;42c2
L_42C3:
	ld a,(de)			;42c3
	inc de			;42c4
	adc a,(hl)			;42c5
	daa			;42c6   ; El daa deja la suma en BCD
	ld (hl),a			;42c7
	inc hl			;42c8
	djnz L_42C3		;42c9
	ret			;42cb
PINTA_EL_MARCADOR:		; El fondo del marcador (flujo 0x4713), sus rotulos (lista 0x46DC) y los numeros
	ld de,04713h		;42cc
	call DESCOMPRIME_CON_DIRECCION		;42cf   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | El fondo del marcador
	ld de,046dch		;42d2
	call PINTA_LISTA		;42d5   ; Y encima sus rotulos
	call REPINTA_LOS_INTENTOS		;42d8
	call PINTA_LAS_MARCAS		;42db
PINTA_LOS_NUMEROS:		; Los puntos en la fila 1 y el record en la fila 2, seis cifras cada uno
	ld de,0e062h		;42de   ; E062, el byte alto de los puntos
	ld hl,03827h		;42e1   ; Fila 1, columna 7
	call PINTA_SEIS_CIFRAS		;42e4
	ld hl,03847h		;42e7   ; Fila 2, columna 7: el record
	ld de,0e065h		;42ea
PINTA_SEIS_CIFRAS:		; Tres bytes en BCD, dos cifras por byte, del alto al bajo
	ld b,003h		;42ed
PINTA_CIFRAS_SIN_CEROS:		; C a cero mientras haya que comerse los ceros de la izquierda
	ld c,000h		;42ef
PINTA_LAS_CIFRAS_DE_DE:		; Las cifras BCD del numero de DE en la casilla HL, B bytes, con C decidiendo si los ceros de delante se pintan
	ld a,(de)			;42f1
	rra			;42f2   ; Cuatro rra: el nibble alto
	rra			;42f3
	rra			;42f4
	rra			;42f5
	and 00fh		;42f6
	jr z,L_42FC		;42f8   ; Mientras salgan ceros y C valga 0, no se pinta nada
	ld c,0ffh		;42fa
L_42FC:
	add a,010h		;42fc   ; 0x10 es el tile del '0'
	and c			;42fe
	call VPOKE		;42ff   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc hl			;4302
	djnz PINTA_LA_CIFRA_BAJA		;4303
	ld c,0ffh		;4305   ; La ultima cifra se pinta siempre, aunque sea un cero
PINTA_LA_CIFRA_BAJA:		; El nibble bajo del mismo byte
	inc b			;4307
	ld a,(de)			;4308
	and 00fh		;4309
	jr z,L_430F		;430b
	ld c,0ffh		;430d
L_430F:
	add a,010h		;430f   ; 0x10 es el tile del cero
	and c			;4311   ; Con C a cero, la cifra se apaga
	call VPOKE		;4312   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	dec de			;4315
	inc hl			;4316
	djnz PINTA_LAS_CIFRAS_DE_DE		;4317
	ret			;4319
BORRA_LOS_INTENTOS:		; Los rotulos de intento, apagados
	ld c,000h		;431a
	jr L_4329		;431c
PARPADEA_EL_INTENTO:		; El rotulo del intento en curso, encendido o apagado segun el bit 4 del contador
	ld a,(0e003h)		;431e
	bit 4,a		;4321   ; Bit 4 del contador: 16 fotogramas si y 16 no
	ld c,000h		;4323
	jr nz,L_4329		;4325
	ld c,0ffh		;4327
L_4329:
	ld b,0a4h		;4329
	ld a,(0e072h)		;432b   ; E072, el intento en el que se esta
	ld hl,0387dh		;432e
	cpl			;4331
	and 003h		;4332   ; Los intentos van de abajo arriba: 3 menos el que queda
	ld d,a			;4334
BAJA_UNA_FILA:		; Suma 32 a HL: una fila de la tabla de nombres
	ld a,020h		;4335   ; Cada rotulo, una fila mas abajo (32 casillas)
	call HL_MAS_A		;4337   ; La fila de mas abajo
	dec d			;433a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | D filas
	jr nz,BAJA_UNA_FILA		;433b
	call PINTA_O_BORRA		;433d
	ld b,0a2h		;4340   ; El tile 0xA2 en la fila 5, columna 6
	ld hl,038a6h		;4342
PINTA_O_BORRA:		; El tile de B, o el 0 si C lo apaga
	ld a,b			;4345
	and c			;4346
	jp VPOKE		;4347   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
MONTA_EL_TITULO:		; El guion del titulo y, detras, los rotulos de la pantalla
	call GUION_DEL_TITULO		;434a
PINTA_LOS_ROTULOS:		; Borra la pantalla y pinta las dos listas del titulo y las tres filas de 0x475B
	call BORRA_LA_PANTALLA		;434d
	ld de,047d6h		;4350   ; La lista de 0x47D6
	call PINTA_LISTA		;4353
	ld de,0478bh		;4356   ; Y la de 0x478B
	call PINTA_LISTA		;4359
	ld hl,03968h		;435c   ; Fila 11, columna 8
TRES_FILAS_DE_DIECISEIS:		; Tres filas de dieciseis tiles seguidos desde 0x475B, dos filas de separacion entre ellas
	ld b,003h		;435f
	ld de,0475bh		;4361
L_4364:
	push bc			;4364
	ld c,010h		;4365   ; Dieciseis tiles por fila
	call COPIA_256		;4367
	ld a,040h		;436a   ; 0x40 son dos filas de la tabla de nombres
	call HL_MAS_A		;436c
	pop bc			;436f
	djnz L_4364		;4370
	ret			;4372
RELLENA_256:		; Igual que 0x4381 pero con B a cero: 256 casillas
	ld b,000h		;4373
	jr RELLENA_VRAM		;4375
BORRA_LA_PANTALLA:		; Apaga los sprites y deja las 768 casillas de la tabla de nombres a cero
	call APAGA_EL_PRIMER_SPRITE		;4377
	ld hl,07800h		;437a   ; VRAM 0x3800 con el bit de escritura
	ld bc,00300h		;437d   ; Las 24 filas de 32
RELLENA_CON_CERO:		; Rellena BC casillas de la VRAM HL con ceros
	xor a			;4380
RELLENA_VRAM:		; Rellena BC casillas de la VRAM HL con el valor de A
	call PREPARA_ESCRITURA		;4381
RELLENA_SIN_PREPARAR:		; Rellena con el valor que ya viene en A, sin volver a mandar la direccion al VDP
	ex af,af'			;4384   ; El valor viaja en el A alternativo para que los exx no lo pisen
L_4385:
	ex af,af'			;4385
	exx			;4386
	out (c),a		;4387   ; El puerto de datos del VDP viaja en el C alternativo
	exx			;4389
	ex af,af'			;438a
	dec bc			;438b   ; Hasta agotar BC
	ld a,b			;438c
	or c			;438d
	jr nz,L_4385		;438e
	ex af,af'			;4390
	ret			;4391
SIGUIENTE_BYTE_DEL_FLUJO:		; Coge el byte que toca del flujo y lo repite
	ld a,(de)			;4392   ; El byte que se repite viene del flujo
	inc de			;4393
	jr RELLENA_SIN_PREPARAR		;4394
COPIA_256:		; Copia con B a cero: 256 bytes
	ld b,000h		;4396
COPIA_A_VRAM:		; Copia BC bytes de DE a la VRAM HL
	call PREPARA_ESCRITURA		;4398
COPIA_A_VRAM_BUCLE:		; El bucle, con la direccion ya puesta
	ld a,(de)			;439b
	exx			;439c
	out (c),a		;439d   ; Byte a byte al puerto de datos
	exx			;439f
	inc de			;43a0
	dec bc			;43a1   ; Y BC contando
	ld a,b			;43a2
	or c			;43a3
	jr nz,COPIA_A_VRAM_BUCLE		;43a4
	ret			;43a6

; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; EL FORMATO COMPRIMIDO. Un byte de cuenta manda: el 0x00 acaba, el
; 0x80 arranca otra direccion de VRAM (que viene en las dos siguientes),
; con el bit 7 puesto se copian n&0x7F bytes tal cual, y sin el se
; repite n veces el byte que sigue. Entrando por 0x43C4 el flujo trae
; su direccion delante; por 0x43CA, la direccion ya esta en HL.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
CARGA_LA_FUENTE:		; Los patrones de 0x44ED en la VRAM 0x2200, su color, y los dos flujos de 0x4638 y 0x46BF
	ld de,044edh		;43a7
	ld hl,02200h		;43aa   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call DESCOMPRIME_EN_HL		;43ad
	ld a,080h		;43b0   ; 0x80 en 0x180 casillas de color
	ld hl,00200h		;43b2
	ld bc,00180h		;43b5
	call RELLENA_VRAM		;43b8
	ld de,04638h		;43bb   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call DESCOMPRIME_CON_DIRECCION		;43be
	ld de,046bfh		;43c1
DESCOMPRIME_CON_DIRECCION:		; El flujo trae delante los dos bytes de la VRAM de destino
	ex de,hl			;43c4
	ld e,(hl)			;43c5   ; Los dos primeros bytes del flujo son la VRAM
	inc hl			;43c6
	ld d,(hl)			;43c7
	ex de,hl			;43c8
	inc de			;43c9
DESCOMPRIME_EN_HL:		; Descomprime el flujo de DE en la VRAM HL
	call PREPARA_ESCRITURA		;43ca
DESCOMPRIME_SIGUIENTE:		; Siguiente cuenta del flujo
	ld a,(de)			;43cd
	and 07fh		;43ce   ; Los siete bits bajos son la cuenta
	ld c,a			;43d0
	ld a,(de)			;43d1
	inc de			;43d2
	jr nz,L_43D9		;43d3   ; Con la cuenta a cero solo quedan el 0x00 y el 0x80
	cp c			;43d5   ; Iguales: era un 0x00 y se acabo. Distintos: era un 0x80, otra direccion
	jr nz,DESCOMPRIME_CON_DIRECCION		;43d6
	ret			;43d8
L_43D9:
	ld b,000h		;43d9
	cp c			;43db   ; El bit 7 decide: copia literal o relleno
	push af			;43dc
	call nz,COPIA_A_VRAM_BUCLE		;43dd
	pop af			;43e0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call z,SIGUIENTE_BYTE_DEL_FLUJO		;43e1
	jr DESCOMPRIME_SIGUIENTE		;43e4
RELLENA_TRES_TERCIOS:		; Lo mismo tres veces, subiendo 0x800: los tres tercios de la pantalla
	ld d,003h		;43e6
L_43E8:
	push bc			;43e8
	push de			;43e9
	call RELLENA_VRAM		;43ea
	ld de,00800h		;43ed   ; Un tercio son 0x800 bytes mas arriba
	add hl,de			;43f0
	pop de			;43f1
	pop bc			;43f2   ; Los tres, o los dos
	dec d			;43f3
	jr nz,L_43E8		;43f4
	ret			;43f6
CARGA_LOS_PATRONES:		; El flujo de 0x44ED en los tres tercios y el de 0x441A en la tabla de color
	ld de,044edh		;43f7   ; El flujo de la fuente
	ld hl,02080h		;43fa   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call DESCOMPRIME_TRES_TERCIOS		;43fd
	ld hl,00080h		;4400   ; Y su color, que sale del flujo de 0x441A
	ld de,0441ah		;4403
DESCOMPRIME_TRES_TERCIOS:		; El mismo flujo en los tres tercios, subiendo 0x800 cada vez
	ld b,003h		;4406   ; Tres tercios
	jr L_440C		;4408
DESCOMPRIME_DOS_TERCIOS:		; Igual, pero solo en dos
	ld b,002h		;440a   ; O solo dos
L_440C:
	push bc			;440c
	push de			;440d
	call DESCOMPRIME_EN_HL		;440e
	ld de,00800h		;4411
	add hl,de			;4414   ; Otro tercio
	pop de			;4415
	pop bc			;4416
	djnz L_440C		;4417
	ret			;4419

; ----------------------------------------------------------------------
; DATOS colores_de_la_fuente: Flujo comprimido SIN direccion delante: los
;   colores de los tiles 0x10 a 0x3F, que 0x4434 del cartucho mete en los tres
;   tercios desde la VRAM 0x0080
;   0x441a..0x4429  (15 bytes)
DATA_colores_de_la_fuente:
	defb 078h,0f0h,078h,0f0h,070h,0f0h,008h,060h,008h,040h,008h,0d0h,008h,0a0h,000h	; 441a  x.x.p..`.@.....

; ======================================================================
; CODIGO 0x4429..0x4451  (40 bytes)
; ======================================================================


PREPARA_ESCRITURA:		; Manda la direccion HL al VDP y deja el puerto de datos en el C alternativo
	ex af,af'			;4429
	call 00053h		;442a   ; BIOS SETWRT - Enables VDP to write | La BIOS sabe la direccion base de la VRAM
	exx			;442d
	ld a,(00006h)		;442e   ; 0x0006 guarda el puerto de datos del VDP de esta maquina: no se supone
	ld c,a			;4431
	exx			;4432
	ex af,af'			;4433
	ret			;4434
L_4435:
	call 0c8d7h		;4435   ; DISCO: 13 bytes distintos del cartucho, con bytes de mas o de menos (tras ARRANCA_EL_VDP_Y_LA_VRAM)
	ld bc,04000h		;4438   ; 0x4000 bytes: la VRAM entera a cero
	ld e,c			;443b
	ld d,c			;443c
	call RELLENA_CON_CERO		;443d
MANDA_LOS_REGISTROS_DEL_VDP:		; Los ocho valores de 0x4451, uno por uno, con WRTVDP
	ld hl,04451h		;4440
	ld d,008h		;4443   ; Ocho registros, del 0 al 7
	ld c,000h		;4445
L_4447:
	ld b,(hl)			;4447
	call 00047h		;4448   ; BIOS WRTVDP - Writes data in the VDP-register
	inc hl			;444b
	inc c			;444c
	dec d			;444d
	jr nz,L_4447		;444e
	ret			;4450

; ----------------------------------------------------------------------
; DATOS registros_del_vdp: Los ocho valores que 0x4476 del cartucho manda al
;   VDP uno por uno con WRTVDP: R0=02 SCREEN 2, R1=E2, R2=0E nombres en
;   0x3800, R3=7F colores en 0x0000, R4=07 patrones en 0x2000, R5=76 atributos
;   de sprite en 0x3B00, R6=03 patrones de sprite en 0x1800, R7=E1 borde negro
;   0x4451..0x4459  (8 bytes)
DATA_registros_del_vdp:
	defb 002h	; 4451
	defb 0e2h	; 4452
	defb 00eh	; 4453
	defb 07fh	; 4454
	defb 007h	; 4455
	defb 076h	; 4456
	defb 003h	; 4457
	defb 0e1h	; 4458

; ======================================================================
; CODIGO 0x4459..0x44eb  (146 bytes)
; ======================================================================


LEE_EL_MANDO:		; Junta en B lo que diga el teclado y lo que diga el joystick del puerto 1
	call LEE_EL_TECLADO		;4459
	push af			;445c   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld e,08fh		;445d   ; 0x8F en el registro 15: el puerto 1
	call LEE_EL_JOYSTICK		;445f
	ld b,a			;4462
	pop af			;4463
	or b			;4464
	ld b,a			;4465
	ret			;4466
LEE_EL_JOYSTICK:		; El registro 15 del PSG elige el puerto y el 14 lo lee; llega al reves y sin los dos bits altos
	ld a,00fh		;4467
	call 00093h		;4469   ; BIOS WRTPSG - Writes data to PSG-register | El 15 elige el puerto
	ld a,00eh		;446c
	di			;446e
	call 00096h		;446f   ; BIOS RDPSG - Reads value from PSG-register | Y el 14 trae las cuatro flechas y los dos disparos
	ei			;4472
	cpl			;4473   ; Un cpl: en el PSG lo pulsado es un cero
	and 03fh		;4474
	ret			;4476
LEE_Y_APUNTA_EL_MANDO:		; Lee el mando y deja en E046, E047 y E048 lo pulsado, lo de antes y lo que acaba de pulsarse
	call LEE_EL_MANDO		;4477
	ld hl,0e048h		;447a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call LO_RECIEN_PULSADO		;447d
	ld a,b			;4480
LO_RECIEN_PULSADO:		; Guarda lo de ahora y lo de antes, y con un xor y un and deja solo los bits que acaban de bajar
	ld c,(hl)			;4481
	ld (hl),a			;4482
	xor c			;4483   ; Lo que ha cambiado
	and (hl)			;4484   ; Y de eso, lo que esta puesto: lo recien pulsado
	dec hl			;4485
	ld (hl),c			;4486
	dec hl			;4487
	ld (hl),a			;4488
	dec hl			;4489
	ret			;448a
LEE_EL_TECLADO:		; Las filas 7 y 8 del teclado, corridas hasta caer en los mismos bits que el joystick
	ld a,007h		;448b
	call 00141h		;448d   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | Fila 7: la flecha de arriba
	cpl			;4490   ; Un cpl: en el teclado lo pulsado tambien es un cero
	rrca			;4491
	and 020h		;4492
	ld e,a			;4494
	ld a,008h		;4495
	call 00141h		;4497   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | Fila 8: las otras tres flechas y el espacio
	cpl			;449a
	rrca			;449b
	rrca			;449c
	ld b,a			;449d
	and 004h		;449e
	or e			;44a0
	ld c,a			;44a1
	ld a,b			;44a2
	rrca			;44a3   ; Otras dos vueltas: los dos disparos
	rrca			;44a4
	ld b,a			;44a5
	and 018h		;44a6   ; Los dos bits de las flechas de abajo
	or c			;44a8
	ld c,a			;44a9
	ld a,b			;44aa
	rrca			;44ab   ; Y el ultimo, el de la derecha
	and 003h		;44ac
	or c			;44ae
	ret			;44af
EL_MANDO_DEL_TITULO:		; Lee mando y teclado y, si acaba de pulsarse algo, arranca la partida o se lleva al estado 3
	ld e,08fh		;44b0   ; El joystick del puerto 1
	call LEE_EL_JOYSTICK		;44b2
	ld d,a			;44b5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call LEE_EL_TECLADO		;44b6   ; Y encima, el teclado
	or d			;44b9
	ld hl,0e040h		;44ba   ; E040 lo de ahora y E041 lo de antes
	ld c,(hl)			;44bd
	ld (hl),a			;44be
	inc hl			;44bf
	ld (hl),c			;44c0
	ld b,a			;44c1
	xor c			;44c2   ; Y de ahi, lo recien pulsado
	and b			;44c3
	ret z			;44c4
	ld b,a			;44c5
	xor a			;44c6
	ld (0e004h),a		;44c7
	inc a			;44ca
	ld hl,0e000h		;44cb
	cp (hl)			;44ce   ; Solo cuando el estado es 1
	jr nz,L_44E1		;44cf
	ld a,b			;44d1
	cp 010h		;44d2   ; Por debajo del 0x10 no vale: hace falta el disparo
	ret c			;44d4
	ld a,040h		;44d5
	ld (0e002h),a		;44d7   ; 0x40 en E002: queda abierto el sonido
	ld hl,00003h		;44da   ; Estado 3 y submodo a cero
	ld (0e000h),hl		;44dd
	ret			;44e0
L_44E1:
	ld (hl),a			;44e1
	call SUENA_Y_ESPERA		;44e2
	call PINTA_EL_FONDO_DEL_TITULO		;44e5   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	jp L_4121		;44e8

; ----------------------------------------------------------------------
; DATOS flujo_4521: Flujo comprimido con su direccion de VRAM delante: 384
;   bytes de VRAM
;   0x44eb..0x4638  (333 bytes)
DATA_flujo_4521:
	defb 000h,076h,08bh,000h,01ch,022h,063h,063h,063h,022h,01ch,000h,018h,038h,004h,018h	; 44eb  .v..."ccc"...8..
	defb 0d1h,07eh,000h,03eh,063h,003h,00eh,03ch,070h,07fh,000h,03eh,063h,003h,00eh,003h	; 44fb  .~.>c..<p..>c...
	defb 063h,03eh,000h,00eh,01eh,036h,066h,066h,07fh,006h,000h,07fh,060h,07eh,063h,003h	; 450b  c>...6ff....`~c.
	defb 063h,03eh,000h,03eh,063h,060h,07eh,063h,063h,03eh,000h,07fh,063h,006h,00ch,018h	; 451b  c>.>c`~cc>..c...
	defb 018h,018h,000h,03eh,063h,063h,03eh,063h,063h,03eh,000h,03eh,063h,063h,03fh,003h	; 452b  ...>cc>cc>.>cc?.
	defb 063h,03eh,03ch,042h,099h,0a1h,0a1h,099h,042h,03ch,000h,000h,018h,018h,000h,000h	; 453b  c><B....B<......
	defb 018h,018h,010h,000h,090h,000h,000h,000h,026h,02ch,038h,028h,02eh,000h,000h,000h	; 454b  ........&,8(....
	defb 070h,080h,0b8h,088h,070h,004h,000h,001h,07eh,004h,000h,0c1h,01ch,036h,063h,063h	; 455b  p...p...~....6cc
	defb 07fh,063h,063h,000h,07eh,063h,063h,07eh,063h,063h,07eh,000h,03eh,063h,060h,060h	; 456b  .cc.~cc~cc~.>c``
	defb 060h,063h,03eh,000h,07ch,066h,063h,063h,063h,066h,07ch,000h,07fh,060h,060h,07eh	; 457b  `c>.|fcccf|..``~
	defb 060h,060h,07fh,000h,07fh,060h,060h,07eh,060h,060h,060h,000h,03eh,063h,060h,067h	; 458b  ``...``~```.>c`g
	defb 063h,063h,03fh,000h,063h,063h,063h,07fh,063h,063h,063h,000h,03ch,005h,018h,081h	; 459b  cc?.ccc.ccc.<...
	defb 03ch,009h,000h,088h,063h,066h,06ch,078h,07ch,06eh,067h,000h,006h,060h,093h,07fh	; 45ab  <...cflx|ng..`..
	defb 000h,063h,077h,07fh,07fh,06bh,063h,063h,000h,063h,073h,07bh,07fh,06fh,067h,063h	; 45bb  .cw..kcc.cs{.ogc
	defb 000h,03eh,005h,063h,0a3h,03eh,000h,07eh,063h,063h,063h,07eh,060h,060h,000h,03eh	; 45cb  .>.c.>.~ccc~``.>
	defb 063h,063h,063h,06fh,066h,03dh,000h,07eh,063h,063h,062h,07ch,066h,063h,000h,03eh	; 45db  cccof=.~ccb|fc.>
	defb 063h,060h,03eh,003h,063h,03eh,000h,07eh,006h,018h,001h,000h,006h,063h,082h,03eh	; 45eb  c`>.c>.~.....c.>
	defb 000h,004h,063h,08bh,036h,01ch,008h,000h,063h,063h,06bh,06bh,07fh,077h,022h,009h	; 45fb  ..c.6...cckk.w".
	defb 000h,087h,066h,066h,07eh,03ch,018h,018h,018h,010h,000h,0a0h,000h,000h,000h,054h	; 460b  ..ff~<.........T
	defb 038h,07ch,038h,054h,000h,000h,000h,054h,038h,07ch,038h,054h,000h,000h,000h,054h	; 461b  8|8T...T8|8T...T
	defb 038h,07ch,038h,054h,000h,000h,000h,054h,038h,07ch,038h,054h,000h	; 462b  8|8T...T8|8T.

; ----------------------------------------------------------------------
; DATOS rle_466E: Flujo comprimido con su direccion de VRAM delante: 368 bytes
;   de VRAM
;   0x4638..0x46bf  (135 bytes)
DATA_rle_466E:
	defb 0b8h,023h,098h,000h,000h,002h,037h,042h,032h,00ah,073h,000h,001h,001h,063h,055h	; 4638  .#....7B2.s...cU
	defb 055h,055h,053h,000h,001h,001h,053h,065h,045h,045h,043h,030h,000h,003h,000h,003h	; 4648  UUS...SeEEC0....
	defb 0ffh,005h,000h,085h,003h,007h,00fh,01eh,01ch,003h,000h,085h,0e0h,0f0h,0f8h,03ch	; 4658  ...............<
	defb 01ch,00ah,01ch,08eh,01eh,00fh,007h,003h,000h,000h,01ch,01ch,03ch,0f8h,0f0h,0e0h	; 4668  ............<...
	defb 000h,000h,030h,000h,088h,0f0h,0f0h,0f8h,0fch,07fh,03fh,00fh,003h,004h,000h,004h	; 4678  ..0.......?.....
	defb 0ffh,088h,00fh,00fh,01fh,03fh,0feh,0fch,0f0h,0c0h,008h,0f0h,008h,00fh,040h,000h	; 4688  .....?........@.
	defb 038h,000h,098h,000h,03ch,066h,0c3h,0c3h,0c3h,066h,03ch,082h,0c6h,06ch,038h,038h	; 4698  8...<f...f<..l88
	defb 06ch,0c6h,082h,008h,00ch,07eh,07fh,07fh,07eh,00ch,008h,008h,000h,088h,010h,030h	; 46a8  l....~..~......0
	defb 07eh,0feh,0feh,07eh,030h,010h,000h	; 46b8

; ----------------------------------------------------------------------
; DATOS rle_46F5: Flujo comprimido con su direccion de VRAM delante: 368 bytes
;   de VRAM
;   0x46bf..0x46dc  (29 bytes)
DATA_rle_46F5:
	defb 0b8h,003h,048h,0f0h,060h,070h,004h,08ah,004h,080h,002h,000h,002h,00ah,004h,080h	; 46bf  ..H.`p..........
	defb 004h,08ah,004h,080h,010h,08ah,078h,000h,018h,080h,010h,0f0h,000h	; 46cf  ......x......

; ----------------------------------------------------------------------
; DATOS lista_4712: Los rotulos fijos del marcador: HI, YOU, SCORE, WORLD
;   RECORD y QUALIFY. Descifrada con tools/textos.py (el numero de tile no es
;   el ASCII): «HI / YOU /  ....SCORE......WORLD RECORD... / QUALIFY»
;   0x46dc..0x4713  (55 bytes)
DATA_lista_4712:
	defb 023h,038h,028h,029h,0feh,043h,038h,069h,05fh,065h,0feh,000h,038h,000h,08fh,081h	; 46dc  #8().C8i_e..8...
	defb 080h,080h,063h,053h,05fh,062h,055h,080h,080h,080h,082h,081h,080h,067h,05fh,062h	; 46ec  ..cS_bU......g_b
	defb 05ch,054h,000h,062h,055h,053h,05fh,062h,054h,080h,082h,090h,0feh,070h,038h,061h	; 46fc  \T.bUS_bT....p8a
	defb 065h,051h,05ch,059h,056h,069h,0ffh	; 470c

; ----------------------------------------------------------------------
; DATOS rle_4749: Flujo comprimido con su direccion de VRAM delante: 224 bytes
;   de VRAM
;   0x4713..0x475b  (72 bytes)
DATA_rle_4749:
	defb 020h,038h,083h,000h,08fh,083h,00ah,000h,082h,083h,083h,00eh,000h,086h,083h,090h	; 4713   8..............
	defb 000h,000h,08fh,083h,00ah,000h,082h,083h,084h,00eh,080h,086h,085h,090h,000h,000h	; 4723  ................
	defb 08fh,084h,00ah,080h,081h,085h,010h,000h,084h,090h,000h,000h,08fh,01ch,000h,084h	; 4733  ................
	defb 090h,000h,000h,08fh,01ch,000h,084h,090h,000h,000h,08fh,01ch,000h,084h,090h,000h	; 4743  ................
	defb 000h,08ch,01ch,08dh,082h,08eh,000h,000h	; 4753  ........

; ----------------------------------------------------------------------
; DATOS nombres_de_las_pruebas: Tres filas de dieciseis tiles que 0x4392 del
;   cartucho sube tal cual a la VRAM, dos filas de separacion entre ellas:
;   SKEET SHOOTING, ARCHERY y WEIGHT LIFTING. Descifradas con tools/textos.py
;   (el numero de tile no es el ASCII)
;   0x475b..0x478b  (48 bytes)
DATA_nombres_de_las_pruebas:
	defb 03ch,000h,033h,02bh,025h,025h,034h,000h,033h,028h,02fh,02fh,034h,029h,02eh,027h	; 475b  <.3+%%4.3(//4).'
	defb 03ch,000h,021h,032h,023h,028h,025h,032h,039h,000h,000h,000h,000h,000h,000h,000h	; 476b  <.!2#(%29.......
	defb 03ch,000h,037h,025h,029h,027h,028h,034h,000h,02ch,029h,026h,034h,029h,02eh,027h	; 477b  <.7%)'(4.,)&4).'

; ----------------------------------------------------------------------
; DATOS lista_47C1: La otra mitad del titulo, esta si en formato lista para
;   PINTA_LISTA: PUSH SPACE KEY TO START y KONAMI 1984
;   0x478b..0x47b4  (41 bytes)
DATA_lista_47C1:
	defb 064h,03ah,0e0h,0e5h,0e3h,0d8h,000h,0e3h,0e0h,0d1h,0d3h,0d5h,000h,0dbh,0d5h,0e9h	; 478b  d:..............
	defb 000h,0e4h,0dfh,000h,0e3h,0e4h,0d1h,0e2h,0e4h,0feh,00ah,039h,01ah,02bh,02fh,02eh	; 479b  ...........9.+/.
	defb 021h,02dh,029h,000h,011h,019h,018h,014h,0ffh	; 47ab  !-)......

; ----------------------------------------------------------------------
; DATOS lista_47EA: GAME OVER. Descifrada con tools/textos.py (el numero de
;   tile no es el ASCII): «GAME OVER»
;   0x47b4..0x47c0  (12 bytes)
DATA_lista_47EA:
	defb 08ch,039h,027h,021h,02dh,025h,000h,02fh,036h,025h,032h,0ffh	; 47b4  .9'!-%./6%2.

; ----------------------------------------------------------------------
; DATOS lista_47F6: El rotulo VIDEO CARTRIDGE del arranque. Descifrada con
;   tools/textos.py (el numero de tile no es el ASCII): «. VIDEO CARTRIDGE .»
;   0x47c0..0x47d6  (22 bytes)
DATA_lista_47F6:
	defb 066h,039h,020h,000h,036h,029h,024h,025h,02fh,000h,023h,021h,032h,034h,032h,029h	; 47c0  f9 .6)$%/.#!242)
	defb 024h,027h,025h,000h,020h,0ffh	; 47d0

; ----------------------------------------------------------------------
; DATOS lista_480C: El logotipo HYPER SPORTS 2, que son tiles y no letras:
;   cinco filas de codigos de tile con sus saltos de casilla. Descifrada con
;   tools/textos.py (el numero de tile no es el ASCII): «01 / 25.....ABCD. /
;   26EFGHIJKLMN. / 24OPQRSTUVWX... / 24YZ............ / 34789 / ..»
;   0x47d6..0x482c  (86 bytes)
DATA_lista_480C:
	defb 02ch,038h,0c0h,0c1h,0feh,04bh,038h,0c2h,0c5h,0cch,0cdh,0ceh,0cfh,0d0h,0d1h,0d2h	; 47d6  ,8...K8.........
	defb 0d3h,0d4h,0f4h,0feh,06ah,038h,0c2h,0c6h,0d5h,0d6h,0d7h,0d8h,0d9h,0dah,0dbh,0dch	; 47e6  ....j8..........
	defb 0ddh,0deh,0f5h,0feh,089h,038h,0c2h,0c4h,0dfh,0e0h,0e1h,0e2h,0e3h,0e4h,0e5h,0e6h	; 47f6  .....8..........
	defb 0e7h,0e8h,0f6h,0f8h,0f9h,0feh,0a8h,038h,0c2h,0c4h,0e9h,0eah,0ebh,0ech,0edh,0eeh	; 4806  .......8........
	defb 0efh,0f0h,0f1h,0f2h,0f3h,0f7h,0fah,0fbh,0feh,0c8h,038h,0c3h,0c4h,0c7h,0c8h,0c9h	; 4816  ..........8.....
	defb 0feh,0e9h,038h,0cah,0cbh,0ffh	; 4826

; ----------------------------------------------------------------------
; DATOS flujo_del_titulo: Flujo comprimido con su direccion de VRAM delante,
;   481 bytes de VRAM: lo suelta 0x4236 con un `jp` al descompresor
;   0x482c..0x49f9  (461 bytes)
DATA_flujo_del_titulo:
	defb 000h,066h,005h,000h,09bh,001h,003h,007h,000h,010h,020h,060h,0c0h,0c0h,080h,080h	; 482c  .f........ `....
	defb 001h,003h,007h,00fh,01fh,03fh,07fh,0ffh,0ffh,07fh,03fh,01fh,00fh,007h,003h,001h	; 483c  .....?....?.....
	defb 008h,0ffh,086h,00fh,01fh,03eh,07eh,0fch,0fch,008h,0ffh,002h,0fdh,002h,0f0h,006h	; 484c  .....>~.........
	defb 0ffh,002h,000h,003h,0ffh,082h,0f8h,0c0h,003h,000h,082h,0feh,0e0h,004h,000h,084h	; 485c  ................
	defb 0ffh,07fh,03eh,018h,004h,000h,082h,0f8h,0c0h,006h,000h,002h,01fh,003h,03fh,0abh	; 486c  ..>...........?.
	defb 07eh,0feh,0feh,0bfh,0bfh,01fh,01fh,00fh,00fh,00fh,007h,00fh,01fh,0bfh,0feh,0fch	; 487c  ~...............
	defb 0f8h,0f0h,0e0h,0dfh,09fh,03fh,03eh,03eh,07ch,07ch,07fh,0feh,0ffh,0ffh,00fh,00fh	; 488c  .....?>>||......
	defb 01fh,01fh,0feh,01fh,01fh,0bfh,0bfh,03eh,07eh,07fh,07fh,003h,0ffh,003h,000h,09ch	; 489c  .......>~.......
	defb 0feh,0fch,0bfh,03fh,07fh,07ch,07ch,0f8h,0f8h,0fbh,0fch,0feh,0ffh,01fh,01eh,03eh	; 48ac  ...?.||........>
	defb 03eh,0fch,0ffh,0f0h,0e0h,0e1h,0c1h,0c3h,083h,087h,0fch,0fch,003h,0f8h,003h,0f0h	; 48bc  >...............
	defb 081h,007h,003h,00fh,003h,01fh,083h,03fh,0c0h,0c0h,003h,081h,086h,003h,003h,007h	; 48cc  .......?........
	defb 0ffh,0ffh,0f8h,003h,0f0h,084h,0e0h,0e0h,0feh,0fch,003h,001h,088h,003h,003h,007h	; 48dc  ................
	defb 0ffh,0fch,0fch,0f8h,0f8h,003h,0ffh,082h,0fdh,001h,003h,003h,09dh,0f7h,0e7h,0efh	; 48ec  ................
	defb 0f3h,0f7h,0f7h,0e3h,0e1h,0e0h,0c0h,0c0h,0fch,0f8h,0e0h,0f0h,0f8h,0fch,07eh,03fh	; 48fc  ..............~?
	defb 0f8h,0f8h,0f3h,0f7h,0e7h,0c7h,0cfh,08fh,000h,000h,003h,0ffh,082h,08fh,080h,003h	; 490c  ................
	defb 000h,093h,01fh,09fh,0bfh,03ch,03ch,078h,000h,000h,0f0h,0f9h,0fdh,03dh,03bh,07bh	; 491c  .....<<x.....=.{
	defb 000h,000h,07fh,0ffh,0ffh,003h,0c7h,0a2h,000h,000h,08fh,0cfh,0dfh,0deh,09eh,0bch	; 492c  ................
	defb 000h,000h,0f8h,0fch,0feh,01eh,01ch,03ch,000h,000h,07fh,07fh,0ffh,00fh,00fh,01fh	; 493c  .......<........
	defb 000h,000h,0fdh,0fbh,0fbh,083h,007h,007h,000h,000h,003h,0ffh,083h,0c7h,0c0h,080h	; 494c  ................
	defb 003h,0ffh,09ah,0feh,0feh,0fch,0f8h,0f8h,09fh,00fh,000h,000h,03ch,03fh,07fh,03fh	; 495c  ............<?.?
	defb 0fch,0feh,03eh,03ch,07ch,0f9h,0f9h,0f3h,07fh,07fh,0ffh,0f0h,0f0h,003h,0e0h,083h	; 496c  ..><|...........
	defb 0f3h,0f7h,0e7h,003h,00fh,082h,007h,003h,003h,08fh,08ah,01eh,01eh,0feh,0fch,0f8h	; 497c  ................
	defb 03dh,03dh,07bh,07bh,079h,003h,0f0h,08ah,0f8h,0f8h,0f0h,0c0h,0e0h,0f0h,078h,03ch	; 498c  =={{y.........x<
	defb 01eh,01eh,003h,03ch,0a1h,07ch,078h,0f8h,00fh,007h,000h,000h,01eh,01fh,03fh,01fh	; 499c  ...<.|x.......?.
	defb 0feh,0ffh,01fh,03eh,03eh,0fch,0fch,0f8h,000h,0feh,000h,000h,0fch,000h,000h,0f8h	; 49ac  ...>>...........
	defb 000h,000h,0e0h,000h,000h,0f0h,004h,000h,0aeh,080h,0c0h,0c0h,080h,0feh,000h,000h	; 49bc  ................
	defb 0f8h,000h,000h,0f0h,000h,000h,0ffh,003h,007h,00fh,00fh,01fh,01fh,000h,000h,0fch	; 49cc  ................
	defb 0feh,0ffh,09fh,01fh,01fh,03eh,07eh,001h,003h,00fh,01fh,03fh,03fh,07fh,07fh,0fch	; 49dc  .....>~....??...
	defb 0f0h,0e0h,080h,000h,0fch,0f8h,0f8h,080h,0c0h,047h,081h,0a4h,000h	; 49ec  .........G...

; ----------------------------------------------------------------------
; DATOS guion_del_titulo: El guion que 0x420B recorre byte a byte: una cuenta
;   y, segun su bit 7, copia ocho bytes o los rellena; el 0x00 del final lo
;   cierra. Es lo que va montando la pantalla del titulo detras del flujo
;   comprimido de 0x482C
;   0x49f9..0x4a2f  (54 bytes)
DATA_guion_del_titulo:
	defb 08ch,0f0h,009h,0f0h,0f4h,0f0h,0f0h,0f4h	; 49f9  ........
	defb 0f0h,0f0h,0f4h,00ah,0f0h,0f0h,0f4h,0f0h	; 4a01  ........
	defb 0f0h,0f4h,0f0h,0f0h,00ah,0f4h,0f0h,0f0h	; 4a09  ........
	defb 0f6h,0f0h,0f0h,0f6h,0f0h,00bh,0f0h,0f6h	; 4a11  ........
	defb 0f0h,0f0h,0f6h,0f0h,0f0h,0f6h,082h,040h	; 4a19  .......@
	defb 001h,004h,0f0h,0f0h,0f6h,0f0h,0f0h,060h	; 4a21  .......`
	defb 0f0h,081h,060h,084h,0a0h,000h	; 4a29

; ======================================================================
; CODIGO 0x4a2f..0x4a7f  (80 bytes)
; ======================================================================


PREPARA_LA_CORTINILLA:		; Deja 17 pasos en E00D y el cursor de la cortinilla en la fila 21, y carga los tiles del logotipo
	ld a,011h		;4a2f   ; Diecisiete filas por subir
	ld (0e007h),a		;4a31   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld hl,03aaah		;4a34   ; Fila 21, columna 10: por donde empieza
	ld (0e00bh),hl		;4a37
	ld de,04a7fh		;4a3a
	ld hl,06300h		;4a3d
	call DESCOMPRIME_TRES_TERCIOS		;4a40
	ld hl,00300h		;4a43   ; Blanco sobre transparente en 0xD0 casillas de color de los tres tercios
	ld bc,000d0h		;4a46
	ld a,0f0h		;4a49
	jp RELLENA_TRES_TERCIOS		;4a4b
SUBE_EL_LOGOTIPO:		; Una fila mas arriba por llamada: pinta las tres tiras del logotipo y borra el rastro
	ld hl,(0e00bh)		;4a4e   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | El cursor sube 32 casillas: una fila
	ld de,0ffe0h		;4a51
	add hl,de			;4a54
	ld (0e00bh),hl		;4a55
	ld a,060h		;4a58   ; Tres tiles arriba, doce en medio y doce abajo
	ld b,003h		;4a5a
	call TIRA_DE_TILES		;4a5c
	ld bc,00b0ch		;4a5f
	call TIRA_DE_TILES		;4a62
	ld b,c			;4a65
	call TIRA_DE_TILES		;4a66
	call RELLENA_CON_CERO		;4a69   ; Y doce ceros debajo, que borran lo que dejo la vuelta anterior
	ld hl,0e007h		;4a6c
	dec (hl)			;4a6f   ; E00D cuenta las diecisiete filas; al llegar a cero, se acabo
	ret			;4a70
TIRA_DE_TILES:		; B tiles consecutivos desde A, y luego baja una fila
	push hl			;4a71
L_4A72:
	call VPOKE		;4a72   ; El codigo de tile sube con la columna
	inc hl			;4a75
	inc a			;4a76
	djnz L_4A72		;4a77
	pop de			;4a79
	ld hl,00020h		;4a7a   ; Treinta y dos: la fila de debajo, para la llamada siguiente
	add hl,de			;4a7d
	ret			;4a7e

; ----------------------------------------------------------------------
; DATOS tiles_del_logotipo: Flujo comprimido SIN direccion delante: los tiles
;   con los que se dibuja el logotipo HYPER SPORTS 2, que 0x4A70 del cartucho
;   mete en los TRES tercios desde la VRAM 0x2300
;   0x4a7f..0x4b12  (147 bytes)
DATA_tiles_del_logotipo:
	defb 00eh,000h,082h,007h,00fh,006h,000h,082h,0f8h,0f0h,004h,03eh,004h,03fh,090h,01fh	; 4a7f  ...........>.?..
	defb 03fh,07fh,0ffh,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h,000h,000h,03eh,03eh,005h	; 4a8f  ?............>>.
	defb 000h,083h,01fh,07fh,0fbh,005h,000h,083h,00fh,0cfh,0efh,005h,000h,083h,078h,0fch	; 4a9f  ..............x.
	defb 0bch,005h,000h,083h,03fh,07fh,0f3h,005h,000h,083h,087h,0c7h,0c7h,005h,000h,083h	; 4aaf  ....?...........
	defb 0bch,0feh,0dfh,005h,000h,08dh,078h,0fch,0bch,060h,0f0h,0f0h,060h,000h,0f0h,0f0h	; 4abf  ......x..`..`...
	defb 0f0h,03fh,03fh,006h,03eh,090h,0f8h,0fch,0feh,07fh,03fh,01fh,00fh,007h,03eh,03eh	; 4acf  .??.>.....?...>>
	defb 03eh,07eh,0fch,0fch,0f8h,0e0h,005h,0f1h,083h,0fbh,07fh,01fh,006h,0efh,082h,0cfh	; 4adf  >~..............
	defb 00fh,008h,01eh,088h,0e1h,003h,03fh,0f1h,0e1h,0f3h,07fh,01eh,008h,0e7h,008h,08fh	; 4aef  ......?.........
	defb 008h,01eh,082h,0f1h,0f2h,004h,0f5h,08ah,0f2h,0f1h,0e0h,010h,0c8h,068h,0c8h,028h	; 4aff  .............h.(
	defb 010h,0e0h,000h	; 4b0f

; ======================================================================
; CODIGO 0x4b12..0x4b4a  (56 bytes)
; ======================================================================


MONTA_LA_PRUEBA:		; Borra la RAM del juego, deja tres intentos y llama a lo que monta la prueba que toque
	call CARGA_LOS_TRES_FLUJOS		;4b12
	ld hl,0e081h		;4b15
	ld de,0e082h		;4b18
	ld bc,0017eh		;4b1b   ; 0x17E bytes desde E081 a cero, de un ldir que se copia a si mismo
	xor a			;4b1e
	ld (hl),a			;4b1f
	ldir		;4b20
	ld hl,0e090h		;4b22
	ld de,0e091h		;4b25
	ld bc,00017h		;4b28   ; Y 0x18 bytes desde E090 a 0xFF
	dec a			;4b2b
	ld (hl),a			;4b2c
	ldir		;4b2d
	ld (0e073h),a		;4b2f
	ld a,(0e070h)		;4b32
	and a			;4b35
	ld a,003h		;4b36   ; Tres intentos, salvo que E070 este a cero: entonces dos
	jr nz,L_4B3B		;4b38
	dec a			;4b3a
L_4B3B:
	ld (0e072h),a		;4b3b
	xor a			;4b3e
	ld (0e071h),a		;4b3f
	ld a,(0e080h)		;4b42
	and 003h		;4b45   ; Los dos bits bajos de E080: la prueba, y su tabla detras
	call DESPACHA		;4b47   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_de_4B80: Las 3 palabras del despacho de 0x4B47, pegadas detras
;   de su call: 0x4C2B 0x4C6A 0x4C3E. Cierra clavada contra su destino mas
;   bajo hacia delante
;   0x4b4a..0x4b50  (6 bytes)
DATA_tabla_de_4B80:
	defb 02bh,04ch,06ah,04ch,03eh,04ch	; 4b4a

; ======================================================================
; CODIGO 0x4b50..0x4b7b  (43 bytes)
; ======================================================================


PREPARA_EL_INTENTO:		; Pone a cero los puntos del intento y la RAM de 0xE100, y llama a lo que arranca la prueba
	xor a			;4b50
	ld (0e08dh),a		;4b51
	ld hl,0e087h		;4b54   ; Los tres bytes de los puntos de este intento
	ld (hl),a			;4b57
	inc hl			;4b58
	ld (hl),a			;4b59
	inc hl			;4b5a
	ld (hl),a			;4b5b
	ld (0e08ah),a		;4b5c
	ld hl,0e100h		;4b5f
	ld de,0e101h		;4b62
	ld (hl),a			;4b65
	ld bc,00100h		;4b66   ; 0x100 bytes de E100 a cero
	ldir		;4b69
	ld hl,0e07dh		;4b6b
	ld (hl),a			;4b6e
	inc hl			;4b6f
	ld a,004h		;4b70   ; E07E = 4
	ld (hl),a			;4b72
	ld a,(0e080h)		;4b73
	and 003h		;4b76   ; Otra vez la prueba, con su tabla propia
	call DESPACHA		;4b78   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_de_4BB1: Las 3 palabras del despacho de 0x4B78, pegadas detras
;   de su call: 0x4B81 0x4BEF 0x4BC5. Cierra clavada contra su destino mas
;   bajo hacia delante
;   0x4b7b..0x4b81  (6 bytes)
DATA_tabla_de_4BB1:
	defb 081h,04bh,0efh,04bh,0c5h,04bh	; 4b7b

; ======================================================================
; CODIGO 0x4b81..0x4bbd  (60 bytes)
; ======================================================================


ARRANCA_SKEET:		; La primera prueba: deja la ventana en E142, el ritmo en E1A6 y las dos fichas de sprite
	ld a,00eh		;4b81
	ld (0e160h),a		;4b83
	ld a,(0e080h)		;4b86
	cp 01ch		;4b89   ; Por encima de 0x1C se clava en 0x18
	jr c,L_4B8F		;4b8b
	ld a,018h		;4b8d
L_4B8F:
	add a,a			;4b8f   ; Por ocho y quedandose los tres bits altos
	add a,a			;4b90   ; Por cuatro y sin los bits bajos
	add a,a			;4b91
	and 0e0h		;4b92
	ld hl,001c0h		;4b94   ; Y sumado a 0x01C0: la velocidad de partida
	call HL_MAS_A		;4b97
	ld (0e142h),hl		;4b9a
	ld a,015h		;4b9d   ; E1A6 a 0x15
	ld (0e1a6h),a		;4b9f
	ld a,002h		;4ba2   ; Y E172 a dos
	ld (0e172h),a		;4ba4
	ld b,040h		;4ba7   ; Los 0x40 bytes de fichas de sprite a 0xE0, que las aparca
	ld hl,0e0c0h		;4ba9
APARCA_LAS_FICHAS:		; Deja 0xE0 en los 0x40 bytes de fichas
	ld (hl),0e0h		;4bac   ; 0xE0 en las Y: las fichas se van de la pantalla
	inc hl			;4bae
	djnz APARCA_LAS_FICHAS		;4baf
	ld hl,04bbdh		;4bb1
	ld de,0e0c0h		;4bb4
	ld bc,00008h		;4bb7   ; Ocho bytes: dos fichas
	ldir		;4bba
	ret			;4bbc

; ----------------------------------------------------------------------
; DATOS ocho_a_e0c0: Los ocho bytes que 0x4BB1 copia con un ldir a 0xE0C0: dos
;   fichas de sprite
;   0x4bbd..0x4bc5  (8 bytes)
DATA_ocho_a_e0c0:
	defb 090h,090h,004h,006h	; 4bbd
	defb 090h,060h,004h,006h	; 4bc1

; ======================================================================
; CODIGO 0x4bc5..0x4c07  (66 bytes)
; ======================================================================


ARRANCA_WEIGHT:		; La tercera: pone el ritmo, la barra en E120 y los valores de arranque
	xor a			;4bc5
	ld (0e004h),a		;4bc6
	ld a,030h		;4bc9
	ld (0e1a6h),a		;4bcb   ; 0x30 de ritmo: mas lento que el skeet
	ld a,(0e075h)		;4bce
	ld (0e110h),a		;4bd1
	ld hl,005ffh		;4bd4   ; E120 y E121, con 0x05FF
	ld (0e120h),hl		;4bd7   ; E120 y E121, el reloj de la prueba
	ld a,020h		;4bda
	ld (0e122h),a		;4bdc
	ld a,017h		;4bdf   ; E107 arranca en 0x17
	ld (0e107h),a		;4be1
	ld a,002h		;4be4
	ld (0e104h),a		;4be6   ; E104, el patron de partida
	ld a,0f2h		;4be9   ; E089, la marca a batir
	ld (0e089h),a		;4beb
	ret			;4bee
ARRANCA_ARCHERY:		; La segunda: las ocho fichas de sprite de 0x4C07 y los valores de la flecha
	ld hl,04c07h		;4bef   ; Las ocho fichas de sprite de 0x4C07
	ld de,0e0c0h		;4bf2
	ld bc,00020h		;4bf5   ; 0x20 bytes: ocho fichas
	ldir		;4bf8
	ld a,003h		;4bfa
	ld (0e145h),a		;4bfc   ; E145 = 3: los tres centros que hay que clavar para que salga el secreto
	ld a,007h		;4bff
	ld (0e111h),a		;4c01   ; E111 = 7
	jp ARRANCA_LA_CEREMONIA		;4c04

; ----------------------------------------------------------------------
; DATOS treinta_y_dos_a_e0c0: Los 0x20 bytes que 0x4BEF copia con un ldir a
;   0xE0C0: ocho fichas de sprite
;   0x4c07..0x4c27  (32 bytes)
DATA_treinta_y_dos_a_e0c0:
	defb 0c0h,010h,010h,001h	; 4c07
	defb 028h,0e8h,004h,006h	; 4c0b
	defb 028h,0e8h,000h,004h	; 4c0f
	defb 038h,0e8h,020h,006h	; 4c13
	defb 038h,0e8h,01ch,004h	; 4c17
	defb 048h,0e8h,014h,004h	; 4c1b
	defb 048h,0e8h,014h,004h	; 4c1f
	defb 073h,01bh,00ch,00fh	; 4c23

; ----------------------------------------------------------------------
; DATOS cuatro_detras_de_las_fichas: Los cuatro bytes que quedan detras de las
;   ocho fichas de sprite de 0x4C07 (F1 F2 F2 F2). El ldir de 0x4BEF no los
;   alcanza -copia 0x20- y ninguna instruccion los apunta
;   0x4c27..0x4c2b  (4 bytes)
DATA_cuatro_detras_de_las_fichas:
	defb 0f1h,0f2h,0f2h,0f2h	; 4c27

; ======================================================================
; CODIGO 0x4c2b..0x4c38  (13 bytes)
; ======================================================================


PREPARA_MARCADOR_SKEET:		; Coge el liston de la tabla de 0x4C38 y apunta E08B a E059
	ld hl,04c38h		;4c2b
	call LISTON_POR_VUELTA		;4c2e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e059h		;4c31
	ld (0e08bh),hl		;4c34
	ret			;4c37

; ----------------------------------------------------------------------
; DATOS dificultad_del_weight: Seis bytes que 0x4C77 indexa con (0xE080)
;   desplazado dos bits y topado en 5: 0x20, 0x30, 0x35, 0x40, 0x42, 0x45.
;   Suben con la vuelta, asi que es el liston que hay que levantar
;   0x4c38..0x4c3e  (6 bytes)
DATA_dificultad_del_weight:
	defb 020h,030h,035h	; 4c38
	defb 040h,042h,045h	; 4c3b

; ======================================================================
; CODIGO 0x4c3e..0x4c8c  (78 bytes)
; ======================================================================


PREPARA_MARCADOR_WEIGHT:		; El peso de partida sale de la tabla de 0x6F12, indexada por la vuelta
	ld a,(0e080h)		;4c3e
	rra			;4c41   ; E080 desplazado dos bits: la vuelta, no la prueba
	rra			;4c42
	and 03fh		;4c43
	cp 008h		;4c45   ; Por encima de la octava vuelta se clava en la septima
	jr c,L_4C4B		;4c47
	ld a,007h		;4c49
L_4C4B:
	and 007h		;4c4b
	ld (0e075h),a		;4c4d
	ld hl,06f12h		;4c50   ; La tabla de pesos, por dos porque son palabras
	add a,a			;4c53   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call HL_MAS_A		;4c54
	ld e,(hl)			;4c57
	inc hl			;4c58
	ld d,(hl)			;4c59
	ld hl,0e084h		;4c5a
	ld (hl),e			;4c5d
	inc hl			;4c5e
	ld (hl),d			;4c5f
	inc hl			;4c60
	ld (hl),0f2h		;4c61   ; 0xF2 en el tercer byte
	ld hl,0e053h		;4c63
	ld (0e08bh),hl		;4c66
	ret			;4c69
PREPARA_MARCADOR_ARCHERY:		; Apunta E08B a E056 y coge su liston de la tabla de 0x4C8C
	xor a			;4c6a
	ld (0e205h),a		;4c6b
	ld hl,0e056h		;4c6e
	ld (0e08bh),hl		;4c71
	ld hl,04c8ch		;4c74
LISTON_POR_VUELTA:		; Saca de la tabla de HL el liston de esta vuelta y lo deja en E085
	ld a,(0e080h)		;4c77
	rra			;4c7a   ; Otra vez la vuelta: E080 sin los dos bits de la prueba
	rra			;4c7b
	and 03fh		;4c7c
	cp 005h		;4c7e   ; De la sexta en adelante, el liston ya no sube
	jr c,L_4C84		;4c80
	ld a,005h		;4c82
L_4C84:
	call HL_MAS_A		;4c84
	ld a,(hl)			;4c87
	ld (0e085h),a		;4c88
	ret			;4c8b

; ----------------------------------------------------------------------
; DATOS dificultad_del_archery: Los seis de la otra prueba, con el mismo
;   indice: 0x25, 0x28, 0x32, 0x35, 0x38, 0x40
;   0x4c8c..0x4c92  (6 bytes)
DATA_dificultad_del_archery:
	defb 025h,028h,032h	; 4c8c
	defb 035h,038h,040h	; 4c8f

; ======================================================================
; CODIGO 0x4c92..0x4c9a  (8 bytes)
; ======================================================================


UN_FOTOGRAMA_DE_LA_PRUEBA:		; Despacha al fotograma de la prueba que toque, por los dos bits bajos de E080
	ld a,(0e080h)		;4c92
	and 003h		;4c95
	call DESPACHA		;4c97   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_de_4CD0: Las 3 palabras del despacho de 0x4C97, pegadas detras
;   de su call: 0x4E84 0x5257 0x5111. Cierra clavada contra su destino mas
;   bajo hacia delante
;   0x4c9a..0x4ca0  (6 bytes)
DATA_tabla_de_4CD0:
	defb 084h,04eh,057h,052h,011h,051h	; 4c9a

; ======================================================================
; CODIGO 0x4ca0..0x4cc5  (37 bytes)
; ======================================================================


PINTA_LA_MARCA:		; Pinta el numero de DE; por encima de 0xA0 son dos cifras y una unidad de dos tiles
	ld a,(de)			;4ca0   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld b,003h		;4ca1
	cp 0a0h		;4ca3   ; Por debajo de 0xA0 van las tres cifras de siempre
	jp c,PINTA_CIFRAS_SIN_CEROS		;4ca5
	dec de			;4ca8
	cp 0ffh		;4ca9   ; 0xFF: no hay marca que pintar
	jr z,L_4CBC		;4cab
	dec b			;4cad
	call PINTA_CIFRAS_SIN_CEROS		;4cae
	ld a,01eh		;4cb1   ; Los tiles 0x1E y 0x1F: la unidad que va detras del numero
	call VPOKE		;4cb3
	inc hl			;4cb6
	ld a,01fh		;4cb7
	jp VPOKE		;4cb9
L_4CBC:
	dec de			;4cbc
	dec de			;4cbd
	ret			;4cbe
REPINTA_LOS_INTENTOS:		; La lista de 0x4CC5: YOU y los tres intentos
	ld de,04cc5h		;4cbf
	jp PINTA_LISTA		;4cc2

; ----------------------------------------------------------------------
; DATOS lista_4CFB: YOU y los tres intentos, que es lo que se repinta al
;   cambiar de intento. Descifrada con tools/textos.py (el numero de tile no
;   es el ASCII): «YOU / 1.TRY / 2.TRY / 3.TRY»
;   0x4cc5..0x4ce3  (30 bytes)
DATA_lista_4CFB:
	defb 0a3h,038h,039h,02fh,035h,0feh,091h,038h,011h,077h,034h,032h,039h,0feh,0b1h,038h	; 4cc5  .89/5..8.w429..8
	defb 012h,078h,034h,032h,039h,0feh,0d1h,038h,013h,079h,034h,032h,039h,0ffh	; 4cd5  .x429..8.y429.

; ======================================================================
; CODIGO 0x4ce3..0x4d5e  (123 bytes)
; ======================================================================


PINTA_LAS_MARCAS:		; El liston de la prueba, la marca de la vuelta y la del intento
	ld hl,03833h		;4ce3   ; Fila 1, columna 19
	ld a,(0e080h)		;4ce6
	and 003h		;4ce9
	ld b,a			;4ceb
	add a,a			;4cec   ; Por tres y en negativo: cada prueba tiene su liston tres bytes mas abajo de E05B
	add a,b			;4ced
	neg		;4cee
	ld de,0e05bh		;4cf0
	add a,e			;4cf3
	ld e,a			;4cf4
	call PINTA_LA_MARCA		;4cf5
	ld hl,03877h		;4cf8   ; Fila 3, columna 23: la marca de la vuelta
	ld de,0e086h		;4cfb   ; La marca de E086
	call PINTA_LA_MARCA		;4cfe
PINTA_LA_MARCA_DEL_INTENTO:		; La de E092, en la fila 5, y el rotulo de la vuelta
	ld hl,038a7h		;4d01   ; Fila 5, columna 7
	ld de,0e092h		;4d04
	call PINTA_LA_MARCA		;4d07
	call PINTA_EL_AVISO		;4d0a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
PINTA_LOS_TRES_INTENTOS:		; Las tres marcas de E09E, una por fila
	ld hl,03897h		;4d0d   ; Fila 4, columna 23
	ld de,0e09eh		;4d10
	ld b,003h		;4d13   ; Tres intentos
L_4D15:
	push bc			;4d15
	push hl			;4d16
	call PINTA_LA_MARCA		;4d17
	pop hl			;4d1a
	ld a,020h		;4d1b   ; Treinta y dos: la fila de abajo
	add a,l			;4d1d
	ld l,a			;4d1e
	pop bc			;4d1f
	djnz L_4D15		;4d20
	ret			;4d22
ESPERA_O_REPINTA:		; Mientras E08A este puesto, hace parpadear las marcas; si no, espera al sonido y suena el aviso
	ld hl,0e08ah		;4d23
	ld a,(hl)			;4d26
	and a			;4d27
	jr z,AVISA_Y_ESPERA		;4d28   ; Con E08A a cero se pasa a la espera de abajo
	ld a,(0e08dh)		;4d2a
	and a			;4d2d
	jr z,L_4D40		;4d2e
	ld a,(0e003h)		;4d30
	bit 4,a		;4d33   ; Bit 4 del contador: 16 fotogramas con las marcas y 16 sin
	push af			;4d35
	call nz,PINTA_LAS_MARCAS		;4d36
	ld de,04d5eh		;4d39   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	pop af			;4d3c
	call z,DESCOMPRIME_CON_DIRECCION		;4d3d
L_4D40:
	ld a,(0e012h)		;4d40   ; Y con el canal callado, se repintan
	and a			;4d43
	push af			;4d44
	call z,PINTA_LAS_MARCAS		;4d45
	pop af			;4d48
	ret			;4d49
AVISA_Y_ESPERA:		; Cuando el sonido de fondo calla, sube E08A y suena el aviso de fin
	ld a,(0e036h)		;4d4a
	and a			;4d4d   ; E036: mientras el sonido siga, nada
	ret nz			;4d4e
	inc (hl)			;4d4f
	ld a,(0e08dh)		;4d50
	and a			;4d53
	jr z,L_4D5C		;4d54
	ld a,09fh		;4d56   ; El sonido 0x9F, el de terminar
	call 0c828h		;4d58   ; DISCO: al gancho (suena) en vez de `call SUENA_SI_SE_PUEDE`
	xor a			;4d5b
L_4D5C:
	inc a			;4d5c
	ret			;4d5d

; ----------------------------------------------------------------------
; DATOS rle_4D94: Flujo comprimido con su direccion de VRAM delante: 7 bytes
;   de VRAM
;   0x4d5e..0x4d63  (5 bytes)
DATA_rle_4D94:
	defb 033h,038h,007h,000h,000h	; 4d5e

; ======================================================================
; CODIGO 0x4d63..0x4dc8  (101 bytes)
; ======================================================================


GUARDA_LA_MARCA_DEL_INTENTO:		; Copia los tres bytes de los puntos al hueco del intento que toca (tres por intento)
	ld de,0e096h		;4d63
	ld a,(0e072h)		;4d66
	ld b,a			;4d69   ; Por tres: cada intento ocupa tres bytes
	add a,a			;4d6a   ; Por tres: tres bytes por registro
	add a,b			;4d6b
	call DE_MAS_A		;4d6c
	ld hl,0e087h		;4d6f   ; Los puntos del intento
	ld bc,00003h		;4d72
	ldir		;4d75
	ret			;4d77
PINTA_EL_AVISO:		; El tile 0xA0 o 0xA1 en la fila 5 segun lo que valga E073
	ld hl,0e073h		;4d78   ; E073, la bandera del aviso
	call TILE_DEL_AVISO		;4d7b
	ld a,b			;4d7e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,038aeh		;4d7f   ; Fila 5, columna 14
	jp VPOKE		;4d82
TILE_DEL_AVISO:		; 0xA1 con E073 a cero, 0xA0 con uno, y nada con mas
	ld b,000h		;4d85
	ld a,(hl)			;4d87   ; Con la prueba 0, el sonido 0xA1
	or a			;4d88
	jr nz,L_4D8E		;4d89
	ld b,0a1h		;4d8b
	ret			;4d8d
L_4D8E:
	dec a			;4d8e   ; Y con la 1, el 0xA0
	ret nz			;4d8f
	ld b,0a0h		;4d90
	ret			;4d92
COPIA_E071_A_E073:		; Lo que haya en E071 pasa a E073
	ld a,(0e071h)		;4d93
	ld (0e073h),a		;4d96
	ret			;4d99
CAMBIA_DE_PRUEBA:		; Borra la pantalla, sube la prueba dando la vuelta a las tres, y monta la siguiente entera
	call BORRA_LA_PANTALLA		;4d9a
	ld hl,0e080h		;4d9d
	ld a,(hl)			;4da0
	inc a			;4da1   ; Tres pruebas: de la 2 se vuelve a la 0
	cp 003h		;4da2
	jr nz,L_4DA7		;4da4
	xor a			;4da6
L_4DA7:
	ld (hl),a			;4da7
	ld hl,0e08eh		;4da8   ; E08E y E08F a cero
	xor a			;4dab
	ld (hl),a			;4dac
	inc hl			;4dad
	ld (hl),a			;4dae
	call CARGA_LA_FUENTE		;4daf   ; La fuente, la prueba, el intento, el marcador y el fondo
	call MONTA_LA_PRUEBA		;4db2   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call PREPARA_EL_INTENTO		;4db5
	call PINTA_EL_MARCADOR		;4db8
	jp PINTA_EL_FONDO_DE_LA_PRUEBA		;4dbb
FOTOGRAMA_CON_VUELTA:		; Empuja 0x4C92 y despacha por la prueba: al volver, corre el fotograma de la prueba
	ld hl,04c92h		;4dbe
	push hl			;4dc1
	ld a,(0e080h)		;4dc2
	call DESPACHA		;4dc5

; ----------------------------------------------------------------------
; DATOS tabla_entre_intentos: Lo que se hace entre intentos en cada prueba,
;   por 0xE080: SKEET_ENTRE_INTENTOS, ARCHERY_ENTRE_INTENTOS y
;   WEIGHT_ENTRE_INTENTOS (DESPACHA desde 0x4DC5)
;   0x4dc8..0x4dce  (6 bytes)
DATA_tabla_entre_intentos:
	defb 0ceh,04dh,0fah,04dh,06dh,04eh	; 4dc8

; ======================================================================
; CODIGO 0x4dce..0x4e37  (105 bytes)
; ======================================================================


SKEET_ENTRE_INTENTOS:		; Con E171 por debajo de 0x14, mueve los dos platos y ajusta la ficha segun E1AA
	ld a,001h		;4dce
	ld (0e1abh),a		;4dd0   ; E1AB a uno: mientras dure, los disparos solo se apuntan
	ld a,(0e171h)		;4dd3   ; E171, por donde va la tanda
	cp 014h		;4dd6   ; Pasado 0x14 no queda plato que mover
	jr nc,L_4DF5		;4dd8
	call DISPARA_ARRIBA		;4dda
	ld hl,0e043h		;4ddd
	ld a,(0e1aah)		;4de0
	and a			;4de3
	jr z,L_4DE8		;4de4
	ld (hl),010h		;4de6
L_4DE8:
	push hl			;4de8   ; Y el canon de abajo
	call DISPARA_ABAJO		;4de9
	pop hl			;4dec
	ld a,(0e1aah)		;4ded   ; E1AA: si le ha dado, el mando se falsea
	and a			;4df0
	jr z,L_4DF5		;4df1
	ld (hl),008h		;4df3
L_4DF5:
	xor a			;4df5   ; E1AB otra vez a cero
	ld (0e1abh),a		;4df6
	ret			;4df9
ARCHERY_ENTRE_INTENTOS:		; Baja E08F y, mientras quede, mueve la diana con la tabla de 0x4E37
	ld hl,0e08fh		;4dfa   ; E08F, lo que le queda a la diana en esa postura
	ld a,(hl)			;4dfd
	and a			;4dfe
	jr z,ARCHERY_SIGUIENTE_DIANA		;4dff
	dec (hl)			;4e01
	call ARCHERY_ALTURA_DE_LA_DIANA		;4e02   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | El patron que le toca
	ld b,a			;4e05
	ld a,(hl)			;4e06
	and a			;4e07
	ld a,b			;4e08
	jr nz,L_4E0D		;4e09
	xor 010h		;4e0b   ; Sin nada en E08F, el patron cambia con un xor: la diana se da la vuelta
L_4E0D:
	ld (0e045h),a		;4e0d   ; El patron se deja en E045
	ret			;4e10
ARCHERY_SIGUIENTE_DIANA:		; Coge de la tabla de 0x4E37 lo que dura la diana siguiente y avanza el indice
	ld de,04e37h		;4e11
	ld a,(0e08eh)		;4e14   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | E08E, por que diana va
	call DE_MAS_A		;4e17
	ld a,(de)			;4e1a
	ld (0e08fh),a		;4e1b   ; E08F: los fotogramas que aguanta
	call ARCHERY_ALTURA_DE_LA_DIANA		;4e1e
	ld hl,0e08eh		;4e21
	inc (hl)			;4e24
	ret			;4e25
ARCHERY_ALTURA_DE_LA_DIANA:		; De la otra tabla, con el mismo indice, sale el patron que se queda en E043 y E044
	ld de,04e52h		;4e26   ; La tabla de patrones, con el mismo indice
	ld a,(0e08eh)		;4e29
	call DE_MAS_A		;4e2c
	ld a,(de)			;4e2f
	ld (0e043h),a		;4e30   ; El mismo patron en E043 y E044
	ld (0e044h),a		;4e33
	ret			;4e36

; ----------------------------------------------------------------------
; DATOS tabla_de_4E47: Los bytes que 0x4E11 indexa con (0xE08E) para dejar
;   (0xE08F)
;   0x4e37..0x4e52  (27 bytes)
DATA_tabla_de_4E47:
	defb 050h,002h,005h,090h,012h,01ah,0f0h,010h,012h	; 4e37  P........
	defb 0f0h,015h,002h,0f0h,010h,018h,0f0h,017h,004h	; 4e40  .........
	defb 0f0h,012h,005h,0f0h,010h,004h,0f0h,012h,004h	; 4e49  .........

; ----------------------------------------------------------------------
; DATOS tabla_de_4E5C: La segunda, que indexa 0x4E5C del cartucho con el mismo
;   formato
;   0x4e52..0x4e6d  (27 bytes)
DATA_tabla_de_4E5C:
	defb 000h,000h,010h,000h,000h,010h,000h,000h,010h	; 4e52  .........
	defb 000h,000h,010h,000h,000h,010h,000h,000h,010h	; 4e5b  .........
	defb 000h,000h,010h,000h,000h,010h,000h,000h,010h	; 4e64  .........

; ======================================================================
; CODIGO 0x4e6d..0x4e8e  (33 bytes)
; ======================================================================


WEIGHT_ENTRE_INTENTOS:		; Baja E08F y, segun su bit alto, refresca cada 4 u 8 fotogramas
	ld hl,0e08fh		;4e6d
	dec (hl)			;4e70
	ld a,(hl)			;4e71
	add a,a			;4e72   ; El bit alto de lo que queda elige el ritmo
	ld c,007h		;4e73
	jr c,L_4E79		;4e75
	ld c,003h		;4e77
L_4E79:
	ld a,(0e003h)		;4e79
	and c			;4e7c   ; Uno de cada cuatro fotogramas, o de cada ocho
	ret nz			;4e7d
	ld a,018h		;4e7e
	ld (0e043h),a		;4e80
	ret			;4e83
FOTOGRAMA_DEL_SKEET:		; Empuja 0x4F51 y despacha por E1A1: los siete pasos de la prueba de tiro al plato
	ld hl,04f51h		;4e84   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `ld hl,04f87h` -> `ld hl,04f51h`; `call 04046h` -> `call DESPACHA`
	ld a,(0e1a1h)		;4e87
	push hl			;4e8a
	call DESPACHA		;4e8b

; ----------------------------------------------------------------------
; DATOS pasos_del_skeet: Los siete pasos del tiro al plato por 0xE1A1
;   (DESPACHA desde 0x4E8B): SKEET_PASO_0... SKEET_PASO_5_FIN y
;   ACABA_LA_PRUEBA
;   0x4e8e..0x4e9c  (14 bytes)
DATA_pasos_del_skeet:
	defb 09ch,04eh,0bdh,04eh,0c4h,04eh,0a0h,04fh,0b4h,04fh,0e4h,04fh,0a6h,050h	; 4e8e  .N.N.N.O.O.O.P

; ======================================================================
; CODIGO 0x4e9c..0x501e  (386 bytes)
; ======================================================================


SKEET_PASO_0:		; Espera a que calle el sonido, deja el cursor en la fila 22 y suena el aviso de empezar
	ld a,(0e036h)		;4e9c   ; E036: mientras suene algo, no se arranca
	and a			;4e9f
	ret nz			;4ea0
	ld hl,03ab5h		;4ea1   ; Fila 22, columna 21
	ld (0e1a7h),hl		;4ea4
	call PINTA_EL_RELOJ		;4ea7
	ld a,099h		;4eaa   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | El sonido 0x99: preparados
	call 0c828h		;4eac
ESPERA_128:		; E004 = 128 fotogramas y al paso siguiente
	ld a,080h		;4eaf   ; 0x80 fotogramas, que son mas de dos segundos
	ld (0e004h),a		;4eb1
PASO_SIGUIENTE_DEL_SKEET:		; E1A9 a cero y sube E1A1
	xor a			;4eb4
	ld (0e1a9h),a		;4eb5   ; E1A9 a cero: los sprites se refrescan
	ld hl,0e1a1h		;4eb8   ; E1A1 es el paso de la prueba
	inc (hl)			;4ebb
	ret			;4ebc
SKEET_PASO_1:		; Espera a que se agote E004
	ld hl,0e004h		;4ebd   ; E004, lo que queda de espera
	dec (hl)			;4ec0
	ret nz			;4ec1
	jr PASO_SIGUIENTE_DEL_SKEET		;4ec2
SKEET_PASO_2_EN_JUEGO:		; El fotograma gordo: los platos, la escopeta, los disparos, los impactos y el marcador
	call GASTA_EL_TIEMPO		;4ec4   ; El reloj, los platos y la escopeta
	call LANZA_UN_PLATO		;4ec7   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call MUEVE_LOS_PLATOS		;4eca
	call CAEN_LOS_PLATOS		;4ecd
	call SACUDE_EL_PRIMER_PLATO		;4ed0
	call APUNTA_LA_ESCOPETA		;4ed3
	ld hl,0e170h		;4ed6   ; E170 es lo que queda de la tanda
	ld a,(hl)			;4ed9
	and a			;4eda
	jr z,L_4EEF		;4edb
	dec (hl)			;4edd
	ld a,002h		;4ede
	ld (0e172h),a		;4ee0   ; E172 = 2
	ld a,(0e043h)		;4ee3
	and 018h		;4ee6   ; Bits 3-4 de los mandos: con el gatillo, el sonido del disparo
	ld a,08ch		;4ee8
	call nz,0c828h		;4eea   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	or 001h		;4eed
L_4EEF:
	push af			;4eef
	call CUENTA_ATRAS_DEL_DISPARO		;4ef0
	pop af			;4ef3
	call z,DISPARA		;4ef4
	call GUARDA_LA_MARCA_DEL_INTENTO		;4ef7   ; La marca del intento y sus tres numeros
	call PINTA_LOS_TRES_INTENTOS		;4efa
	ld a,(0e172h)		;4efd
	and a			;4f00
	jr nz,L_4F08		;4f01
	ld a,018h		;4f03   ; Con E172 a cero se rearma la tanda: 0x18 platos
	ld (0e170h),a		;4f05
L_4F08:
	call MIRA_LOS_IMPACTOS		;4f08
	call MUEVE_LOS_PERDIGONES		;4f0b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e1a6h		;4f0e   ; Mientras E1A5 o E1A6 no esten a cero, no se mira el final
	ld a,(hl)			;4f11
	dec hl			;4f12
	or (hl)			;4f13
	ret nz			;4f14
	ld hl,0e100h		;4f15   ; Los tres platos de E100, de 0x10 en 0x10: si alguno sigue vivo, no se acaba
	ld de,00010h		;4f18
	ld b,003h		;4f1b
	xor a			;4f1d
L_4F1E:
	or (hl)			;4f1e
	add hl,de			;4f1f
	djnz L_4F1E		;4f20
	ret nz			;4f22
	ld a,(0e199h)		;4f23   ; E199 apaga los dos bichos: lo marca 0x58E7 cada vez que 0x58B9 retira un plato -se fue por el borde o le alcanzo el perdigon- sin que E179 este puesto
	and a			;4f26
	jr nz,L_4F37		;4f27
	ld hl,0e19ah		;4f29   ; E19A cuenta las tandas limpias: la primera saca el pulpo y la segunda el pajaro
	ld a,(hl)			;4f2c
	inc (hl)			;4f2d   ; La primera vez lleva a 0x75E4 y la segunda a 0x75F9
	and a			;4f2e
	jp z,SUELTA_EL_PULPO		;4f2f
	cp 001h		;4f32   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jp z,SUELTA_EL_PAJARO		;4f34
L_4F37:
	ld a,(0e151h)		;4f37   ; E151: mientras haya algo en marcha, se espera
	and a			;4f3a
	ret nz			;4f3b
	ld hl,0e074h		;4f3c
	ld a,(0e199h)		;4f3f
	and a			;4f42
	jr nz,L_4F4E		;4f43
	ld a,(hl)			;4f45
	inc a			;4f46
	cp 007h		;4f47   ; La dificultad sube hasta siete y ahi se queda
	jr c,L_4F4D		;4f49
	ld a,007h		;4f4b
L_4F4D:
	ld (hl),a			;4f4d
L_4F4E:
	jp PASO_SIGUIENTE_DEL_SKEET		;4f4e
L_4F51:
	call PINTA_LA_ESCOPETA		;4f51   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call COLOCA_LOS_TRES_PLATOS		;4f54
	call GASTA_LOS_NUMEROS		;4f57
	ld de,0e0c0h		;4f5a   ; Los 0x30 bytes de fichas de E0C0 a la tabla de sprites
	ld hl,03b00h		;4f5d
	ld c,030h		;4f60
	push bc			;4f62
	call COPIA_256		;4f63
	pop bc			;4f66   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	add hl,bc			;4f67
	ld a,0d0h		;4f68
	jp VPOKE		;4f6a
GASTA_EL_TIEMPO:		; Resta 1,67 al reloj de E1A4 en BCD; al llegar a negativo lo clava en cero
	ld hl,0e1a4h		;4f6d
	ld a,(hl)			;4f70
	sub 067h		;4f71   ; 0x67 al byte bajo y 1 al de arriba: 1,67 por fotograma, o sea un segundo cada 60
	daa			;4f73   ; El daa: el reloj va en BCD
	ld (hl),a			;4f74
	inc hl			;4f75
	ld a,(hl)			;4f76
	sbc a,001h		;4f77   ; Y los otros dos bytes con el acarreo
	daa			;4f79
	ld (hl),a			;4f7a
	inc hl			;4f7b
	ld a,(hl)			;4f7c
	sbc a,000h		;4f7d
	daa			;4f7f
	ld (hl),a			;4f80
	jp p,PINTA_EL_RELOJ		;4f81   ; En negativo, el reloj se queda a cero
	xor a			;4f84
	ld (hl),a			;4f85
	dec hl			;4f86
	ld (hl),a			;4f87
PINTA_EL_RELOJ:		; Los minutos, el tile 0x1B de separador y los segundos
	ld b,001h		;4f88
	ld de,0e1a6h		;4f8a
	ld hl,(0e1a7h)		;4f8d
	call PINTA_CIFRAS_SIN_CEROS		;4f90
	ld a,01bh		;4f93   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | El tile 0x1B: los dos puntos del reloj
	call VPOKE		;4f95
	inc hl			;4f98
	ld b,001h		;4f99
	ld c,0ffh		;4f9b   ; C a 0xFF: los ceros de los segundos SI se pintan
	jp PINTA_LAS_CIFRAS_DE_DE		;4f9d
SKEET_PASO_3_GUARDA:		; Se queda con la mejor marca de este intento, en el hueco del jugador que toca
	ld de,0e090h		;4fa0
	ld a,(0e002h)		;4fa3   ; El bit 7 de E002 dice si juega el segundo
	add a,a			;4fa6
	jr nc,L_4FAB		;4fa7
	ld e,093h		;4fa9
L_4FAB:
	ld hl,0e087h		;4fab
	call GUARDA_SI_ES_MAYOR		;4fae   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jp PASO_SIGUIENTE_DEL_SKEET		;4fb1
SKEET_PASO_4_LISTON:		; Compara la marca con el liston: si llega, deja E071 a uno
	ld hl,0e087h		;4fb4
	ld de,0e084h		;4fb7
	call COMPARA_TRES_BCD		;4fba
	ld a,000h		;4fbd
	jr c,L_4FC7		;4fbf   ; Con acarreo no llega al liston
	ld hl,0e071h		;4fc1
	ld a,001h		;4fc4
	ld (hl),a			;4fc6
L_4FC7:
	ld (0e1a3h),a		;4fc7
GUARDA_Y_PINTA:		; Pasa E071 a E073, repinta y mira si es record
	call COPIA_E071_A_E073		;4fca
	call PINTA_LA_MARCA_DEL_INTENTO		;4fcd   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e087h		;4fd0
	ld de,(0e08bh)		;4fd3
	call GUARDA_SI_ES_MAYOR		;4fd7   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Contra el record del marcador (E08B)
	jr c,L_4FE1		;4fda
	ld a,001h		;4fdc   ; E08D a uno: hay record nuevo
	ld (0e08dh),a		;4fde
L_4FE1:
	jp PASO_SIGUIENTE_DEL_SKEET		;4fe1
SKEET_PASO_5_FIN:		; Suena lo que toque -aviso o fanfarria- y espera; luego, el remate de la prueba
	ld a,(0e1a2h)		;4fe4
	and a			;4fe7
	jr nz,SKEET_PASO_5_ESPERA		;4fe8
	call ESPERA_O_REPINTA		;4fea
	ret nz			;4fed
	ld a,(0e1a3h)		;4fee
	and a			;4ff1   ; E1A3 dice si ha calificado
	push af			;4ff2
	ld a,001h		;4ff3
	jr nz,L_4FF9		;4ff5
	ld a,0a8h		;4ff7   ; El sonido 0xA8 si ha calificado, el 0x01 si no
L_4FF9:
	call 0c828h		;4ff9   ; DISCO: al gancho (suena) en vez de `call SUENA_SI_SE_PUEDE`
	pop af			;4ffc
	ld a,0c0h		;4ffd   ; Y la espera: 0xC0 fotogramas o ninguno
	jr z,L_5002		;4fff
	xor a			;5001
L_5002:
	ld (0e004h),a		;5002
	ld hl,0e1a2h		;5005
	inc (hl)			;5008
	ret			;5009
SKEET_PASO_5_ESPERA:		; Mientras E004 baja, cada prueba hace lo suyo
	call REMATE_DE_LA_PRUEBA		;500a
	ret nz			;500d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jp PASO_SIGUIENTE_DEL_SKEET		;500e
REMATE_DE_LA_PRUEBA:		; Baja E004 y, hasta que llegue a cero, despacha al remate de la prueba que toque
	ld hl,0e004h		;5011   ; E004, lo que queda de remate
	dec (hl)			;5014
	ret z			;5015
	ld a,(0e080h)		;5016
	and 003h		;5019
	call DESPACHA		;501b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_de_5054: Las 3 palabras del despacho de 0x501B, pegadas detras
;   de su call: 0x505A del cartucho 0x50B8 del cartucho 0x502F. Cierra clavada
;   contra su destino mas bajo hacia delante
;   0x501e..0x5024  (6 bytes)
DATA_tabla_de_5054:
	defb 024h,050h,082h,050h,02fh,050h	; 501e

; ======================================================================
; CODIGO 0x5024..0x50e7  (195 bytes)
; ======================================================================


REMATE_DEL_SKEET:		; Deja en E151 el patron que toque y devuelve NZ para que la espera siga
	ld c,001h		;5024
	call PATRON_QUE_PARPADEA		;5026
	ld (0e151h),a		;5029
SIGUE_ESPERANDO:		; Devuelve con el bit 0 puesto: aun no ha terminado
	or 001h		;502c
	ret			;502e

; ----------------------------------------------------------------------
; ######################################################################
; EL SECRETO DE LA HALTEROFILIA. El jurado da el levantamiento por
; bueno en 0x6F62 -tres luces- y deja E1A3 puesto. A partir de ahi,
; cada vez que se pulsa el boton 0x5208 sube E132. Cuando E132 llega a
; 5, esta rutina pinta doce tiles 0x91 en la fila 16 y doce 0x92 en la
; 17: son LAS FLORES del podio. Y 0x5212 cobra ademas 2000 puntos.
; ######################################################################
; ----------------------------------------------------------------------
REMATE_DEL_WEIGHT:		; Con la barra arriba del todo (E132=5) pinta las dos filas de tiles y sigue con el levantador
	ld hl,0e132h		;502f
	ld a,(hl)			;5032
	cp 005h		;5033   ; EL SECRETO: la postura 5 es la ultima, la de haber levantado del todo
	jr nz,L_504B		;5035
	ld a,091h		;5037
	inc hl			;5039
	ld (hl),a			;503a
	ld hl,03a07h		;503b   ; Doce tiles del 0x91 en la fila 16 y doce del 0x92 en la 17: las flores sobre el podio
	ld c,00ch		;503e
	call RELLENA_256		;5040
	ld l,027h		;5043   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Y la fila de al lado, otros doce con el tile siguiente
	inc a			;5045
	ld c,00ch		;5046
	call RELLENA_256		;5048
L_504B:
	ld c,001h		;504b
	ld a,(0e1a3h)		;504d
	and a			;5050   ; E1A3: si ha calificado, un patron; si no, el otro
	jr nz,L_5054		;5051
	inc c			;5053
L_5054:
	ld a,(0e003h)		;5054
	push af			;5057
	ld hl,0e105h		;5058
	ld (0e1a9h),a		;505b
	bit 4,a		;505e   ; Bit 4 del contador: el levantador parpadea
	ld a,01eh		;5060
	jr nz,L_5065		;5062
	add a,c			;5064
L_5065:
	ld (hl),a			;5065
	call COLOCA_LA_BARRA		;5066
	pop af			;5069   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	bit 2,a		;506a   ; Bit 2 del contador: alterna los dos flujos, 0x71FA y 0x720B
	ld de,071fah		;506c
	jr nz,L_5074		;506f
	ld de,0720bh		;5071
L_5074:
	ld c,010h		;5074
	ld hl,00c98h		;5076
	ld a,(0e1a3h)		;5079
	and a			;507c   ; Y solo si ha calificado
	call nz,COPIA_256		;507d
	jr SIGUE_ESPERANDO		;5080   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
REMATE_DEL_ARCHERY:		; Pinta la lista de 0x65F1 y sigue por 0x5E85 o 0x5E88 segun haya calificado
	ld de,065f1h		;5082   ; El rotulo de 0x65F1
	call PINTA_LISTA		;5085
	ld a,(0e1a3h)		;5088   ; E1A3: con el levantamiento valido, la ceremonia sigue
	or a			;508b
	jp nz,SIGUE_LA_CEREMONIA		;508c
	jp PARPADEA_LA_FIGURA		;508f
PATRON_QUE_PARPADEA:		; 3, 4 o 5 segun haya calificado y segun el bit 5 del contador
	ld a,(0e1a3h)		;5092   ; E1A3 otra vez: el patron cambia
	and a			;5095
	jr z,L_5099		;5096
	inc c			;5098
L_5099:
	ld a,(0e003h)		;5099   ; El contador de fotogramas
	bit 5,a		;509c   ; Bit 5: dieciseis fotogramas con cada patron
	jr nz,L_50A2		;509e
	ld c,000h		;50a0
L_50A2:
	ld a,003h		;50a2
	add a,c			;50a4
	ret			;50a5
ACABA_LA_PRUEBA:		; E081 a uno: el estado 6 lo lee y da el intento por terminado
	ld a,001h		;50a6
	ld (0e081h),a		;50a8
	ret			;50ab
COLOCA_LOS_TRES_PLATOS:		; Para cada uno de los tres platos de E100, deja su X, su Y y el patron y color que le toquen
	ld ix,0e100h		;50ac
	ld hl,0e0c8h		;50b0
	ld b,003h		;50b3
L_50B5:
	ld a,(ix+002h)		;50b5   ; +2 es la Y y +4 la X
	ld (hl),a			;50b8
	inc hl			;50b9
	ld a,(ix+004h)		;50ba
	ld (hl),a			;50bd
	inc hl			;50be
	ex de,hl			;50bf
	ld hl,0e003h		;50c0
	ld a,(ix+000h)		;50c3
	cp 005h		;50c6   ; La postura 5 alterna con la 7 cada cuatro fotogramas, y eso cambia el patron entre el 0x30 y el 0x38: el pajaro bate las alas
	jr nz,L_50D0		;50c8
	bit 2,(hl)		;50ca
	jr nz,L_50D0		;50cc
	add a,002h		;50ce
L_50D0:
	ex de,hl			;50d0
	add a,a			;50d1
	ld de,050e7h		;50d2   ; La tabla de parejas patron/color
	call DE_MAS_A		;50d5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(de)			;50d8
	ld (hl),a			;50d9
	inc hl			;50da
	inc de			;50db
	ld a,(de)			;50dc
	ld (hl),a			;50dd
	inc hl			;50de
	ld de,00010h		;50df   ; Y al plato siguiente, 0x10 bytes mas alla
	add ix,de		;50e2
	djnz L_50B5		;50e4
	ret			;50e6

; ----------------------------------------------------------------------
; DATOS patron_y_color_por_postura: Ocho parejas (patron, color) que 0x50D2
;   indexa por la postura de la ranura. De la 1 a la 3 son los platos, todos
;   con el patron 0x00 y cambiando solo el color: 0x0F, 0x04 y 0x06. De la 4
;   en adelante son los bichos: 0x2C/0x0F el pulpo, 0x30/0x04 y 0x38/0x04 el
;   pajaro aleteando, y 0x34/0x0F su segunda ranura. AQUI es donde un sprite
;   coge su color, porque el patron no lo lleva
;   0x50e7..0x50f7  (16 bytes)
DATA_patron_y_color_por_postura:
	defb 000h,000h	; 50e7
	defb 000h,00fh	; 50e9
	defb 000h,004h	; 50eb
	defb 000h,006h	; 50ed
	defb 02ch,00fh	; 50ef
	defb 030h,004h	; 50f1
	defb 034h,00fh	; 50f3
	defb 038h,004h	; 50f5

; ======================================================================
; CODIGO 0x50f7..0x511b  (36 bytes)
; ======================================================================


SACUDE_EL_PRIMER_PLATO:		; Con el primer plato en la postura 5 o mas, le da un empujon de +0x40 o -0x40 cada 16 fotogramas
	ld a,(0e100h)		;50f7
	cp 005h		;50fa   ; Por debajo de la postura 5 no hay nada que sacudir
	ret c			;50fc
	ld a,(0e003h)		;50fd
	bit 4,a		;5100   ; Bit 4 del contador: hacia un lado o hacia el otro
	ld hl,00040h		;5102   ; 0x40 arriba o 0xC0 abajo
	jr nz,L_510A		;5105
	ld hl,0ffc0h		;5107
L_510A:
	ld (0e105h),hl		;510a   ; E105 y E115, la altura y su copia
	ld (0e115h),hl		;510d
	ret			;5110
FOTOGRAMA_DEL_WEIGHT:		; Empuja 0x51E6 y despacha por E1A1: los once pasos de la halterofilia
	ld hl,051e6h		;5111   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `ld hl,0521ch` -> `ld hl,051e6h`; `call 04046h` -> `call DESPACHA`
	push hl			;5114
	ld a,(0e1a1h)		;5115   ; Los pasos 6, 7, 8 y 10 son los MISMOS que los del skeet: guardar la marca, mirar el liston, el final y acabar
	call DESPACHA		;5118

; ----------------------------------------------------------------------
; DATOS pasos_del_weight: Los once pasos del levantamiento de peso por 0xE1A1
;   (DESPACHA desde 0x5118): WEIGHT_PASO_0... WEIGHT_PASO_9 y ACABA_LA_PRUEBA;
;   reutiliza tres pasos del tiro al plato (SKEET_PASO_3_GUARDA,
;   GUARDA_Y_PINTA, SKEET_PASO_5_FIN)
;   0x511b..0x5131  (22 bytes)
DATA_pasos_del_weight:
	defb 031h,051h,055h,051h,074h,051h,084h,051h,08ch,051h,0f8h,051h,0a0h,04fh,0cah,04fh	; 511b  1QUQtQ.Q.Q.Q.O.O	DISCO: datos distintos del cartucho (datos tabla_de_5151) (desde 0x5121, 2 bytes)
	defb 0e4h,04fh,025h,052h,0a6h,050h	; 512b

; ======================================================================
; CODIGO 0x5131..0x524f  (286 bytes)
; ======================================================================


WEIGHT_PASO_0:		; Espera al sonido, agota E004 y, en cuanto se toca el mando, arranca
	ld a,(0e036h)		;5131   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Mientras suene algo, nada
	and a			;5134   ; Mientras suene algo, no se sigue
	ret nz			;5135
	call DETRAS_DEL_PASO_DEL_WEIGHT		;5136
	ld hl,0e004h		;5139   ; E004, la espera
	dec (hl)			;513c
	jp z,PASO_SIGUIENTE_DEL_SKEET		;513d
	ld hl,0e07dh		;5140   ; E07D y E07E: el contador largo, en 0x0400
	ld (hl),000h		;5143
	inc hl			;5145
	ld (hl),004h		;5146
	ld a,(0e043h)		;5148   ; Los cuatro bits bajos del mando: cualquier direccion arranca
	and 00fh		;514b
	ret z			;514d
	xor a			;514e
	ld (0e004h),a		;514f
	jp ESPERA_128		;5152
WEIGHT_PASO_1:		; Cada cuatro fotogramas baja E004; el mando lo reinicia
	ld a,(0e003h)		;5155
	and 003h		;5158   ; Uno de cada cuatro fotogramas
	jr nz,L_5163		;515a
	ld hl,0e004h		;515c
	dec (hl)			;515f
	jp z,PASO_SIGUIENTE_DEL_SKEET		;5160
L_5163:
	ld a,(0e043h)		;5163
	and 01fh		;5166   ; Los cinco bits bajos del mando: al tocarlo, la espera vuelve a empezar
	jr z,L_516E		;5168
	xor a			;516a
	ld (0e004h),a		;516b
L_516E:
	call ELIGE_LA_CATEGORIA		;516e
	jp PINTA_LA_CATEGORIA		;5171   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
WEIGHT_PASO_2:		; Espera a que calle el sonido y suena el 0x99, el de preparados
	call PINTA_LA_CATEGORIA		;5174
	ld a,(0e036h)		;5177   ; Mientras suene algo, no se sigue
	and a			;517a
	ret nz			;517b
	ld a,099h		;517c   ; El sonido 0x99, el de preparados
	call 0c828h		;517e   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	jp PASO_SIGUIENTE_DEL_SKEET		;5181
WEIGHT_PASO_3:		; Solo espera a que el sonido acabe
	ld a,(0e036h)		;5184
	and a			;5187
	ret nz			;5188
	jp PASO_SIGUIENTE_DEL_SKEET		;5189
WEIGHT_PASO_4_EN_JUEGO:		; El fotograma gordo: el reloj, la barra, la potencia y las luces del jurado
	pop hl			;518c   ; Se tira la direccion de retorno: este paso no vuelve por donde vino
	ld hl,03a17h		;518d   ; Fila 16, columna 23: donde va el reloj
	ld (0e1a7h),hl		;5190
	call GASTA_EL_TIEMPO		;5193
	ld hl,0e1a5h		;5196
	ld a,(hl)			;5199
	ld e,a			;519a
	inc hl			;519b
	or (hl)			;519c
	jr z,GUARDA_Y_ESPERA		;519d   ; Con el reloj a cero se acaba
	ld d,(hl)			;519f
	ex de,hl			;51a0
	ld de,00500h		;51a1
	sbc hl,de		;51a4   ; Al llegar a 5,00 suena el aviso de que queda poco
	ld a,007h		;51a6   ; El sonido 0x07
	call z,0c828h		;51a8   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,(0e101h)		;51ab   ; E101 se copia a E108: la potencia de antes
	ld (0e108h),a		;51ae
	call SUBE_LA_POTENCIA		;51b1
	call PINTA_LA_BARRA_DE_POTENCIA		;51b4
	ld a,(0e101h)		;51b7   ; Con la potencia a cero y la de antes tambien, se acaba
	and a			;51ba
	jr nz,L_51C3		;51bb
	ld hl,0e108h		;51bd
	or (hl)			;51c0
	jr nz,GUARDA_Y_ESPERA		;51c1
L_51C3:
	call MUEVE_LA_BARRA		;51c3   ; La barra, sus fichas y las luces del jurado
	call COLOCA_LA_BARRA		;51c6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call PARPADEA_LA_BARRA		;51c9
	call SUBE_LAS_FICHAS		;51cc
	call CUENTA_LAS_LUCES_DEL_JURADO		;51cf
	call PINTA_LAS_LUCES_DEL_JURADO		;51d2
	ld a,(0e1a3h)		;51d5   ; E1A3: el levantamiento dado por bueno
	and a			;51d8
	ret z			;51d9
	ld hl,(0e124h)		;51da   ; Y con el levantamiento valido, la marca se copia a los puntos del intento
	ld (0e087h),hl		;51dd
GUARDA_Y_ESPERA:		; Guarda la marca del intento y espera 128 fotogramas
	call GUARDA_LA_MARCA_DEL_INTENTO		;51e0
	jp ESPERA_128		;51e3   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
DETRAS_DEL_PASO_DEL_WEIGHT:		; Refresca los sprites si E1A9 lo permite y los sube a la VRAM
	ld a,(0e1a9h)		;51e6
	and a			;51e9
	call z,COLOCA_LA_BARRA		;51ea
SUBE_LAS_FICHAS:		; Los 0x3D bytes de fichas de E0C0 a la tabla de sprites
	ld hl,03b00h		;51ed
	ld de,0e0c0h		;51f0
	ld c,03dh		;51f3
	jp COPIA_256		;51f5
WEIGHT_PASO_5:		; Con el mando y el levantamiento dado por bueno, sube la postura; luego espera al sonido y cobra
	ld a,(0e1a3h)		;51f8
	and a			;51fb   ; Sin levantamiento valido no se sube nada
	jr z,L_5209		;51fc
	ld a,(0e043h)		;51fe
	and 008h		;5201   ; Bit 3 del mando
	ld hl,0e132h		;5203
	jr z,L_5209		;5206
	inc (hl)			;5208   ; Con el levantamiento ya valido, E132 sube uno por fotograma mientras el boton siga pulsado; el remate mira que llegue a 5
L_5209:
	ld a,(0e012h)		;5209   ; Mientras el canal de E012 suene, se espera
	and a			;520c
	ret nz			;520d
	call CAE_LA_BARRA		;520e
	ret nz			;5211
	ld a,(0e132h)		;5212
	cp 005h		;5215   ; Con E132 en 5 se suman los tres bytes de E134, con el 0x20 recien puesto en el de en medio: 2000 puntos en BCD
	ld a,020h		;5217
	ld (0e135h),a		;5219
	ld de,0e134h		;521c
	call z,SUMA_A_LOS_PUNTOS		;521f
	jp PASO_SIGUIENTE_DEL_SKEET		;5222   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
WEIGHT_PASO_9:		; Copia el flujo de 0x71FA a la VRAM y deja la marca sacada de la tabla de 0x524F
	ld hl,00c98h		;5225
	ld de,071fah		;5228
	ld c,010h		;522b
	call COPIA_256		;522d
	ld a,(0e1a3h)		;5230   ; Con el levantamiento valido, C baja a 0x0F: el and de abajo deja otra cifra
	and a			;5233
	jr z,L_5237		;5234
	dec c			;5236
L_5237:
	ld a,(0e110h)		;5237   ; E110, el indice de la marca
	ld de,0524fh		;523a   ; La tabla de ocho de 0x524F
	call DE_MAS_A		;523d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e087h		;5240   ; E087, los puntos del intento
	ld a,(de)			;5243
	and c			;5244   ; El and con C: con el levantamiento valido sale otra cifra
	ld (hl),000h		;5245
	inc hl			;5247
	ld (hl),a			;5248
	inc hl			;5249
	ld (hl),000h		;524a
	jp PASO_SIGUIENTE_DEL_SKEET		;524c

; ----------------------------------------------------------------------
; DATOS ocho_de_5270: Los ocho bytes que 0x523A indexa y luego pasa por un and
;   con C
;   0x524f..0x5257  (8 bytes)
DATA_ocho_de_5270:
	defb 030h,033h,036h,039h,042h,045h,048h,052h	; 524f  0369BEHR

; ======================================================================
; CODIGO 0x5257..0x5261  (10 bytes)
; ======================================================================


FOTOGRAMA_DEL_ARCHERY:		; B se queda con el submodo (E10A) y se despacha por E1A1: los siete pasos del tiro con arco
	ld a,(0e10ah)		;5257
	ld b,a			;525a
	ld a,(0e1a1h)		;525b   ; Como en el archery, los pasos 3, 4, 5 y 6 son los mismos que los del skeet
	call DESPACHA		;525e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS tabla_de_5297: Las 7 palabras del despacho de 0x525E, pegadas detras
;   de su call: 0x52A5 del cartucho 0x528E 0x529C 0x4FA0 0x4FB4 0x4FE4 0x50A6.
;   Cierra clavada contra su destino mas bajo hacia delante
;   0x5261..0x526f  (14 bytes)
DATA_tabla_de_5297:
	defb 06fh,052h,08eh,052h,09ch,052h,0a0h,04fh,0b4h,04fh,0e4h,04fh,0a6h,050h	; 5261  oR.R.R.O.O.O.P

; ======================================================================
; CODIGO 0x526f..0x5446  (471 bytes)
; ======================================================================


ARCHERY_PASO_0:		; Pinta la lista de 0x660D, espera 0x30 y arranca el submodo 1
	ld a,030h		;526f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | 0x30 fotogramas
	ld (0e004h),a		;5271   ; E004, los fotogramas de espera
	ld de,0660dh		;5274   ; El fondo de la prueba
	call PINTA_LISTA		;5277
	ld a,(0e036h)		;527a   ; Mientras suene algo, no se arranca
	and a			;527d
	ret nz			;527e
SUBE_EL_PASO_Y_ARRANCA:		; Sube E1A1 y deja el submodo (E10A) en 1
	ld hl,0e1a1h		;527f   ; E1A1 es el paso de la prueba
	inc (hl)			;5282
	ld hl,0e10ah		;5283   ; Y E10A el submodo
	ld (hl),001h		;5286
	ret			;5288
SUBMODO_SIGUIENTE:		; E10A + 1
	ld hl,0e10ah		;5289
	inc (hl)			;528c
	ret			;528d
ARCHERY_PASO_1:		; Agota E004 y, al llegar a cero, otros 0x50 y al paso siguiente
	ld hl,0e004h		;528e   ; E004, lo que queda de espera
	dec (hl)			;5291
	jp nz,REPARTE_LAS_Y		;5292
	ld a,050h		;5295
	ld (0e004h),a		;5297
	jr SUBE_EL_PASO_Y_ARRANCA		;529a
ARCHERY_PASO_2_EN_JUEGO:		; Reparte por el submodo: 0 el remate, 1 la cuenta atras y 2 en adelante el tiro
	push bc			;529c
	call PINTA_LA_BARRA_DE_FUERZA		;529d
	pop bc			;52a0
	djnz L_52AC		;52a1
	ld a,(0e205h)		;52a3   ; E205 decide si se acaba o se sigue
	or a			;52a6
	jr nz,SUBMODO_SIGUIENTE		;52a7
	jp ARCHERY_REMATE		;52a9
L_52AC:
	djnz L_52BC		;52ac
	ld hl,0e004h		;52ae   ; E004, la cuenta atras
	ld a,(hl)			;52b1
	or a			;52b2
	jp z,SUBMODO_SIGUIENTE		;52b3
	dec (hl)			;52b6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call SUENA_AL_LLEGAR		;52b7   ; Y el aviso de que queda poco
	jr COLOCA_LOS_SPRITES_DEL_TIRO		;52ba
L_52BC:
	ld a,(0e147h)		;52bc
	and a			;52bf   ; E147 dice cual de los dos motores mueve la figura
	jr z,L_52C7		;52c0
	call AVANZA_Y_REMATA		;52c2
	jr L_52CA		;52c5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
L_52C7:
	call ANDA_DE_UN_LADO_A_OTRO		;52c7
L_52CA:
	jr nz,ARCHERY_MUEVE		;52ca
	ld a,002h		;52cc   ; Con el motor parado, el submodo vuelve al 2
	ld (0e10ah),a		;52ce
ARCHERY_MUEVE:		; Mira el mando y, con el tiro en marcha, sacude la figura y la flecha
	ld a,(0e118h)		;52d1
	or a			;52d4
	jr nz,COLOCA_LOS_SPRITES_DEL_TIRO		;52d5
	ld a,(0e043h)		;52d7
	and 010h		;52da   ; Bit 4 del mando: el boton
	call nz,EMPIEZA_EL_TIRO		;52dc
	ld a,(0e115h)		;52df
	or a			;52e2
	jr z,COLOCA_LOS_SPRITES_DEL_TIRO		;52e3
	call ARRANCA_LA_BARRA		;52e5
	call CORRIGE_LA_DERIVA		;52e8   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call SUBE_EL_ANGULO		;52eb
	ld a,(0e0ddh)		;52ee
	cp 0e3h		;52f1   ; Pasada la X 0xE3, el remate
	call nc,REMATA_EL_TIRO		;52f3
COLOCA_LOS_SPRITES_DEL_TIRO:		; Reparte las Y de los sprites: cada uno 0x10 mas abajo que el anterior
	ld a,(0e147h)		;52f6   ; E147 dice cual de los dos repartos toca
	and a			;52f9
	jr z,ARCHERY_SIN_VUELO		;52fa
	ld a,(0e0c4h)		;52fc
	add a,010h		;52ff
	ld (0e0c8h),a		;5301
	ld (0e0cch),a		;5304
	ld (0e0d0h),a		;5307
	sub 01ah		;530a   ; Menos 0x1A: el ultimo sprite va mas arriba que los demas
	ld (0e0d4h),a		;530c
	jr GUARDA_Y_SUBE_LAS_FICHAS		;530f
ARCHERY_SIN_VUELO:		; El otro reparto, cuando la flecha no esta en el aire
	call CUENTA_ATRAS_DEL_TIRO		;5311
	call PARPADEA_AL_ACERTAR		;5314   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
REPARTE_LAS_Y:		; Las Y de seis fichas en tres alturas a partir de la de E0C4: dos a su altura, dos 0x10 mas abajo y dos 0x20
	ld a,(0e0c4h)		;5317
	ld (0e0c8h),a		;531a
	add a,010h		;531d   ; La segunda pareja, 0x10 mas abajo
	ld (0e0cch),a		;531f
	ld (0e0d0h),a		;5322
	add a,010h		;5325   ; Y la tercera, otros 0x10
	ld (0e0d4h),a		;5327
	ld (0e0d8h),a		;532a
	call PINTA_EL_ANGULO		;532d
	call PINTA_EL_VIENTO		;5330   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call PINTA_LOS_PUNTOS_DEL_TIRO		;5333
GUARDA_Y_SUBE_LAS_FICHAS:		; Guarda la marca, la pinta y sube 0x2C bytes de fichas a la VRAM
	call GUARDA_LA_MARCA_DEL_INTENTO		;5336
	call PINTA_LOS_TRES_INTENTOS		;5339
	call REPARTE_LOS_PATRONES		;533c
	ld bc,0002ch		;533f   ; 0x2C bytes: once fichas
	ld hl,03b20h		;5342
	ld de,0e0c0h		;5345
	call COPIA_A_VRAM		;5348
	ld hl,03b4ch		;534b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,0d0h		;534e   ; Y 0xD0 en la Y de la doceava: el VDP para ahi
	jp VPOKE		;5350
REPARTE_LOS_PATRONES:		; Cuatro sprites con el patron 0x20, otros cuatro con el 0x30 y ocho a cero
	ld b,004h		;5353
	ld hl,03b00h		;5355
	ld a,020h		;5358
	call CADA_CUATRO_BYTES		;535a   ; Los cuatro primeros, con el patron 0x20
	ld b,004h		;535d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,030h		;535f   ; Y los cuatro siguientes con el 0x30
	call CADA_CUATRO_BYTES		;5361
	ld b,008h		;5364   ; Los ocho de detras, a cero
	ld hl,03b03h		;5366
	xor a			;5369
CADA_CUATRO_BYTES:		; Escribe A cada cuatro casillas: el patron de una ficha de sprite
	call VPOKE		;536a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc hl			;536d   ; Cuatro bytes por ficha: solo se toca el patron
	inc hl			;536e
	inc hl			;536f
	inc hl			;5370
	djnz CADA_CUATRO_BYTES		;5371
	ret			;5373
ARCHERY_REMATE:		; Suena el 0x04, mueve la flecha y, pasada la X 0x1F, da el tiro por bueno
	ld a,(0e036h)		;5374
	or a			;5377   ; Solo si no hay nada sonando
	jr nz,L_537F		;5378
	ld a,004h		;537a
	call 0c828h		;537c   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
L_537F:
	call SIGUIENTE_VIENTO		;537f
	ld c,01fh		;5382
	call BAJA_EL_CONTADOR_LARGO		;5384
	jp nc,COLOCA_LOS_SPRITES_DEL_TIRO		;5387
	ld a,001h		;538a
	ld (0e205h),a		;538c   ; E205 a uno: el tiro esta hecho
	ld de,065ffh		;538f   ; Y la lista de 0x65FF, el rotulo de haberlo conseguido
	call PINTA_LISTA		;5392
	call CENTRA_EL_VIENTO		;5395
	ld a,050h		;5398   ; 0x50 fotogramas de espera
	ld (0e004h),a		;539a
	call SUBMODO_SIGUIENTE		;539d
	jp COLOCA_LOS_SPRITES_DEL_TIRO		;53a0
SUENA_AL_LLEGAR:		; Con la flecha justo en 0x4C y E111 en 7, suena el aviso
	ld a,(hl)			;53a3   ; Solo con la flecha justo en el 0x4C
	cp 04ch		;53a4
	ret nz			;53a6
	ld a,(0e111h)		;53a7   ; Y E111 en 7
	cp 007h		;53aa
	ret nz			;53ac
	ld a,099h		;53ad   ; El sonido 0x99
	jp 0c828h		;53af   ; DISCO: al gancho (suena) en vez de `jp SUENA_SI_SE_PUEDE`
EMPIEZA_EL_TIRO:		; Baja los sprites, pinta la lista de 0x660D y suena una sola vez
	ld a,0c0h		;53b2   ; 0xC0 en la Y: los sprites bajan de golpe
	ld (0e0c0h),a		;53b4
	ld (0e115h),a		;53b7
	ld de,0660dh		;53ba
	call PINTA_LISTA		;53bd   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(0e11bh)		;53c0
	or a			;53c3
	ret nz			;53c4   ; E11B evita que suene mas de una vez
	inc a			;53c5
	ld (0e11bh),a		;53c6
	ld a,00ah		;53c9
	jp 0c86bh		;53cb   ; DISCO: al gancho (suena_2) en vez de `jp ARRANCA_EL_EFECTO`
REMATA_EL_TIRO:		; Con E11A a cero arranca la animacion del remate, y luego apaga las banderas
	ld a,(0e11ah)		;53ce
	or a			;53d1   ; E11A: solo la primera vez
	jr nz,L_53E6		;53d2
	inc a			;53d4
	ld (0e11ah),a		;53d5
	ld a,(0e147h)		;53d8
	and a			;53db   ; Otra vez los dos motores, segun E147
	jr z,L_53E3		;53dc
	call MIRA_SI_ACIERTA		;53de
	jr L_53E6		;53e1   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
L_53E3:
	call MIRA_SI_DA_EN_LA_DIANA		;53e3
L_53E6:
	ld a,(0e117h)		;53e6   ; E117: solo si ha acertado se cobra
	or a			;53e9
	jr nz,L_5402		;53ea
	ld (0e11dh),a		;53ec   ; Sin acertar, cero puntos
	ld (0e11eh),a		;53ef
	ld a,(0e0ddh)		;53f2
	cp 0f7h		;53f5   ; Pasada la X 0xF7, la flecha se suelta
	ret c			;53f7
	ld a,0c0h		;53f8   ; 0xC0 en la Y: la ficha se aparca
	ld (0e0dch),a		;53fa
	ld (0e0c0h),a		;53fd
	jr L_5413		;5400
L_5402:
	ld a,(0e147h)		;5402   ; E147 dice cual de los dos motores va
	and a			;5405
	jr nz,L_540B		;5406
	call COBRA_EL_TIRO		;5408
L_540B:
	call SUMA_LO_QUE_VALE		;540b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Los puntos del anillo, sumados
	ld a,010h		;540e   ; 0x10 fotogramas de cuenta atras
	ld (0e144h),a		;5410
L_5413:
	xor a			;5413   ; E115 y E116 a cero: el tiro se para
	ld (0e116h),a		;5414
	ld (0e115h),a		;5417
	inc a			;541a
	ld (0e118h),a		;541b   ; E118 a uno: se ha terminado de mover
	ret			;541e
BAJA_EL_CONTADOR_LARGO:		; Resta uno al contador de 16 bits de E07D; devuelve acarreo si sigue vivo y el mando esta puesto
	ld hl,0e07dh		;541f
	ld a,(hl)			;5422   ; El byte bajo del contador
	sub 001h		;5423
	ld (hl),a			;5425
	inc hl			;5426
	ld a,(hl)			;5427
	sbc a,000h		;5428
	ld (hl),a			;542a
	ret c			;542b
	ld a,(0e043h)		;542c   ; Y ademas hay que estar pulsando lo que diga C
	and c			;542f
	ret z			;5430
	scf			;5431
	ret			;5432
FOTOGRAMA_DE_LA_TABLA_DE_RECORDS:		; Con el bit 2 de E080, la pantalla de records: cinco pasos por E241
	ld a,(0e080h)		;5433
	bit 2,a		;5436   ; Bit 2 de E080: la vuelta que toca tabla
	jr nz,$+29		;5438
	ld a,(0e241h)		;543a
	push af			;543d
	and a			;543e
	call nz,GIRA_EL_MARCO		;543f
	pop af			;5442   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call DESPACHA		;5443

; ----------------------------------------------------------------------
; DATOS pasos_de_los_records: Los cinco pasos de la tabla de records (DESPACHA
;   desde 0x5443): RECORDS_PASO_0 a RECORDS_PASO_4
;   0x5446..0x5450  (10 bytes)
DATA_pasos_de_los_records:
	defb 05fh,054h,0abh,054h,0b2h,054h,0b7h,054h,050h,054h	; 5446  _T.T.T.TPT

; ======================================================================
; CODIGO 0x5450..0x55be  (366 bytes)
; ======================================================================


RECORDS_PASO_4:		; Espera al sonido y pasa a la prueba siguiente
	ld a,(0e036h)		;5450
	or a			;5453
	ret nz			;5454
PRUEBA_SIGUIENTE:		; Sube E080 y avisa con E081
	ld hl,0e080h		;5455
	inc (hl)			;5458
	ld a,001h		;5459
	ld (0e081h),a		;545b
	ret			;545e
RECORDS_PASO_0:		; Monta la pantalla entera de records: el fondo, los rotulos y las cifras
	ld a,0abh		;545f   ; El sonido 0xAB, el de la tabla
	call 0c86bh		;5461   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	call BORRA_LA_PANTALLA		;5464
	ld hl,056cah		;5467
	ld de,056b2h		;546a
	call ARRANCA_LA_ANIMACION		;546d
	call SUBE_LAS_SEIS_FICHAS		;5470
	call CARGA_LOS_TRES_FLUJOS		;5473
	ld de,055c4h		;5476   ; La lista de 0x55C4, con el WORLD RECORD
	call PINTA_LISTA		;5479
	ld hl,03883h		;547c   ; Fila 4, columna 3
	call TRES_FILAS_DE_DIECISEIS		;547f   ; Las tres filas de rotulos y el marco
	call PINTA_EL_MARCO		;5482
	call PINTA_LAS_TRES_MARCAS		;5485
	xor a			;5488
	ld (0e23eh),a		;5489   ; E23E a cero
PASO_SIGUIENTE_DE_RECORDS:		; Sube E241
	ld hl,0e241h		;548c   ; E241 es el paso de la tabla de records
	inc (hl)			;548f
	ret			;5490
ARRANCA_LA_ANIMACION:		; Guarda las dos poses (0xE24B y 0xE24D), borra los 0x20 bytes de trabajo de 0xE222 y arranca
	ld (0e24bh),hl		;5491
	ld (0e24dh),de		;5494
	ld hl,0e222h		;5498   ; 0x1F bytes a cero con un ldir que se copia a si mismo
	ld de,0e223h		;549b
	xor a			;549e
	ld (hl),a			;549f
	ld bc,0001fh		;54a0
	ldir		;54a3
	inc a			;54a5
	ld (0e23ah),a		;54a6   ; E23A a uno: el motor arranca
	jr L_54DE		;54a9
RECORDS_PASO_1:		; Espera a que E23E llegue a cero
	ld hl,0e23eh		;54ab
	dec (hl)			;54ae
	ret nz			;54af
	jr PASO_SIGUIENTE_DE_RECORDS		;54b0
RECORDS_PASO_2:		; La figura que se mueve; cuando E23A vuelve a cero, al paso siguiente
	call MUEVE_LA_FIGURA		;54b2
	jr L_54BA		;54b5   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
RECORDS_PASO_3:		; Lo mismo con el otro motor, el de 0x5524
	call PASA_LAS_MARCAS		;54b7
L_54BA:
	ld hl,0e23ah		;54ba
	ld a,(hl)			;54bd   ; E23A dice si el motor ha terminado
	or a			;54be
	ret nz			;54bf
	inc (hl)			;54c0
	jr PASO_SIGUIENTE_DE_RECORDS		;54c1
MUEVE_LA_FIGURA:		; Cada dos fotogramas avanza E23F y, segun por donde vaya, copia una pose o interpola hacia ella
	call SUBE_LAS_SEIS_FICHAS		;54c3
	ld a,(0e003h)		;54c6
	rra			;54c9   ; Uno de cada dos fotogramas
	jr c,DEVUELVE_NZ		;54ca
	ld hl,0e23fh		;54cc
	inc (hl)			;54cf
	ld a,(hl)			;54d0
	sub 020h		;54d1   ; A los 0x20 pasos se cambia de pose
	jr z,L_54F5		;54d3
	ld a,(hl)			;54d5
	cp 004h		;54d6   ; Los cuatro primeros pasos y los que pasan de 0x1C: la pose entera, copiada
	jr c,L_54DE		;54d8
	cp 01ch		;54da
	jr c,L_54E4		;54dc
L_54DE:
	ld hl,(0e24dh)		;54de
	jp L_54EB		;54e1
L_54E4:
	cp 004h		;54e4
	jr nz,INTERPOLA_LA_POSE		;54e6
	ld hl,(0e24bh)		;54e8
L_54EB:
	ld de,0e222h		;54eb   ; Los 0x18 bytes de la pose, a la zona de trabajo
	ld bc,00018h		;54ee
	ldir		;54f1
	jr DEVUELVE_NZ		;54f3
L_54F5:
	ld (hl),a			;54f5
	inc hl			;54f6
	inc (hl)			;54f7
	ld a,(hl)			;54f8
	dec hl			;54f9
	cp 005h		;54fa   ; Cinco poses y se acaba
	jr z,ACABA_LA_ANIMACION		;54fc
INTERPOLA_LA_POSE:		; Suma o resta a cada uno de los seis sprites el paso que dice la tabla de 0x56E2
	ld a,(hl)			;54fe
	ld d,a			;54ff
	ld hl,056e2h		;5500   ; La tabla de pasos, indexada por donde va la animacion
	call HL_MAS_A		;5503   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld c,(hl)			;5506
	ld hl,0e222h		;5507
	ld b,006h		;550a
L_550C:
	ld a,(hl)			;550c
	add a,c			;550d
	bit 4,d		;550e   ; El bit 4 dice si se suma o se resta
	jr nz,L_5514		;5510
	sub c			;5512
	sub c			;5513
L_5514:
	ld (hl),a			;5514
	inc hl			;5515   ; Cuatro bytes: al siguiente sprite
	inc hl			;5516   ; Tres bytes por marca
	inc hl			;5517
	inc hl			;5518
	djnz L_550C		;5519
DEVUELVE_NZ:		; Sale con 0xFF: la animacion sigue
	or 0ffh		;551b
	ret			;551d
ACABA_LA_ANIMACION:		; Baja E23A, que es lo que mira el paso para seguir
	ld hl,0e23ah		;551e   ; E23A, la cuenta de la animacion
	dec (hl)			;5521
	jr DEVUELVE_NZ		;5522
PASA_LAS_MARCAS:		; Uno de cada ocho fotogramas: va sacando las marcas de la tabla, fila a fila
	ld a,(0e003h)		;5524
	and 007h		;5527   ; Uno de cada ocho
	ret nz			;5529
	ld hl,0e23dh		;552a
	inc (hl)			;552d
	ld b,(hl)			;552e
	ld a,(hl)			;552f
	sub 011h		;5530   ; A los 0x11 pasos, marca siguiente
	jr nz,L_5537		;5532
	ld (hl),a			;5534
	dec hl			;5535
	inc (hl)			;5536
L_5537:
	ld a,(0e23ch)		;5537
	cp 003h		;553a   ; Tres marcas y se acaba
	jr z,ACABA_LA_ANIMACION		;553c
	add a,a			;553e
	ld hl,055beh		;553f
	call HL_MAS_A		;5542   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld e,(hl)			;5545
	inc hl			;5546
	ld d,(hl)			;5547
	ex de,hl			;5548
	ld a,b			;5549
	rra			;554a   ; Un paso si y otro no: en uno se borra la fila y en el otro se pinta
	jr nc,REPINTA_LA_FILA		;554b
	ld bc,00017h		;554d
	jp RELLENA_CON_CERO		;5550
REPINTA_LA_FILA:		; Fila 4, columna 3: las tres filas de dieciseis
	ld hl,03883h		;5553   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call TRES_FILAS_DE_DIECISEIS		;5556
PINTA_LAS_TRES_MARCAS:		; Las tres marcas, cada una en su casilla y con su liston
	ld hl,(055c2h)		;5559   ; La marca de mas abajo
	ld c,002h		;555c
	call PINTA_LA_MARCA_DEL_RECORD		;555e
	ld hl,(055c0h)		;5561   ; La de en medio
	ld c,001h		;5564
	call PINTA_LA_MARCA_DEL_RECORD		;5566
	ld hl,(055beh)		;5569   ; Y la de arriba
	ld c,000h		;556c
PINTA_LA_MARCA_DEL_RECORD:		; Una de las tres marcas de la tabla de records: su cifra y, tres bytes mas alla, el liston de esa prueba
	ld a,011h		;556e   ; 0x11 casillas mas a la derecha
	add a,l			;5570
	ld l,a			;5571
	ld de,0e05bh		;5572
	ld a,c			;5575
	add a,a			;5576   ; Por tres: cada prueba tiene su liston tres bytes mas abajo de E05B
	add a,c			;5577
	ld b,a			;5578
	ld a,e			;5579
	sub b			;557a
	ld e,a			;557b
	jr nc,L_557F		;557c
	dec d			;557e
L_557F:
	jp PINTA_LA_MARCA		;557f
GIRA_EL_MARCO:		; Uno de cada ocho fotogramas, corre el patron del marco: parece que da vueltas
	ld a,(0e003h)		;5582
	and 007h		;5585   ; Uno de cada ocho
	ret nz			;5587
	ld hl,0e23bh		;5588
	inc (hl)			;558b
	ld a,(hl)			;558c
	and 003h		;558d
	ld c,a			;558f
	jr L_5594		;5590
PINTA_EL_MARCO:		; El marco entero, con el patron de partida en C
	ld c,000h		;5592
L_5594:
	ld hl,03803h		;5594   ; Fila 0, columna 3
	ld de,00001h		;5597
	ld b,01ah		;559a   ; 0x1A tiles a lo ancho
	call TIRA_DEL_MARCO		;559c
	ld e,020h		;559f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | 0x20 de salto: la columna de al lado
	call DIEZ_DE_ALTO		;55a1
	ld de,0ffffh		;55a4   ; Una casilla menos: la fila de abajo, del reves
	ld b,01ah		;55a7
	call TIRA_DEL_MARCO		;55a9
	ld de,0ffe0h		;55ac   ; Y 0x20 menos: subiendo
DIEZ_DE_ALTO:		; Los diez de un lado
	ld b,00ah		;55af   ; Diez de alto
TIRA_DEL_MARCO:		; B tiles del marco, cada uno con el patron siguiente de los cuatro
	ld a,c			;55b1
	inc c			;55b2
	and 003h		;55b3   ; Cuatro patrones que se van turnando
	add a,03ch		;55b5   ; 0x3C es el primero de los cuatro tiles del marco
	call VPOKE		;55b7   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	add hl,de			;55ba
	djnz TIRA_DEL_MARCO		;55bb
	ret			;55bd

; ----------------------------------------------------------------------
; DATOS casillas_de_las_marcas: Tres palabras con la casilla de la VRAM de
;   cada una de las tres marcas de la tabla de records: 0x3885, 0x38C5 y
;   0x3905, o sea las filas 4, 6 y 8. Las lee 0x558F del cartucho, y 0x553F
;   las indexa por dos con (0xE23C)
;   0x55be..0x55c4  (6 bytes)
DATA_casillas_de_las_marcas:
	defw 03885h	; 55be
	defw 038c5h	; 55c0
	defw 03905h	; 55c2

; ----------------------------------------------------------------------
; DATOS lista_del_marco: Lista de tiles con el marco de la tabla de records y
;   el rotulo. Descifrada con tools/textos.py: «0112 / 3..4 / 7885..6889 /
;   5...AB...6 / 5...CD...6 / 5........6 / WORLD RECORD»
;   0x55c4..0x5615  (81 bytes)
DATA_lista_del_marco:
	defb 02eh,03ah,040h,041h,041h,042h,0feh,04eh,03ah,043h,04bh,04ch,044h,0feh,06bh,03ah	; 55c4  .:@AAB.N:CKLD.k:
	defb 047h,048h,048h,045h,04dh,04eh,046h,048h,048h,049h,0feh,08bh,03ah,045h,04ah,04ah	; 55d4  GHHEMNFHHI..:EJJ
	defb 04ah,051h,052h,04ah,04ah,04ah,046h,0feh,0abh,03ah,045h,04fh,04ah,04ah,053h,054h	; 55e4  JQRJJJF..:EOJJST
	defb 04ah,04ah,050h,046h,0feh,0cbh,03ah,045h,04ah,04ah,04ah,04ah,04ah,04ah,04ah,04ah	; 55f4  JJPF..:EJJJJJJJJ
	defb 046h,0feh,04ah,038h,037h,02fh,032h,02ch,024h,000h,032h,025h,023h,02fh,032h,024h	; 5604  F.J87/2,$.2%#/2$
	defb 0ffh	; 5614

; ----------------------------------------------------------------------
; DATOS rle_564B: Flujo comprimido con su direccion de VRAM delante: 164 bytes
;   de VRAM
;   0x5615..0x5685  (112 bytes)
DATA_rle_564B:
	defb 004h,0ffh,083h,01fh,03fh,07fh,00dh,0ffh,085h,0f8h,0fch,0feh,0ffh,000h,007h,07fh	; 5615  ....?...........
	defb 081h,000h,007h,0feh,008h,07fh,008h,0feh,004h,0ffh,084h,00fh,01fh,07fh,07fh,00ch	; 5625  ................
	defb 0ffh,084h,0f0h,0f8h,0feh,0feh,008h,0ffh,005h,000h,083h,001h,003h,001h,005h,000h	; 5635  ................
	defb 003h,080h,003h,001h,081h,007h,004h,000h,003h,080h,081h,0e0h,005h,000h,08fh,03eh	; 5645  ...............>
	defb 063h,003h,00eh,03ch,070h,07fh,000h,03eh,063h,003h,00eh,003h,063h,03eh,0a0h,000h	; 5655  c..<p..>c...c>..
	defb 00fh,00fh,07fh,0cfh,08fh,04fh,03fh,000h,0f0h,0f0h,0feh,0f3h,0f1h,0f2h,0fch,02fh	; 5665  .....O?......../
	defb 047h,003h,001h,001h,001h,003h,01fh,0f4h,0e2h,0c0h,080h,080h,080h,0c0h,0f8h,000h	; 5675  G...............

; ----------------------------------------------------------------------
; DATOS rle_56BB: Flujo comprimido con su direccion de VRAM delante: 164 bytes
;   de VRAM
;   0x5685..0x56b2  (45 bytes)
DATA_rle_56BB:
	defb 004h,000h,004h,0e0h,004h,000h,004h,0e0h,004h,000h,004h,0e0h,020h,0efh,004h,000h	; 5685  ............ ...
	defb 003h,0e0h,081h,0feh,004h,000h,003h,0e0h,081h,0f0h,004h,000h,003h,0e0h,081h,0feh	; 5695  ................
	defb 008h,0e0h,081h,04fh,007h,04eh,081h,04fh,027h,04eh,020h,06eh,000h	; 56a5  ...O.N.O'N n.

; ----------------------------------------------------------------------
; DATOS registros_de_cuatro_A: Seis registros de cuatro bytes que 0x54A0 del
;   cartucho pasa como segundo puntero a 0x5491, que los guarda en 0xE24D
;   0x56b2..0x56ca  (24 bytes)
DATA_registros_de_cuatro_A:
	defb 06fh,078h,030h,00bh	; 56b2
	defb 075h,07bh,038h,004h	; 56b6
	defb 07dh,07ch,03ch,006h	; 56ba
	defb 081h,07ch,040h,00bh	; 56be
	defb 06dh,07bh,02ch,006h	; 56c2
	defb 077h,084h,034h,00bh	; 56c6

; ----------------------------------------------------------------------
; DATOS registros_de_cuatro_B: Otros seis, que 0x549D del cartucho pasa como
;   primero y 0x5491 guarda en 0xE24B
;   0x56ca..0x56e2  (24 bytes)
DATA_registros_de_cuatro_B:
	defb 067h,077h,044h,00bh	; 56ca
	defb 071h,07ah,048h,004h	; 56ce
	defb 078h,075h,04ch,006h	; 56d2
	defb 07bh,078h,050h,00bh	; 56d6
	defb 06ah,07bh,02ch,006h	; 56da
	defb 0e0h,000h,008h,000h	; 56de

; ----------------------------------------------------------------------
; DATOS tabla_de_5536: Los bytes que 0x5500 indexa, y que compara contra los
;   seis de 0xE222
;   0x56e2..0x5702  (32 bytes)
DATA_tabla_de_5536:
	defb 000h,000h,000h,000h,000h,003h,003h,002h	; 56e2  ........
	defb 002h,002h,001h,001h,001h,001h,001h,000h	; 56ea  ........
	defb 000h,001h,001h,001h,001h,001h,002h,002h	; 56f2  ........
	defb 002h,003h,003h,003h,000h,000h,000h,000h	; 56fa  ........

; ======================================================================
; CODIGO 0x5702..0x5808  (262 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; EL LANZADOR DE PLATOS. Cada 0x18 fotogramas busca una de las tres
; ranuras de 0xE100 que este libre y suelta un plato. Ni la direccion
; ni la altura salen de un azar de verdad: se leen BIT A BIT de dos
; tablas, la de 0x5808 y la de 0x5830, cada una recorrida con su
; propio contador. El mismo cartucho lanza siempre igual.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
LANZA_UN_PLATO:		; Cada 0x18 fotogramas suelta un plato por la ranura que este libre
	ld hl,0e1a6h		;5702   ; Mientras E1A5 o E1A6 no esten a cero, no se lanza nada
	ld a,(hl)			;5705
	dec hl			;5706
	or (hl)			;5707
	ret z			;5708
	ld hl,0e140h		;5709
	ld a,(hl)			;570c
	dec (hl)			;570d   ; E140: la cuenta atras entre plato y plato
	and a			;570e
	ret nz			;570f
	ld (hl),a			;5710
	ld de,0e100h		;5711
	ld b,003h		;5714
BUSCA_RANURA_LIBRE:		; Las tres ranuras de 0xE100, de 0x10 en 0x10
	ld a,(de)			;5716
	and a			;5717   ; La primera con el estado a cero
	jr z,SUELTA_EL_PLATO		;5718
	ld a,010h		;571a
	add a,e			;571c
	ld e,a			;571d
	djnz BUSCA_RANURA_LIBRE		;571e
	ret			;5720
SUELTA_EL_PLATO:		; Rellena la ranura: 0x18 fotogramas hasta el siguiente y la postura de partida
	ld (hl),018h		;5721   ; Otros 0x18 fotogramas hasta el proximo
	inc hl			;5723
	push hl			;5724
	ld hl,0e171h		;5725   ; E171 cuenta los platos de la tanda
	ld a,(hl)			;5728
	inc (hl)			;5729
	ld c,001h		;572a
	cp 00eh		;572c   ; En el plato 0x0E la postura de partida sube a 2 y en el 0x1D a 3: no se lanzan mas platos, valen mas
	jr nz,L_5731		;572e
	inc c			;5730
L_5731:
	cp 01dh		;5731   ; ...y en el 0x1D, de tres en tres
	jr nz,L_5737		;5733
	ld c,003h		;5735
L_5737:
	ld a,c			;5737
	ld (de),a			;5738
	inc de			;5739
	pop hl			;573a
	ld a,(hl)			;573b
	inc (hl)			;573c
	ld b,a			;573d
	rra			;573e   ; Tres rra: el contador entre ocho da el byte de la tabla
	rra			;573f
	rra			;5740
	and 01fh		;5741
	ex af,af'			;5743
	ld hl,0e074h		;5744   ; E074, la dificultad, elige de que fila de la tabla se lee
	ld a,(hl)			;5747
	add a,a			;5748
	add a,a			;5749
	add a,(hl)			;574a
	ld hl,05808h		;574b   ; Cinco bytes por dificultad
	call HL_MAS_A		;574e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ex af,af'			;5751
	call HL_MAS_A		;5752
	ld a,b			;5755
	and 007h		;5756   ; Los tres bits bajos: el bit dentro del byte
	ld b,a			;5758
	inc b			;5759
	ld a,(hl)			;575a
SACA_EL_BIT:		; Rota el byte hasta dejar en el acarreo el bit que toca
	rla			;575b
	djnz SACA_EL_BIT		;575c
	ex de,hl			;575e
	ld (hl),000h		;575f
	inc hl			;5761
	ld (hl),090h		;5762   ; Y = 0x90: los platos salen de abajo
	inc hl			;5764
	ld de,01000h		;5765   ; Segun el bit, el plato sale hacia un lado o hacia el otro
	jr nc,L_576D		;5768
	ld de,0f000h		;576a
L_576D:
	ld (hl),e			;576d
	inc hl			;576e
	ld (hl),d			;576f
	inc hl			;5770
	inc hl			;5771
	inc hl			;5772
	ld de,(0e142h)		;5773   ; E142: la velocidad que se le pone
	call c,CAMBIA_EL_SIGNO		;5777
	ld (hl),e			;577a
	inc hl			;577b
	ld (hl),d			;577c
	dec hl			;577d
	dec hl			;577e
	push hl			;577f
	ld a,(0e141h)		;5780   ; E141 cuenta las alturas, y su tabla es la de 0x5830
	dec a			;5783
	ld b,a			;5784
	rra			;5785
	rra			;5786
	and 03fh		;5787   ; Dos bits por altura: cuatro alturas distintas
	ld hl,05830h		;5789   ; La tabla de alturas, leida de dos en dos bits
	call HL_MAS_A		;578c   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,b			;578f
	and 003h		;5790   ; Los dos bits bajos del contador: cual de los cuatro pares
	ld b,a			;5792
	inc b			;5793
	ld a,(hl)			;5794
SACA_LOS_DOS_BITS:		; Rota de dos en dos hasta el par que toca
	rlca			;5795   ; Dos rotaciones por par
	rlca			;5796
	djnz SACA_LOS_DOS_BITS		;5797
	ld l,b			;5799
	ld h,b			;579a
	rrca			;579b
	rrca			;579c
	and 003h		;579d   ; Y con los dos bits, la altura
	ld (0e200h),a		;579f   ; E200 se queda con la altura, de 0 a 3
	add a,a			;57a2
	add a,002h		;57a3   ; Y de ella salen las vueltas del bucle de abajo
	ld b,a			;57a5
	ld de,(0e142h)		;57a6
	sra d		;57aa   ; La velocidad partida por cuatro, con sra: con signo
	rr e		;57ac
	sra d		;57ae
	rr e		;57b0
ACUMULA_LA_ALTURA:		; Suma la velocidad tantas veces como diga la altura
	add hl,de			;57b2
	djnz ACUMULA_LA_ALTURA		;57b3
	pop de			;57b5
	ex de,hl			;57b6
	call CAMBIA_EL_SIGNO		;57b7
	sra d		;57ba   ; Otra division por dos, ya para guardarla
	rr e		;57bc
	ld (hl),d			;57be   ; La velocidad, guardada del reves
	dec hl			;57bf
	ld (hl),e			;57c0
	ld e,l			;57c1
	ld d,h			;57c2
	ex de,hl			;57c3
	dec de			;57c4
	call CASILLA_DE_LA_RANURA		;57c5   ; La casilla de la ranura que toca
	ld a,(0e200h)		;57c8
	cp 002h		;57cb   ; Por debajo de la altura 2, un patron; por encima, otro
	ld a,020h		;57cd   ; El patron 0x20 o el 0x50 segun el lado
	jr c,COLOCA_EL_SPRITE_DEL_PLATO		;57cf
	ld a,050h		;57d1
COLOCA_EL_SPRITE_DEL_PLATO:		; Deja el patron, el color y la marca de vivo en la ficha del plato
	ld (hl),a			;57d3   ; El patron
	inc hl			;57d4
	inc hl			;57d5
	ld (hl),098h		;57d6   ; El color 0x98
	inc hl			;57d8
	ld a,(de)			;57d9   ; Y la marca de vivo
	ld (hl),a			;57da
	inc hl			;57db
	ld (hl),000h		;57dc
	inc hl			;57de
	ld (hl),001h		;57df
	ld a,005h		;57e1   ; El sonido 0x05: el lanzamiento
	call 0c86bh		;57e3   ; DISCO: al gancho (suena_2) en vez de `call ARRANCA_EL_EFECTO`
	ld hl,0e19bh		;57e6   ; E19B: si esta puesto, se apunta un plato mas
	ld a,(hl)			;57e9
	and a			;57ea
	ret z			;57eb
	dec hl			;57ec
	inc (hl)			;57ed
	ret			;57ee
CASILLA_DE_LA_RANURA:		; De la direccion de la ranura saca la casilla de su ficha de sprite
	ld a,l			;57ef   ; El nibble alto de L dice la ranura
	rra			;57f0
	rra			;57f1
	rra			;57f2
	rra			;57f3
	and 003h		;57f4
	ld c,a			;57f6
	add a,a			;57f7   ; Por seis: seis bytes por ranura en la tabla de fichas
	add a,a			;57f8
	add a,c			;57f9
	add a,c			;57fa
	ld l,080h		;57fb   ; La tabla de fichas arranca en el 0x80 de la pagina
	add a,l			;57fd
	ld l,a			;57fe
	ret			;57ff
CAMBIA_EL_SIGNO:		; Complemento a dos de DE: la velocidad hacia el otro lado
	ld a,d			;5800
	cpl			;5801
	ld d,a			;5802
	ld a,e			;5803
	cpl			;5804
	ld e,a			;5805
	inc de			;5806   ; El cpl de los dos bytes mas uno: complemento a dos
	ret			;5807

; ----------------------------------------------------------------------
; DATOS direcciones_de_los_platos: Cinco bytes por dificultad -ocho
;   dificultades- que el lanzador lee BIT A BIT: cada bit dice hacia que lado
;   sale el plato. Es lo que hace de azar, y por eso el cartucho lanza siempre
;   igual
;   0x5808..0x5830  (40 bytes)
DATA_direcciones_de_los_platos:
	defb 0ffh,0fdh,0ffh,0fbh,0ffh,00fh,033h,035h	; 5808  ......35
	defb 01ch,070h,0cch,0c9h,033h,024h,0cdh,0cch	; 5810  .p..3$..
	defb 0cah,0a5h,05ah,0ach,055h,055h,055h,0aah	; 5818  ..Z.UUU.
	defb 0cah,06ah,0d4h,0cdh,05bh,056h,0a9h,0e2h	; 5820  .j..[V..
	defb 0abh,055h,0eah,0adh,0d5h,0cah,02bh,057h	; 5828  .U....+W

; ----------------------------------------------------------------------
; DATOS alturas_de_los_platos: Nueve bytes que se leen de DOS EN DOS BITS:
;   cuatro alturas posibles por pareja, con su propio contador (E141)
;   0x5830..0x5839  (9 bytes)
DATA_alturas_de_los_platos:
	defb 033h,0dch,08dh,0c8h,0dch,0dch,08dh,0c8h,0cch	; 5830  3........

; ======================================================================
; CODIGO 0x5839..0x5a70  (567 bytes)
; ======================================================================


CAEN_LOS_PLATOS:		; A cada plato vivo le suma la gravedad, que es mayor cuanto mas alto va, y lo mata al salirse por abajo
	ld hl,0e100h		;5839
	ld b,003h		;583c
L_583E:
	push hl			;583e
	ld a,(hl)			;583f
	dec a			;5840
	cp 003h		;5841   ; Solo las posturas 1, 2 y 3: las demas ya no caen
	jr nc,L_587A		;5843
	inc hl			;5845
	inc hl			;5846
	ld a,(hl)			;5847
	inc hl			;5848
	inc hl			;5849
	inc hl			;584a
	cp 060h		;584b   ; Por encima de la Y 0x60, la gravedad es 1...
	ld e,001h		;584d
	jr nc,L_5868		;584f
	ld e,006h		;5851
	cp 050h		;5853   ; ...entre 0x50 y 0x60, 6...
	jr nc,L_5868		;5855
	ld e,010h		;5857
	cp 038h		;5859   ; ...y por debajo de 0x38, 0x10: cuanto mas arriba, mas despacio
	jr nc,L_5868		;585b   ; El plato ya se fue del todo
	inc hl			;585d
	ld a,(hl)			;585e
	dec hl			;585f
	and a			;5860
	jr z,L_5868		;5861
	xor a			;5863   ; La ranura se cierra
	ld (hl),a			;5864
	inc hl			;5865
	ld (hl),a			;5866
	dec hl			;5867
L_5868:
	ld a,e			;5868
	add a,(hl)			;5869   ; La gravedad, sumada a la Y de 16 bits
	ld (hl),a			;586a
	inc hl			;586b
	jr nc,L_586F		;586c
	inc (hl)			;586e
L_586F:
	ld a,(hl)			;586f
	dec a			;5870
	cp 010h		;5871   ; Pasado el 0x10 por abajo, el plato se apaga
	jr nc,L_587A		;5873
	ld (hl),000h		;5875   ; La ranura se cierra y el plato se da por ido
	dec hl			;5877
	ld (hl),0ffh		;5878
L_587A:
	pop hl			;587a
	ld de,00010h		;587b   ; 0x10 bytes: la ranura siguiente
	add hl,de			;587e
	djnz L_583E		;587f
	ret			;5881
MUEVE_LOS_PLATOS:		; A cada plato vivo le suma su velocidad a la X y a la Y, las dos de 16 bits
	ld hl,0e100h		;5882   ; Las tres ranuras de plato de 0xE100
	ld de,0e105h		;5885   ; Y sus tres velocidades de 0xE105
	ld b,003h		;5888
L_588A:
	push hl			;588a
	push de			;588b
	ld a,(hl)			;588c   ; La ranura vacia se salta
	and a			;588d
	jr z,L_58A0		;588e
	inc hl			;5890
	ld c,002h		;5891   ; Dos parejas: la X y la Y
SUMA_LAS_PALABRAS:		; De dos en dos bytes, C veces: lo que hay en DE se le suma a lo que hay en HL
	ld a,(de)			;5893
	add a,(hl)			;5894
	ld (hl),a			;5895
	inc hl			;5896
	inc de			;5897
	ld a,(de)			;5898
	adc a,(hl)			;5899   ; Y el acarreo al byte alto
	ld (hl),a			;589a
	inc hl			;589b
	inc de			;589c
	dec c			;589d   ; C parejas
	jr nz,SUMA_LAS_PALABRAS		;589e
L_58A0:
	pop de			;58a0
	pop hl			;58a1
	ld a,010h		;58a2   ; Y al siguiente, 0x10 bytes mas alla
	add a,l			;58a4
	ld l,a			;58a5
	ld a,010h		;58a6
	add a,e			;58a8
	ld e,a			;58a9
	djnz L_588A		;58aa
	ret			;58ac
MIRA_LOS_IMPACTOS:		; Para cada plato mira si el disparo le ha dado, y si si, lo revienta
	ld hl,0e100h		;58ad
	ld b,003h		;58b0   ; Las tres ranuras de plato
L_58B2:
	push bc			;58b2
	ld (0e200h),hl		;58b3   ; La ranura en curso se aparca en E200
	call SE_ACABO_EL_PLATO		;58b6
	call c,REVIENTA_EL_PLATO		;58b9   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Con acarreo, el plato estaba tocado
	pop bc			;58bc
	ld hl,(0e200h)		;58bd
	ld a,010h		;58c0
	add a,l			;58c2
	ld l,a			;58c3
	djnz L_58B2		;58c4
	ret			;58c6
ACELERA_UN_POCO:		; Le quita 0x40 a la velocidad, sin bajar de 0x180: los platos siguientes salen mas rapidos
	ld hl,(0e142h)		;58c7
	ld de,0ffc0h		;58ca   ; 0x40 menos: los platos van mas rapidos
	add hl,de			;58cd
	ld b,h			;58ce
	ld c,l			;58cf
	and a			;58d0
	ld de,00180h		;58d1   ; 0x180 es el suelo de la velocidad
	sbc hl,de		;58d4
	jr nc,L_58DA		;58d6
	ld c,e			;58d8
	ld b,d			;58d9
L_58DA:
	ld (0e142h),bc		;58da
	ret			;58de
REVIENTA_EL_PLATO:		; Lo apunta, acelera el siguiente, y borra la ranura y su ficha de sprite
	ld a,(0e179h)		;58df
	and a			;58e2   ; Con E179 a cero, se marca el desempate en E199
	jr nz,L_58EA		;58e3
	ld a,001h		;58e5
	ld (0e199h),a		;58e7
L_58EA:
	call ACELERA_UN_POCO		;58ea   ; El plato siguiente sale mas rapido
	ld a,00eh		;58ed   ; E160 = 0x0E
	ld (0e160h),a		;58ef
	ld hl,0e174h		;58f2   ; E172, E173 y E174 a cero
	xor a			;58f5
	ld (hl),a			;58f6
	dec hl			;58f7
	ld (hl),a			;58f8
	dec hl			;58f9
	dec hl			;58fa
	ld (hl),a			;58fb
BORRA_LA_RANURA:		; Los ocho bytes de la ranura a cero y su ficha de sprite aparcada
	ld hl,(0e200h)		;58fc
	ld c,008h		;58ff
BUCLE_DE_BORRADO:		; Deja la ranura a cero y saca su ficha de la pantalla
	ld (hl),000h		;5901
	inc hl			;5903
	dec c			;5904   ; C bytes a cero
	jr nz,BUCLE_DE_BORRADO		;5905
	call CASILLA_DE_LA_RANURA		;5907
	ld (hl),000h		;590a
	ld c,005h		;590c
L_590E:
	inc hl			;590e
	ld (hl),0e0h		;590f   ; 0xE0 en los cinco bytes: la ficha sale de la pantalla
	dec c			;5911
	jr nz,L_590E		;5912
	ret			;5914
SE_ACABO_EL_PLATO:		; Devuelve con acarreo por dos motivos: el plato ha llegado a los ocho puntos del borde (0x591E), o el perdigon ya ha subido por encima de el (0x592F)
	ld a,(hl)			;5915   ; La primera casilla de la ranura dice la postura
	ld b,a			;5916
	and a			;5917
	ret z			;5918   ; Con la ranura vacia no hay nada que mirar
	inc hl			;5919
	inc hl			;591a
	inc hl			;591b
	inc hl			;591c
	ld a,(hl)			;591d
	add a,008h		;591e   ; X+8 por debajo de 0x10 es la franja de ocho puntos de los dos bordes: el plato se ha ido de la pantalla
	cp 010h		;5920
	ret c			;5922
	ld a,b			;5923
	cp 004h		;5924   ; De la postura 4 para arriba no se mira lo del perdigon: a los bichos no se les revienta por esa via
	ret nc			;5926
	dec hl			;5927
	dec hl			;5928
	ld e,(hl)			;5929
	call CASILLA_DE_LA_RANURA		;592a
	inc hl			;592d
	inc hl			;592e
	ld a,(hl)			;592f
	dec a			;5930
	sub e			;5931   ; Y la distancia en X: si sale con acarreo, el disparo cae dentro
	ret			;5932
MUEVE_LOS_PERDIGONES:		; A los tres perdigones les resta su paso a la Y y les copia el patron del plato al que van
	ld de,0e104h		;5933
	ld hl,0e180h		;5936
	ld b,003h		;5939   ; Los tres perdigones
L_593B:
	ld c,(hl)			;593b
	inc hl			;593c
	ld a,(hl)			;593d
	sub c			;593e   ; La Y de 16 bits, menos el paso
	ld (hl),a			;593f
	inc hl			;5940
	jr nc,L_5944		;5941
	dec (hl)			;5943
L_5944:
	inc hl			;5944
	ld a,(de)			;5945   ; El patron sale de la ranura del plato
	ld (hl),a			;5946
	inc hl			;5947
	inc hl			;5948
	inc hl			;5949
	ld a,010h		;594a   ; 0x10 bytes: el perdigon siguiente
	add a,e			;594c
	ld e,a			;594d
	djnz L_593B		;594e
	ld de,0e0d4h		;5950
	ld hl,0e180h		;5953
	ld a,003h		;5956   ; Tres perdigones
COPIA_LAS_FICHAS:		; Los cuatro bytes de cada perdigon, a la tabla de fichas de 0xE0D4
	inc hl			;5958   ; Dos bytes de cabecera que no se copian
	inc hl			;5959
	ld bc,00004h		;595a
	ldir		;595d   ; Y sus cuatro bytes de ficha
	dec a			;595f
	jr nz,COPIA_LAS_FICHAS		;5960
	ret			;5962
APUNTA_LA_ESCOPETA:		; Deja el color y el patron de los dos canones, y los apunta al plato mas cercano a cada altura
	ld a,(0e170h)		;5963   ; Con la tanda acabada (E170 a cero), otro color
	and a			;5966
	ld a,006h		;5967
	jr z,L_596D		;5969
	ld a,001h		;596b
L_596D:
	ld (0e0c3h),a		;596d
	ld (0e0c7h),a		;5970
	ld a,(0e174h)		;5973   ; E174 elige el patron: cuatro por postura
	add a,a			;5976
	add a,a			;5977
	add a,004h		;5978
	ld (0e0c2h),a		;597a
	ld (0e0c6h),a		;597d
	ld d,090h		;5980   ; El canon de abajo busca alrededor de la Y 0x90...
	call PLATO_MAS_CERCANO		;5982
	ld (0e0c0h),a		;5985   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld d,060h		;5988   ; ...y el de arriba, de la 0x60
	call PLATO_MAS_CERCANO		;598a
	ld (0e0c4h),a		;598d
	ret			;5990
PLATO_MAS_CERCANO:		; De los tres platos, el que menos se aleje de la Y de D; si no hay ninguno, 0x90
	ld e,0ffh		;5991   ; E arranca en 0xFF: la distancia mas grande posible
	ld b,003h		;5993
	ld hl,0e100h		;5995
L_5998:
	ld a,(hl)			;5998   ; Con la ranura vacia, se pasa de largo
	and a			;5999
	inc hl			;599a
	inc hl			;599b
	inc hl			;599c
	inc hl			;599d
	jr z,L_59AD		;599e
	ld a,d			;59a0
	sub (hl)			;59a1   ; La distancia, en valor absoluto
	jr nc,L_59A6		;59a2
	neg		;59a4
L_59A6:
	cp e			;59a6   ; Y se queda con la menor
	jr nc,L_59AD		;59a7
	ld e,a			;59a9
	ld (0e200h),hl		;59aa
L_59AD:
	ld a,00ch		;59ad   ; 0x0C bytes: la ranura siguiente
	add a,l			;59af
	ld l,a			;59b0
	djnz L_5998		;59b1
	ld hl,(0e200h)		;59b3
	dec hl			;59b6
	dec hl			;59b7
	ld a,(hl)			;59b8   ; Sin plato en esa ranura, la escopeta no apunta ahi
	and a			;59b9
	jr z,L_59BF		;59ba
	cp 090h		;59bc
	ret c			;59be
L_59BF:
	ld a,090h		;59bf   ; Sin ningun plato, la escopeta se queda apuntando a 0x90
	ret			;59c1
DISPARA:		; Con el mando, dispara el canon que toque: el bit 3 el de ABAJO (E0C0) y los bits 2 y 4 el de ARRIBA (E0C4)
	ld hl,0e043h		;59c2
	bit 3,(hl)		;59c5   ; Bit 3 del mando: el canon de arriba
	push hl			;59c7
	call nz,DISPARA_ABAJO		;59c8
	pop hl			;59cb
	ld a,(hl)			;59cc
	and 014h		;59cd   ; Bits 2 y 4: el de abajo
	ret z			;59cf
DISPARA_ARRIBA:		; El canon de arriba, el de 0xE0C4
	ld de,0e0c4h		;59d0
	inc a			;59d3
	jr UN_DISPARO		;59d4
DISPARA_ABAJO:		; El de abajo, el de 0xE0C0
	ld de,0e0c0h		;59d6
	xor a			;59d9
UN_DISPARO:		; Apunta la escopeta, gasta un cartucho y mira si le da a alguno de los tres platos
	ld (0e178h),a		;59da   ; E178 se queda con el canon que ha disparado: cero el de abajo y distinto de cero el de arriba. Es lo unico que hace falta acertar para que salga el pajaro
	xor a			;59dd
	ld (0e1aah),a		;59de   ; E1AA a cero: todavia no ha dado
	ld (0e203h),de		;59e1
	ld hl,0e172h		;59e5
	ld a,(hl)			;59e8
	and a			;59e9   ; Sin cartuchos (E172 a cero) solo suena el clic
	ld a,08ch		;59ea
	jp z,0c828h		;59ec   ; DISCO: al gancho (suena) en vez de `jp z,SUENA_SI_SE_PUEDE`
	ld a,(0e1abh)		;59ef   ; Y con E1AB puesto tampoco se gasta: es el disparo de la demo
	and a			;59f2
	jr nz,L_59F6		;59f3
	dec (hl)			;59f5
L_59F6:
	ld hl,0e100h		;59f6
	ld a,(0e160h)		;59f9   ; E160 es el margen de acierto: cuanto mas alto, mas facil
	ld c,a			;59fc
	ld b,003h		;59fd
L_59FF:
	push bc			;59ff
	push de			;5a00
	ld (0e200h),hl		;5a01   ; La ranura en curso se aparca en E200
	ld a,(hl)			;5a04   ; Con la ranura vacia no hay plato al que dar
	and a			;5a05
	jr z,L_5A1C		;5a06
	inc hl			;5a08
	inc hl			;5a09
	ld a,(de)			;5a0a
	sub (hl)			;5a0b
	sub 006h		;5a0c   ; Seis de margen en la X...
	add a,c			;5a0e
	jr nc,L_5A1C		;5a0f
	inc hl			;5a11
	inc hl			;5a12
	inc de			;5a13
	ld a,(de)			;5a14
	sub (hl)			;5a15
	sub 006h		;5a16   ; ...y otros seis en la Y
	add a,c			;5a18
	call c,HA_DADO		;5a19
L_5A1C:
	pop de			;5a1c
	ld hl,(0e200h)		;5a1d
	ld bc,00010h		;5a20   ; 0x10 bytes: la ranura siguiente
	add hl,bc			;5a23
	pop bc			;5a24
	djnz L_59FF		;5a25
	ld a,04eh		;5a27   ; El sonido 0x4E: el disparo
	jp 0c828h		;5a29   ; DISCO: al gancho (suena) en vez de `jp SUENA_SI_SE_PUEDE`
HA_DADO:		; Apunta el impacto; con E1AB puesto solo cuenta, y si no, revienta el plato y saca el numero
	ld hl,0e1abh		;5a2c
	ld a,(hl)			;5a2f
	and a			;5a30   ; E1AB puesto: es el disparo de la demo, solo se apunta
	jr z,REVIENTA_Y_PUNTUA		;5a31
	inc a			;5a33
	dec hl			;5a34
	ld (hl),a			;5a35
	ret			;5a36
REVIENTA_Y_PUNTUA:		; Cobra los puntos, suena, y busca hueco para el numerito que sale flotando
	call COBRA_EL_PLATO		;5a37
	ld a,050h		;5a3a   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | El sonido 0x50: el plato roto
	call 0c828h		;5a3c
	ld de,0e0e0h		;5a3f
	ld hl,0e175h		;5a42
	ld b,002h		;5a45   ; Dos huecos para los numeros que flotan
BUSCA_UN_HUECO:		; Recorre las ranuras hasta dar con una a cero y monta ahi la ficha que apunte E203
	ld a,(hl)			;5a47
	and a			;5a48
	jr z,L_5A52		;5a49
	inc hl			;5a4b
	inc de			;5a4c   ; Cuatro bytes de ficha por ranura
	inc de			;5a4d
	inc de			;5a4e
	inc de			;5a4f
	djnz BUSCA_UN_HUECO		;5a50
L_5A52:
	ld (hl),010h		;5a52   ; 0x10 fotogramas de vida
	ld hl,(0e203h)		;5a54   ; El molde de la ficha
	ld a,(hl)			;5a57
	add a,010h		;5a58   ; 0x10 mas abajo que el molde
	ld (de),a			;5a5a
	inc hl			;5a5b
	inc de			;5a5c
	ld a,(hl)			;5a5d
	ld (de),a			;5a5e
	inc de			;5a5f
	ld a,(0e202h)		;5a60   ; El patron del numero sale de la tabla que empieza en el ret de 0x5A6F
	ld hl,l5a6fh		;5a63
	call HL_MAS_A		;5a66   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;5a69
	ld (de),a			;5a6a
	inc de			;5a6b
	ld a,001h		;5a6c
	ld (de),a			;5a6e
L_5A6F:
	ret			;5a6f

; ----------------------------------------------------------------------
; DATOS patrones_del_numero: Los patrones del numerito que sale al romper un
;   plato, uno por postura: 0x14, 0x18, 0x1C, 0x3C, 0x1C, 0x1C, 0x1C. La
;   indexa 0x5A60 desde el RET de 0x5A6F, asi que la entrada 0 es el propio
;   opcode 0xC9 y nunca se usa
;   0x5a70..0x5a77  (7 bytes)
DATA_patrones_del_numero:
	defb 014h,018h,01ch,03ch,01ch,01ch,01ch	; 5a70

; ======================================================================
; CODIGO 0x5a77..0x5ad5  (94 bytes)
; ======================================================================


COBRA_EL_PLATO:		; Suma al marcador lo que valga la postura en la que se rompio, y sube la dificultad
	ld hl,(0e200h)		;5a77   ; La ranura que se aparco en E200
	ld a,(hl)			;5a7a   ; Su postura, a E202
	ld (0e202h),a		;5a7b
	cp 004h		;5a7e   ; EL SECRETO: la postura 4 es el pulpo, y si E178 dice que se le dio con el canon de arriba, E179 queda marcado y 0x75F9 sacara el pajaro
	jr nz,L_5A8F		;5a80
	ex af,af'			;5a82
	ld a,(0e178h)		;5a83
	and a			;5a86
	ld a,001h		;5a87
	jr z,L_5A8E		;5a89
	ld (0e179h),a		;5a8b
L_5A8E:
	ex af,af'			;5a8e
L_5A8F:
	push af			;5a8f
	ld hl,l5ad4h		;5a90   ; Otra tabla que arranca en un ret: lo que paga cada postura, en BCD
	call HL_MAS_A		;5a93   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Indexada por la postura
	ld a,(hl)			;5a96
	ld hl,0e088h		;5a97
	add a,(hl)			;5a9a
	daa			;5a9b   ; El daa: los puntos van en BCD
	ld (hl),a			;5a9c
	inc hl			;5a9d
	jr nc,L_5AA1		;5a9e
	inc (hl)			;5aa0
L_5AA1:
	pop af			;5aa1
	cp 005h		;5aa2   ; Por debajo de la postura 5, la ranura se borra
	call c,BORRA_LA_RANURA		;5aa4
	ld hl,0e172h		;5aa7
	ld (hl),002h		;5aaa   ; Dos cartuchos otra vez
	inc hl			;5aac
	inc (hl)			;5aad
	bit 0,(hl)		;5aae   ; Uno de cada dos impactos sube el nivel
	ret nz			;5ab0
	inc hl			;5ab1
	inc (hl)			;5ab2
	ld a,(hl)			;5ab3
	cp 004h		;5ab4   ; El nivel tapa en 3
	jr c,L_5ABA		;5ab6
	ld a,003h		;5ab8
L_5ABA:
	ld (hl),a			;5aba
	add a,a			;5abb
	add a,00eh		;5abc   ; Y de el sale el margen de acierto: 0x0E, 0x10, 0x12 o 0x14
	ld (0e160h),a		;5abe
	ld hl,0e142h		;5ac1
	ld a,020h		;5ac4   ; La velocidad sube 0x20
	add a,(hl)			;5ac6
	ld (hl),a			;5ac7
	ret nc			;5ac8
	inc hl			;5ac9
	inc (hl)			;5aca
	ld a,(hl)			;5acb
	cp 004h		;5acc   ; Con tope en 4
	ret c			;5ace
	ld (hl),004h		;5acf
	dec hl			;5ad1
	ld (hl),000h		;5ad2
L_5AD4:
	ret			;5ad4

; ----------------------------------------------------------------------
; DATOS puntos_por_postura: Lo que paga cada postura al romper el plato, en
;   BCD: 01, 05, 10, 30, 10, 00, 00. Con el mismo apano: 0x5A90 la indexa
;   desde el RET de 0x5AD4
;   0x5ad5..0x5adc  (7 bytes)
DATA_puntos_por_postura:
	defb 001h,005h,010h,030h,010h,000h,000h	; 5ad5

; ======================================================================
; CODIGO 0x5adc..0x5b7a  (158 bytes)
; ======================================================================


GASTA_LOS_NUMEROS:		; Los tres numeros que flotan pierden un fotograma de vida y, al acabarse, se aparcan
	ld hl,0e175h		;5adc
	ld de,0e0e0h		;5adf
	ld b,003h		;5ae2
L_5AE4:
	dec (hl)			;5ae4
	jp p,L_5AEC		;5ae5   ; Con la cuenta en negativo, el numero se apaga
	inc (hl)			;5ae8
	ld a,0e0h		;5ae9
	ld (de),a			;5aeb
L_5AEC:
	inc de			;5aec   ; Cuatro bytes por ficha
	inc de			;5aed
	inc de			;5aee
	inc de			;5aef
	inc hl			;5af0
	djnz L_5AE4		;5af1   ; Las que queden
	ret			;5af3
ARRANCA_LA_BARRA:		; La primera vez guarda la postura en E148, y luego sube la Y tres puntos por fotograma
	ld hl,0e116h		;5af4
	ld a,(hl)			;5af7
	or a			;5af8   ; E116: solo la primera vez
	jr nz,L_5B05		;5af9
	inc a			;5afb
	ld (hl),a			;5afc
	ld a,(0e202h)		;5afd
	and 00fh		;5b00   ; El nibble bajo de E202: la fuerza del viento
	ld (0e148h),a		;5b02
L_5B05:
	ld hl,0e0ddh		;5b05
	inc (hl)			;5b08   ; Tres puntos por fotograma
	inc (hl)			;5b09
	inc (hl)			;5b0a
	ret			;5b0b
SUBE_EL_ANGULO:		; Con el boton, el angulo del rotulo ANGLE sube 0,28 grados en BCD y da la vuelta a los 4,00
	ld a,(0e112h)		;5b0c
	or a			;5b0f
	ret nz			;5b10
	ld a,(0e044h)		;5b11
	and 010h		;5b14   ; Bit 4 del mando: el boton
	ret z			;5b16
	ld hl,0e114h		;5b17
	ld a,(hl)			;5b1a
	dec hl			;5b1b
	cp 010h		;5b1c   ; Pasado el 0x10 el contador se reinicia
	jr c,L_5B24		;5b1e
	ld (hl),000h		;5b20
	jr L_5B39		;5b22
L_5B24:
	ld a,(hl)			;5b24
	add a,028h		;5b25   ; 0x28 en BCD: el angulo sube de 0,28 en 0,28 grados
	daa			;5b27
	ld (hl),a			;5b28   ; El resultado, otra vez a su sitio
	jr nc,L_5B39		;5b29
	inc hl			;5b2b   ; Con acarreo, sube la cifra de las centenas
	ld a,(hl)			;5b2c
	add a,001h		;5b2d
	daa			;5b2f
	ld (hl),a			;5b30
	dec hl			;5b31
	ld a,(hl)			;5b32
	cp 004h		;5b33   ; A los 4,00 grados, vuelta a empezar
	jr nz,L_5B38		;5b35
	xor a			;5b37
L_5B38:
	ld (hl),a			;5b38
L_5B39:
	ld a,(0e045h)		;5b39
	and 010h		;5b3c   ; Y hasta soltar el boton no se admite otro
	ret nz			;5b3e
	inc a			;5b3f
	ld (0e112h),a		;5b40
	ret			;5b43
CENTRA_EL_VIENTO:		; Del valor de E202 saca el viento, en valor absoluto y centrado en 0x80
	ld a,(0e202h)		;5b44
	ld c,a			;5b47
	and 00fh		;5b48
	bit 7,c		;5b4a   ; El bit 7 dice para que lado sopla
	jr z,L_5B50		;5b4c
	neg		;5b4e
L_5B50:
	add a,080h		;5b50   ; 0x80 es el centro: sin viento
	ld (0e204h),a		;5b52
	ret			;5b55
CORRIGE_LA_DERIVA:		; Segun la altura, la deriva se va corrigiendo: cada tramo de la tabla de 0x5B7A quita un punto
	ld hl,05b7ah		;5b56
	ld de,0e148h		;5b59   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | E148, el tramo por el que va
	ld a,(de)			;5b5c
	call HL_MAS_A		;5b5d
	ld a,(hl)			;5b60   ; La altura de ese tramo
	ld hl,0e0ddh		;5b61
	cp (hl)			;5b64   ; Mientras no se pase de la altura del tramo, no toca
	ret nc			;5b65
	ld a,(de)			;5b66
	or a			;5b67
	jr z,L_5B6B		;5b68
	dec a			;5b6a
L_5B6B:
	ld (de),a			;5b6b
	ld hl,0e0dch		;5b6c   ; Y la deriva, que se corrige un punto
	ld a,(0e202h)		;5b6f
	or a			;5b72
	jp p,L_5B78		;5b73   ; El signo de E202 dice hacia donde se corrige
	dec (hl)			;5b76
	ret			;5b77
L_5B78:
	inc (hl)			;5b78
	ret			;5b79

; ----------------------------------------------------------------------
; DATOS ocho_de_5B8C: Ocho bytes que 0x5B56 indexa con (0xE148)
;   0x5b7a..0x5b82  (8 bytes)
DATA_ocho_de_5B8C:
	defb 0f0h,0c8h,0b0h,098h,080h,068h,050h,038h	; 5b7a  .....hP8

; ======================================================================
; CODIGO 0x5b82..0x5b95  (19 bytes)
; ======================================================================


SIGUIENTE_VIENTO:		; Avanza el contador de E203 en redondo y saca de la tabla el viento nuevo
	ld hl,05b95h		;5b82
	ld de,0e203h		;5b85
	ld a,(de)			;5b88
	inc a			;5b89
	and 00fh		;5b8a   ; Dieciseis valores en redondo
	ld (de),a			;5b8c
	call HL_MAS_A		;5b8d
	ld a,(hl)			;5b90
	ld (0e202h),a		;5b91
	ret			;5b94

; ----------------------------------------------------------------------
; DATOS dieciseis_vientos: Dieciseis valores de viento que 0x5B82 recorre con
;   el contador de 0xE203, que da la vuelta con un and 0x0F: el bit 7 es el
;   lado y el nibble bajo la fuerza
;   0x5b95..0x5ba5  (16 bytes)
DATA_dieciseis_vientos:
	defb 087h,083h,006h,001h,082h,085h,003h,007h,080h,084h,005h,002h,086h,081h,000h,004h	; 5b95  ................

; ======================================================================
; CODIGO 0x5ba5..0x5ccd  (296 bytes)
; ======================================================================


ANDA_DE_UN_LADO_A_OTRO:		; Un fotograma si y otro no: anda hacia un lado o hacia el otro, y al llegar al final remata
	ld a,(0e003h)		;5ba5
	and 001h		;5ba8   ; Uno de cada dos fotogramas
	ret nz			;5baa
	ld hl,0e0dch		;5bab
	ld de,0e117h		;5bae
	ld a,(0e143h)		;5bb1   ; E143 dice hacia donde anda
	or a			;5bb4
	jr z,ANDA_A_LA_IZQUIERDA		;5bb5
	ld a,(de)			;5bb7
	or a			;5bb8
	jr z,L_5BBC		;5bb9
	dec (hl)			;5bbb
L_5BBC:
	ld hl,0e0c4h		;5bbc
	dec (hl)			;5bbf
	ld a,(hl)			;5bc0
	cp 029h		;5bc1   ; Pasado el 0x29 por la izquierda se para
	jp nc,SIGUE		;5bc3
	jr REMATA_EL_PASO		;5bc6
ANDA_A_LA_DERECHA:		; La X sube, y con la marca de E117 tambien la del cuerpo
	ld a,(de)			;5bc8
	or a			;5bc9
	jr z,L_5BCD		;5bca
	inc (hl)			;5bcc
L_5BCD:
	ld hl,0e0c4h		;5bcd
	inc (hl)			;5bd0
	ld a,(hl)			;5bd1
	cp 0afh		;5bd2   ; Y el tope por la derecha es 0xAF
	ret			;5bd4
ANDA_A_LA_IZQUIERDA:		; El otro sentido
	call ANDA_A_LA_DERECHA		;5bd5
	jp c,SIGUE		;5bd8   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
REMATA_EL_PASO:		; Coloca las seis fichas, elige el motor que toca y deja ocho fotogramas de espera
	call PINTA_EL_ROTULO_DEL_TIRO		;5bdb
	ld a,(0e111h)		;5bde
	or a			;5be1   ; E111 a cero: es la primera vez
	jr nz,L_5C05		;5be2
	ld a,0c0h		;5be4
	ld (0e0c4h),a		;5be6
	ld (0e0dch),a		;5be9
	ld a,(0e145h)		;5bec   ; EL SECRETO: con E145 a cero -tres flechas en el centro- el remate no es el de siempre, sino el de las seis fichas de 0x5E23
	and a			;5bef   ; E145 elige entre los dos remates
	jr z,L_5BFA		;5bf0
	ld a,008h		;5bf2
	ld (0e111h),a		;5bf4
	jp SUBE_EL_PASO_Y_ARRANCA		;5bf7
L_5BFA:
	ld a,003h		;5bfa
	ld (0e111h),a		;5bfc
	ld (0e147h),a		;5bff
	call COLOCA_LAS_SEIS_FICHAS		;5c02
L_5C05:
	ld de,065ffh		;5c05   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | La lista de 0x65FF
	call PINTA_LISTA		;5c08
	ld a,01bh		;5c0b
	ld (0e0ddh),a		;5c0d
	ld a,073h		;5c10
	ld (0e0dch),a		;5c12
	xor a			;5c15
	ld hl,0e112h		;5c16
	ld b,00bh		;5c19   ; Once bytes de E112 a cero
L_5C1B:
	ld (hl),a			;5c1b
	inc hl			;5c1c
	djnz L_5C1B		;5c1d
	ld hl,0e111h		;5c1f
	dec (hl)			;5c22
	ld hl,0e143h		;5c23
	ld a,(hl)			;5c26
	cpl			;5c27   ; E143 se invierte: la vuelta siguiente anda al reves
	ld (hl),a			;5c28
	ld a,008h		;5c29
	ld (0e004h),a		;5c2b   ; Ocho fotogramas
	ld a,08ch		;5c2e   ; El sonido 0x8C
	call 0c86bh		;5c30   ; DISCO: al gancho (suena_2) en vez de `call ARRANCA_EL_EFECTO`
	xor a			;5c33
	ret			;5c34
SIGUE:		; Sale con el bit 0 puesto
	or 001h		;5c35
	ret			;5c37
MIRA_SI_DA_EN_LA_DIANA:		; Si cae dentro de los 0x27 puntos de la diana, acierta: suena y coloca los dos sprites
	ld a,(0e0c4h)		;5c38
	dec a			;5c3b
	ld b,a			;5c3c
	add a,027h		;5c3d   ; 0x27 de ancho tiene la diana
	ld c,a			;5c3f
	ld a,(0e204h)		;5c40
	cp b			;5c43
	ret c			;5c44   ; Por fuera, no la toca
	cp c			;5c45
	ret nc			;5c46
	ld a,001h		;5c47
	ld (0e117h),a		;5c49   ; E117 y E119 a uno: ha acertado
	ld (0e119h),a		;5c4c
	ld a,008h		;5c4f   ; El sonido 0x08
	call 0c86bh		;5c51   ; DISCO: al gancho (suena_2) en vez de `call ARRANCA_EL_EFECTO`
	ld b,0a4h		;5c54
	ld a,(0e0c4h)		;5c56
	ld c,a			;5c59
	ld a,(0e204h)		;5c5a
	sub c			;5c5d   ; La X del sprite, relativa a donde esta la diana
	add a,b			;5c5e
	ld (0e0c1h),a		;5c5f
	call ALTURA_DE_LA_FLECHA		;5c62
	ld (0e0c0h),a		;5c65
	ret			;5c68
ALTURA_DE_LA_FLECHA:		; Su Y sale de 0x67 menos dos tramos: cuatro puntos por cada paso de E114 y otros pocos por E113
	ld c,000h		;5c69
	ld a,(0e114h)		;5c6b
	cp 010h		;5c6e   ; El 0x10 cuenta como diez
	jr nz,CUATRO_POR_PASO		;5c70
	ld a,00ah		;5c72
CUATRO_POR_PASO:		; Cuatro puntos por cada paso que lleve
	or a			;5c74   ; Sin pasos que quedar, se sale
	jr z,L_5C7E		;5c75
	dec a			;5c77
	inc c			;5c78   ; Cuatro puntos por paso
	inc c			;5c79
	inc c			;5c7a
	inc c			;5c7b
	jr CUATRO_POR_PASO		;5c7c
L_5C7E:
	ld b,003h		;5c7e   ; Tres tramos como mucho
	ld a,(0e113h)		;5c80
	cp 077h		;5c83   ; Tres tramos por la altura de E113: 0x77, 0x50 y 0x25
	jr nc,L_5C92		;5c85
	dec b			;5c87
	cp 050h		;5c88
	jr nc,L_5C92		;5c8a
	dec b			;5c8c
	cp 025h		;5c8d
	jr nc,L_5C92		;5c8f
	dec b			;5c91
L_5C92:
	ld a,067h		;5c92   ; 0x67 es la Y del suelo
	sub b			;5c94
	sub c			;5c95
	sub 004h		;5c96   ; Y cuatro puntos mas de la ficha
	ret			;5c98

; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; EL ACIERTO DEL ARCO, SIN RAIZ CUADRADA. La distancia al centro de la
; diana se calcula con Pitagoras, pero el cartucho no saca la raiz:
; eleva al cuadrado las dos diferencias -0x5CD6, con ocho sumas-, las
; suma, y compara ese cuadrado contra la tabla de 0x5CCD, que son los
; radios de los anillos YA ELEVADOS AL CUADRADO. El anillo que sale
; indexa los puntos de 0x5D01.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
QUE_ANILLO_HA_TOCADO:		; Suma los cuadrados de las dos distancias al centro y busca en que anillo cae
	ld a,(0e0c1h)		;5c99
	add a,004h		;5c9c
	ld b,a			;5c9e
	ld a,0bch		;5c9f   ; El centro de la diana en X, 0xBC
	call CUADRADO_DE_LA_DIFERENCIA		;5ca1
	push hl			;5ca4
	ld a,(0e0c0h)		;5ca5
	add a,004h		;5ca8
	ld b,a			;5caa
	ld a,053h		;5cab   ; Y en Y, 0x53
	call CUADRADO_DE_LA_DIFERENCIA		;5cad
	pop de			;5cb0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	add hl,de			;5cb1   ; Los dos cuadrados, sumados: la distancia al centro, al cuadrado
	ld b,009h		;5cb2
	ld de,05ccdh		;5cb4   ; La tabla de radios al cuadrado, nueve anillos
BUSCA_EL_ANILLO:		; Compara con cada radio hasta pasarse
	xor a			;5cb7   ; El byte alto del radio: cero en los ocho primeros
	djnz L_5CBB		;5cb8
	inc a			;5cba   ; Y uno en el noveno, el 0x121, que no cabe en un byte
L_5CBB:
	inc b			;5cbb
	cp h			;5cbc   ; Compara el cuadrado de la distancia contra el radio, primero el byte alto
	jr c,L_5CC5		;5cbd
	jr nz,L_5CC8		;5cbf
	ld a,(de)			;5cc1
	cp l			;5cc2   ; Y luego el bajo
	jr nc,L_5CC8		;5cc3
L_5CC5:
	inc de			;5cc5
	djnz BUSCA_EL_ANILLO		;5cc6
L_5CC8:
	ld a,b			;5cc8
	ld (0e11ch),a		;5cc9   ; E11C: el anillo, del 0 -el aro de fuera- al 9 -el centro-
	ret			;5ccc

; ----------------------------------------------------------------------
; DATOS radios_al_cuadrado: Los nueve anillos de la diana, con su radio YA
;   ELEVADO AL CUADRADO: 1, 6, 16, 25, 64, 96, 144, 196 y 289. El ultimo no
;   cabe en un byte, y por eso 0x5CB7 le pone el 1 de arriba a mano
;   0x5ccd..0x5cd6  (9 bytes)
DATA_radios_al_cuadrado:
	defb 001h,006h,010h,019h,040h,060h,090h,0c4h,021h	; 5ccd  ....@`..!

; ======================================================================
; CODIGO 0x5cd6..0x5d01  (43 bytes)
; ======================================================================


CUADRADO_DE_LA_DIFERENCIA:		; A menos B en valor absoluto, elevado al cuadrado con ocho sumas y desplazamientos
	sub b			;5cd6
	jp p,L_5CDB		;5cd7   ; Valor absoluto: da igual de que lado del centro caiga
	neg		;5cda   ; El valor absoluto de la diferencia
	ld h,a			;5cdc
	ld e,a			;5cdd   ; El mismo numero en DE y en H: se multiplica por si mismo
	ld l,000h		;5cde
	ld d,l			;5ce0
	ld b,008h		;5ce1   ; Ocho bits
MULTIPLICA_OCHO_BITS:		; Ocho vueltas de desplazar y sumar: el clasico
	add hl,hl			;5ce3   ; Desplaza...
	jr nc,L_5CE7		;5ce4
	add hl,de			;5ce6   ; ...y suma cuando sale acarreo
L_5CE7:
	djnz MULTIPLICA_OCHO_BITS		;5ce7
	ret			;5ce9
COBRA_EL_TIRO:		; Busca el anillo y deja en E11D los dos bytes en BCD que paga, sacados de la tabla de 0x5D01
	call QUE_ANILLO_HA_TOCADO		;5cea
	ld de,0e11dh		;5ced   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | E11D, donde se deja lo que paga
	ld hl,05d01h		;5cf0   ; La tabla de diez palabras
	ld a,(0e11ch)		;5cf3   ; E11C, el anillo que ha tocado
	add a,a			;5cf6   ; Por dos: son palabras
	call HL_MAS_A		;5cf7
	ld a,(hl)			;5cfa
	ld (de),a			;5cfb
	inc hl			;5cfc
	inc de			;5cfd
	ld a,(hl)			;5cfe
	ld (de),a			;5cff
	ret			;5d00

; ----------------------------------------------------------------------
; DATOS puntos_por_anillo: Lo que paga cada anillo, en BCD: 10, 100, 170, 210,
;   250, 290, 320, 350, 400 y 600. Del centro hacia fuera, al reves: el 0x0010
;   es el aro de fuera
;   0x5d01..0x5d15  (20 bytes)
DATA_puntos_por_anillo:
	defw 00010h	; 5d01
	defw 00100h	; 5d03
	defw 00170h	; 5d05
	defw 00210h	; 5d07
	defw 00250h	; 5d09
	defw 00290h	; 5d0b
	defw 00320h	; 5d0d
	defw 00350h	; 5d0f
	defw 00400h	; 5d11
	defw 00600h	; 5d13

; ======================================================================
; CODIGO 0x5d15..0x5e23  (270 bytes)
; ======================================================================


SUMA_LO_QUE_VALE:		; Suma a los puntos del intento los dos bytes en BCD del anillo
	ld hl,0e087h		;5d15
	ld de,0e11dh		;5d18
	ld b,002h		;5d1b   ; Dos bytes en BCD
	and a			;5d1d   ; Y sin acarreo de entrada
L_5D1E:
	ld a,(de)			;5d1e
	adc a,(hl)			;5d1f
	daa			;5d20
	ld (hl),a			;5d21   ; Y de vuelta a su sitio
	inc hl			;5d22
	inc de			;5d23
	djnz L_5D1E		;5d24
	ld a,000h		;5d26   ; El tercer byte solo recoge el acarreo
	adc a,(hl)			;5d28
	ld (hl),a			;5d29
	ret			;5d2a
PINTA_EL_ANGULO:		; Las tres cifras del angulo, en el rotulo ANGLE de la fila 10: los dos decimales de E113 y la unidad de E114
	ld de,0e113h		;5d2b
	ld hl,03950h		;5d2e   ; Fila 10, columna 16
	ld b,001h		;5d31
	ld c,0ffh		;5d33
	call PINTA_LAS_CIFRAS_DE_DE		;5d35
	ld de,0e114h		;5d38
	ld hl,0394dh		;5d3b   ; Y la de al lado, tres casillas antes
	ld b,001h		;5d3e
	jp PINTA_CIFRAS_SIN_CEROS		;5d40
PINTA_EL_VIENTO:		; La cifra del viento y, al lado, la flecha que dice hacia que lado sopla: el rotulo WIND
	ld hl,03acfh		;5d43
	ld de,0e202h		;5d46
	ld a,(de)			;5d49
	and 00fh		;5d4a
	add a,010h		;5d4c   ; 0x10 es el tile del cero
	call VPOKE		;5d4e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	dec hl			;5d51
	ld a,(de)			;5d52
	add a,a			;5d53   ; El bit 7 elige entre los tiles 0x57 y 0x58: la flecha a un lado o al otro
	ld a,058h		;5d54
	jr nc,L_5D59		;5d56
	dec a			;5d58
L_5D59:
	jp VPOKE		;5d59   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
PINTA_LOS_PUNTOS_DEL_TIRO:		; Los puntos del ultimo tiro, que parpadean mientras E119 este puesto
	ld hl,03ad5h		;5d5c
	ld a,(0e119h)		;5d5f
	or a			;5d62
	jr z,L_5D72		;5d63
	ld a,(0e003h)		;5d65
	bit 4,a		;5d68   ; Bit 4 del contador: se apagan la mitad del tiempo
	jr z,L_5D72		;5d6a
	ld bc,00004h		;5d6c   ; Cuatro casillas a cero: la marca se borra
	jp RELLENA_CON_CERO		;5d6f
L_5D72:
	ld de,0e11eh		;5d72   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Y si no, las dos cifras de E11E
	ld b,002h		;5d75
	jp PINTA_CIFRAS_SIN_CEROS		;5d77
PARPADEA_AL_ACERTAR:		; Cambia el color cada ocho fotogramas mientras E119 este puesto
	ld b,000h		;5d7a
	ld hl,0e0c3h		;5d7c   ; E0C3, el color de la primera ficha
	ld a,(0e119h)		;5d7f   ; E119: solo mientras este puesto
	or a			;5d82
	jr z,L_5D8C		;5d83
	ld a,(0e003h)		;5d85
	bit 3,a		;5d88   ; Bit 3: ocho fotogramas con cada color
	jr nz,L_5D8D		;5d8a
L_5D8C:
	inc b			;5d8c
L_5D8D:
	ld (hl),b			;5d8d
	ret			;5d8e
PINTA_LA_BARRA_DE_FUERZA:		; La barra de la fila 12: los tramos llenos, medio tramo si sobra, y el resto vacio
	ld hl,03985h		;5d8f   ; Fila 12, columna 5
	ld a,(0e111h)		;5d92
	or a			;5d95
	rra			;5d96   ; E111 entre dos: cada tramo son dos unidades
	push af			;5d97
	ld b,a			;5d98
	sub 004h		;5d99
	neg		;5d9b
	ld c,a			;5d9d
	ld a,04ch		;5d9e   ; El tile 0x4C es el tramo lleno
	call PINTA_HACIA_ARRIBA		;5da0
	pop af			;5da3   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	jr nc,L_5DAD		;5da4
	ld a,079h		;5da6   ; Y el 0x79 el medio tramo, cuando la cuenta era impar
	call VPOKE		;5da8
	add hl,de			;5dab
	dec c			;5dac
L_5DAD:
	ld b,c			;5dad
	xor a			;5dae
	jp PINTA_HACIA_ARRIBA		;5daf
AVANZA_Y_REMATA:		; Un fotograma si y otro no: alterna los dos patrones, corre la X a la derecha y, al llegar al tope, coloca las seis fichas
	ld a,(0e003h)		;5db2
	and 001h		;5db5   ; Uno de cada dos
	ret nz			;5db7
	call ALTERNA_DOS_PATRONES		;5db8   ; Los dos patrones alternos
	ld hl,0e0dch		;5dbb   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld de,0e117h		;5dbe
	call ANDA_A_LA_DERECHA		;5dc1   ; Y un punto a la derecha
	jp c,SIGUE		;5dc4
	call COLOCA_LAS_SEIS_FICHAS		;5dc7   ; Al llegar, las seis fichas otra vez
	ld a,(0e111h)		;5dca
	and a			;5dcd
	jp nz,L_5C05		;5dce
	ld a,0c0h		;5dd1
	ld (0e0dch),a		;5dd3
	jp SUBE_EL_PASO_Y_ARRANCA		;5dd6
MIRA_SI_ACIERTA:		; Si E204 cae en los ocho puntos por encima de (0xE0C4), pone el patron 0x7C, marca E117 y suena
	ld a,(0e0c4h)		;5dd9
	add a,008h		;5ddc   ; Ocho de margen a cada lado
	ld b,a			;5dde
	add a,008h		;5ddf   ; Ocho mas: el otro extremo
	ld c,a			;5de1
	ld a,(0e204h)		;5de2   ; E204, el viento centrado
	cp b			;5de5
	ret c			;5de6   ; Fuera de los ocho puntos, no vale
	cp c			;5de7
	ret nc			;5de8
	xor a			;5de9
	ld hl,0e11dh		;5dea   ; E11D y E11E a cero
	ld (hl),a			;5ded
	inc hl			;5dee
	ld a,07ch		;5def   ; El patron 0x7C es el rotulo 3000, y el 0x30 que va a E11E son los 3000 puntos en BCD: no es un color
	ld c,030h		;5df1
	ld (0e0d6h),a		;5df3
	ld (hl),c			;5df6
	ld (0e117h),a		;5df7
	ld a,096h		;5dfa   ; El sonido 0x96
	jp 0c86bh		;5dfc   ; DISCO: al gancho (suena_2) en vez de `jp ARRANCA_EL_EFECTO`
ALTERNA_DOS_PATRONES:		; Los patrones de 0xE0CA y 0xE0D2 cambian cada ocho fotogramas entre 0x68/0x70 y 0x74/0x78
	ld b,068h		;5dff
	ld c,070h		;5e01
	ld a,(0e003h)		;5e03
	bit 3,a		;5e06   ; Bit 3: ocho y ocho
	jr z,L_5E0E		;5e08
	ld b,074h		;5e0a
	ld c,078h		;5e0c
L_5E0E:
	ld a,b			;5e0e   ; Los patrones van a las fichas de E0CA y E0D2
	ld (0e0cah),a		;5e0f
	ld a,c			;5e12
	ld (0e0d2h),a		;5e13
	ret			;5e16
COLOCA_LAS_SEIS_FICHAS:		; Las seis fichas de sprite de 0x5E23, tal cual
	ld hl,05e23h		;5e17   ; El molde de las seis fichas
	ld de,0e0c4h		;5e1a
	ld bc,00018h		;5e1d   ; 0x18 bytes: seis fichas
	ldir		;5e20
	ret			;5e22

; ----------------------------------------------------------------------
; DATOS las_fichas_del_secreto: Las seis fichas de sprite del secreto del
;   arco, con SU COLOR cada una, que 0x5E17 copia con un ldir a 0xE0C4. La
;   primera es la manzana: patron 0x64 y color 0x06. Las tres siguientes son
;   el MISMO pinguino, tres sprites superpuestos en la misma casilla con tres
;   colores: el patron 0x68 en color 0x04, el 0x6C en 0x0F y el 0x70 en 0x0A.
;   Asi se pinta una figura de tres colores en un MSX1, donde cada sprite es
;   de un color solo
;   0x5e23..0x5e3b  (24 bytes)
DATA_las_fichas_del_secreto:
	defb 020h,0e8h,064h,006h	; 5e23
	defb 030h,0e4h,068h,004h	; 5e27
	defb 030h,0e4h,06ch,00fh	; 5e2b
	defb 030h,0e4h,070h,00ah	; 5e2f
	defb 005h,0e4h,018h,00fh	; 5e33
	defb 0c0h,000h,018h,000h	; 5e37

; ======================================================================
; CODIGO 0x5e3b..0x5e55  (26 bytes)
; ======================================================================


ARRANCA_LA_CEREMONIA:		; Las dos poses de la figura (0x5E55 y 0x5E6D) y la segunda copiada ya a la zona de trabajo
	ld hl,05e55h		;5e3b
	ld de,05e6dh		;5e3e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call ARRANCA_LA_ANIMACION		;5e41
	ld hl,05e6dh		;5e44
	ld de,0e222h		;5e47
	ld bc,00018h		;5e4a
	ldir		;5e4d
	ld a,07fh		;5e4f
	ld (0e236h),a		;5e51   ; E236 = 0x7F
	ret			;5e54

; ----------------------------------------------------------------------
; DATOS tabla_5E8B: Veinticuatro bytes que 0x5E3B pasa como primero de los dos
;   punteros de 0x5491
;   0x5e55..0x5e6d  (24 bytes)
DATA_tabla_5E8B:
	defb 07bh,014h,044h,00bh	; 5e55
	defb 085h,017h,048h,004h	; 5e59
	defb 08ch,012h,04ch,006h	; 5e5d
	defb 08fh,015h,050h,00bh	; 5e61
	defb 07eh,018h,02ch,006h	; 5e65
	defb 07ch,011h,008h,000h	; 5e69

; ----------------------------------------------------------------------
; DATOS tabla_a_e222: Los veinticuatro bytes que 0x5E7A del cartucho copia con
;   un ldir a 0xE222, y que 0x5E74 del cartucho pasa como segundo puntero
;   0x5e6d..0x5e85  (24 bytes)
DATA_tabla_a_e222:
	defb 080h,015h,030h,00bh	; 5e6d
	defb 086h,018h,038h,004h	; 5e71
	defb 08eh,019h,03ch,006h	; 5e75
	defb 092h,019h,040h,00bh	; 5e79
	defb 07eh,018h,02ch,006h	; 5e7d
	defb 088h,021h,034h,00bh	; 5e81

; ======================================================================
; CODIGO 0x5e85..0x5f18  (147 bytes)
; ======================================================================


SIGUE_LA_CEREMONIA:		; Otro paso de la figura
	jp MUEVE_LA_FIGURA		;5e85
PARPADEA_LA_FIGURA:		; Cambia el patron cada 32 fotogramas y sube las fichas
	ld hl,0e238h		;5e88
	ld a,(0e003h)		;5e8b
	and 020h		;5e8e   ; Bit 5: 32 y 32
	ld a,054h		;5e90
	jr z,L_5E96		;5e92
	ld a,058h		;5e94
L_5E96:
	ld (hl),a			;5e96
SUBE_LAS_SEIS_FICHAS:		; Los 0x18 bytes de E222 a la tabla de sprites, y el corte detras
	ld hl,03b00h		;5e97
	ld de,0e222h		;5e9a
	ld c,018h		;5e9d
	call COPIA_256		;5e9f
	ld hl,03b18h		;5ea2   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,0d0h		;5ea5   ; 0xD0 en la Y de la septima: el VDP para ahi
	call VPOKE		;5ea7
	or 0ffh		;5eaa
	ret			;5eac
CUENTA_ATRAS_DEL_DISPARO:		; Baja el contador de recarga y, con el mando, deja apuntado que canon dispara
	ld hl,0e150h		;5ead   ; E150, el contador de recarga
	ld a,(hl)			;5eb0
	and a			;5eb1
	jr z,L_5EB5		;5eb2
	dec a			;5eb4
L_5EB5:
	ld (hl),a			;5eb5   ; Y al llegar a cero, el de al lado tambien
	inc hl			;5eb6
	jr nz,L_5EBA		;5eb7
	ld (hl),a			;5eb9
L_5EBA:
	ld a,(0e170h)		;5eba   ; Con la tanda acabada no se dispara
	and a			;5ebd
	ret nz			;5ebe
	ld a,(0e043h)		;5ebf
	and 01ch		;5ec2   ; Los bits 2, 3 y 4 del mando
	ret z			;5ec4
	bit 3,a		;5ec5
	jr z,L_5ECB		;5ec7   ; Bit 3: el canon de arriba
	ld (hl),001h		;5ec9
L_5ECB:
	and 014h		;5ecb   ; Bits 2 y 4: el de abajo
	jr z,L_5ED1		;5ecd
	ld (hl),002h		;5ecf
L_5ED1:
	dec hl			;5ed1
	ld (hl),008h		;5ed2   ; Ocho fotogramas de recarga
	ret			;5ed4
PINTA_LA_ESCOPETA:		; Sube el dibujo que toque -cuatro tiles por fila, cinco filas- y coloca su sprite
	ld a,(0e151h)		;5ed5
	cp 003h		;5ed8   ; Cuatro dibujos, del 0 al 3
	push af			;5eda
	jr c,L_5EDF		;5edb
	ld a,003h		;5edd
L_5EDF:
	add a,a			;5edf
	ld hl,05f18h		;5ee0
	call HL_MAS_A		;5ee3   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld e,(hl)			;5ee6
	inc hl			;5ee7
	ld d,(hl)			;5ee8
	ld hl,03a6eh		;5ee9   ; Fila 19, columna 14
	ld b,005h		;5eec   ; Cinco filas
L_5EEE:
	push bc			;5eee
	ld c,004h		;5eef   ; Cuatro tiles por fila
	call COPIA_256		;5ef1
	ld a,020h		;5ef4   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Y la fila de abajo, 32 casillas mas alla
	call HL_MAS_A		;5ef6
	pop bc			;5ef9
	djnz L_5EEE		;5efa   ; Cinco filas
	call PINTA_LISTA		;5efc
	pop af			;5eff
	sub 003h		;5f00
	ld c,001h		;5f02
	jr nc,L_5F07		;5f04
	dec c			;5f06
L_5F07:
	add a,a			;5f07   ; Por cuatro y mas 0x20: la X del humo
	add a,a			;5f08
	add a,020h		;5f09
	ld hl,0e0ech		;5f0b
	ld (hl),0a3h		;5f0e   ; El sprite del humo: patron 0xA3, color 0x7D
	inc hl			;5f10
	ld (hl),07dh		;5f11
	inc hl			;5f13
	ld (hl),a			;5f14
	inc hl			;5f15
	ld (hl),c			;5f16
	ret			;5f17

; ----------------------------------------------------------------------
; DATOS tabla_de_la_escopeta: Cuatro punteros a los dibujos de la escopeta
;   (DATA_escopeta_0 a 3) que indexa 0x5EE0
;   0x5f18..0x5f20  (8 bytes)
DATA_tabla_de_la_escopeta:
	defb 05ah,05fh,020h,05fh,03dh,05fh,077h,05fh	; 5f18  Z_ _=_w_

; ----------------------------------------------------------------------
; DATOS escopeta_1: El dibujo de una postura: cinco filas de cuatro tiles, que
;   0x5EEE sube de cuatro en cuatro a la VRAM 0x3A6E
;   0x5f20..0x5f3d  (29 bytes)
DATA_escopeta_1:
	defb 067h,067h,0a5h,09ah	; 5f20
	defb 08fh,091h,0bdh,0beh	; 5f24
	defb 090h,092h,08bh,04fh	; 5f28
	defb 0bah,0bfh,0c0h,0bch	; 5f2c
	defb 080h,081h,07eh,086h	; 5f30
	defb 04dh,03ah,052h,052h	; 5f34
	defb 052h,052h,04ah,04bh	; 5f38
	defb 0ffh	; 5f3c

; ----------------------------------------------------------------------
; DATOS escopeta_2: Otra postura, con el mismo reparto
;   0x5f3d..0x5f5a  (29 bytes)
DATA_escopeta_2:
	defb 09bh,0a6h,067h,067h	; 5f3d
	defb 09ch,096h,097h,074h	; 5f41
	defb 08ah,099h,098h,075h	; 5f45
	defb 085h,08dh,08ch,0b1h	; 5f49
	defb 069h,082h,083h,084h	; 5f4d
	defb 04dh,03ah,04ah,04bh	; 5f51
	defb 052h,052h,052h,052h	; 5f55
	defb 0ffh	; 5f59

; ----------------------------------------------------------------------
; DATOS escopeta_0: La de reposo, que es la entrada 0 de la tabla
;   0x5f5a..0x5f77  (29 bytes)
DATA_escopeta_0:
	defb 067h,067h,076h,067h	; 5f5a
	defb 072h,0a1h,094h,073h	; 5f5e
	defb 077h,0a2h,095h,052h	; 5f62
	defb 0b0h,08eh,089h,087h	; 5f66
	defb 069h,07fh,0bbh,088h	; 5f6a
	defb 04dh,03ah,052h,052h	; 5f6e
	defb 052h,052h,052h,052h	; 5f72
	defb 0ffh	; 5f76

; ----------------------------------------------------------------------
; DATOS escopeta_3: La ultima, la del disparo
;   0x5f77..0x5f8f  (24 bytes)
DATA_escopeta_3:
	defb 067h,067h,076h,067h	; 5f77
	defb 04ch,0c1h,0c2h,0c3h	; 5f7b
	defb 04dh,0c4h,0c5h,04eh	; 5f7f
	defb 0b0h,0c6h,0c7h,087h	; 5f83
	defb 069h,07fh,0bbh,088h	; 5f87
	defb 04dh,03ah,052h,0ffh	; 5f8b

; ======================================================================
; CODIGO 0x5f8f..0x5feb  (92 bytes)
; ======================================================================


COLOCA_LA_BARRA:		; Con E105 en 0x12 o mas, saca las fichas de la tabla de 0x7CDA del cartucho; si no, las calcula corriendo la Y
	ld a,(0e105h)		;5f8f
	cp 012h		;5f92   ; Por debajo de 0x12 no hay tabla: se calculan
	jr c,CALCULA_LAS_FICHAS		;5f94
	add a,a			;5f96
	ld hl,07c80h		;5f97   ; La tabla de fichas, indexada por dos
	call HL_MAS_A		;5f9a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld e,(hl)			;5f9d   ; El puntero de la pose
	inc hl			;5f9e
	ld d,(hl)			;5f9f
	ex de,hl			;5fa0
	ld c,(hl)			;5fa1   ; El primer byte es la cuenta
	inc hl			;5fa2
	ld b,000h		;5fa3
	ld de,0e0c0h		;5fa5   ; Y las fichas van a 0xE0C0
	ld a,(0e105h)		;5fa8
	cp 01dh		;5fab   ; En el 0x1D las fichas van a 0xE0C8 en vez de a 0xE0C0
	jr nz,L_5FB1		;5fad
	ld e,0c8h		;5faf
L_5FB1:
	ldir		;5fb1
CIERRA_LAS_FICHAS:		; 0xD0 en la Y de la siguiente, y con E133 puesto anade las cinco de 0x5FEB
	ld a,0d0h		;5fb3
	ld (de),a			;5fb5
	ld a,(0e133h)		;5fb6
	and a			;5fb9
	ret z			;5fba
	ld hl,05febh		;5fbb
	ld bc,00005h		;5fbe   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Cinco bytes mas de ficha
	ldir		;5fc1
	ret			;5fc3
CALCULA_LAS_FICHAS:		; Diez fichas, cada una con la Y corrida por lo que falte para 0x12
	ld hl,05ff0h		;5fc4
	neg		;5fc7   ; En negativo: lo que le falta a la barra para llegar
	ld c,a			;5fc9
	ld b,00ah		;5fca   ; Diez fichas
	ld de,0e0c0h		;5fcc
L_5FCF:
	ld a,(hl)			;5fcf   ; La Y, corrida por lo que falte
	add a,c			;5fd0
	ld (de),a			;5fd1
	inc hl			;5fd2
	inc de			;5fd3
	ld a,(hl)			;5fd4   ; Y los otros tres bytes de la ficha, tal cual
	ld (de),a			;5fd5   ; El patron y el color, tal cual
	inc hl			;5fd6
	inc de			;5fd7
	ld a,(hl)			;5fd8
	ld (de),a			;5fd9
	inc hl			;5fda
	inc de			;5fdb
	ld a,(hl)			;5fdc
	ld (de),a			;5fdd
	inc hl			;5fde
	inc de			;5fdf
	ld a,b			;5fe0
	cp 005h		;5fe1   ; De la quinta en adelante, la correccion se apaga
	jr nc,L_5FE7		;5fe3
	ld c,000h		;5fe5
L_5FE7:
	djnz L_5FCF		;5fe7
	jr CIERRA_LAS_FICHAS		;5fe9

; ----------------------------------------------------------------------
; DATOS rle_6021: Flujo comprimido con su direccion de VRAM delante: 682 bytes
;   de VRAM
;   0x5feb..0x620e  (547 bytes)
DATA_rle_6021:
	defb 065h,07ah,0c0h,00fh,0d0h,083h,05bh,000h,001h,06fh,065h,00ch,00bh,06fh,065h,008h	; 5feb  ez....[..oe..oe.
	defb 001h,077h,066h,010h,005h,06dh,061h,014h,00bh,07dh,061h,018h,00bh,083h,06bh,004h	; 5ffb  .wf..ma..}a...k.
	defb 001h,08eh,060h,03ch,005h,08eh,068h,03ch,005h,07eh,060h,038h,00bh,083h,000h,000h	; 600b  ..`<..h<.~`8....
	defb 022h,003h,000h,081h,048h,007h,000h,082h,048h,000h,010h,018h,006h,000h,082h,003h	; 601b  "...H...H.......
	defb 007h,006h,000h,002h,0ffh,006h,000h,082h,0c0h,0e0h,008h,007h,008h,0e0h,082h,007h	; 602b  ................
	defb 003h,004h,000h,084h,048h,000h,0ffh,0ffh,004h,000h,084h,048h,000h,0e0h,0c0h,004h	; 603b  ....H......H....
	defb 000h,089h,048h,000h,060h,03eh,060h,000h,060h,03eh,060h,003h,000h,081h,022h,003h	; 604b  ..H.`>`.`>`...".
	defb 000h,085h,001h,003h,000h,000h,022h,007h,000h,086h,022h,000h,000h,000h,080h,000h	; 605b  ......"...".....
	defb 008h,003h,008h,0c0h,087h,003h,003h,001h,000h,000h,000h,048h,007h,000h,089h,048h	; 606b  ...........H...H
	defb 000h,0c0h,0c0h,080h,000h,000h,000h,048h,008h,000h,085h,020h,000h,070h,050h,070h	; 607b  .......H... .pPp
	defb 005h,000h,084h,018h,03ch,07eh,0ffh,006h,03ch,090h,0ffh,07eh,03ch,018h,000h,000h	; 608b  ....<~..<..~<...
	defb 000h,022h,000h,000h,001h,003h,007h,000h,000h,022h,007h,000h,086h,022h,000h,000h	; 609b  ."......."..."..
	defb 080h,0c0h,0e0h,008h,007h,008h,0e0h,087h,007h,007h,003h,001h,000h,000h,048h,007h	; 60ab  ..............H.
	defb 000h,095h,048h,000h,0e0h,0e0h,0c0h,080h,000h,000h,048h,000h,000h,000h,022h,000h	; 60bb  ..H.......H...".
	defb 000h,001h,003h,003h,000h,000h,022h,007h,000h,086h,022h,000h,000h,080h,0c0h,0c0h	; 60cb  ......"...".....
	defb 008h,003h,008h,0c0h,003h,003h,085h,001h,000h,000h,048h,000h,003h,0c0h,084h,080h	; 60db  ..........H.....
	defb 000h,000h,048h,007h,000h,094h,048h,000h,000h,000h,0ffh,0ffh,00fh,01eh,03ch,0f0h	; 60eb  ..H...H.......<.
	defb 000h,063h,073h,07bh,07fh,06fh,067h,063h,000h,067h,005h,06ch,09ch,067h,000h,0cfh	; 60fb  .cs{.ogc.g.l.g..
	defb 06ch,00ch,00fh,00ch,06ch,0cfh,000h,0eeh,00eh,00eh,0ceh,004h,000h,0eeh,000h,000h	; 610b  l...l...........
	defb 022h,000h,003h,007h,00fh,00fh,018h,038h,07ch,003h,0feh,08dh,07ch,038h,000h,000h	; 611b  "......8|...|8..
	defb 022h,000h,0c0h,0f0h,0fch,0fch,000h,000h,022h,003h,000h,084h,048h,080h,00fh,007h	; 612b  "......."...H...
	defb 004h,003h,092h,048h,000h,0e0h,0e0h,0c3h,003h,000h,000h,018h,018h,0fch,0ffh,0c7h	; 613b  ...H............
	defb 080h,080h,000h,048h,000h,003h,080h,003h,000h,088h,048h,000h,000h,000h,024h,000h	; 614b  ...H......H...$.
	defb 001h,001h,004h,003h,08eh,001h,003h,003h,001h,003h,000h,01ch,01ch,018h,003h,003h	; 615b  ................
	defb 000h,000h,018h,004h,000h,084h,060h,03eh,060h,000h,007h,000h,08bh,001h,000h,000h	; 616b  ......`>`.......
	defb 000h,007h,01fh,07fh,0ffh,0ffh,000h,000h,005h,0ffh,089h,081h,000h,000h,000h,0e0h	; 617b  ................
	defb 0f8h,0feh,0ffh,0ffh,007h,000h,086h,080h,001h,003h,007h,00fh,00fh,003h,01fh,088h	; 618b  ................
	defb 0fch,0f0h,0e0h,0c0h,081h,083h,007h,00fh,003h,000h,081h,03ch,004h,0ffh,08dh,03fh	; 619b  ...........<...?
	defb 00fh,007h,003h,081h,0c1h,0e0h,0f0h,080h,0c0h,0e0h,0f0h,0f0h,003h,0f8h,008h,03eh	; 61ab  ...............>
	defb 008h,01fh,082h,0c3h,081h,004h,000h,082h,081h,0c3h,008h,0f8h,008h,07ch,003h,01fh	; 61bb  .............|..
	defb 08dh,00fh,00fh,007h,007h,003h,00fh,007h,083h,081h,0c0h,0e0h,0f0h,0fch,004h,0ffh	; 61cb  ................
	defb 081h,03ch,003h,000h,088h,0f0h,0e0h,0c1h,081h,003h,007h,00fh,03fh,003h,0f8h,086h	; 61db  .<..........?...
	defb 0f0h,0f0h,0e0h,0e0h,0c0h,001h,007h,000h,089h,0ffh,0ffh,07fh,01fh,007h,000h,000h	; 61eb  ................
	defb 000h,081h,005h,0ffh,08bh,000h,000h,0ffh,0ffh,0feh,0f8h,0e0h,000h,000h,000h,080h	; 61fb  ................
	defb 007h,000h,000h	; 620b

; ----------------------------------------------------------------------
; DATOS rle_6244: Flujo comprimido con su direccion de VRAM delante: 656 bytes
;   de VRAM
;   0x620e..0x62e2  (212 bytes)
DATA_rle_6244:
	defb 008h,02ch,004h,000h,004h,02ch,004h,0f0h,004h,0fch,008h,0fch,004h,000h,004h,08ch	; 620e  .,...,..........
	defb 004h,000h,004h,08ch,004h,000h,014h,08ch,006h,08ch,002h,02ch,006h,08ch,002h,02ch	; 621e  ...........,...,
	defb 006h,08ch,002h,02ch,008h,0f0h,006h,02ch,002h,04ch,006h,02ch,002h,044h,006h,02ch	; 622e  ...,...,.L.,.D.,
	defb 018h,04ch,085h,02ch,02ch,000h,044h,044h,005h,02ch,006h,04ch,002h,02ch,020h,0f0h	; 623e  .L.,,.DD.,.L., .
	defb 005h,02ch,003h,0ach,005h,02ch,003h,0aah,005h,02ch,019h,0ach,002h,02ch,081h,000h	; 624e  .,...,...,...,..
	defb 003h,0aah,004h,02ch,006h,0ach,007h,02ch,003h,07ch,005h,02ch,083h,077h,077h,0ffh	; 625e  ...,...,.|.,.ww.
	defb 005h,02ch,019h,07ch,002h,02ch,006h,07ch,002h,02ch,002h,0ffh,002h,077h,004h,02ch	; 626e  .,.|.,.|.,...w.,
	defb 002h,0ffh,006h,07ch,020h,06fh,004h,02ch,004h,05ch,081h,0fch,003h,01ch,003h,015h	; 627e  ...| o.,.\......
	defb 081h,014h,004h,02ch,084h,05ch,05ch,05fh,04fh,007h,02ch,081h,00ch,003h,05ch,08fh	; 628e  ...,.\\_O.,...\.
	defb 0fch,0fch,00ch,02ch,02ch,0f4h,0f4h,0f0h,0f0h,000h,000h,0fch,0fch,00fh,00fh,004h	; 629e  ...,,...........
	defb 00ch,081h,02ch,007h,00ch,006h,02ch,007h,05ch,003h,0fch,002h,00ch,003h,0f4h,004h	; 62ae  ..,...,.\.......
	defb 0f0h,081h,0fch,008h,0f0h,030h,04eh,004h,04fh,00ch,06fh,004h,04fh,004h,06fh,010h	; 62be  .....0N.O.o.O.o.
	defb 04eh,008h,06fh,008h,06bh,008h,06fh,010h,04eh,004h,06fh,004h,04fh,00ch,06fh,004h	; 62ce  N.o.k.o.N.o.O.o.
	defb 04fh,030h,04eh,000h	; 62de

; ----------------------------------------------------------------------
; DATOS flujo_6318: Flujo comprimido con su direccion de VRAM delante: 1027
;   bytes de VRAM
;   0x62e2..0x648f  (429 bytes)
DATA_flujo_6318:
	defb 002h,001h,005h,003h,004h,007h,005h,00fh,017h,000h,004h,004h,005h,00ch,03bh,000h	; 62e2  ................
	defb 085h,0c0h,060h,03fh,060h,0c0h,00ch,000h,08bh,020h,0f0h,020h,000h,000h,042h,024h	; 62f2  ..`?`.... . ..B$
	defb 018h,018h,024h,042h,019h,000h,081h,007h,005h,003h,002h,001h,038h,000h,008h,01fh	; 6302  ..$B........8...
	defb 005h,00fh,003h,007h,010h,000h,00dh,00ch,003h,004h,030h,000h,020h,0ffh,081h,07eh	; 6312  ..........0. ..~
	defb 005h,0ffh,082h,042h,020h,009h,000h,081h,080h,00eh,000h,096h,001h,007h,007h,00fh	; 6322  ...B ...........
	defb 007h,003h,000h,020h,070h,0f0h,0e0h,0e0h,0f8h,078h,038h,000h,0e0h,040h,0f0h,0e0h	; 6332  ... p....x8..@..
	defb 0a0h,0c0h,00ah,000h,087h,080h,0c0h,0c0h,0e0h,0e0h,0e0h,0c0h,019h,000h,004h,0ffh	; 6342  ................
	defb 004h,07fh,008h,000h,082h,080h,0c0h,006h,080h,008h,000h,003h,0ffh,081h,07eh,005h	; 6352  ..............~.
	defb 004h,004h,008h,083h,0feh,0ffh,0ffh,00fh,000h,081h,080h,004h,07eh,085h,0feh,0feh	; 6362  ............~...
	defb 0fch,0fch,0fch,017h,000h,003h,070h,003h,0e0h,086h,0e3h,0f3h,0f7h,07bh,039h,030h	; 6372  ......p......{90
	defb 004h,000h,08ch,00eh,00eh,00eh,007h,007h,0f7h,0a7h,0ffh,0f7h,0dfh,0e6h,004h,004h	; 6382  ................
	defb 000h,088h,020h,07fh,0ffh,07fh,03fh,03fh,03fh,01fh,008h,000h,083h,0c0h,0c0h,0e0h	; 6392  .. ...???.......
	defb 005h,0c0h,008h,000h,089h,001h,001h,039h,034h,064h,060h,0e0h,0e0h,060h,007h,000h	; 63a2  .......94d`..`..
	defb 004h,0feh,085h,010h,010h,020h,020h,040h,007h,000h,087h,048h,0ffh,0ffh,0ffh,0ffh	; 63b2  .....  @...H....
	defb 07dh,03bh,009h,000h,087h,0f0h,0f0h,0f0h,0e0h,0e0h,0c0h,080h,009h,000h,08bh,060h	; 63c2  }..............`
	defb 0e0h,0f0h,078h,038h,038h,078h,078h,030h,060h,040h,017h,000h,089h,0e0h,060h,070h	; 63d2  ..x88xx0`@....`p
	defb 038h,038h,078h,038h,070h,060h,055h,000h,006h,000h,08ah,01ch,008h,07eh,0dfh,0bfh	; 63e2  88x8p`U......~..
	defb 0bfh,0ffh,0ffh,07eh,03ch,010h,000h,08ch,007h,00fh,01ch,01ah,01ah,01ch,038h,078h	; 63f2  ...~<.........8x
	defb 0f0h,0d0h,090h,010h,004h,000h,08ch,0e0h,0f0h,038h,058h,058h,039h,01fh,01eh,008h	; 6402  .........8XX9...
	defb 008h,008h,008h,006h,000h,086h,003h,005h,005h,000h,000h,004h,006h,00fh,08ah,007h	; 6412  ................
	defb 000h,000h,000h,0c0h,0a0h,0a0h,000h,000h,020h,006h,0f0h,081h,0e0h,006h,000h,083h	; 6422  ........ .......
	defb 003h,007h,003h,004h,000h,083h,070h,0f0h,070h,006h,000h,083h,0c0h,0e0h,0c0h,005h	; 6432  ......p.p.......
	defb 000h,08bh,008h,01ch,03eh,007h,00fh,01ch,01ah,01ah,09ch,0f8h,078h,004h,010h,004h	; 6442  ....>.......x...
	defb 000h,08ch,0e0h,0f0h,038h,058h,058h,038h,01ch,01eh,00fh,00bh,009h,008h,009h,000h	; 6452  ....8XX8........
	defb 083h,003h,007h,003h,005h,000h,083h,010h,038h,07ch,005h,000h,083h,0c0h,0e0h,0c0h	; 6462  ........8|......
	defb 004h,000h,083h,00eh,00fh,00eh,006h,000h,087h,0f2h,015h,015h,0f5h,015h,015h,0f2h	; 6472  ................
	defb 009h,000h,087h,022h,055h,055h,055h,055h,055h,022h,009h,000h,000h	; 6482  ..."UUUUU"...

; ----------------------------------------------------------------------
; DATOS flujo_64C5: Flujo comprimido con su direccion de VRAM delante: 509
;   bytes de VRAM
;   0x648f..0x659b  (268 bytes)
DATA_flujo_64C5:
	defb 003h,041h,084h,042h,044h,045h,046h,00eh,041h,093h,07ah,07bh,07ch,07dh,07eh,041h	; 648f  .A.BDEF.A.z{|}~A
	defb 041h,041h,000h,041h,041h,040h,040h,040h,043h,047h,04ch,048h,04dh,00bh,04eh,08bh	; 649f  AA.AA@@@CGLHM.N.
	defb 04fh,040h,07fh,080h,081h,082h,083h,040h,040h,040h,000h,005h,040h,0a5h,043h,047h	; 64af  O@.....@@@..@.CG
	defb 04ch,048h,050h,021h,02eh,027h,02ch,025h,000h,000h,055h,000h,000h,056h,051h,040h	; 64bf  LHP!.',%..U..VQ@
	defb 084h,085h,086h,087h,088h,040h,040h,040h,000h,040h,040h,040h,040h,040h,043h,047h	; 64cf  .....@@@.@@@@@CG
	defb 04ch,048h,052h,00bh,053h,08bh,054h,040h,089h,08ah,08bh,08ch,08dh,040h,040h,040h	; 64df  LHR.S.T@.....@@@
	defb 000h,005h,040h,084h,043h,047h,04ch,048h,00eh,040h,089h,08eh,08fh,090h,091h,092h	; 64ef  ..@.CGLH.@......
	defb 040h,040h,040h,000h,005h,040h,084h,043h,049h,04ah,04bh,016h,040h,081h,000h,005h	; 64ff  @@@..@.CIJK.@...
	defb 040h,081h,043h,019h,040h,081h,000h,005h,040h,081h,043h,019h,040h,081h,000h,005h	; 650f  @.C.@...@.C.@...
	defb 040h,081h,043h,019h,040h,081h,000h,005h,040h,081h,043h,019h,040h,081h,000h,005h	; 651f  @.C.@...@.C.@...
	defb 040h,081h,043h,019h,040h,081h,000h,005h,040h,081h,043h,019h,040h,081h,000h,005h	; 652f  @.C.@...@.C.@...
	defb 040h,081h,043h,010h,040h,081h,059h,005h,05ah,084h,05bh,040h,040h,000h,005h,040h	; 653f  @.C.@.Y.Z.[@@..@
	defb 081h,043h,004h,040h,081h,04dh,007h,04eh,08eh,04fh,040h,040h,040h,05ch,033h,023h	; 654f  .C.@.M.N.O@@@\3#
	defb 02fh,032h,025h,05dh,040h,040h,000h,005h,040h,081h,043h,004h,040h,08dh,050h,037h	; 655f  /2%]@@..@.C.@.P7
	defb 029h,02eh,024h,000h,000h,000h,051h,040h,040h,040h,05ch,005h,000h,084h,05dh,040h	; 656f  ).$...Q@@@\...]@
	defb 040h,000h,005h,040h,081h,043h,004h,040h,081h,052h,007h,053h,085h,054h,040h,040h	; 657f  @..@.C.@.R.S.T@@
	defb 040h,05eh,005h,05fh,086h,060h,040h,040h,000h,040h,040h,000h	; 658f  @^._.`@@.@@.

; ======================================================================
; CODIGO 0x659b..0x65c1  (38 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ######################################################################
; EL SECRETO DEL TIRO CON ARCO. E145 arranca en 3 (0x4BFC) y baja uno
; cada vez que una flecha se clava en el anillo 9, que es EL CENTRO de
; la diana -el que paga 600 en la tabla de 0x5D01-. Al tercer centro
; E145 llega a cero, y entonces 0x5BEC no monta el remate de siempre:
; copia las seis fichas de 0x5E23, que son la manzana y el pinguino.
; ######################################################################
; ----------------------------------------------------------------------
CUENTA_ATRAS_DEL_TIRO:		; Baja E144 y, justo al llegar a uno, si la flecha se clavo en el centro, baja E145: el contador del secreto
	ld hl,0e144h		;659b
	ld a,(hl)			;659e
	or a			;659f
	ret z			;65a0
	dec (hl)			;65a1
	cp 001h		;65a2
	ret nz			;65a4
	ld a,(0e11ch)		;65a5
	cp 009h		;65a8   ; El anillo 9 es EL CENTRO de la diana, el que paga 600 en la tabla de 0x5D01. El aro de fuera es el 0
	ret nz			;65aa
	ld a,(0e111h)		;65ab
	cp 003h		;65ae   ; Con E111 por debajo de tres, se baja E145
	jr nc,L_65B6		;65b0
	ld hl,0e145h		;65b2   ; Tres centros y E145 llega a cero: es lo que 0x5BEC mira para sacar la manzana y el pinguino
	dec (hl)			;65b5
L_65B6:
	ld a,096h		;65b6   ; El sonido 0x96
	call 0c828h		;65b8   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld de,065c1h		;65bb   ; Y la lista de 0x65C1
	jp PINTA_LISTA		;65be

; ----------------------------------------------------------------------
; DATOS lista_65F7: Lista de 18 tiles con su direccion de VRAM delante, para
;   PINTA_LISTA (0x4066)
;   0x65c1..0x65dc  (27 bytes)
DATA_lista_65F7:
	defb 035h,03ah,061h,062h,062h,062h,062h,063h,0feh,055h,03ah,064h,06ah,06bh,06ch,06dh	; 65c1  5:abbbbc.U:djklm
	defb 065h,0feh,075h,03ah,066h,068h,069h,068h,068h,067h,0ffh	; 65d1  e.u:fhihhg.

; ======================================================================
; CODIGO 0x65dc..0x65e2  (6 bytes)
; ======================================================================


PINTA_EL_ROTULO_DEL_TIRO:		; El flujo de 0x65E2, que borra el rotulo de las tres filas
	ld de,065e2h		;65dc
	jp DESCOMPRIME_CON_DIRECCION		;65df   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)

; ----------------------------------------------------------------------
; DATOS rle_6618: Flujo comprimido con su direccion de VRAM delante: 18 bytes
;   de VRAM
;   0x65e2..0x65f1  (15 bytes)
DATA_rle_6618:
	defb 035h,03ah,006h,040h,080h,055h,03ah,006h,040h,080h,075h,03ah,006h,040h,000h	; 65e2  5:.@.U:.@.u:.@.

; ----------------------------------------------------------------------
; DATOS lista_6627: Dos veces 0300. Descifrada con tools/textos.py (el numero
;   de tile no es el ASCII): «0300 / 0300»
;   0x65f1..0x65ff  (14 bytes)
DATA_lista_6627:
	defb 0e2h,039h,040h,043h,040h,040h,0feh,002h,03ah,040h,043h,040h,040h,0ffh	; 65f1  .9@C@@..:@C@@.

; ----------------------------------------------------------------------
; DATOS lista_6635: Lista de 8 tiles con su direccion de VRAM delante, para
;   PINTA_LISTA (0x4066)
;   0x65ff..0x660d  (14 bytes)
DATA_lista_6635:
	defb 0e2h,039h,076h,06fh,070h,071h,0feh,002h,03ah,077h,078h,074h,075h,0ffh	; 65ff  .9vopq..:wxtu.

; ----------------------------------------------------------------------
; DATOS lista_6643: Lista de 8 tiles con su direccion de VRAM delante, para
;   PINTA_LISTA (0x4066)
;   0x660d..0x661b  (14 bytes)
DATA_lista_6643:
	defb 0e2h,039h,06eh,06fh,070h,071h,0feh,002h,03ah,072h,073h,074h,075h,0ffh	; 660d  .9nopq..:rstu.

; ----------------------------------------------------------------------
; DATOS rle_6651: Flujo comprimido con su direccion de VRAM delante: 909 bytes
;   de VRAM
;   0x661b..0x6916  (763 bytes)
DATA_rle_6651:
	defb 084h,03ch,0feh,0fch,0f8h,005h,0f0h,089h,0f8h,0fch,0feh,0ffh,0ffh,0feh,0fch,0c0h	; 661b  .<..............
	defb 080h,006h,000h,005h,0ffh,087h,0fch,0e0h,080h,0ffh,09fh,08fh,007h,004h,000h,088h	; 662b  ................
	defb 03fh,00fh,007h,003h,001h,001h,000h,000h,004h,0ffh,084h,0efh,067h,043h,001h,005h	; 663b  ?...........gC..
	defb 0ffh,083h,07fh,03fh,00eh,003h,000h,085h,001h,003h,007h,00fh,00fh,003h,000h,094h	; 664b  ...?............
	defb 080h,0c0h,0e0h,0f0h,0f0h,003h,000h,004h,008h,008h,002h,008h,004h,020h,050h,000h	; 665b  ............. P.
	defb 080h,010h,010h,0a0h,003h,000h,002h,001h,006h,003h,086h,007h,007h,005h,006h,003h	; 666b  ................
	defb 001h,005h,0c0h,085h,080h,000h,000h,0c0h,0c0h,005h,0e0h,009h,0f0h,008h,00fh,008h	; 667b  ................
	defb 0ffh,090h,00fh,00fh,01fh,03fh,0ffh,0ffh,0ffh,03fh,0c0h,0e0h,0ffh,0f8h,0f0h,0fch	; 668b  .....?...?......
	defb 0f8h,0feh,007h,0ffh,085h,0f0h,00fh,01fh,01fh,00fh,004h,000h,007h,0ffh,085h,00fh	; 669b  ................
	defb 0f0h,0f8h,0f8h,0f0h,004h,000h,005h,0ffh,083h,0f0h,000h,000h,003h,0ffh,081h,0f0h	; 66ab  ................
	defb 004h,000h,082h,0ffh,0f0h,006h,000h,082h,0ffh,00fh,006h,000h,003h,0ffh,081h,00fh	; 66bb  ................
	defb 004h,000h,005h,0ffh,093h,00fh,000h,000h,003h,007h,0ffh,01fh,00fh,03fh,01fh,07fh	; 66cb  .............?..
	defb 03ch,07eh,0ffh,07eh,0f7h,0efh,07eh,03ch,04fh,0ffh,081h,01fh,004h,0ffh,004h,03ch	; 66db  <~.~..~<O......<
	defb 008h,0e0h,004h,03ch,00ah,0ffh,086h,0f0h,00fh,0ffh,0fch,0c0h,0e0h,004h,000h,005h	; 66eb  ...<............
	defb 0ffh,083h,0f8h,0e0h,000h,005h,0ffh,088h,01fh,003h,0e0h,000h,000h,001h,003h,003h	; 66fb  ................
	defb 003h,007h,005h,000h,003h,080h,085h,000h,000h,080h,0c0h,0c0h,007h,0e0h,003h,0c0h	; 670b  ................
	defb 083h,080h,030h,030h,005h,078h,081h,0fch,004h,007h,003h,003h,083h,001h,0f0h,00fh	; 671b  ..00.x..........
	defb 00eh,0f8h,005h,000h,08bh,001h,003h,007h,00fh,00fh,01fh,03fh,03fh,07fh,07fh,0ffh	; 672b  ...........??...
	defb 005h,000h,08eh,080h,0c0h,0e0h,0f0h,0f0h,0f8h,0fch,0fch,0feh,0feh,0ffh,007h,001h	; 673b  ................
	defb 001h,006h,000h,088h,080h,0c0h,0c0h,0e0h,0e9h,0e9h,0e0h,0fch,003h,0feh,004h,0ffh	; 674b  ................
	defb 005h,000h,082h,050h,050h,006h,000h,003h,080h,005h,000h,084h,036h,036h,000h,01fh	; 675b  ...PP.......66..
	defb 005h,03fh,08bh,01fh,01fh,00fh,007h,007h,003h,003h,001h,000h,000h,0c0h,007h,000h	; 676b  .?..............
	defb 085h,07fh,03fh,01fh,00fh,007h,005h,003h,083h,007h,03fh,03fh,003h,01fh,082h,007h	; 677b  ..?.......??....
	defb 00fh,004h,01fh,083h,00fh,007h,007h,007h,00fh,08ah,0f0h,0f0h,0e1h,0e1h,0c0h,0c0h	; 678b  ................
	defb 080h,080h,0ffh,03eh,006h,000h,08ah,0e0h,0f0h,0f8h,0f8h,0f8h,0f0h,0c0h,000h,0ffh	; 679b  ...>............
	defb 07ch,006h,000h,087h,0f0h,0e0h,0d8h,08ch,006h,003h,001h,004h,000h,086h,050h,080h	; 67ab  |.............P.
	defb 080h,0c0h,0e0h,003h,005h,000h,0adh,080h,0c0h,0c8h,07ch,06eh,077h,03bh,01fh,00eh	; 67bb  ..........|nw...
	defb 000h,000h,000h,018h,000h,000h,018h,000h,000h,001h,000h,0c0h,060h,030h,018h,00ch	; 67cb  ............`0..
	defb 00ch,00eh,01fh,01dh,01dh,01dh,01fh,00eh,01fh,080h,000h,003h,006h,00ch,018h,030h	; 67db  ...............0
	defb 030h,001h,0feh,0c0h,008h,000h,081h,009h,004h,000h,099h,070h,0f8h,0b8h,0b8h,0b8h	; 67eb  0..........p....
	defb 0f8h,070h,0f8h,00eh,00eh,01eh,01ch,03ch,038h,078h,070h,030h,038h,03ch,01ch,01eh	; 67fb  .p.....<8xp08<..
	defb 00fh,00fh,007h,007h,006h,003h,081h,007h,004h,0ffh,082h,0f0h,00fh,004h,0ffh,082h	; 680b  ................
	defb 0f0h,00fh,006h,0ffh,082h,00fh,0f0h,008h,0ffh,087h,00fh,0f0h,0ffh,0ffh,07fh,080h	; 681b  ................
	defb 0fch,005h,0ffh,003h,000h,081h,090h,004h,000h,093h,0feh,0efh,0feh,0fbh,05fh,0d6h	; 682b  .............._.
	defb 07fh,00fh,07fh,0f7h,07fh,0dfh,0fah,06bh,0feh,0f0h,000h,000h,0ffh,004h,000h,08eh	; 683b  .......k........
	defb 070h,000h,000h,0ffh,000h,000h,000h,080h,0bfh,0ffh,0ffh,003h,00fh,03fh,008h,0ffh	; 684b  p............?..
	defb 088h,0efh,083h,00fh,0ffh,0ffh,080h,0f0h,0fch,008h,0ffh,083h,080h,0fch,0f8h,005h	; 685b  ................
	defb 0ffh,081h,078h,007h,0ffh,082h,00eh,07fh,007h,0ffh,082h,0e0h,0f0h,005h,0ffh,085h	; 686b  ..x.............
	defb 01ch,03fh,0ffh,0ffh,007h,009h,000h,004h,001h,085h,000h,000h,000h,080h,0c0h,004h	; 687b  .?..............
	defb 0e0h,08ah,0f8h,0e0h,080h,0c0h,0f8h,0f8h,0fch,0feh,00fh,0f0h,006h,01fh,084h,00fh	; 688b  ................
	defb 01fh,03fh,07fh,00ah,0ffh,08ah,00fh,0f0h,0f0h,0f0h,0f8h,0fch,0ffh,0ffh,0ffh,0fch	; 689b  .?..............
	defb 004h,0ffh,004h,0f0h,084h,0f0h,0f8h,0fch,0feh,008h,0ffh,004h,00fh,083h,00fh,003h	; 68ab  ................
	defb 001h,006h,003h,081h,001h,006h,000h,004h,007h,006h,00fh,088h,01eh,01eh,03ch,030h	; 68bb  ..............<0
	defb 060h,060h,0f0h,0f0h,005h,0e0h,085h,0c0h,0f8h,0e0h,001h,001h,004h,000h,081h,003h	; 68cb  ``..............
	defb 005h,000h,0adh,0c0h,0e0h,0f0h,080h,000h,000h,003h,00fh,01fh,03fh,003h,000h,000h	; 68db  ............?...
	defb 03ch,0feh,093h,001h,001h,000h,000h,0f0h,0e0h,080h,000h,000h,080h,0c0h,000h,080h	; 68eb  <...............
	defb 0c0h,0e0h,0e0h,060h,0e0h,0feh,0feh,06ch,0e0h,0feh,07eh,000h,000h,0c0h,0f0h,080h	; 68fb  ...`...l..~.....
	defb 005h,000h,082h,0f8h,0f0h,004h,0e0h,082h,0f0h,0f8h,000h	; 690b  ...........

; ----------------------------------------------------------------------
; DATOS rle_694C: Flujo comprimido con su direccion de VRAM delante: 1435
;   bytes de VRAM
;   0x6916..0x6bd4  (702 bytes)
DATA_rle_694C:
	defb 081h,027h,03fh,02ch,03dh,0f3h,003h,0a3h,01fh,03fh,081h,03ch,064h,0c3h,002h,0c6h	; 6916  .'?,=....?.<d...
	defb 002h,0c3h,004h,070h,002h,0f0h,002h,070h,008h,020h,086h,000h,0e0h,0f0h,0f0h,030h	; 6926  ...p...p. .....0
	defb 030h,00bh,0c0h,086h,030h,0c0h,030h,0c0h,030h,030h,005h,0c0h,006h,030h,081h,0c0h	; 6936  0...0.0.00...0..
	defb 008h,030h,003h,0f0h,082h,0e0h,000h,008h,0e0h,08ch,070h,070h,0f0h,070h,070h,0f0h	; 6946  .0........pp.pp.
	defb 074h,074h,000h,0e0h,0f0h,0f0h,010h,0feh,00bh,030h,083h,0e0h,042h,042h,015h,052h	; 6956  tt.......0..BB.R
	defb 081h,0c2h,01dh,043h,005h,003h,081h,00ch,004h,003h,006h,043h,003h,003h,082h,030h	; 6966  ...C.......C...0
	defb 0e0h,00eh,0efh,020h,0e3h,081h,0a6h,037h,0e6h,005h,0a3h,00bh,0aeh,005h,03ah,006h	; 6976  ... ...7......:.
	defb 0eah,005h,0e6h,008h,0a6h,008h,0a3h,008h,0b0h,008h,006h,008h,0a6h,008h,016h,004h	; 6986  ................
	defb 034h,008h,0f4h,003h,034h,081h,030h,004h,034h,00ah,0f4h,00ah,0f0h,081h,034h,00ch	; 6996  4...4.0.4.....4.
	defb 0f4h,084h,0f0h,0f0h,0b0h,004h,007h,0f4h,081h,034h,00dh,0f4h,002h,000h,005h,0f4h	; 69a6  .........4......
	defb 086h,0f0h,0f0h,0b0h,003h,003h,00ch,007h,003h,081h,00ch,008h,003h,004h,0f3h,081h	; 69b6  ................
	defb 0a3h,005h,030h,003h,0e0h,003h,030h,005h,0e0h,003h,030h,005h,0e0h,005h,030h,003h	; 69c6  ..0...0...0...0.
	defb 0e0h,081h,043h,007h,04fh,006h,0f4h,002h,000h,090h,0c3h,0c6h,0c3h,0c6h,0c6h,0c3h	; 69d6  ..C.O...........
	defb 036h,03ch,0c3h,0c6h,0c3h,0c6h,0c6h,0c3h,036h,03ch,007h,0c3h,081h,043h,006h,0c3h	; 69e6  6<......6<...C..
	defb 085h,013h,043h,070h,070h,02fh,005h,027h,08bh,070h,070h,0f0h,070h,070h,0f4h,024h	; 69f6  ..Cpp/.'.pp.pp.$
	defb 024h,070h,070h,0cfh,005h,0c7h,0a8h,070h,070h,0f0h,070h,070h,0cfh,0c4h,0c4h,070h	; 6a06  $pp....pp.pp...p
	defb 070h,0f0h,070h,070h,04fh,04fh,04fh,070h,070h,0f0h,070h,070h,05fh,05fh,05fh,070h	; 6a16  p.ppOOOpp.pp___p
	defb 070h,0f0h,070h,070h,0f0h,057h,057h,070h,070h,0f0h,070h,070h,04fh,047h,047h,008h	; 6a26  p.pp.WWpp.ppOGG.
	defb 04ch,005h,063h,003h,06eh,005h,063h,003h,06eh,003h,045h,002h,0c5h,003h,0c2h,082h	; 6a36  L.c.n.c.n.E.....
	defb 030h,0e0h,006h,0efh,004h,0ceh,00bh,030h,081h,0e0h,007h,03fh,087h,03ch,000h,0e0h	; 6a46  0......0...?.<..
	defb 0f0h,0f0h,03eh,03eh,006h,0ceh,004h,030h,08ah,000h,0e0h,0f0h,0f0h,03eh,03eh,0ceh	; 6a56  ..>>...0.....>>.
	defb 0ceh,003h,003h,003h,063h,003h,06eh,008h,0a6h,005h,03ah,003h,0eah,006h,034h,002h	; 6a66  ....c.n...:...4.
	defb 0b4h,004h,003h,003h,0f3h,083h,043h,006h,006h,006h,0a6h,004h,00ah,004h,06ah,081h	; 6a76  ......C.......j.
	defb 034h,003h,0f4h,004h,0b4h,003h,034h,002h,0b4h,003h,0bfh,007h,043h,082h,0f3h,04bh	; 6a86  4.....4.....C..K
	defb 00ah,0fbh,005h,01bh,082h,0fbh,03bh,006h,036h,002h,0bah,006h,06ah,0bah,0bah,06ah	; 6a96  ........6...j..j
	defb 06ah,06ah,06ah,06ah,06ah,000h,006h,000h,083h,078h,0fch,078h,01ah,000h,002h,0ffh	; 6aa6  jjjjj....x.x....
	defb 006h,0c0h,002h,0ffh,006h,000h,00ah,0c0h,005h,000h,002h,0ffh,008h,0c0h,002h,0ffh	; 6ab6  ................
	defb 004h,000h,002h,0f0h,008h,030h,002h,0f0h,003h,000h,002h,0ffh,00ah,0c0h,002h,0ffh	; 6ac6  .....0..........
	defb 002h,000h,002h,0fch,00ah,00ch,085h,0fch,0fch,000h,0ffh,0ffh,00ch,0c0h,004h,0ffh	; 6ad6  ................
	defb 00ch,003h,002h,0ffh,005h,000h,082h,048h,0d5h,004h,055h,081h,048h,009h,000h,081h	; 6ae6  .......H..U.H...
	defb 080h,005h,040h,081h,080h,009h,000h,087h,0f2h,085h,085h,0e5h,015h,015h,0e2h,009h	; 6af6  ..@.............
	defb 000h,081h,020h,005h,050h,081h,020h,009h,000h,081h,048h,005h,04ah,081h,044h,009h	; 6b06  .. .P. ...H.J.D.
	defb 000h,081h,044h,005h,0aah,081h,044h,004h,000h,085h,03dh,000h,000h,005h,005h,006h	; 6b16  ..D...D...=.....
	defb 000h,081h,007h,004h,000h,081h,0c0h,00ah,000h,081h,080h,004h,000h,086h,03dh,040h	; 6b26  ..............=@
	defb 085h,005h,01fh,005h,005h,000h,002h,003h,003h,000h,085h,0c0h,020h,000h,000h,0c0h	; 6b36  ............ ...
	defb 00bh,000h,085h,03dh,000h,000h,019h,025h,003h,000h,084h,080h,080h,040h,03fh,004h	; 6b46  ...=...%.....@?.
	defb 000h,081h,0c0h,009h,000h,082h,020h,0c0h,006h,000h,08ch,01eh,03fh,07fh,06bh,07fh	; 6b56  ...... .....?.k.
	defb 077h,037h,01fh,07fh,0c9h,0cdh,064h,006h,000h,004h,080h,086h,000h,00ch,070h,018h	; 6b66  w7....d.......p.
	defb 0c0h,060h,004h,000h,09bh,001h,001h,000h,001h,003h,003h,00fh,01fh,01fh,017h,004h	; 6b76  .`..............
	defb 009h,000h,000h,000h,000h,0c0h,060h,060h,0e0h,0e0h,0c0h,0c0h,0f0h,0f0h,0b0h,090h	; 6b86  ......``........
	defb 006h,000h,084h,03eh,0ffh,01eh,07ch,00ch,000h,002h,080h,00dh,000h,09bh,001h,001h	; 6b96  ...>..|.........
	defb 000h,001h,003h,023h,03fh,01fh,00fh,007h,004h,009h,000h,000h,000h,000h,0c0h,060h	; 6ba6  ...#?..........`
	defb 060h,0e0h,0e4h,0cch,0fch,0f8h,0f0h,080h,080h,008h,000h,087h,0f2h,015h,015h,0f5h	; 6bb6  `...............
	defb 015h,015h,0f2h,009h,000h,081h,022h,005h,055h,081h,022h,004h,000h,000h	; 6bc6  ......".U."...

; ======================================================================
; CODIGO 0x6bd4..0x6c04  (48 bytes)
; ======================================================================


CARGA_LOS_TRES_FLUJOS:		; Los tres flujos de graficos de la prueba, sacados de la tabla de 0x6C04
	ld a,(0e080h)		;6bd4
	and 003h		;6bd7   ; Los dos bits bajos de E080: la prueba
	add a,a			;6bd9   ; Por seis: tres punteros por prueba
	ld b,a			;6bda   ; Por seis: tres punteros por prueba
	add a,a			;6bdb
	add a,b			;6bdc
	ld hl,06c04h		;6bdd   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	call HL_MAS_A		;6be0
	ld e,(hl)			;6be3   ; El primer puntero
	inc hl			;6be4
	ld d,(hl)			;6be5
	inc hl			;6be6
	push hl			;6be7
	ld hl,02a00h		;6be8   ; El primero, a la VRAM 0x2A00
	call DESCOMPRIME_DOS_TERCIOS		;6beb
	pop hl			;6bee
	ld e,(hl)			;6bef
	inc hl			;6bf0
	ld d,(hl)			;6bf1
	inc hl			;6bf2
	push hl			;6bf3
	ld hl,00a00h		;6bf4   ; El segundo, a la 0x0A00
	call DESCOMPRIME_DOS_TERCIOS		;6bf7
	pop hl			;6bfa
	ld e,(hl)			;6bfb
	inc hl			;6bfc
	ld d,(hl)			;6bfd
	ld hl,01800h		;6bfe
	jp DESCOMPRIME_EN_HL		;6c01

; ----------------------------------------------------------------------
; DATOS bloques_comprimidos: Doce punteros a bloques comprimidos (rle y
;   flujos) que elige 0x6BDD y descomprime DESCOMPRIME_EN_HL desde 0x1800
;   0x6c04..0x6c1c  (24 bytes)
DATA_bloques_comprimidos:
	defb 01bh,066h,016h,069h,0ach,06ah,018h,060h,00eh,062h,0e2h,062h,0cdh,06fh,012h,071h	; 6c04  .f.i.j.`.b.b.o.q
	defb 01bh,072h,015h,056h,085h,056h,0e2h,062h	; 6c14  .r.V.V.b

; ----------------------------------------------------------------------
; DATOS flujo_6C52: Flujo comprimido con su direccion de VRAM delante: 480
;   bytes de VRAM
;   0x6c1c..0x6cf5  (217 bytes)
DATA_flujo_6C52:
	defb 020h,061h,0e0h,0a8h,0a7h,040h,0a9h,0aah,0abh,06ah,0ach,0adh,0aeh,0a8h,0a7h,040h	; 6c1c   a...@...j.....@
	defb 0a9h,0aah,0abh,06ah,0ach,0adh,0aeh,0a8h,0a7h,040h,0a9h,0aah,0abh,06ah,0ach,0adh	; 6c2c  ...j.....@...j..
	defb 0aeh,0a8h,0a7h,062h,062h,041h,064h,064h,0afh,0b2h,071h,070h,06fh,062h,062h,041h	; 6c3c  ...bbAdd..qpobbA
	defb 064h,064h,0afh,0b2h,071h,070h,06fh,062h,062h,041h,064h,064h,0afh,0b2h,071h,070h	; 6c4c  dd..qpobbAdd..qp
	defb 06fh,062h,062h,043h,044h,042h,064h,064h,064h,064h,045h,046h,047h,043h,044h,042h	; 6c5c  obbCDBddddEFGCDB
	defb 064h,064h,064h,064h,045h,046h,047h,043h,044h,042h,064h,064h,064h,064h,045h,046h	; 6c6c  ddddEFGCDBddddEF
	defb 047h,043h,044h,020h,065h,008h,067h,081h,060h,00eh,067h,081h,060h,00ch,067h,082h	; 6c7c  GCD e.g.`.g.`.g.
	defb 05fh,054h,014h,067h,082h,05fh,054h,004h,067h,004h,052h,082h,0a4h,0a3h,014h,052h	; 6c8c  _T.g._T.g.R....R
	defb 082h,0a4h,0a3h,004h,052h,020h,067h,020h,052h,083h,09dh,09eh,078h,01ah,052h,086h	; 6c9c  ....R g R...x.R.
	defb 0b3h,09fh,0a0h,069h,069h,079h,01ah,067h,086h,06ch,069h,069h,059h,05ah,05bh,011h	; 6cac  ...iiy.g.liiYZ[.
	defb 052h,081h,048h,005h,068h,086h,049h,052h,052h,05ch,05dh,05eh,014h,052h,087h,050h	; 6cbc  R.H.h.IRR\]^.R.P
	defb 000h,000h,093h,000h,000h,051h,012h,052h,081h,07ah,004h,052h,089h,07ch,052h,0b6h	; 6ccc  .....Q.R.z.R.|R.
	defb 063h,0b7h,06bh,0b9h,063h,053h,012h,052h,081h,07bh,004h,052h,089h,07dh,052h,056h	; 6cdc  c.k.cS.R.{.R.}RV
	defb 066h,0b8h,06dh,0b4h,066h,058h,005h,052h,000h	; 6cec  f.m.fX.R.

; ----------------------------------------------------------------------
; DATOS flujo_6D2B: Flujo comprimido con su direccion de VRAM delante: 508
;   bytes de VRAM
;   0x6cf5..0x6dee  (249 bytes)
DATA_flujo_6D2B:
	defb 004h,042h,082h,041h,069h,006h,042h,082h,041h,069h,006h,042h,082h,041h,069h,006h	; 6cf5  .B.Ai.B.Ai.B.Ai.
	defb 042h,084h,041h,069h,042h,042h,004h,043h,082h,041h,06ah,006h,043h,082h,041h,06ah	; 6d05  B.AiBB.C.Aj.C.Aj
	defb 006h,043h,082h,041h,06ah,006h,043h,084h,041h,06ah,043h,043h,004h,040h,082h,041h	; 6d15  .C.Aj.C.AjCC.@.A
	defb 090h,006h,040h,082h,041h,090h,006h,040h,082h,041h,090h,006h,040h,084h,041h,090h	; 6d25  ..@.A..@.A..@.A.
	defb 040h,040h,020h,093h,020h,094h,020h,04ch,084h,04ch,04dh,04eh,04fh,014h,04ch,08ch	; 6d35  @@ . . L.LMNO.L.
	defb 050h,051h,052h,053h,054h,04ch,04ch,04ch,044h,07dh,000h,085h,012h,044h,081h,07ch	; 6d45  PQRSTLLLD}...D.|
	defb 005h,04ah,088h,089h,044h,044h,044h,047h,067h,000h,068h,012h,047h,090h,065h,013h	; 6d55  .J..DDDGg.h.G.e.
	defb 010h,01bh,010h,010h,066h,047h,047h,047h,046h,05bh,000h,062h,046h,073h,00eh,08ch	; 6d65  ....fGGGF[.bFs..
	defb 089h,074h,046h,088h,049h,07fh,049h,07fh,049h,08ah,004h,046h,084h,05ch,05eh,05fh	; 6d75  .tF.I.I.I..F.\^_
	defb 073h,010h,08ch,083h,074h,046h,060h,005h,048h,089h,05dh,046h,046h,047h,06dh,06ch	; 6d85  s...tF`.H.]FFGml
	defb 06eh,078h,076h,00eh,079h,0aah,087h,078h,047h,065h,000h,000h,000h,01eh,01fh,063h	; 6d95  nxv.y..xGe.....c
	defb 047h,047h,046h,046h,046h,06fh,078h,077h,000h,023h,028h,02fh,02fh,033h,025h,000h	; 6da5  GGFFFoxw.#(//3%.
	defb 023h,02ch,021h,033h,033h,000h,07eh,078h,046h,064h,04bh,080h,082h,084h,04bh,08eh	; 6db5  #,!33.~xFdK...K.
	defb 005h,046h,083h,06fh,078h,075h,00eh,086h,08ch,08bh,078h,046h,071h,07bh,07ah,081h	; 6dc5  .F.oxu....xFq{z.
	defb 083h,07bh,06bh,046h,046h,004h,046h,012h,045h,00ah,046h,088h,000h,000h,000h,030h	; 6dd5  .{kFF.F.E.F....0
	defb 02fh,037h,025h,032h,00fh,05ah,009h,000h,000h	; 6de5  /7%2.Z...

; ======================================================================
; CODIGO 0x6dee..0x6e41  (83 bytes)
; ======================================================================


PINTA_LA_BARRA_DE_POTENCIA:		; La barra POWER de la fila 23: los tramos llenos con el tile 0x72 y el resto con el 0x5A
	ld a,(0e101h)		;6dee
	rra			;6df1
	rra			;6df2
	ld d,a			;6df3   ; Cuatro rra: el nibble alto de la potencia
	rra			;6df4
	rra			;6df5
	and 00fh		;6df6
	ld b,a			;6df8
	ld hl,03ae8h		;6df9   ; Fila 23, columna 8
	sub 00fh		;6dfc   ; Lo que falta hasta 0x0F: lo que queda vacio
	neg		;6dfe   ; Lo que falta hasta 0x0F: los tramos vacios
	ld c,a			;6e00
	ld de,00001h		;6e01   ; Una casilla cada vez: la barra va en horizontal
	ld a,072h		;6e04   ; El tile 0x72, el tramo lleno
	call PINTA_B_CASILLAS		;6e06
	ld b,c			;6e09   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,05ah		;6e0a   ; Y el 0x5A, el vacio
	jp PINTA_B_CASILLAS		;6e0c
SUBE_LA_POTENCIA:		; La tabla de 0x6E41 le resta y el mando le suma; el resultado se guarda en E100
	ld de,(0e100h)		;6e0f
	ld a,d			;6e13   ; El byte alto de E100 es la potencia
	rra			;6e14
	rra			;6e15
	rra			;6e16
	rra			;6e17
	and 00fh		;6e18
	ld hl,06e41h		;6e1a   ; La tabla de trece, indexada por el nibble alto de E101
	call HL_MAS_A		;6e1d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld l,(hl)			;6e20
	ld h,000h		;6e21
	add hl,hl			;6e23   ; Por cuatro
	add hl,hl			;6e24
	ex de,hl			;6e25
	sbc hl,de		;6e26
	jr nc,L_6E2C		;6e28   ; Si se pasa por abajo, se queda en cero
	ld h,000h		;6e2a
L_6E2C:
	ld a,(0e043h)		;6e2c
	ld de,00000h		;6e2f
	and 008h		;6e32   ; Bit 3 del mando: el jugador empuja
	jr z,L_6E38		;6e34
	ld d,010h		;6e36
L_6E38:
	add hl,de			;6e38
	jr nc,L_6E3D		;6e39
	ld h,0ffh		;6e3b   ; Y por arriba, tope en 0xFF
L_6E3D:
	ld (0e100h),hl		;6e3d
	ret			;6e40

; ----------------------------------------------------------------------
; DATOS lo_que_baja_la_potencia: Trece valores que 0x6E1A indexa con el nibble
;   alto de E101: lo que la potencia pierde por fotograma, de 0x04 a 0xD8
;   0x6e41..0x6e51  (16 bytes)
DATA_lo_que_baja_la_potencia:
	defb 004h,028h,040h,050h,064h,074h,088h,098h,0a0h,0a8h,0b4h,0c0h,0d8h,0e8h,0f0h,0ffh	; 6e41  .(@Pdt..........

; ======================================================================
; CODIGO 0x6e51..0x6e9e  (77 bytes)
; ======================================================================


MUEVE_LA_BARRA:		; Coloca la barra en su altura, la mueve un punto arriba o abajo y suena al llegar
	ld a,(0e110h)		;6e51
	add a,a			;6e54
	add a,a			;6e55
	add a,a			;6e56
	add a,a			;6e57
	ld c,a			;6e58
	ld a,(0e105h)		;6e59
	ld hl,06e9eh		;6e5c   ; La tabla de alturas de la barra
	call HL_MAS_A		;6e5f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;6e62
	add a,c			;6e63
	ld hl,0e103h		;6e64
	ld (hl),a			;6e67
	dec hl			;6e68
	add a,020h		;6e69   ; Y el sprite de al lado, 0x20 mas abajo
	ld (hl),a			;6e6b
	dec hl			;6e6c
	ld a,(hl)			;6e6d
	inc hl			;6e6e
	cp (hl)			;6e6f
	inc hl			;6e70
	ld e,001h		;6e71   ; E vale +1 o -1: hacia donde se mueve
	jr nc,L_6E79		;6e73
	ld e,0ffh		;6e75
	cp (hl)			;6e77
	ret nc			;6e78
L_6E79:
	inc hl			;6e79
	dec (hl)			;6e7a
	ret nz			;6e7b
	inc hl			;6e7c
	ld a,(hl)			;6e7d
	cp 017h		;6e7e   ; Por debajo de 0x17 el paso es 2, y por encima 0x20
	ld a,002h		;6e80
	jr c,L_6E86		;6e82
	ld a,020h		;6e84
L_6E86:
	dec hl			;6e86   ; El paso nuevo
	ld (hl),a			;6e87
	inc hl			;6e88
	ld a,(hl)			;6e89
	add a,e			;6e8a
	ret m			;6e8b   ; Por debajo de cero no baja
	inc hl			;6e8c
	cp (hl)			;6e8d   ; Ni se pasa del tope de arriba
	ret c			;6e8e
	inc hl			;6e8f
	cp (hl)			;6e90
	ret nc			;6e91
	dec hl			;6e92
	dec hl			;6e93
	ld (hl),a			;6e94
	xor a			;6e95
	ld (0e035h),a		;6e96   ; E035 a cero
	ld a,086h		;6e99   ; El sonido 0x86: la barra en su sitio
	jp 0c828h		;6e9b   ; DISCO: al gancho (suena) en vez de `jp SUENA_SI_SE_PUEDE`

; ----------------------------------------------------------------------
; DATOS alturas_de_la_barra: Las 36 alturas por las que pasa la barra,
;   indexadas con (0xE105): de 0x18 a 0x50 de dos en dos, y luego a saltos
;   hasta 0xD0
;   0x6e9e..0x6ec2  (36 bytes)
DATA_alturas_de_la_barra:
	defb 018h,01ah,01ch,01eh,020h,022h	; 6e9e
	defb 024h,026h,028h,02ah,02ch,02eh	; 6ea4
	defb 030h,032h,034h,036h,038h,03ah	; 6eaa
	defb 03ch,03eh,040h,042h,044h,046h	; 6eb0
	defb 048h,04ah,04ch,04eh,050h,068h	; 6eb6
	defb 078h,090h,0a0h,0b0h,0c0h,0d0h	; 6ebc

; ======================================================================
; CODIGO 0x6ec2..0x6f12  (80 bytes)
; ======================================================================


PARPADEA_LA_BARRA:		; En el paso 0x16 la barra parpadea, y con el boton se levanta
	ld a,(0e105h)		;6ec2
	cp 016h		;6ec5   ; Solo en el 0x16
	ret nz			;6ec7
	call z,COLOR_QUE_PARPADEA		;6ec8
	ld a,(0e043h)		;6ecb
	and 010h		;6ece   ; Bit 4: el boton levanta
	ret z			;6ed0
	ld hl,0e105h		;6ed1
	inc (hl)			;6ed4
	inc hl			;6ed5
	ld (hl),017h		;6ed6   ; El levantamiento arranca en el 0x17, y el 0x1D es la barra quieta
	inc hl			;6ed8
	ld (hl),01dh		;6ed9   ; El paso 0x1D: la barra quieta
	jr L_6EE6		;6edb
COLOR_QUE_PARPADEA:		; El bit 2 del contador elige entre el color 1 y el 0x0F
	ld a,(0e003h)		;6edd
	bit 2,a		;6ee0   ; Bit 2: cuatro fotogramas con cada color
	ld a,00fh		;6ee2
	jr nz,L_6EE8		;6ee4
L_6EE6:
	ld a,001h		;6ee6
L_6EE8:
	ld (0e0c3h),a		;6ee8   ; El color va a las dos fichas, E0C3 y E0D3
	ld (0e0d3h),a		;6eeb
	ret			;6eee
PINTA_LOS_KILOS:		; Los kilos de la categoria, sacados de la tabla de 0x6F12, en el cartel KG de la fila 19
	ld a,(0e110h)		;6eef
	add a,a			;6ef2
	ld de,06f13h		;6ef3   ; La tabla, indexada por dos con la categoria
	call DE_MAS_A		;6ef6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(de)			;6ef9
	ld (0e125h),a		;6efa
	dec de			;6efd
	add a,010h		;6efe
	ld hl,03a78h		;6f00   ; Fila 19, columna 24
	call VPOKE		;6f03   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc hl			;6f06
	ld c,0ffh		;6f07   ; C a 0xFF: los ceros tambien se pintan
	ld b,001h		;6f09
	ld a,(de)			;6f0b
	ld (0e124h),a		;6f0c
	jp PINTA_LAS_CIFRAS_DE_DE		;6f0f

; ----------------------------------------------------------------------
; DATOS kilos_de_cada_categoria: Ocho pesos en BCD, uno por categoria: 150,
;   165, 180, 195, 210, 225, 240 y 260 kilos. La cifra de las centenas la
;   pinta 0x6F00 en el cartel KG
;   0x6f12..0x6f22  (16 bytes)
DATA_kilos_de_cada_categoria:
	defb 050h,001h,065h,001h	; 6f12
	defb 080h,001h,095h,001h	; 6f16
	defb 010h,002h,025h,002h	; 6f1a
	defb 040h,002h,060h,002h	; 6f1e

; ======================================================================
; CODIGO 0x6f22..0x6fcd  (171 bytes)
; ======================================================================


PINTA_LAS_LUCES_DEL_JURADO:		; Las tres luces de la columna 2, bajo el rotulo JUDGE: encendidas con el tile 0x8F las que diga E123, y apagadas las demas
	ld a,(0e123h)		;6f22
	ld b,a			;6f25
	sub 003h		;6f26   ; Lo que le falta a E123 para tres: las luces apagadas
	neg		;6f28
	ld c,a			;6f2a
	ld a,08fh		;6f2b
	ld hl,03a22h		;6f2d   ; Fila 17, columna 2: la de mas abajo
	call PINTA_HACIA_ARRIBA		;6f30
	ld b,c			;6f33
	xor a			;6f34   ; Y el tile 0 para las de arriba
PINTA_HACIA_ARRIBA:		; B casillas con el tile de A, subiendo de fila en fila
	ld de,0ffe0h		;6f35   ; Una fila menos son 32 casillas menos
PINTA_B_CASILLAS:		; B casillas con el tile de A; con B a cero no pinta nada
	dec b			;6f38   ; Con B a cero no se pinta nada
	inc b			;6f39
	ret z			;6f3a
L_6F3B:
	call VPOKE		;6f3b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	add hl,de			;6f3e
	djnz L_6F3B		;6f3f
	ret			;6f41
CUENTA_LAS_LUCES_DEL_JURADO:		; Con la barra en el paso 0x1C, cada 0x20 fotogramas se enciende una luz; a la tercera, el levantamiento es valido
	ld a,(0e105h)		;6f42
	cp 01ch		;6f45   ; Solo en el paso 0x1C
	ld hl,0e122h		;6f47
	jr nz,SIN_LUCES		;6f4a
	dec (hl)			;6f4c   ; 0x20 fotogramas entre luz y luz
	ret nz			;6f4d
	ld (hl),020h		;6f4e
	inc hl			;6f50
	inc (hl)			;6f51
	ld a,(hl)			;6f52
	push af			;6f53
	ld a,092h		;6f54   ; El sonido 0x92
	call 0c828h		;6f56   ; DISCO: al gancho (suena) en vez de `call SUENA_SI_SE_PUEDE`
	pop af			;6f59
	cp 003h		;6f5a   ; A la tercera luz del jurado, E1A3 queda puesto: levantamiento valido, que es lo que abre la puerta a las flores
	ret nz			;6f5c
	ld a,001h		;6f5d   ; E071 y E1A3 a uno: levantamiento valido
	ld (0e071h),a		;6f5f
	ld (0e1a3h),a		;6f62
	ret			;6f65
SIN_LUCES:		; Fuera del paso 0x1C, la cuenta vuelve a 0x20 y las luces se apagan
	ld (hl),020h		;6f66
	inc hl			;6f68
	ld (hl),000h		;6f69
	ret			;6f6b
CAE_LA_BARRA:		; Tres fases en E138: arranca el sonido, deja caer los dos discos y espera a que el canal calle. Devuelve Z cuando ha terminado
	ld hl,0e105h		;6f6c
	ld a,(hl)			;6f6f
	cp 017h		;6f70   ; Por debajo del 0x17 la barra ni llego a subir: se acaba en el sitio
	jr nc,L_6F7D		;6f72
	call SUENA_Y_ESPERA		;6f74
	xor a			;6f77
	ret			;6f78
SUENA_Y_ESPERA:		; El sonido 0xAE y sale con 0xFF: aun no ha terminado
	ld a,0aeh		;6f79
	jr L_6F92		;6f7b
L_6F7D:
	ld (hl),01dh		;6f7d   ; El paso 0x1D es la barra quieta
	ld hl,0e138h		;6f7f
	ld a,(hl)			;6f82
	dec a			;6f83
	jr nz,ESPERA_A_QUE_CALLE		;6f84   ; Fase 1: la caida
	dec hl			;6f86
	ld a,(hl)			;6f87
	inc (hl)			;6f88   ; E137 baja dos puntos por fotograma
	inc (hl)			;6f89
	cp 03ch		;6f8a   ; Hasta 0x3C, que son treinta fotogramas
	jr c,CAEN_LOS_DOS_DISCOS		;6f8c
	inc hl			;6f8e
	inc (hl)			;6f8f
	ld a,094h		;6f90   ; Al llegar, el sonido 0x94 y la fase 2
L_6F92:
	call 0c86bh		;6f92   ; DISCO: al gancho (suena_2) en vez de `call ARRANCA_EL_EFECTO`
	or 0ffh		;6f95
	ret			;6f97
CAEN_LOS_DOS_DISCOS:		; Las dos primeras fichas de sprite, patrones 0 y 4 -los dos discos de la barra-, bajando desde la Y 0x4A y corriendose hasta ocho puntos a la derecha
	ld d,a			;6f98
	and a			;6f99
	rra			;6f9a   ; La mitad de lo caido, con tope en ocho: lo que se corre a la derecha
	cp 008h		;6f9b
	jr c,L_6FA1		;6f9d
	ld a,008h		;6f9f
L_6FA1:
	add a,058h		;6fa1   ; 0x58 es la X de partida
	ld e,a			;6fa3
	ld a,04ah		;6fa4   ; Y 0x4A la Y
	add a,d			;6fa6
	ld d,a			;6fa7
	ld c,000h		;6fa8
	ld b,002h		;6faa   ; Dos fichas
	ld hl,0e0c0h		;6fac
L_6FAF:
	ld (hl),d			;6faf
	inc hl			;6fb0
	ld (hl),e			;6fb1
	inc hl			;6fb2
	ld (hl),c			;6fb3
	ld c,004h		;6fb4   ; La segunda lleva el patron 4
	inc hl			;6fb6
	ld (hl),001h		;6fb7   ; El color 1, negro
	inc hl			;6fb9
	ld a,010h		;6fba   ; Una ficha al lado de la otra
	add a,e			;6fbc
	ld e,a			;6fbd
	djnz L_6FAF		;6fbe
	or a			;6fc0   ; Sale con NZ: la caida sigue
	ret			;6fc1
ESPERA_A_QUE_CALLE:		; Fase 2: hasta que el canal de E036 calle no se da por terminado
	dec a			;6fc2   ; La fase 2 si el contador estaba en 2
	jr nz,ARRANCA_LA_CAIDA		;6fc3
	ld a,(0e036h)		;6fc5   ; El canal de E036: mientras suene, no se acaba
	and a			;6fc8
	ret			;6fc9
ARRANCA_LA_CAIDA:		; Fase 0: pasa a la 1 y suena
	inc (hl)			;6fca   ; A la fase siguiente
	jr SUENA_Y_ESPERA		;6fcb

; ----------------------------------------------------------------------
; DATOS rle_7003: Flujo comprimido con su direccion de VRAM delante: 576 bytes
;   de VRAM
;   0x6fcd..0x7112  (325 bytes)
DATA_rle_7003:
	defb 068h,0ffh,097h,0f4h,024h,0a4h,0a4h,043h,000h,001h,003h,0b8h,0a5h,0a5h,0a5h,038h	; 6fcd  h...$..C.......8
	defb 000h,0ffh,0ffh,0cfh,008h,06fh,028h,0efh,000h,080h,001h,0c0h,001h,000h,007h,003h	; 6fdd  .....o(.........
	defb 09ch,01ch,038h,070h,0e1h,0cdh,0cdh,0fdh,079h,000h,000h,000h,0eeh,06bh,06bh,06bh	; 6fed  ..8p....y....kkk
	defb 0ebh,000h,000h,000h,073h,01ah,07ah,05ah,07ah,000h,003h,000h,0f3h,004h,05bh,028h	; 6ffd  ....s.zZz.....[(
	defb 000h,008h,001h,009h,0fch,081h,0feh,009h,0ffh,087h,07fh,03fh,01fh,00fh,00fh,000h	; 700d  ...........?....
	defb 000h,006h,0e7h,082h,03fh,07fh,009h,0ffh,083h,0feh,0fch,0f8h,00ah,0f0h,008h,03fh	; 701d  ....?..........?
	defb 008h,00fh,084h,0f0h,0f0h,0f8h,0fch,003h,0ffh,081h,0fch,008h,0f0h,008h,01fh,008h	; 702d  ................
	defb 003h,008h,0c0h,006h,0ffh,00ah,0f0h,084h,00fh,007h,007h,00fh,004h,0ffh,085h,0e7h	; 703d  ................
	defb 0c3h,0c3h,000h,0ffh,003h,000h,085h,0fch,0f8h,0f8h,0ffh,000h,003h,0ffh,085h,0c1h	; 704d  ................
	defb 0e1h,0e1h,001h,0ffh,003h,001h,010h,0feh,084h,0f0h,0e0h,0e0h,0f0h,004h,0ffh,008h	; 705d  ................
	defb 0feh,090h,0ffh,0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,0ffh,07fh,03fh,01fh,00fh,007h	; 706d  ............?...
	defb 003h,001h,003h,0fch,00ah,0feh,00bh,0fch,00dh,0fdh,087h,000h,000h,0ffh,0f8h,0f8h	; 707d  ................
	defb 0fch,0feh,012h,0ffh,082h,0fch,0f8h,010h,0fch,003h,0ffh,003h,03ch,082h,018h,0ffh	; 708d  ............<...
	defb 004h,0ffh,004h,0f8h,004h,0c3h,008h,0ffh,004h,03ch,084h,0e0h,0e0h,0c0h,080h,008h	; 709d  .........<......
	defb 0ffh,004h,0e0h,008h,03fh,003h,0ffh,00ah,002h,08ah,0ffh,0ffh,003h,0f8h,0f8h,0fch	; 70ad  ....?...........
	defb 0ffh,0fch,0f8h,0f8h,007h,0ffh,08dh,03fh,01fh,01fh,01fh,03fh,0ffh,03fh,01fh,01fh	; 70bd  .......?...?.?..
	defb 0ffh,0fch,0ffh,0ffh,005h,002h,088h,004h,000h,040h,000h,004h,000h,040h,000h,008h	; 70cd  .........@...@..
	defb 07eh,090h,0f0h,0f0h,0e0h,0c0h,000h,000h,000h,0c0h,000h,018h,03ch,07eh,07eh,07eh	; 70dd  ~...........<~~~
	defb 03ch,018h,008h,0f0h,090h,03ch,07eh,0dbh,0e7h,0e7h,0dbh,07eh,03ch,099h,0dbh,07eh	; 70ed  <....<~....~<..~
	defb 03ch,099h,0dbh,07eh,03ch,002h,0ffh,003h,09ch,083h,0a4h,05bh,0ffh,003h,039h,082h	; 70fd  <..~<......[..9.
	defb 0dah,025h,003h,0ffh,000h	; 710d

; ----------------------------------------------------------------------
; DATOS rle_7148: Flujo comprimido con su direccion de VRAM delante: 676 bytes
;   de VRAM
;   0x7112..0x720b  (249 bytes)
DATA_rle_7148:
	defb 004h,050h,010h,0e0h,002h,000h,00ah,050h,089h,090h,060h,090h,060h,090h,090h,060h	; 7112  .P.....P..`.`..`
	defb 090h,060h,013h,090h,081h,060h,006h,090h,003h,0f0h,09ah,0e0h,000h,000h,0f0h,0f0h	; 7122  .`...`..........
	defb 090h,060h,060h,060h,090h,090h,060h,090h,060h,090h,090h,0f0h,0f0h,000h,0e0h,0f0h	; 7132  .```..`.`.......
	defb 0f0h,090h,090h,060h,060h,008h,040h,070h,0f4h,044h,09fh,081h,06fh,00ah,09fh,081h	; 7142  ...``.@p.D..o...
	defb 096h,004h,09fh,081h,06fh,007h,09fh,081h,06fh,003h,09fh,004h,0f9h,081h,0f6h,007h	; 7152  ....o...o.......
	defb 0f9h,081h,0f6h,003h,0f9h,004h,0e0h,00ch,005h,008h,096h,003h,06fh,005h,069h,008h	; 7162  ............o.i.
	defb 096h,008h,069h,018h,096h,008h,06fh,010h,092h,027h,0afh,081h,000h,004h,06eh,004h	; 7172  ..i...o..'....n.
	defb 090h,004h,060h,005h,090h,08fh,060h,090h,060h,090h,09fh,06fh,09fh,09fh,06fh,09fh	; 7182  ..`...`.`..o..o.
	defb 06fh,09fh,09fh,06fh,09fh,008h,00fh,090h,000h,0f0h,0f0h,0f9h,0f6h,0f6h,0f6h,090h	; 7192  o..o............
	defb 000h,0e0h,0f0h,0f0h,09eh,09eh,06eh,06eh,004h,0efh,004h,090h,084h,000h,0e0h,0f0h	; 71a2  ......nn........
	defb 0f0h,004h,0feh,004h,0e6h,004h,090h,091h,000h,0e0h,0f0h,0f0h,0e9h,0e9h,0e6h,0e6h	; 71b2  ................
	defb 09fh,06fh,09fh,06fh,09fh,09fh,06fh,09fh,000h,00eh,0fah,081h,0f0h,004h,09fh,004h	; 71c2  .o.o..o.........
	defb 096h,087h,090h,060h,090h,060h,090h,09fh,06fh,005h,09fh,004h,096h,081h,00fh,007h	; 71d2  ...`.`..o.......
	defb 0fah,008h,0d2h,008h,070h,007h,0f9h,081h,069h,008h,0f0h,004h,005h,004h,0eeh,002h	; 71e2  ....p...i.......
	defb 0d9h,004h,0d6h,002h,0d9h,008h,07ch,090h,000h,066h,020h,02bh,02bh,0d4h,0d4h,0e0h	; 71f2  ......|..f ++...
	defb 020h,026h,026h,07dh,07dh,0e0h,0a0h,040h,000h	; 7202   &&}}..@.

; ----------------------------------------------------------------------
; DATOS dieciseis_a_la_vram: Los dieciseis bytes que 0x507D copia a la VRAM
;   cuando (0xE1A3) no es cero; con (0xE1A3) a cero se copian los de 0x71FA
;   0x720b..0x721b  (16 bytes)
DATA_dieciseis_a_la_vram:
	defb 000h,066h,0b0h,0bbh,0bbh,0b4h,0b4h,0b0h	; 720b  .f......
	defb 0b0h,0b6h,0b6h,0bdh,0bdh,0b0h,0b0h,040h	; 7213  .......@

; ----------------------------------------------------------------------
; DATOS flujo_7251: Flujo comprimido: 1568 bytes de VRAM
;   0x721b..0x7537  (796 bytes)
DATA_flujo_7251:
	defb 094h,00fh,01fh,03fh,07fh,0ffh,0fdh,0feh,0fah,0fah,0feh,0fdh,0ffh,07fh,03fh,01fh	; 721b  ...?..........?.
	defb 00fh,0b8h,0dch,0eeh,0f7h,008h,0fbh,098h,0f7h,0eeh,0dch,0b8h,00fh,01fh,03fh,07fh	; 722b  ..............?.
	defb 0ffh,0ffh,003h,0fdh,0fdh,003h,0ffh,0ffh,07fh,03fh,01fh,00fh,0b8h,0dch,0eeh,0f7h	; 723b  .........?......
	defb 008h,0fbh,088h,0f7h,0eeh,0dch,0b8h,01fh,03fh,07fh,07fh,008h,0ffh,087h,07fh,03fh	; 724b  ........?......?
	defb 00fh,007h,0f8h,0fch,0feh,00ah,0ffh,083h,0feh,0fch,0f8h,004h,000h,08ch,001h,007h	; 725b  ................
	defb 00fh,0dfh,0dfh,0ffh,0ffh,07fh,03fh,01fh,00fh,007h,004h,000h,08ch,0fch,0d6h,0d7h	; 726b  ......?.........
	defb 0d7h,0ffh,0bfh,083h,083h,0ffh,0c6h,0fch,0f8h,004h,000h,08ch,081h,0c1h,060h,020h	; 727b  ..............`
	defb 020h,020h,031h,07bh,03fh,01fh,00eh,004h,005h,000h,008h,080h,011h,000h,082h,01fh	; 728b    1{?...........
	defb 03fh,00eh,000h,085h,0fch,0feh,03fh,07fh,07fh,003h,0ffh,00ah,000h,006h,0ffh,007h	; 729b  ?.....?.........
	defb 00fh,083h,007h,007h,00fh,006h,000h,086h,0f0h,070h,070h,0f0h,0e0h,0e0h,004h,0f0h	; 72ab  .........pp.....
	defb 018h,000h,088h,078h,078h,07ch,07ch,07ch,07eh,03eh,03eh,008h,000h,082h,00eh,002h	; 72bb  ...xx|||~>>.....
	defb 00eh,000h,002h,001h,00eh,000h,088h,004h,086h,082h,083h,0c3h,0c3h,0e3h,0f7h,005h	; 72cb  ................
	defb 03fh,003h,07fh,002h,07eh,081h,07fh,002h,03fh,003h,01fh,006h,000h,083h,004h,00eh	; 72db  ?...~...?.......
	defb 0feh,007h,0ffh,085h,001h,003h,007h,03fh,03fh,004h,07fh,087h,03fh,03fh,01fh,00fh	; 72eb  .......??...??..
	defb 003h,000h,000h,003h,0feh,005h,0fch,085h,0fch,0f8h,0f0h,0e0h,0c0h,003h,000h,004h	; 72fb  ................
	defb 01fh,01eh,000h,082h,01ch,03eh,004h,07fh,00bh,000h,085h,002h,006h,00eh,01eh,03eh	; 730b  .....>.........>
	defb 008h,000h,004h,07fh,003h,03fh,083h,03eh,07eh,0feh,004h,0fch,082h,0f8h,078h,007h	; 731b  .....?.>~.....x.
	defb 07eh,083h,03ch,07ch,0fch,003h,0f8h,003h,0f0h,084h,0fch,0feh,0ffh,0ffh,00fh,000h	; 732b  ~.<|............
	defb 081h,080h,00ch,000h,087h,060h,0e0h,0f8h,0f8h,0fch,07eh,03fh,019h,000h,08ah,03eh	; 733b  .....`....~?...>
	defb 07fh,0ffh,0ffh,0ffh,07fh,03fh,001h,000h,000h,004h,001h,003h,000h,08dh,080h,0e0h	; 734b  .....?..........
	defb 0f0h,0f8h,0fch,0fch,0fch,0f8h,0f8h,0f0h,0f0h,0e0h,0e0h,00ch,000h,083h,001h,01fh	; 735b  ................
	defb 07fh,003h,0ffh,008h,000h,09dh,030h,07ch,0ffh,0feh,0f8h,0f0h,080h,000h,00fh,01fh	; 736b  ......0|........
	defb 03fh,03fh,03fh,01fh,00fh,01fh,03fh,07fh,0ffh,0feh,0f8h,0f0h,0e0h,080h,080h,0e0h	; 737b  ???...?.........
	defb 0f8h,0fch,0feh,005h,0ffh,08dh,07eh,07eh,07ch,07ch,078h,078h,010h,030h,070h,0f0h	; 738b  ......~~||xx.0p.
	defb 0f0h,0f0h,060h,019h,000h,081h,007h,004h,00fh,090h,007h,003h,001h,000h,001h,003h	; 739b  ..`.............
	defb 00fh,03fh,07fh,0ffh,0ffh,080h,0c1h,0f3h,0ffh,0ffh,003h,0feh,006h,0ffh,085h,0feh	; 73ab  .?..............
	defb 07eh,0fch,0f0h,060h,00dh,000h,083h,07ch,07ch,078h,00dh,000h,082h,003h,007h,005h	; 73bb  ~..`...||x......
	defb 00fh,09fh,007h,007h,003h,003h,001h,001h,007h,00fh,01fh,080h,0c0h,0e1h,0e3h,0f7h	; 73cb  ................
	defb 0ffh,0ffh,0feh,0feh,0fch,0fch,0f8h,0f8h,0f8h,0f0h,0f0h,03fh,03fh,07fh,07fh,037h	; 73db  ...........??..7
	defb 003h,00ah,000h,003h,0e0h,003h,0c0h,00ah,000h,083h,00eh,01fh,01fh,006h,03fh,003h	; 73eb  ..............?.
	defb 01fh,08ah,00fh,00fh,01fh,01fh,000h,000h,004h,08ch,09ch,0bch,007h,0fch,084h,0f8h	; 73fb  ................
	defb 0f8h,0f0h,01fh,004h,03fh,081h,01fh,00ah,000h,084h,0e0h,0c0h,0c0h,080h,015h,000h	; 740b  ....?...........
	defb 087h,01fh,03fh,03fh,07fh,07fh,0ffh,0ffh,009h,000h,082h,0fch,0feh,025h,0ffh,08ah	; 741b  ..??.........%..
	defb 08ch,00ch,018h,018h,01ch,01eh,01eh,00eh,00eh,01eh,036h,000h,088h,060h,0e0h,0f0h	; 742b  ..........6..`..
	defb 0f0h,078h,038h,038h,078h,038h,000h,085h,03ch,01ch,01ch,03ch,0f8h,03bh,000h,087h	; 743b  .x88x8..<..<....
	defb 03ch,01ch,01ch,03ch,0f8h,0f0h,0e0h,039h,000h,089h,01eh,00eh,00eh,01eh,07eh,07eh	; 744b  <..<...9......~~
	defb 07ch,0fch,038h,01bh,000h,08ch,001h,007h,00fh,0dfh,0dfh,0ffh,0ffh,07fh,03fh,01fh	; 745b  |.8...........?.
	defb 00fh,007h,004h,000h,08ch,0fch,07ch,0bbh,0d7h,0ffh,0bfh,083h,083h,0ffh,0eeh,0ech	; 746b  ......|.........
	defb 0f8h,004h,000h,08ch,001h,007h,00fh,0deh,0dfh,0ffh,0ffh,07dh,03eh,01fh,00fh,007h	; 747b  ...........}>...
	defb 004h,000h,08ch,0fch,0f6h,037h,0d7h,0ffh,0bfh,083h,083h,0fdh,002h,0fch,0f8h,006h	; 748b  .....7..........
	defb 000h,082h,030h,07ch,003h,07fh,002h,03fh,003h,01fh,007h,000h,081h,007h,005h,0ffh	; 749b  ..0|...?........
	defb 083h,03fh,01fh,008h,01dh,000h,08eh,0c0h,0e0h,0f6h,0c0h,0f0h,0f8h,0fch,0feh,0efh	; 74ab  .?..............
	defb 0f7h,079h,039h,03bh,078h,00bh,000h,004h,080h,006h,000h,090h,007h,01fh,03fh,07fh	; 74bb  .y9.x.........?.
	defb 07fh,0ffh,0fch,0fch,07eh,03fh,01fh,00fh,01fh,01eh,000h,000h,005h,0ffh,003h,07fh	; 74cb  ....~?..........
	defb 008h,000h,008h,0ffh,008h,000h,084h,0f0h,0e0h,0c0h,080h,01ah,000h,089h,003h,007h	; 74db  ................
	defb 000h,01ch,03eh,03eh,03eh,01ch,01ch,005h,03ch,081h,07ch,003h,0f8h,008h,000h,081h	; 74eb  ..>>>...<.|.....
	defb 0feh,007h,0ffh,082h,000h,0e0h,004h,0f0h,09ah,0f8h,07ch,07ch,0beh,0feh,0feh,0feh	; 74fb  ..........||....
	defb 0feh,0fch,000h,000h,000h,038h,01ch,01ch,01ch,01eh,01eh,01fh,00fh,00fh,00fh,00fh	; 750b  .....8..........
	defb 01fh,07fh,0ffh,00ah,000h,006h,080h,005h,000h,087h,0f2h,015h,015h,0f5h,085h,085h	; 751b  ................
	defb 0f2h,009h,000h,081h,022h,005h,055h,081h,022h,004h,000h,000h	; 752b  ....".U."...

; ======================================================================
; CODIGO 0x7537..0x7551  (26 bytes)
; ======================================================================


PINTA_LA_CATEGORIA:		; El nombre de la categoria, catorce tiles de la tabla de 0x7551, en el cartel CHOOSE CLASS de la fila 20; y detras, sus kilos
	ld a,(0e110h)		;7537   ; E110, la categoria elegida
	ld b,a			;753a
	add a,a			;753b   ; Por catorce: doblado tres veces, menos una y otra vez doblado
	add a,a			;753c
	add a,a			;753d
	sub b			;753e
	add a,a			;753f
	ld de,07551h		;7540
	call DE_MAS_A		;7543   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,03a86h		;7546   ; Fila 20, columna 6
	ld c,00eh		;7549   ; Catorce tiles
	call COPIA_256		;754b
	jp PINTA_LOS_KILOS		;754e

; ----------------------------------------------------------------------
; DATOS nombres_de_las_categorias: Los ocho nombres de categoria, de catorce
;   tiles cada uno: FLY, BANTAM, FEATHER, LIGHT y MIDDLE WEIGHT, MIDDLE HEAVY,
;   HEAVY WEIGHT y SUPER HEAVY
;   0x7551..0x75c1  (112 bytes)
DATA_nombres_de_las_categorias:
	defb 026h,02ch,039h,000h,000h,000h,000h,000h,037h,025h,029h,027h,028h,034h	; 7551  &,9.....7%)'(4
	defb 022h,021h,02eh,034h,021h,02dh,000h,000h,037h,025h,029h,027h,028h,034h	; 755f  "!.4!-..7%)'(4
	defb 026h,025h,021h,034h,028h,025h,032h,000h,037h,025h,029h,027h,028h,034h	; 756d  &%!4(%2.7%)'(4
	defb 02ch,029h,027h,028h,034h,000h,000h,000h,037h,025h,029h,027h,028h,034h	; 757b  ,)'(4...7%)'(4
	defb 02dh,029h,024h,024h,02ch,025h,000h,000h,037h,025h,029h,027h,028h,034h	; 7589  -)$$,%..7%)'(4
	defb 02dh,029h,024h,024h,02ch,025h,000h,000h,028h,025h,021h,036h,039h,000h	; 7597  -)$$,%..(%!69.
	defb 028h,025h,021h,036h,039h,000h,000h,000h,037h,025h,029h,027h,028h,034h	; 75a5  (%!69...7%)'(4
	defb 033h,035h,030h,025h,032h,000h,000h,000h,028h,025h,021h,036h,039h,000h	; 75b3  350%2...(%!69.

; ======================================================================
; CODIGO 0x75c1..0x75f0  (47 bytes)
; ======================================================================


ELIGE_LA_CATEGORIA:		; Con el boton se acepta la categoria; con cualquier direccion se pasa a la siguiente, y al dar la vuelta se arranca en la de E075
	ld a,(0e043h)		;75c1
	bit 4,a		;75c4   ; Bit 4 del mando: aceptada
	jp nz,ESPERA_128		;75c6
	and 00fh		;75c9   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | Los cuatro bits bajos: cualquier direccion
	ret z			;75cb
	ld a,009h		;75cc   ; El sonido 0x09
	call 0c828h		;75ce
	ld a,(0e075h)		;75d1
	ld b,a			;75d4
	ld hl,0e110h		;75d5
	ld a,(hl)			;75d8
	inc a			;75d9
	and 007h		;75da   ; Ocho categorias en redondo
	jr nz,L_75DF		;75dc
	ld a,b			;75de
L_75DF:
	ld (hl),a			;75df
	ld (0e110h),a		;75e0   ; La escribe dos veces: HL ya apuntaba a E110
	ret			;75e3

; ----------------------------------------------------------------------
; ######################################################################
; LOS DOS BICHOS DEL TIRO AL PLATO. El lanzador de 0x5721 solo sabe
; poner las posturas 1, 2 y 3 -los platos de 100, 500 y 1000-. Las
; posturas 4 y 5 no las pone nadie mas que estas dos rutinas, y por eso
; el pulpo y el pajaro no son platos: son ranuras montadas a mano.
; 0x4F23 las llama cuando la tanda se acaba con las tres ranuras
; vacias: la primera vez esta -el pulpo- y la segunda 0x75F9 -el
; pajaro-, contadas en E19A. Con E199 puesto no llama a ninguna.
; ######################################################################
; ----------------------------------------------------------------------
SUELTA_EL_PULPO:		; Mete en la ranura de E100 la postura 4: el pulpo, que ni el lanzador de 0x5721 ni ninguna otra rutina saben poner
	ld de,0e100h		;75e4
	ld hl,075f0h		;75e7
	ld bc,00009h		;75ea
	ldir		;75ed
	ret			;75ef

; ----------------------------------------------------------------------
; DATOS la_ranura_del_pulpo: La ranura entera del pulpo, tal como la copia
;   0x75E4: postura 4, Y 0x60 (+2), X 0xE8 (+4) y velocidad 0xFC00 (+7), que
;   lo lleva hacia la izquierda. La postura 4 saca el patron 0x2C y el color
;   0x0F de la tabla de 0x50E7, y paga 0x30 en BCD -3000 puntos- en la de
;   0x5AD4
;   0x75f0..0x75f9  (9 bytes)
DATA_la_ranura_del_pulpo:
	defb 004h,000h,060h,000h,0e8h,000h,000h,000h,0fch	; 75f0  ..`......

; ======================================================================
; CODIGO 0x75f9..0x7616  (29 bytes)
; ======================================================================


SUELTA_EL_PAJARO:		; Las dos ranuras del pajaro, pero SOLO con E179 puesto: es decir, solo si al pulpo se le dio con el canon de arriba
	ld a,(0e179h)		;75f9   ; E179 lo marca 0x5A8B, y solo cuando se revienta la postura 4 -el pulpo- con E178 distinto de cero
	and a			;75fc
	ret z			;75fd
	ld de,0e118h		;75fe
	ld a,002h		;7601   ; Dos vueltas
L_7603:
	ld hl,0761eh		;7603
	ld bc,00009h		;7606
	lddr		;7609   ; Del reves: el lddr acaba en el primer byte
	ld e,008h		;760b   ; Y la segunda vuelta, a 0xE100
	dec a			;760d
	jr nz,L_7603		;760e
	ld a,005h		;7610
	ld (0e100h),a		;7612   ; La ranura de E100 se queda en la postura 5, y la de E110 en la 6: dos mitades del mismo bicho
	ret			;7615

; ----------------------------------------------------------------------
; DATOS la_ranura_del_pajaro: Las dos ranuras del pajaro, que 0x7603 copia del
;   reves a 0xE110 y a 0xE100: los mismos bytes que los del pulpo salvo el
;   primero y el ultimo. La de E100 acaba en la postura 5 (patron 0x30/0x38
;   alternos, color 0x04) y la de E110 en la 6 (patron 0x34, color 0x0F). El
;   pajaro paga 0x10 en BCD: 1000 puntos
;   0x7616..0x761f  (9 bytes)
DATA_la_ranura_del_pajaro:
	defb 006h,000h,060h,000h,0e8h,000h,000h,000h,0ffh	; 7616  ..`......

; ======================================================================
; CODIGO 0x761f..0x77fc  (477 bytes)
; ======================================================================


L_761F:
	inc hl			;761f
	ld a,(ix+009h)		;7620   ; La altura de antes, mas uno
	inc a			;7623
	cp (hl)			;7624
	jp z,CALLA_EL_CANAL		;7625   ; Si coinciden, la orden de repetir se salta
	jp m,L_762C		;7628   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | Por debajo, se deja como estaba
	dec a			;762b
L_762C:
	ex af,af'			;762c
	ld a,(ix+002h)		;762d   ; La altura nueva
	push bc			;7630
	call REPARTE_EL_EFECTO		;7631
	pop bc			;7634
	ex af,af'			;7635
	ld (ix+009h),a		;7636   ; Y se guarda en el canal
	ret			;7639

; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; EL REPRODUCTOR. Tres canales de doce bytes desde 0xE010: el contador
; de la nota, lo que dura, el estado (que es el numero del efecto que
; suena, con el bit 7 para las ordenes largas y el bit 6 para el
; ruido), el puntero al flujo, la octava, el volumen de fondo, el
; volumen que suena, la cuenta del apagado, la altura y el desafine.
; Cada fotograma 0x7660 da un paso a los tres y deja en 0xE036 el o de
; los tres estados: esa es la bandera de "algo esta sonando" que mira
; medio cartucho.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
ABRE_O_CIERRA_EL_CANAL:		; Toca el bit del canal en el registro 7 del PSG: con D a cero lo abre y con D a uno lo cierra
	ld a,(0e034h)		;763a   ; E034 lleva copia del registro 7
	ld e,a			;763d
	ld a,c			;763e   ; El canal viene en C como 1, 3 o 5
	cp 001h		;763f
	jr z,L_7644		;7641
	dec a			;7643
L_7644:
	rlca			;7644   ; Tres desplazamientos: el bit del canal
	rlca			;7645
	rlca			;7646
	dec d			;7647
	jr z,L_764E		;7648
	cpl			;764a
	and e			;764b
	jr L_764F		;764c
L_764E:
	or e			;764e
L_764F:
	set 1,a		;764f   ; El bit 1 se pone siempre, y si estaba el 4 se quita
	bit 4,a		;7651
	jr z,ESCRIBE_LA_MEZCLA		;7653
	res 1,a		;7655
ESCRIBE_LA_MEZCLA:		; Guarda el registro 7 en E034 y lo manda al PSG
	ld (0e034h),a		;7657
	ld e,a			;765a
	ld a,007h		;765b   ; El registro 7 del PSG es el de la mezcla
	jp 00093h		;765d   ; BIOS WRTPSG - Writes data to PSG-register
CORRE_EL_SONIDO:		; Un paso de los tres canales y, detras, E036 con el o de los tres estados
	call LOS_TRES_CANALES		;7660
	ld de,0000ch		;7663   ; Doce bytes de un canal al siguiente
	ld hl,0e012h		;7666
	ld a,(hl)			;7669
	add hl,de			;766a
	or (hl)			;766b
	add hl,de			;766c
	or (hl)			;766d
	ld (0e036h),a		;766e   ; E036: la bandera de que algo suena
	ret			;7671
LOS_TRES_CANALES:		; IX en 0xE010, C con el canal y tres vueltas de doce bytes
	ld a,(0e034h)		;7672
	call ESCRIBE_LA_MEZCLA		;7675
	ld c,001h		;7678   ; C es el canal: 1, 3 y 5
	ld ix,0e010h		;767a
	exx			;767e
	ld b,003h		;767f   ; Tres canales
	ld de,0000ch		;7681
VUELTA_DE_UN_CANAL:		; Con el estado a cero, ese canal esta callado
	exx			;7684
	ld a,(ix+002h)		;7685
	or a			;7688
	call nz,PASO_DEL_CANAL		;7689
	inc c			;768c   ; C sube de dos en dos: el canal siguiente
	inc c			;768d
	exx			;768e
	add ix,de		;768f
	djnz VUELTA_DE_UN_CANAL		;7691
	ret			;7693
PASO_DEL_CANAL:		; Abre el canal si no es de ruido y, con el bit 7 del estado, mantiene la nota en vez de leer otra
	bit 6,a		;7694   ; El bit 6 dice que ese canal es el del ruido
	ld d,001h		;7696
	call z,ABRE_O_CIERRA_EL_CANAL		;7698
	ld a,(ix+002h)		;769b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	or a			;769e
	jp m,MANTIENE_LA_NOTA		;769f   ; Con el bit 7 la nota se mantiene
	dec (ix+000h)		;76a2   ; Y mientras el contador no llegue a cero, tampoco se lee nada
	ret nz			;76a5
SIGUIENTE_ORDEN:		; Lee la orden que toca del flujo: 0xFE la repeticion, 0xFF y mas el final, y por debajo la nota
	ld l,(ix+003h)		;76a6
	ld h,(ix+004h)		;76a9
	ld a,(hl)			;76ac
	cp 0feh		;76ad   ; 0xFE: la orden de repetir
	jp z,L_761F		;76af
	jr nc,CALLA_EL_CANAL		;76b2   ; De 0xFF en adelante, se acaba
	bit 7,(ix+002h)		;76b4   ; Con el bit 7 del estado, las ordenes son las de 0x7757
	jp nz,ORDENES_LARGAS		;76b8
	and 0f0h		;76bb
	cp 020h		;76bd   ; 0x2N: N es lo que dura la nota
	jr nz,L_76C8		;76bf
	ld a,(hl)			;76c1
	and 00fh		;76c2
	ld (ix+001h),a		;76c4
	inc hl			;76c7
L_76C8:
	ld a,(hl)			;76c8
	and 0f0h		;76c9
	cp 010h		;76cb   ; 0x1N: el registro 6 del PSG, el periodo del ruido
	jr nz,NOTA_O_RUIDO		;76cd
	ld a,(hl)			;76cf
	and 01fh		;76d0
	ld e,a			;76d2
	ld a,006h		;76d3
	call 00093h		;76d5   ; BIOS WRTPSG - Writes data to PSG-register
	ld d,000h		;76d8
	call ABRE_O_CIERRA_EL_CANAL		;76da   ; Y el ruido abre su canal
	inc hl			;76dd
	ld a,(hl)			;76de
NOTA_O_RUIDO:		; El canal de ruido se salta la altura; los demas la parten en nibble alto y bajo
	bit 6,(ix+002h)		;76df
	jr z,PARTE_LA_NOTA		;76e3   ; Sin el bit 6, la nota de siempre
	ld a,c			;76e5
	cp 003h		;76e6   ; Solo el tercer canal
	ld a,(hl)			;76e8
	jr nz,PARTE_LA_NOTA		;76e9
	call APUNTA_EL_FLUJO		;76eb
	jr GUARDA_LA_DURACION		;76ee
PARTE_LA_NOTA:		; El nibble alto es el volumen y el bajo la nota; el byte de detras, la octava
	and 0f0h		;76f0
	ld b,a			;76f2
	xor (hl)			;76f3   ; Un xor deja el nibble bajo: la nota
	ld d,a			;76f4
	inc hl			;76f5
	ld e,(hl)			;76f6
	call APUNTA_EL_FLUJO		;76f7   ; Se apunta el flujo detras
	ex de,hl			;76fa   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call ESCRIBE_EL_PERIODO		;76fb
	ld a,b			;76fe
	rrca			;76ff
	rrca			;7700
	rrca			;7701
	rrca			;7702
GUARDA_LA_DURACION:		; Deja lo que dura la nota en el contador, y tres mas en la cuenta del apagado
	ld h,a			;7703   ; Lo que dura la nota
	ld a,(ix+001h)		;7704
	ld (ix+000h),a		;7707
	add a,003h		;770a   ; Tres mas: la cuenta del apagado
	ld (ix+008h),a		;770c
	jr ESCRIBE_EL_VOLUMEN		;770f
CALLA_EL_CANAL:		; Cierra el canal, borra el estado y baja el volumen a cero
	xor a			;7711
	ld (ix+009h),a		;7712   ; La altura y el desafine a cero
	ld (ix+00bh),a		;7715
	ld d,001h		;7718   ; D a uno: el canal se cierra
	call ABRE_O_CIERRA_EL_CANAL		;771a
	xor a			;771d
	ld (ix+002h),a		;771e   ; Y el estado a cero: el canal queda libre
	ld h,a			;7721
	jr ESCRIBE_EL_VOLUMEN		;7722
MANTIENE_LA_NOTA:		; Baja el contador y, con el, la cuenta del apagado: el volumen va cayendo de uno en uno
	dec (ix+000h)		;7724
	jp z,SIGUIENTE_ORDEN		;7727   ; Al llegar a cero, a por la orden siguiente
	dec (ix+008h)		;772a
	ld a,(ix+008h)		;772d
	cp (ix+000h)		;7730   ; Mientras las dos cuentas no coincidan, no se apaga
	jr nz,L_773A		;7733
	cp 003h		;7735
	jr c,L_773D		;7737
	ret			;7739
L_773A:
	dec (ix+008h)		;773a
L_773D:
	ld a,(ix+007h)		;773d   ; El volumen baja de uno en uno hasta cero
	dec a			;7740
	ret m			;7741
	ld (ix+007h),a		;7742
	ld h,a			;7745
ESCRIBE_EL_VOLUMEN:		; Los registros 8, 9 y 10 del PSG, uno por canal
	ld a,(ix+002h)		;7746
	cp 094h		;7749   ; El efecto 0x94 suena dos puntos mas fuerte
	jr nz,L_774F		;774b
	inc h			;774d
	inc h			;774e
L_774F:
	ld a,c			;774f
	rrca			;7750
	add a,088h		;7751   ; C partido por dos y mas 8: los registros 8, 9 y 10
	ld e,h			;7753
	jp 00093h		;7754   ; BIOS WRTPSG - Writes data to PSG-register
ORDENES_LARGAS:		; Las ordenes del bit 7: 0xDN el desafine, 0xFN el volumen de fondo, 0xEN la octava o el vibrato
	ld a,(hl)			;7757
	and 0f0h		;7758
	cp 0d0h		;775a   ; 0xDN: lo que se le suma a la altura
	ld a,(hl)			;775c
	jr nz,L_7766		;775d
	and 00fh		;775f
	ld (ix+00ah),a		;7761
	inc hl			;7764
	ld a,(hl)			;7765
L_7766:
	cp 0f0h		;7766   ; 0xFN: el volumen de fondo
	jr c,L_7771		;7768
	and 00fh		;776a
	ld (ix+006h),a		;776c
	inc hl			;776f
	ld a,(hl)			;7770
L_7771:
	cp 0e0h		;7771   ; 0xEN: la octava, y con el bit 3 el desafine
	jr c,ALTURA_DE_LA_NOTA		;7773
	and 00fh		;7775   ; El nibble bajo de la orden
	bit 3,a		;7777   ; Con el bit 3, lo que llega es el desafine
	jr z,L_7781		;7779
	ld (ix+00bh),a		;777b
	inc hl			;777e
	jr ORDENES_LARGAS		;777f
L_7781:
	ld (ix+005h),a		;7781   ; Y si no, la octava
	inc hl			;7784
	ld a,(hl)			;7785
ALTURA_DE_LA_NOTA:		; La nota por el desafine, sumandolo tantas veces como diga el nibble bajo
	and 00fh		;7786
	ld b,a			;7788
	ld a,(ix+00ah)		;7789   ; El desafine del canal
	jr z,ELIGE_EL_VOLUMEN		;778c
L_778E:
	add a,(ix+00ah)		;778e   ; Sumado tantas veces como diga el nibble
	djnz L_778E		;7791
ELIGE_EL_VOLUMEN:		; Guarda la nota, avanza el flujo y saca el volumen: con 0xC0 el de fondo o el del contador
	ld (ix+001h),a		;7793
	ld a,(hl)			;7796
	call APUNTA_EL_FLUJO		;7797
	cp 0c0h		;779a   ; 0xC0: la nota sin volumen propio
	jr nz,L_77BA		;779c
	ld a,(ix+002h)		;779e
	cp 086h		;77a1   ; El efecto 0x86 sube su propio contador de 0xE035
	jr nz,L_77B6		;77a3
	ld a,(0e035h)		;77a5   ; E035, el contador del efecto 0x86
	or a			;77a8
	jr z,L_77AF		;77a9
	cp 00fh		;77ab   ; Topado en 0x0F
	jr z,L_77B3		;77ad
L_77AF:
	inc a			;77af
	ld (0e035h),a		;77b0
L_77B3:
	ld (ix+001h),a		;77b3   ; Y ese es el numero de la nota
L_77B6:
	xor a			;77b6   ; Sin volumen propio: se coge el de fondo
	ld b,a			;77b7
	jr PERIODO_DE_LA_NOTA		;77b8
L_77BA:
	and 0f0h		;77ba   ; El nibble alto es el volumen, y el 0x0C deja el de fondo
	rrca			;77bc
	rrca			;77bd
	rrca			;77be
	rrca			;77bf
	ld b,a			;77c0
	sub 00ch		;77c1
	jr z,PERIODO_DE_LA_NOTA		;77c3
	ld a,(ix+006h)		;77c5

; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
; LAS DOCE NOTAS. La tabla de 0x77FC son los periodos del PSG de UNA
; octava entera: 0x6A, 0x64, 0x5F, 0x59, 0x54, 0x50, 0x4B, 0x47, 0x43,
; 0x3F, 0x3C y 0x38. Con el reloj del PSG -111.861 Hz partido por el
; periodo- el 0x6A da 1.055 Hz y el 0x38 da 1.998, que son el do y el
; si de la misma octava; y las once razones de en medio caen en el
; semitono. Las demas octavas no se guardan: se sacan doblando el
; periodo en 0x77DF, que es exactamente bajar una octava.
; ----------------------------------------------------------------------
; ----------------------------------------------------------------------
PERIODO_DE_LA_NOTA:		; Del indice sale el periodo de 0x77FC, se baja tantas octavas como diga la octava y se escribe en el PSG
	ld (ix+007h),a		;77c8
	call GUARDA_LA_DURACION		;77cb
	ld a,b			;77ce   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,077fch		;77cf   ; La tabla de las doce notas
	call HL_MAS_A		;77d2
	ld l,(hl)			;77d5
	ld h,000h		;77d6
	ld a,(ix+005h)		;77d8   ; La octava del canal
	or a			;77db
	jr z,ESCRIBE_EL_PERIODO		;77dc
	ld b,a			;77de
BAJA_UNA_OCTAVA:		; Doblar el periodo es bajar una octava
	add hl,hl			;77df
L_77E0:
	djnz BAJA_UNA_OCTAVA		;77e0
	ld a,(ix+00bh)		;77e2   ; Y el desafine suma uno al periodo
	or a			;77e5
	jr z,ESCRIBE_EL_PERIODO		;77e6
	inc hl			;77e8
ESCRIBE_EL_PERIODO:		; Los dos registros del canal: primero el alto y luego el bajo
	ld a,c			;77e9
	ld e,h			;77ea
	call 00093h		;77eb   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,c			;77ee
	dec a			;77ef
	ld e,l			;77f0
	jp 00093h		;77f1   ; BIOS WRTPSG - Writes data to PSG-register
APUNTA_EL_FLUJO:		; Guarda en el canal por donde va leyendo
	inc hl			;77f4
	ld (ix+003h),l		;77f5
	ld (ix+004h),h		;77f8
	ret			;77fb

; ----------------------------------------------------------------------
; DATOS las_doce_notas: Los periodos del PSG de las doce notas de una octava,
;   de do a si; las otras octavas salen doblando en 0x77DF
;   0x77fc..0x7808  (12 bytes)
DATA_las_doce_notas:
	defb 06ah,064h,05fh,059h,054h,050h,04bh,047h,043h,03fh,03ch,038h	; 77fc  jd_YTPKGC?<8

; ======================================================================
; CODIGO 0x7808..0x7876  (110 bytes)
; ======================================================================


SUENA_SI_SE_PUEDE:		; Solo con el bit 6 de E002 puesto; si no, no suena nada
	ld hl,0e002h		;7808
	bit 6,(hl)		;780b
	ret z			;780d
ARRANCA_EL_EFECTO:		; Reparte el efecto de A por los canales que le toquen, con las interrupciones cerradas
	di			;780e   ; Con las interrupciones cerradas
	push hl			;780f
	push de			;7810
	push bc			;7811
	push af			;7812
	cp 001h		;7813   ; El efecto 1 arranca ademas el 0x43 y el 0x42
	jr nz,L_7821		;7815
	call REPARTE_EL_EFECTO		;7817
	ld a,043h		;781a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | El efecto 1 arrastra el 0x43 y el 0x42
	call REPARTE_EL_EFECTO		;781c
	ld a,042h		;781f
L_7821:
	call REPARTE_EL_EFECTO		;7821
	pop af			;7824   ; Se recupera todo y se vuelve a abrir
	pop bc			;7825
	pop de			;7826
	pop hl			;7827
	ei			;7828
	ret			;7829
REPARTE_EL_EFECTO:		; Segun el numero, el efecto ocupa uno, dos o tres canales, y no pisa a otro de mas peso
	ld c,a			;782a
	ld b,002h		;782b   ; Dos canales por defecto
	ld hl,0e012h		;782d
	and 03fh		;7830
	cp 00ah		;7832   ; Por debajo del 0x0A va a un solo canal
	jr c,L_783D		;7834
	cp 016h		;7836   ; Del 0x16 en adelante, a los tres
	jr c,SOLO_SI_PESA_MAS		;7838
	inc b			;783a
	jr SOLO_SI_PESA_MAS		;783b
L_783D:
	dec b			;783d   ; Un canal: el 0, el 1 o el 2 segun el numero
	cp 002h		;783e
	jr c,L_7857		;7840
	ld hl,0e01eh		;7842
	jr z,L_7857		;7845
	ld hl,0e02ah		;7847
	cp 003h		;784a
	jr z,L_7857		;784c
SOLO_SI_PESA_MAS:		; Los seis bits bajos son el peso: si el que suena pesa mas, el nuevo no entra
	ld a,(hl)			;784e
	and 03fh		;784f   ; Los seis bits bajos del que ya suena
	ld e,a			;7851
	ld a,c			;7852
	and 03fh		;7853
	cp e			;7855   ; Si ese pesa mas, el nuevo no entra
	ret c			;7856
L_7857:
	add a,a			;7857
	ld de,07874h		;7858
	call DE_MAS_A		;785b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	dec hl			;785e   ; Dos atras: el primer byte del canal
	dec hl			;785f
MONTA_UN_CANAL:		; Los cinco bytes de arranque de un canal
	ld (hl),001h		;7860   ; El contador y la duracion a uno: la primera nota entra ya
	inc hl			;7862
	ld (hl),001h		;7863
	inc hl			;7865
	ld (hl),c			;7866   ; El numero del efecto se queda de estado
	inc hl			;7867
	ld a,(de)			;7868   ; Y detras, el puntero del flujo
	ld (hl),a			;7869
	inc hl			;786a
	inc de			;786b
	ld a,(de)			;786c
	ld (hl),a			;786d
	ld a,008h		;786e   ; Ocho mas: el primer byte del canal siguiente
	add a,l			;7870
	ld l,a			;7871
	inc de			;7872
	djnz MONTA_UN_CANAL		;7873
	ret			;7875

; ----------------------------------------------------------------------
; DATOS punteros_de_tiras: Cuarenta y ocho punteros a las tiras de musica
;   (DATA_tira_00 en adelante), las que monta MONTA_UN_CANAL
;   0x7876..0x78d6  (96 bytes)
DATA_punteros_de_tiras:
	defb 0d6h,078h,005h,079h,0f9h,078h,00ah,079h,014h,079h,04fh,079h,026h,079h,056h,079h	; 7876  .x.y.x.y.yOy&yVy
	defb 02ah,07ah,06ah,079h,0b4h,079h,08eh,07ah,095h,07ah,03eh,07ah,064h,07ah,0feh,079h	; 7886  *zjy.y.z.z>zdz.y
	defb 010h,07ah,0b4h,07ah,0c5h,07ah,076h,07ah,082h,07ah,09ch,07ah,0a4h,07ah,0ach,07ah	; 7896  .z.z.zvz.z.z.z.z
	defb 0d6h,07ah,0dbh,07ah,0e0h,07ah,0e5h,07ah,0ffh,07ah,016h,07bh,034h,07bh,035h,07bh	; 78a6  .z.z.z.z.z.{4{5{
	defb 04dh,07bh,065h,07bh,066h,07bh,080h,07bh,0a1h,07bh,0a2h,07bh,0b7h,07bh,0c9h,07bh	; 78b6  M{e{f{.{.{.{.{.{
	defb 0dch,07bh,0e6h,07bh,0f4h,07bh,0f5h,07bh,058h,07ch,025h,079h,025h,079h,025h,079h	; 78c6  .{.{.{.{X|%y%y%y

; ----------------------------------------------------------------------
; DATOS tira_00: Tira de eventos de 35 bytes: la entrada 0 de la tabla de
;   0x78AC del cartucho
;   0x78d6..0x78f9  (35 bytes)
DATA_tira_00:
	defb 024h,000h,000h,026h,090h,021h,090h,020h,090h,021h,090h,020h,02fh,000h,000h,000h	; 78d6  $..&.!. .!. /...
	defb 000h,026h,080h,021h,080h,020h,080h,021h,080h,020h,02fh,000h,000h,000h,000h,000h	; 78e6  .&.!. .!. /.....
	defb 000h,0feh,002h	; 78f6

; ----------------------------------------------------------------------
; DATOS tira_01: Tira de eventos de 12 bytes: la entrada 2 de la tabla de
;   0x78AC del cartucho
;   0x78f9..0x7905  (12 bytes)
DATA_tira_01:
	defb 023h,014h,091h,070h,000h,000h,091h,098h,000h,000h,0feh,013h	; 78f9  #..p........

; ----------------------------------------------------------------------
; DATOS tira_02: Tira de eventos de 5 bytes: la entrada 1 de la tabla de
;   0x78AC del cartucho
;   0x7905..0x790a  (5 bytes)
DATA_tira_02:
	defb 02fh,014h,00bh,0feh,00fh	; 7905

; ----------------------------------------------------------------------
; DATOS tira_03: Tira de eventos de 10 bytes: la entrada 3 de la tabla de
;   0x78AC del cartucho
;   0x790a..0x7914  (10 bytes)
DATA_tira_03:
	defb 021h,080h,090h,0c1h,000h,023h,000h,000h,0feh,0ffh	; 790a  !....#....

; ----------------------------------------------------------------------
; DATOS tira_04: Tira de eventos de 17 bytes: la entrada 4 de la tabla de
;   0x78AC del cartucho
;   0x7914..0x7925  (17 bytes)
DATA_tira_04:
	defb 022h,0c0h,090h,0c0h,0a8h,0a0h,098h,0b0h,090h,0a0h,080h,0a0h,078h,080h,070h,080h	; 7914  "...........x.p.
	defb 06dh	; 7924

; ----------------------------------------------------------------------
; DATOS tira_05: Tira de eventos de 1 bytes: la entrada 45, 46, 47 de la tabla
;   de 0x78AC del cartucho
;   0x7925..0x7926  (1 bytes)
DATA_tira_05:
	defb 0ffh	; 7925

; ----------------------------------------------------------------------
; DATOS tira_06: Tira de eventos de 41 bytes: la entrada 6 de la tabla de
;   0x78AC del cartucho
;   0x7926..0x794f  (41 bytes)
DATA_tira_06:
	defb 023h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h,0a0h,023h,0d0h,08fh,0d0h,0a0h,0d0h,08fh	; 7926  #........#......
	defb 0d0h,0a0h,023h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h,0a0h,023h,0d0h,08fh,0d0h,0a0h	; 7936  ..#........#....
	defb 0d0h,08fh,0d0h,0a0h,02fh,000h,000h,0feh,005h	; 7946  ..../....

; ----------------------------------------------------------------------
; DATOS tira_07: Tira de eventos de 7 bytes: la entrada 5 de la tabla de
;   0x78AC del cartucho
;   0x794f..0x7956  (7 bytes)
DATA_tira_07:
	defb 0d1h,0fdh,0e2h,090h,0c0h,0feh,0ffh	; 794f

; ----------------------------------------------------------------------
; DATOS tira_08: Tira de eventos de 20 bytes: la entrada 7 de la tabla de
;   0x78AC del cartucho
;   0x7956..0x796a  (20 bytes)
DATA_tira_08:
	defb 021h,0e1h,028h,0e1h,058h,0c1h,088h,0c1h,0a8h,0a1h,0cdh,0b1h,0fdh,082h,01dh,082h	; 7956  !.(.X...........
	defb 038h,072h,048h,0ffh	; 7966

; ----------------------------------------------------------------------
; DATOS tira_09: Tira de eventos de 74 bytes: la entrada 9 de la tabla de
;   0x78AC del cartucho
;   0x796a..0x79b4  (74 bytes)
DATA_tira_09:
	defb 021h,0b1h,020h,0b1h,000h,0b1h,010h,0b0h,0f0h,0b1h,000h,0b0h,0e0h,0a0h,0f0h,0a0h	; 796a  !. .............
	defb 0d0h,0a0h,0e0h,0a0h,0c0h,0a0h,0d0h,0a0h,0b0h,090h,0c0h,090h,0a0h,090h,0b0h,090h	; 797a  ................
	defb 090h,090h,0a0h,090h,080h,080h,090h,080h,070h,080h,080h,080h,060h,080h,070h,080h	; 798a  ........p...`.p.
	defb 050h,070h,080h,070h,060h,070h,070h,070h,050h,070h,060h,070h,040h,060h,050h,050h	; 799a  Pp.p`pppPp`p@`PP
	defb 030h,060h,040h,060h,020h,060h,030h,060h,010h,0ffh	; 79aa  0`@` `0`..

; ----------------------------------------------------------------------
; DATOS tira_0A: Tira de eventos de 74 bytes: la entrada 10 de la tabla de
;   0x78AC del cartucho
;   0x79b4..0x79fe  (74 bytes)
DATA_tira_0A:
	defb 021h,0b0h,0c0h,0b0h,0a0h,0b0h,0b0h,0b0h,090h,0b0h,0a0h,0b0h,080h,0a0h,090h,0a0h	; 79b4  !...............
	defb 070h,0a0h,080h,0a0h,060h,0a0h,070h,0a0h,050h,090h,080h,090h,060h,090h,070h,090h	; 79c4  p...`.p.P...`.p.
	defb 050h,090h,060h,090h,040h,080h,050h,080h,030h,080h,040h,080h,020h,080h,030h,080h	; 79d4  P.`.@.P.0.@. .0.
	defb 010h,070h,080h,070h,060h,070h,070h,070h,050h,060h,060h,060h,040h,060h,050h,060h	; 79e4  .p.p`pppP```@`P`
	defb 030h,060h,040h,060h,020h,060h,030h,060h,010h,0ffh	; 79f4  0`@` `0`..

; ----------------------------------------------------------------------
; DATOS tira_0B: Tira de eventos de 18 bytes: la entrada 15 de la tabla de
;   0x78AC del cartucho
;   0x79fe..0x7a10  (18 bytes)
DATA_tira_0B:
	defb 022h,0f1h,040h,0d2h,020h,000h,000h,0b1h,0e0h,092h,0c0h,071h,0a0h,062h,0e0h,041h	; 79fe  ".@. ......q.b.A
	defb 0c0h,0ffh	; 7a0e

; ----------------------------------------------------------------------
; DATOS tira_0C: Tira de eventos de 26 bytes: la entrada 16 de la tabla de
;   0x78AC del cartucho
;   0x7a10..0x7a2a  (26 bytes)
DATA_tira_0C:
	defb 021h,010h,000h,023h,00fh,011h,00eh,012h,00dh,013h,00ch,014h,00bh,015h,00ah,016h	; 7a10  !..#............
	defb 009h,017h,008h,018h,007h,019h,006h,01ah,005h,0ffh	; 7a20  ..........

; ----------------------------------------------------------------------
; DATOS tira_0D: Tira de eventos de 20 bytes: la entrada 8 de la tabla de
;   0x78AC del cartucho
;   0x7a2a..0x7a3e  (20 bytes)
DATA_tira_0D:
	defb 021h,0d0h,0a0h,0b0h,0a0h,0a0h,0a0h,024h,000h,000h,021h,0a0h,0a0h,080h,0a0h,060h	; 7a2a  !......$..!....`
	defb 0a0h,040h,0a0h,0ffh	; 7a3a

; ----------------------------------------------------------------------
; DATOS tira_0E: Tira de eventos de 38 bytes: la entrada 13 de la tabla de
;   0x78AC del cartucho
;   0x7a3e..0x7a64  (38 bytes)
DATA_tira_0E:
	defb 021h,0f1h,050h,0f2h,040h,0f1h,000h,0e2h,010h,0e1h,0a0h,0d2h,040h,0d1h,050h,0c1h	; 7a3e  !.P.@.......@.P.
	defb 0d0h,0b1h,080h,0b1h,0c0h,0a2h,020h,0a1h,010h,091h,0d0h,091h,020h,081h,0a0h,061h	; 7a4e  ...... ..... ..a
	defb 0c0h,051h,0a0h,051h,0f0h,0ffh	; 7a5e

; ----------------------------------------------------------------------
; DATOS tira_0F: Tira de eventos de 18 bytes: la entrada 14 de la tabla de
;   0x78AC del cartucho
;   0x7a64..0x7a76  (18 bytes)
DATA_tira_0F:
	defb 023h,01fh,00ch,00bh,00ah,009h,008h,01dh,008h,01ch,007h,01bh,007h,01ah,006h,019h	; 7a64  #...............
	defb 006h,0ffh	; 7a74

; ----------------------------------------------------------------------
; DATOS tira_10: Tira de eventos de 12 bytes: la entrada 19 de la tabla de
;   0x78AC del cartucho
;   0x7a76..0x7a82  (12 bytes)
DATA_tira_10:
	defb 0d2h,0fdh,0e4h,0b0h,0fbh,0b0h,0fah,0b0h,0d6h,0fch,0b1h,0ffh	; 7a76  ............

; ----------------------------------------------------------------------
; DATOS tira_11: Tira de eventos de 12 bytes: la entrada 20 de la tabla de
;   0x78AC del cartucho
;   0x7a82..0x7a8e  (12 bytes)
DATA_tira_11:
	defb 0d2h,0fch,0e1h,0b0h,0fbh,0b0h,0f9h,0b0h,0d8h,0f9h,0b0h,0ffh	; 7a82  ............

; ----------------------------------------------------------------------
; DATOS tira_12: Tira de eventos de 7 bytes: la entrada 11 de la tabla de
;   0x78AC del cartucho
;   0x7a8e..0x7a95  (7 bytes)
DATA_tira_12:
	defb 0d1h,0fah,0e2h,001h,0c2h,041h,0ffh	; 7a8e

; ----------------------------------------------------------------------
; DATOS tira_13: Tira de eventos de 7 bytes: la entrada 12 de la tabla de
;   0x78AC del cartucho
;   0x7a95..0x7a9c  (7 bytes)
DATA_tira_13:
	defb 0d1h,0fch,0e1h,001h,0c2h,041h,0ffh	; 7a95

; ----------------------------------------------------------------------
; DATOS tira_14: Tira de eventos de 8 bytes: la entrada 21 de la tabla de
;   0x78AC del cartucho
;   0x7a9c..0x7aa4  (8 bytes)
DATA_tira_14:
	defb 0d6h,0fch,0e2h,000h,040h,070h,0feh,002h	; 7a9c  ....@p..

; ----------------------------------------------------------------------
; DATOS tira_15: Tira de eventos de 8 bytes: la entrada 22 de la tabla de
;   0x78AC del cartucho
;   0x7aa4..0x7aac  (8 bytes)
DATA_tira_15:
	defb 0d6h,0fch,0e1h,040h,070h,0e0h,000h,0ffh	; 7aa4  ...@p...

; ----------------------------------------------------------------------
; DATOS tira_16: Tira de eventos de 8 bytes: la entrada 23 de la tabla de
;   0x78AC del cartucho
;   0x7aac..0x7ab4  (8 bytes)
DATA_tira_16:
	defb 0d6h,0fch,0e2h,070h,0e1h,000h,040h,0ffh	; 7aac  ...p..@.

; ----------------------------------------------------------------------
; DATOS tira_17: Tira de eventos de 17 bytes: la entrada 17 de la tabla de
;   0x78AC del cartucho
;   0x7ab4..0x7ac5  (17 bytes)
DATA_tira_17:
	defb 0d5h,0fdh,0e1h,000h,0fch,000h,0fah,000h,0f8h,000h,0d2h,0c0h,0f7h,000h,0f6h,000h	; 7ab4  ................
	defb 0ffh	; 7ac4

; ----------------------------------------------------------------------
; DATOS tira_18: Tira de eventos de 17 bytes: la entrada 18 de la tabla de
;   0x78AC del cartucho
;   0x7ac5..0x7ad6  (17 bytes)
DATA_tira_18:
	defb 0d5h,0fdh,0e1h,070h,0fch,070h,0fah,070h,0f8h,070h,0d2h,0c0h,0f7h,070h,0f6h,000h	; 7ac5  ...p.p.p.p...p..
	defb 0ffh	; 7ad5

; ----------------------------------------------------------------------
; DATOS tira_19: Tira de eventos de 5 bytes: la entrada 24 de la tabla de
;   0x78AC del cartucho
;   0x7ad6..0x7adb  (5 bytes)
DATA_tira_19:
	defb 0d8h,0fch,0e1h,095h,0ffh	; 7ad6

; ----------------------------------------------------------------------
; DATOS tira_1A: Tira de eventos de 5 bytes: la entrada 25 de la tabla de
;   0x78AC del cartucho
;   0x7adb..0x7ae0  (5 bytes)
DATA_tira_1A:
	defb 0d8h,0fch,0e0h,055h,0ffh	; 7adb

; ----------------------------------------------------------------------
; DATOS tira_1B: Tira de eventos de 5 bytes: la entrada 26 de la tabla de
;   0x78AC del cartucho
;   0x7ae0..0x7ae5  (5 bytes)
DATA_tira_1B:
	defb 0d8h,0fch,0e0h,095h,0ffh	; 7ae0

; ----------------------------------------------------------------------
; DATOS tira_1C: Tira de eventos de 26 bytes: la entrada 27 de la tabla de
;   0x78AC del cartucho
;   0x7ae5..0x7aff  (26 bytes)
DATA_tira_1C:
	defb 0d6h,0fch,0e2h,0b5h,0b0h,0b0h,0b1h,091h,0d8h,090h,090h,0e1h,020h,0d6h,0e2h,0b5h	; 7ae5  ............ ...
	defb 0b0h,0e1h,010h,023h,041h,010h,040h,06bh,0c4h,0ffh	; 7af5  ...#A.@k..

; ----------------------------------------------------------------------
; DATOS tira_1D: Tira de eventos de 23 bytes: la entrada 28 de la tabla de
;   0x78AC del cartucho
;   0x7aff..0x7b16  (23 bytes)
DATA_tira_1D:
	defb 0d6h,0fch,0e2h,085h,080h,080h,081h,061h,0d8h,060h,060h,0b0h,0d6h,085h,080h,090h	; 7aff  .......a.``.....
	defb 0b3h,091h,090h,090h,0e1h,03bh,0ffh	; 7b0f

; ----------------------------------------------------------------------
; DATOS tira_1E: Tira de eventos de 30 bytes: la entrada 29 de la tabla de
;   0x78AC del cartucho
;   0x7b16..0x7b34  (30 bytes)
DATA_tira_1E:
	defb 0d6h,0fch,0e3h,041h,040h,040h,045h,041h,0d8h,040h,040h,040h,0d6h,041h,040h,040h	; 7b16  ...A@@EA.@@@.A@@
	defb 045h,0fbh,0b0h,0e2h,010h,020h,010h,0e3h,090h,0e2h,010h,0e3h,0bbh,0ffh	; 7b26  E.... ........

; ----------------------------------------------------------------------
; DATOS tira_1F: Tira de eventos de 1 bytes: la entrada 30 de la tabla de
;   0x78AC del cartucho
;   0x7b34..0x7b35  (1 bytes)
DATA_tira_1F:
	defb 0e8h	; 7b34

; ----------------------------------------------------------------------
; DATOS tira_20: Tira de eventos de 24 bytes: la entrada 31 de la tabla de
;   0x78AC del cartucho
;   0x7b35..0x7b4d  (24 bytes)
DATA_tira_20:
	defb 0d7h,0fch,0e2h,020h,020h,020h,072h,0e1h,000h,0e2h,0b0h,090h,0b1h,070h,0a0h,0a0h	; 7b35  ...   r......p..
	defb 0a0h,0e1h,032h,070h,050h,030h,028h,0ffh	; 7b45  ..2pP0(.

; ----------------------------------------------------------------------
; DATOS tira_21: Tira de eventos de 24 bytes: la entrada 32 de la tabla de
;   0x78AC del cartucho
;   0x7b4d..0x7b65  (24 bytes)
DATA_tira_21:
	defb 0d7h,0fch,0e3h,070h,070h,070h,072h,0e2h,000h,000h,000h,0e3h,071h,070h,0e2h,030h	; 7b4d  ...pppr.....qp.0
	defb 030h,030h,032h,030h,030h,050h,078h,0ffh	; 7b5d  00200Px.

; ----------------------------------------------------------------------
; DATOS tira_22: Tira de eventos de 1 bytes: la entrada 33 de la tabla de
;   0x78AC del cartucho
;   0x7b65..0x7b66  (1 bytes)
DATA_tira_22:
	defb 0e8h	; 7b65

; ----------------------------------------------------------------------
; DATOS tira_23: Tira de eventos de 26 bytes: la entrada 34 de la tabla de
;   0x78AC del cartucho
;   0x7b66..0x7b80  (26 bytes)
DATA_tira_23:
	defb 0d6h,0fch,0e2h,040h,070h,040h,070h,050h,091h,050h,070h,0b0h,070h,0b0h,090h,0e1h	; 7b66  ...@p@pP.Pp.p...
	defb 001h,0e2h,090h,0e1h,010h,020h,071h,007h,0c8h,0ffh	; 7b76  ..... q...

; ----------------------------------------------------------------------
; DATOS tira_24: Tira de eventos de 33 bytes: la entrada 35 de la tabla de
;   0x78AC del cartucho
;   0x7b80..0x7ba1  (33 bytes)
DATA_tira_24:
	defb 0d6h,0fch,0e3h,000h,070h,0b0h,070h,020h,090h,0e2h,000h,0e3h,090h,000h,000h,0e2h	; 7b80  ....p.p ........
	defb 020h,0e3h,0b0h,050h,0e2h,000h,040h,000h,0e3h,070h,0e2h,020h,050h,020h,007h,0c8h	; 7b90   ..P..@..p. P ..
	defb 0ffh	; 7ba0

; ----------------------------------------------------------------------
; DATOS tira_25: Tira de eventos de 1 bytes: la entrada 36 de la tabla de
;   0x78AC del cartucho
;   0x7ba1..0x7ba2  (1 bytes)
DATA_tira_25:
	defb 0e8h	; 7ba1

; ----------------------------------------------------------------------
; DATOS tira_26: Tira de eventos de 21 bytes: la entrada 37 de la tabla de
;   0x78AC del cartucho
;   0x7ba2..0x7bb7  (21 bytes)
DATA_tira_26:
	defb 0d6h,0fch,0e1h,005h,0e2h,070h,0e1h,000h,0e2h,0a1h,071h,0d8h,090h,070h,050h,0d6h	; 7ba2  .....p....q..pP.
	defb 072h,0e1h,020h,027h,0ffh	; 7bb2

; ----------------------------------------------------------------------
; DATOS tira_27: Tira de eventos de 18 bytes: la entrada 38 de la tabla de
;   0x78AC del cartucho
;   0x7bb7..0x7bc9  (18 bytes)
DATA_tira_27:
	defb 0d6h,0fch,0e2h,045h,040h,040h,0e3h,031h,031h,0d8h,050h,070h,090h,0d6h,072h,0b0h	; 7bb7  ...E@@.11.Pp..r.
	defb 0b7h,0ffh	; 7bc7

; ----------------------------------------------------------------------
; DATOS tira_28: Tira de eventos de 19 bytes: la entrada 39 de la tabla de
;   0x78AC del cartucho
;   0x7bc9..0x7bdc  (19 bytes)
DATA_tira_28:
	defb 0d8h,0fch,0e2h,0a0h,070h,030h,0e1h,010h,0e2h,0a0h,060h,0e1h,000h,0e2h,090h,050h	; 7bc9  ....p0....`....P
	defb 0d6h,0abh,0ffh	; 7bd9

; ----------------------------------------------------------------------
; DATOS tira_29: Tira de eventos de 10 bytes: la entrada 40 de la tabla de
;   0x78AC del cartucho
;   0x7bdc..0x7be6  (10 bytes)
DATA_tira_29:
	defb 0d6h,0fbh,0e3h,0a3h,0e2h,013h,003h,0d6h,07bh,0ffh	; 7bdc  ........{.

; ----------------------------------------------------------------------
; DATOS tira_2A: Tira de eventos de 14 bytes: la entrada 41 de la tabla de
;   0x78AC del cartucho
;   0x7be6..0x7bf4  (14 bytes)
DATA_tira_2A:
	defb 0d6h,0fch,0e3h,033h,063h,053h,0d6h,0fdh,032h,0e4h,0a0h,0e3h,037h,0ffh	; 7be6  ...3cS..2...7.

; ----------------------------------------------------------------------
; DATOS tira_2B: Tira de eventos de 1 bytes: la entrada 42 de la tabla de
;   0x78AC del cartucho
;   0x7bf4..0x7bf5  (1 bytes)
DATA_tira_2B:
	defb 0e8h	; 7bf4

; ----------------------------------------------------------------------
; DATOS tira_2C: Tira de eventos de 99 bytes: la entrada 43 de la tabla de
;   0x78AC del cartucho
;   0x7bf5..0x7c58  (99 bytes)
DATA_tira_2C:
	defb 0d8h,0fch,0c7h,0e2h,090h,090h,090h,0d6h,0e1h,022h,0e2h,090h,0e1h,032h,030h,073h	; 7bf5  ........."...20s
	defb 062h,060h,0d8h,090h,060h,020h,0d6h,092h,060h,09bh,0c3h,0d8h,0e3h,090h,0e2h,020h	; 7c05  b`..` ..`......
	defb 070h,0d6h,062h,098h,0d8h,0e3h,090h,0e2h,020h,070h,0d6h,062h,097h,060h,0d8h,090h	; 7c15  p.b..... p.b.`..
	defb 070h,060h,0d6h,02bh,0d8h,0e1h,090h,070h,060h,0d6h,027h,047h,0d8h,060h,060h,060h	; 7c25  p`.+...p`.'G.```
	defb 0c0h,040h,060h,071h,061h,020h,0e2h,0b0h,0e2h,060h,060h,060h,0c0h,040h,060h,0d6h	; 7c35  .@`qa ...```.@`.
	defb 072h,060h,092h,070h,0d8h,060h,060h,060h,090h,060h,020h,071h,0a1h,0e1h,021h,0d6h	; 7c45  r`.p.```.` q..!.
	defb 06bh,0c7h,0ffh	; 7c55

; ----------------------------------------------------------------------
; DATOS tira_2D: Tira de eventos de 76 bytes: la entrada 44 de la tabla de
;   0x78AC del cartucho
;   0x7c58..0x7ca4  (76 bytes)
DATA_tira_2D:
	defb 0d8h,0fch,0c7h,0e3h,093h,080h,090h,0a3h,090h,0a0h,0b3h,0e2h,000h,0e3h,0b0h,0abh	; 7c58  ................
	defb 0c5h,0fdh,022h,022h,020h,020h,020h,022h,002h,002h,000h,000h,000h,002h,093h,070h	; 7c68  ..""   ".......p
	defb 060h,0e4h,0b0h,0b0h,0b0h,0b2h,0e3h,022h,070h,060h,070h,0e2h,023h,000h,0e3h,0a0h	; 7c78  `......"p`p.#...
	defb 0fbh,092h,092h,0e2h,002h,002h,0e3h,0b2h,0b2h,0a2h,0a2h,0fdh,022h,020h,020h,020h	; 7c88  ............"
	defb 001h,001h,001h,0d6h,0e2h,091h,0e1h,000h,0e2h,0b0h,097h,0ffh	; 7c98  ............

; ----------------------------------------------------------------------
; DATOS punteros_de_poses: Quince punteros a las poses del atleta
;   (DATA_pose_00 a DATA_pose_14)
;   0x7ca4..0x7cc2  (30 bytes)
DATA_punteros_de_poses:
	defb 0c2h,07ch,0ebh,07ch,018h,07dh,049h,07dh,072h,07dh,09fh,07dh,0d8h,07dh,011h,07eh	; 7ca4  .|.|.}I}r}.}.}.~
	defb 04ah,07eh,083h,07eh,0bch,07eh,0f5h,07eh,022h,07fh,04fh,07fh,080h,07fh	; 7cb4  J~.~.~.~".O...

; ----------------------------------------------------------------------
; DATOS pose_00: Pose de la barra en el paso 0x12: un byte de cuenta -0x28, o
;   sea 10 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7cc2..0x7ceb  (41 bytes)
DATA_pose_00:
	defb 028h,071h,05bh,000h,001h,05dh,063h,00ch,00bh,05dh,063h,008h,001h,066h,065h,010h	; 7cc2  (q[..]c..]c..fe.
	defb 005h,061h,060h,06ch,00bh,071h,06ah,074h,00bh,071h,06bh,004h,001h,07eh,060h,038h	; 7cd2  .a`l.qjt.qk..~`8
	defb 00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7ce2  ..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_01: Pose de la barra en el paso 0x13: un byte de cuenta -0x2C, o
;   sea 11 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7ceb..0x7d18  (45 bytes)
DATA_pose_01:
	defb 02ch,070h,05bh,000h,001h,05ch,062h,00ch,00bh,05ch,062h,008h,001h,066h,064h,010h	; 7ceb  ,p[..\b..\b..fd.
	defb 005h,061h,05fh,06ch,00bh,071h,06ch,07ch,00bh,06fh,06bh,004h,001h,078h,060h,034h	; 7cfb  .a_l.ql|.ok..x`4
	defb 00bh,07eh,060h,038h,00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7d0b  .~`8..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_02: Pose de la barra en el paso 0x14: un byte de cuenta -0x30, o
;   sea 12 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7d18..0x7d49  (49 bytes)
DATA_pose_02:
	defb 030h,06ch,05eh,000h,001h,05ah,060h,00ch,00bh,05ah,060h,008h,001h,066h,064h,010h	; 7d18  0l^..Z`..Z`..fd.
	defb 005h,061h,05fh,06ch,00bh,072h,06eh,084h,00bh,06ch,06eh,004h,001h,078h,060h,034h	; 7d28  .a_l.rn..ln..x`4
	defb 00bh,072h,060h,02ch,005h,07eh,060h,038h,00bh,08eh,060h,03ch,005h,08eh,068h,03ch	; 7d38  .r`,.~`8..`<..h<
	defb 005h	; 7d48

; ----------------------------------------------------------------------
; DATOS pose_03: Pose de la barra en el paso 0x15: un byte de cuenta -0x28, o
;   sea 10 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7d49..0x7d72  (41 bytes)
DATA_pose_03:
	defb 028h,068h,05fh,000h,001h,05ah,060h,00ch,00bh,05ah,060h,008h,001h,06eh,06fh,08ch	; 7d49  (h_..Z`..Z`..no.
	defb 00bh,068h,06fh,004h,001h,078h,060h,034h,00bh,072h,060h,02ch,005h,07eh,060h,038h	; 7d59  .ho..x`4.r`,.~`8
	defb 00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7d69  ..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_04: Pose de la barra en el paso 0x16: un byte de cuenta -0x2C, o
;   sea 11 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7d72..0x7d9f  (45 bytes)
DATA_pose_04:
	defb 02ch,064h,05eh,000h,001h,05ah,060h,09ch,00bh,05ah,060h,008h,001h,06ah,06dh,094h	; 7d72  ,d^..Z`..Z`..jm.
	defb 00bh,064h,06eh,004h,001h,078h,060h,034h,00bh,072h,060h,030h,00bh,072h,060h,02ch	; 7d82  .dn..x`4.r`0.r`,
	defb 005h,07eh,060h,038h,00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7d92  .~`8..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_05: Pose de la barra en el paso 0x17: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7d9f..0x7dd8  (57 bytes)
DATA_pose_05:
	defb 038h,051h,04ch,000h,001h,051h,05fh,01ch,00bh,051h,05ch,004h,001h,059h,054h,020h	; 7d9f  8QL..Q_..Q\..YT
	defb 00bh,069h,054h,024h,005h,069h,054h,028h,00bh,061h,054h,00ch,00bh,061h,054h,008h	; 7daf  .iT$.iT(.aT..aT.
	defb 001h,080h,05ah,044h,00bh,079h,054h,02ch,005h,079h,054h,030h,00bh,07dh,04ch,048h	; 7dbf  ..ZD.yT,.yT0.}LH
	defb 00bh,08bh,049h,040h,005h,08eh,060h,03ch,005h	; 7dcf  ..I@..`<.

; ----------------------------------------------------------------------
; DATOS pose_06: Pose de la barra en el paso 0x18: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7dd8..0x7e11  (57 bytes)
DATA_pose_06:
	defb 038h,04eh,04fh,000h,001h,04eh,062h,01ch,00bh,04eh,05fh,004h,001h,056h,057h,020h	; 7dd8  8NO..Nb..N_..VW
	defb 00bh,066h,057h,024h,005h,066h,057h,028h,00bh,05eh,057h,098h,00bh,05eh,057h,008h	; 7de8  .fW$.fW(.^W..^W.
	defb 001h,07eh,058h,04ch,00bh,076h,057h,02ch,005h,076h,057h,030h,00bh,088h,054h,050h	; 7df8  .~XL.vW,.vW0..TP
	defb 00bh,08bh,051h,040h,005h,08eh,060h,03ch,005h	; 7e08  ..Q@..`<.

; ----------------------------------------------------------------------
; DATOS pose_07: Pose de la barra en el paso 0x19: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7e11..0x7e4a  (57 bytes)
DATA_pose_07:
	defb 038h,04ch,052h,000h,001h,04ch,065h,01ch,00bh,04ch,062h,004h,001h,054h,05ah,020h	; 7e11  8LR..Le..Lb..TZ
	defb 00bh,064h,05ah,024h,005h,064h,05ah,028h,00bh,05ch,05ah,098h,00bh,05ch,05ah,008h	; 7e21  .dZ$.dZ(.\Z..\Z.
	defb 001h,07bh,058h,054h,00bh,074h,05ah,02ch,005h,074h,05ah,030h,00bh,08bh,058h,058h	; 7e31  .{XT.tZ,.tZ0..XX
	defb 00bh,08bh,055h,040h,005h,08eh,060h,03ch,005h	; 7e41  ..U@..`<.

; ----------------------------------------------------------------------
; DATOS pose_08: Pose de la barra en el paso 0x1A: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7e4a..0x7e83  (57 bytes)
DATA_pose_08:
	defb 038h,04ah,055h,000h,001h,04ah,068h,01ch,00bh,04ah,065h,004h,001h,052h,05dh,020h	; 7e4a  8JU..Jh..Je..R]
	defb 00bh,062h,05dh,024h,005h,062h,05dh,028h,00bh,05ah,05dh,098h,00bh,05ah,05dh,008h	; 7e5a  .b]$.b](.Z]..Z].
	defb 001h,078h,05bh,05ch,00bh,072h,05dh,02ch,005h,072h,05dh,030h,00bh,088h,05bh,060h	; 7e6a  .x[\.r],.r]0..[`
	defb 00bh,08ah,05ah,040h,005h,08eh,060h,03ch,005h	; 7e7a  ..Z@..`<.

; ----------------------------------------------------------------------
; DATOS pose_09: Pose de la barra en el paso 0x1B: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7e83..0x7ebc  (57 bytes)
DATA_pose_09:
	defb 038h,04ah,056h,000h,001h,04ah,069h,01ch,00bh,04ah,066h,004h,001h,052h,05eh,020h	; 7e83  8JV..Ji..Jf..R^
	defb 00bh,062h,05eh,024h,005h,062h,05eh,028h,00bh,05ah,05eh,098h,00bh,05ah,05eh,008h	; 7e93  .b^$.b^(.Z^..Z^.
	defb 001h,078h,05eh,064h,00bh,072h,05eh,02ch,005h,072h,05eh,030h,00bh,088h,05eh,068h	; 7ea3  .x^d.r^,.r^0..^h
	defb 00bh,08eh,060h,03ch,005h,08eh,061h,03ch,005h	; 7eb3  ..`<..a<.

; ----------------------------------------------------------------------
; DATOS pose_10: Pose de la barra en el paso 0x1C: un byte de cuenta -0x38, o
;   sea 14 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7ebc..0x7ef5  (57 bytes)
DATA_pose_10:
	defb 038h,04ah,058h,000h,001h,04ah,06bh,01ch,00bh,04ah,068h,004h,001h,052h,060h,020h	; 7ebc  8JX..Jk..Jh..R`
	defb 00bh,062h,060h,024h,005h,062h,060h,028h,00bh,05ah,060h,098h,00bh,05ah,060h,008h	; 7ecc  .b`$.b`(.Z`..Z`.
	defb 001h,078h,060h,034h,00bh,072h,060h,02ch,005h,072h,060h,030h,00bh,07eh,060h,038h	; 7edc  .x`4.r`,.r`0.~`8
	defb 00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7eec  ..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_11: Pose de la barra en el paso 0x1D: un byte de cuenta -0x2C, o
;   sea 11 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7ef5..0x7f22  (45 bytes)
DATA_pose_11:
	defb 02ch,05ah,060h,00ch,00bh,05ah,060h,008h,001h,062h,060h,0a0h,00bh,06ah,070h,0a8h	; 7ef5  ,Z`..Z`..b`..jp.
	defb 00bh,062h,060h,0a4h,005h,078h,060h,034h,00bh,072h,060h,02ch,005h,072h,060h,030h	; 7f05  .b`..x`4.r`,.r`0
	defb 00bh,07eh,060h,038h,00bh,08eh,060h,03ch,005h,08eh,068h,03ch,005h	; 7f15  .~`8..`<..h<.

; ----------------------------------------------------------------------
; DATOS pose_12: Pose de la barra en el paso 0x1E: un byte de cuenta -0x2C, o
;   sea 11 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7f22..0x7f4f  (45 bytes)
DATA_pose_12:
	defb 02ch,084h,060h,000h,001h,084h,070h,004h,001h,05ah,060h,00ch,00bh,05ah,060h,008h	; 7f22  ,.`...p..Z`..Z`.
	defb 001h,062h,060h,024h,005h,062h,068h,0b8h,00bh,06ah,05ah,0ach,00bh,078h,060h,034h	; 7f32  .b`$.bh..jZ..x`4
	defb 00bh,072h,060h,02ch,005h,072h,060h,030h,00bh,07eh,060h,038h,00bh	; 7f42  .r`,.r`0.~`8.

; ----------------------------------------------------------------------
; DATOS pose_13: Pose de la barra en el paso 0x1F: un byte de cuenta -0x30, o
;   sea 12 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7f4f..0x7f80  (49 bytes)
DATA_pose_13:
	defb 030h,084h,060h,000h,001h,084h,070h,004h,001h,05ah,060h,09ch,00bh,05ah,060h,008h	; 7f4f  0.`...p..Z`..Z`.
	defb 001h,05ah,068h,0b4h,00bh,062h,060h,024h,005h,06ah,05ah,0ach,00bh,06ah,068h,0b0h	; 7f5f  .Zh..b`$.jZ..jh.
	defb 00bh,078h,060h,034h,00bh,072h,060h,02ch,005h,072h,060h,030h,00bh,07eh,060h,038h	; 7f6f  .x`4.r`,.r`0.~`8
	defb 00bh	; 7f7f

; ----------------------------------------------------------------------
; DATOS pose_14: Pose de la barra en el paso 0x20: un byte de cuenta -0x30, o
;   sea 12 fichas de sprite- y las fichas que 0x5FB1 copia a 0xE0C0
;   0x7f80..0x7fb1  (49 bytes)
DATA_pose_14:
	defb 030h,084h,060h,000h,001h,084h,070h,004h,001h,05ah,060h,098h,00bh,05ah,060h,008h	; 7f80  0.`...p..Z`..Z`.
	defb 001h,05ah,06dh,0bch,00bh,062h,060h,024h,005h,06ah,05ah,0ach,00bh,06ah,068h,0b0h	; 7f90  .Zm..b`$.jZ..jh.
	defb 00bh,078h,060h,034h,00bh,072h,060h,02ch,005h,072h,060h,030h,00bh,07eh,060h,038h	; 7fa0  .x`4.r`,.r`0.~`8
	defb 00bh	; 7fb0

; ----------------------------------------------------------------------
; DATOS ceros_del_final: Ceros hasta el final de la imagen
;   0x7fb1..0x8000  (79 bytes)
DATA_ceros_del_final:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fb1  ................	DISCO: datos distintos del cartucho (VPOKE) (desde 0x7FBD, 67 bytes)
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fc1  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fd1  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7fe1  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 7ff1  ...............
