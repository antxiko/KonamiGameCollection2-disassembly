; ==========================================================================
; Konami Game Collection - vol2 - juego_j3 (se ejecuta en 0x4000)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l4800h:	equ 0x04800

; ----------------------------------------------------------------------
; DATOS cabecera: la cabecera del cartucho: "AB" (aqui a cero), la entrada
;   0x4080 y ceros
;   0x4000..0x4010  (16 bytes)

; ----------------------------------------------------------------------
; DISCO: la cabecera "AB" del cartucho, a cero: el juego va en RAM; el cargador salta a la entrada (0x4080)
; ----------------------------------------------------------------------
DATA_cabecera:
	defb 000h,000h,080h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  ...@............	DISCO: "AB" -> 0x00 0x00 (cabecera borrada)

; ======================================================================
; CODIGO 0x4010..0x4aeb  (2779 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  LA INTERRUPCION  ==========
; Entra por el gancho H.KEYI (0xFD9A), que INIT rellena con un `jp` aqui.
; Hace el trabajo que tiene que ir a ritmo de pantalla: el reloj, los
; mandos, la musica y el motor de la prueba que se este jugando.
; ----------------------------------------------------------------------
INTERRUPCION:
	call 0013eh		;4010   ; BIOS RDVDP - Reads VDP status register | leer el estado del VDP es lo que retira la peticion de interrupcion
	ld hl,0e01dh		;4013
	ld (hl),001h		;4016   ; avisa de que ha entrado: quien estuviera fijando una direccion de VRAM la repite
	inc hl			;4018   ; -> 0xE01E, el candado
	ld a,(hl)			;4019
	or a			;401a
	ret nz			;401b   ; con el candado puesto la interrupcion se va sin tocar nada
	ld hl,0e000h		;401c
	inc (hl)			;401f   ; el contador de cuadros
	ld a,(hl)			;4020
	and 01fh		;4021   ; los cinco bits de abajo
	jr nz,INT_CON_MANDOS		;4023
	inc hl			;4025
	dec (hl)			;4026   ; la espera de 0xE001 baja UNA VEZ CADA 32 CUADROS, no una por cuadro
INT_CON_MANDOS:
	call LEE_LOS_MANDOS		;4027   ; lee los mandos crudos
	ld a,(0e002h)		;402a
	or a			;402d
	jr z,INT_PARTIDA_DE_VERDAD		;402e   ; con 0xE002 puesto lo que corre es la DEMO: ni se leen los mandos ni suena la musica
	ld a,(0e029h)		;4030   ; MEDIDO: aqui solo se entra en la demo. El bit 7 de 0xE029 esta puesto tambien en partida, pero entonces manda 0xE002 y este trozo no corre
	rlca			;4033
	jr nc,INT_MOTOR_DE_LA_PRUEBA		;4034
	ld hl,0e00bh		;4036
	ld (hl),000h		;4039   ; borra el boton antes de inventarselo
	ld a,(0e000h)		;403b
	and 003h		;403e   ; una de cada cuatro cuadros
	jr nz,INT_MOTOR_DE_LA_PRUEBA		;4040
	ld a,r		;4042   ; el azar del cartucho es el registro de refresco de la memoria
	and 003h		;4044
	ld (hl),a			;4046   ; pulsaciones al azar en el boton del jugador 1
	jr INT_MOTOR_DE_LA_PRUEBA		;4047
INT_PARTIDA_DE_VERDAD:
	call LEE_LOS_MANDOS_DE_LOS_DOS		;4049   ; y en partida de verdad se reparten los mandos entre los dos jugadores
	call L_7DE9		;404c   ; y mueve la musica
	di			;404f
INT_MOTOR_DE_LA_PRUEBA:
	ld a,(0e003h)		;4050
	or a			;4053
	jr z,INT_FIN		;4054   ; con 0xE003 a cero no hay prueba que mover
	call PARPADEO_DEL_RESULTADO		;4056   ; el parpadeo del rotulo del resultado
	ld a,(0e016h)		;4059
	dec a			;405c
	push af			;405d
	call z,MOTOR_DE_LA_CARRERA		;405e   ; prueba 1, los 100 metros
	pop af			;4061   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	dec a			;4062
	push af			;4063
	call z,MOTOR_DEL_SALTO		;4064   ; prueba 2, el salto de longitud
	pop af			;4067
	dec a			;4068
	push af			;4069
	call z,MOTOR_DEL_MARTILLO		;406a   ; prueba 3, el lanzamiento de martillo
	pop af			;406d
	dec a			;406e
	call z,MOTOR_DE_LA_CARRERA		;406f   ; prueba 4, los 400 metros: el mismo motor que los 100
INT_FIN:
	call 0013eh		;4072   ; BIOS RDVDP - Reads VDP status register | vuelve a mirar el estado del VDP
	rlca			;4075
	jp c,INTERRUPCION		;4076   ; si ha entrado OTRO cuadro mientras trabajabamos, se repite la pasada entera
	ld a,001h		;4079
	ld (0e01dh),a		;407b   ; deja la marca puesta para el que estuviera fijando VRAM
	ei			;407e
	ret			;407f

; ----------------------------------------------------------------------
; ==========  INIT  ==========
; El unico punto de entrada que declara la cabecera. La BIOS lo llama
; con la maquina ya inicializada, y de aqui no se vuelve.
; ----------------------------------------------------------------------
INIT:
	di			;4080
	ld hl,0fd9ah		;4081   ; el gancho de interrupcion de la BIOS
	ld (hl),0c3h		;4084   ; le mete un `jp`
	ld hl,INTERRUPCION		;4086   ; y detras la direccion de nuestra interrupcion
	ld (0fd9bh),hl		;4089
	ld hl,0e000h		;408c   ; limpia la RAM del juego de 0xE000 a 0xE3FE
	ld de,0e001h		;408f
	ld bc,003feh		;4092
	ld (hl),l			;4095   ; con L, que en este momento vale cero
	ldir		;4096
	ld sp,hl			;4098
	ld a,0b8h		;4099
	call L_7E4B		;409b
	ld a,008h		;409e   ; los registros 8, 9 y 10 del PSG, que son los tres de VOLUMEN
	ld e,000h		;40a0
	ld b,003h		;40a2   ; a cero, que es lo que de verdad calla los tres canales
LIMPIA_UN_REGISTRO_DEL_PSG:
	call 00093h		;40a4   ; BIOS WRTPSG - Writes data to PSG-register
	inc a			;40a7
	djnz LIMPIA_UN_REGISTRO_DEL_PSG		;40a8
	ld de,081a2h		;40aa   ; esto NO es el PSG: 0x81A2 es una direccion de VRAM y lo que sigue
	call FIJA_ESCRITURA		;40ad   ; es FIJA_ESCRITURA, que deja puesta la direccion de escritura del VDP; nadie escribe detras (ver docs/es/PREGUNTAS-ABIERTAS.md)
	ld a,00fh		;40b0   ; registro 15, el puerto de salida
	ld e,0cfh		;40b2
	call 00093h		;40b4   ; BIOS WRTPSG - Writes data to PSG-register
	call 00132h		;40b7   ; BIOS CHGCAP - Alternates the CAPS lamp status | apaga el piloto de CAPS
	im 1		;40ba
	ld hl,05178h		;40bc   ; los cuatro records del mundo
	ld de,0e040h		;40bf   ; a su sitio en la RAM
	ld bc,0000ch		;40c2
	ldir		;40c5
	ld hl,07ac5h		;40c7   ; la flecha del menu arranca en la fila de la primera linea
	ld (0e019h),hl		;40ca
	ld a,001h		;40cd   ; y la linea elegida es la primera
	ld (0e01bh),a		;40cf
ARRANQUE_DE_LA_PRESENTACION:
	di			;40d2
	ld hl,00000h		;40d3   ; borra el numero de jugadores
	ld (0e010h),hl		;40d6
	ld hl,0e020h		;40d9   ; limpia los tres canales de sonido
	ld bc,0001fh		;40dc
	call LIMPIA_MEMORIA		;40df
	ld hl,0e050h		;40e2   ; y el trozo de trabajo de 0xE050
	ld c,02eh		;40e5
	call LIMPIA_MEMORIA		;40e7
	ld hl,0e083h		;40ea   ; y el de 0xE083
	ld c,01ah		;40ed
	call LIMPIA_MEMORIA		;40ef
	ld hl,0e0a0h		;40f2   ; y los tres bytes de 0xE0A0
	ld b,003h		;40f5
	call LIMPIA_MEMORIA		;40f7
	ld de,04000h		;40fa   ; se planta al principio de la VRAM
	call FIJA_ESCRITURA		;40fd
BORRA_LA_VRAM:
	ld b,e			;4100
	ld a,e			;4101
	call REPITE_BYTE		;4102   ; escribe 256 bytes de una tacada
	dec d			;4105   ; hasta cubrir los 16 KB
	jr nz,BORRA_LA_VRAM		;4106
	call 00096h		;4108   ; BIOS RDPSG - Reads value from PSG-register | lee el PSG para dejarlo en un estado conocido
	ld a,001h		;410b
	ld (0e01eh),a		;410d   ; candado puesto: la interrupcion no debe pisar los registros del VDP
	ld hl,04e77h		;4110   ; los ocho registros del VDP
	ld d,008h		;4113
	ld c,000h		;4115
SUBE_LOS_REGISTROS_DEL_VDP:
	ld b,(hl)			;4117
	call 00047h		;4118   ; BIOS WRTVDP - Writes data in the VDP-register | registro C con el valor B
	inc hl			;411b
	inc c			;411c
	dec d			;411d
	jr nz,SUBE_LOS_REGISTROS_DEL_VDP		;411e
	xor a			;4120
	ld (0e01eh),a		;4121   ; candado quitado
	ei			;4124
	ld a,001h		;4125
	call ESPERA_PUNTOS		;4127   ; espera cuatro puntos de espera, o sea 128 cuadros
	di			;412a
	ld hl,07063h		;412b   ; el guion de la pantalla del titulo
	call GUION_LARGO		;412e
	ld de,00000h		;4131   ; copia la tabla de patrones sobre la de color
	ld hl,l4800h		;4134
	call COPIA_VRAM_A_VRAM		;4137
	ld de,02000h		;413a   ; y el tercer tercio sobre el segundo
	ld hl,06800h		;413d
	call COPIA_VRAM_A_VRAM		;4140
	ld a,005h		;4143   ; espera de ocho, unos cinco segundos
	ld (0e001h),a		;4145
	ei			;4148
	ld a,(0e006h)		;4149   ; con 0xE006 puesto se salta la espera del titulo
	or a			;414c
	jr nz,MENU		;414d
	ld hl,07a8bh		;414f   ; la flecha empieza en la ultima fila y sube
	ld (0e230h),hl		;4152

; ----------------------------------------------------------------------
; ==========  LA PANTALLA DEL TITULO  ==========
; Sube el rotulo una fila cada dos cuadros y espera a que toquen una
; tecla. Si no la tocan, cae en la demo.
; ----------------------------------------------------------------------
SUBE_EL_ROTULO:
	ld hl,0e000h		;4155
	ld a,(hl)			;4158
	and 003h		;4159   ; una de cada cuatro cuadros
	jr nz,TITULO_MIRA_LAS_TECLAS		;415b
	inc (hl)			;415d   ; el contador de cuadros va de dos en dos mientras dura esto
	inc (hl)			;415e
	ld de,(0e230h)		;415f   ; la fila de VRAM donde va ahora el rotulo
	ld hl,0786bh		;4163   ; cuando llega a 0x386B ya esta arriba del todo
	xor a			;4166
	sbc hl,de		;4167
	jr z,ROTULO_ARRIBA		;4169
	di			;416b
	xor a			;416c   ; el primer codigo de caracter del rotulo
	ld b,003h		;416d   ; tres caracteres en la fila de arriba
	call SUBE_CODIGOS_CORRELATIVOS		;416f
	ld b,00bh		;4172   ; once en la de en medio
	call SUBE_CODIGOS_CORRELATIVOS		;4174
	ld b,00ch		;4177   ; y doce en la de abajo
	call SUBE_CODIGOS_CORRELATIVOS		;4179
	ld b,00ch		;417c
	call FIJA_ESCRITURA		;417e   ; se pone en la fila siguiente
	xor a			;4181
	call REPITE_BYTE_EN_DE		;4182   ; y la borra, que es la que el rotulo acaba de dejar
	ei			;4185
	ld hl,0e230h		;4186
	ld a,(hl)			;4189   ; sube la direccion una fila, o sea 0x20 hacia atras
	sub 020h		;418a
	ld (hl),a			;418c
	jr nc,ROTULO_ARRIBA		;418d
	inc hl			;418f
	dec (hl)			;4190
ROTULO_ARRIBA:
	ld a,(0e001h)		;4191   ; con 0xE001 a cero se acabo la espera
	or a			;4194
	jr z,MENU		;4195
TITULO_MIRA_LAS_TECLAS:
	ld a,(0e005h)		;4197
	and 03fh		;419a   ; cualquiera de los seis mandos vale
	jr z,SUBE_EL_ROTULO		;419c
MENU:
	di			;419e
	call PINTA_EL_MARCO_DEL_MENU		;419f   ; pinta el marco del menu
	call PINTA_LA_FLECHA		;41a2   ; y la flecha en la linea elegida
	ld a,008h		;41a5   ; ocho puntos de espera, unos cinco segundos
	ld (0e001h),a		;41a7
	ei			;41aa
MENU_ESPERA:
	call MUEVE_LA_FLECHA		;41ab   ; mueve la flecha o devuelve acarreo si han elegido
	ld hl,0e002h		;41ae
	ld (hl),000h		;41b1   ; mientras se elige, la demo queda armada
	jr c,EMPIEZA_LA_PARTIDA		;41b3
	ld (hl),001h		;41b5   ; mientras se elige la interrupcion lee los mandos del menu
	ld a,(0e001h)		;41b7
	or a			;41ba
	jp z,PARTIDA_NUEVA		;41bb   ; se acabo la espera: a la demo
	jr MENU_ESPERA		;41be
EMPIEZA_LA_PARTIDA:
	xor a			;41c0
	ld hl,0e01bh		;41c1
	bit 0,(hl)		;41c4   ; lineas impares (1 y 3) son de un jugador
	jr nz,GUARDA_EL_NUMERO_DE_JUGADORES		;41c6
	inc a			;41c8
GUARDA_EL_NUMERO_DE_JUGADORES:
	ld (0e010h),a		;41c9   ; 0xE010: juegan dos
	ld a,(hl)			;41cc
	cp 003h		;41cd   ; las lineas 1 y 2 son con joystick
	ld a,000h		;41cf
	jr nc,GUARDA_EL_MANDO_ELEGIDO		;41d1
	inc a			;41d3
GUARDA_EL_MANDO_ELEGIDO:
	ld (0e004h),a		;41d4   ; 0xE004: se juega con joystick
	ld a,(hl)			;41d7
	ld hl,04ed9h		;41d8   ; y el mensaje del menu que hay que borrar
	dec a			;41db   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jr z,EMPIEZA_EL_PARPADEO_DEL_MENU		;41dc
	ld hl,04ef1h		;41de
	dec a			;41e1
	jr z,EMPIEZA_EL_PARPADEO_DEL_MENU		;41e2
	ld hl,04f09h		;41e4
	dec a			;41e7
	jr z,EMPIEZA_EL_PARPADEO_DEL_MENU		;41e8
	ld hl,04f21h		;41ea
EMPIEZA_EL_PARPADEO_DEL_MENU:
	xor a			;41ed
	ld (0e000h),a		;41ee
TITULO_PARPADEA:
	ei			;41f1
	ld a,(0e000h)		;41f2
	bit 3,a		;41f5   ; el bit 3 del contador de cuadros hace el parpadeo
	di			;41f7
	jr z,TITULO_SIN_PARPADEO		;41f8
	push hl			;41fa
	ld d,(hl)			;41fb   ; la direccion de VRAM que encabeza el mensaje elegido
	inc hl			;41fc
	ld e,(hl)			;41fd
	inc hl			;41fe
	ld b,01ah		;41ff   ; 0x1A caracteres, los que ocupa la linea
	ld c,000h		;4201
	call REPITE_BYTE_EN_DE		;4203   ; los borra
	pop hl			;4206
	jr TITULO_PARPADEA		;4207
TITULO_SIN_PARPADEO:
	push hl			;4209
	call GUION_CORTO		;420a   ; vuelve a escribir la linea entera
	ld hl,0e000h		;420d
	bit 6,(hl)		;4210   ; y sale cuando el contador pasa de 0x40
	pop hl			;4212
	jr z,TITULO_PARPADEA		;4213
	di			;4215
	ld a,096h		;4216   ; sonido 0x96: la sintonia de arranque
	call PIDE_UN_SONIDO		;4218
	ei			;421b
PARTIDA_NUEVA:
	ld hl,0e015h		;421c
	ld a,001h		;421f   ; ronda 1
	ld (hl),a			;4221
	inc hl			;4222
	ld (hl),a			;4223   ; y prueba 1
	ld hl,0500ch		;4224   ; la marca a batir de la primera ronda
	ld de,0e051h		;4227
	call COPIA_DOS_BYTES		;422a
	ld hl,0e021h		;422d
	ld a,(0e010h)		;4230   ; con un solo jugador, el segundo arranca ya eliminado
	or a			;4233
	jr nz,MONTA_LA_PRUEBA		;4234
	ld (hl),002h		;4236
MONTA_LA_PRUEBA:
	di			;4238
	call LIMPIA_LA_TABLA_DE_NOMBRES		;4239   ; limpia la tabla de nombres
	ld hl,0772fh		;423c   ; el marco del marcador
	call GUION_LARGO		;423f
	ld hl,0e025h		;4242   ; intento 1 del jugador 1
	ld (hl),001h		;4245
	ld a,(0e021h)		;4247
	rrca			;424a   ; si el jugador 1 esta fuera, se le ponen cuatro (o sea, ninguno)
	jr nc,INTENTO_DEL_JUGADOR_2		;424b
	ld (hl),004h		;424d
INTENTO_DEL_JUGADOR_2:
	inc hl			;424f
	ld (hl),001h		;4250   ; intento 1 del jugador 2
	rrca			;4252
	jr nc,MONTA_EL_DECORADO		;4253
	ld (hl),004h		;4255   ; lo mismo para el jugador 2
MONTA_EL_DECORADO:
	di			;4257
	ld hl,04f3fh		;4258   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | la lista de guiones de esta prueba
	call CASILLA_DE_LA_PRUEBA		;425b
	ld b,(hl)			;425e   ; cuantos guiones lleva
	inc hl			;425f
MONTA_UN_GUION:
	push bc			;4260
	di			;4261
	call GUION_LARGO		;4262   ; uno por vuelta, dejando entrar la interrupcion entre medias
	ei			;4265
	pop bc			;4266
	djnz MONTA_UN_GUION		;4267
	ld hl,04f37h		;4269   ; y detras, el rotulo de la pizarra
	call CASILLA_DE_LA_PRUEBA		;426c
	di			;426f
	call GUION_LARGO		;4270
	ld hl,05028h		;4273   ; el marco del marcador de arriba
	call GUION_CORTO		;4276   ; el rotulo del segundo jugador si lo hay
	call ES_PRUEBA_DE_DISTANCIA		;4279   ; en longitud y martillo se anade la columna de intentos
	jr z,PINTA_EL_TURNO		;427c
	ld hl,050f8h		;427e
	call GUION_CORTO		;4281   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
PINTA_EL_TURNO:
	ld hl,05141h		;4284
	ld de,078a2h		;4287   ; la casilla del jugador 1
	ld b,003h		;428a
	ld a,(0e021h)		;428c
	rrca			;428f   ; prueba impar: le toca al 1
	jr c,PINTA_LA_CASILLA_DEL_TURNO		;4290
	rrca			;4292
	jr nc,EMPIEZA_EL_INTENTO		;4293
	ld e,0c2h		;4295   ; si no, la casilla del jugador 2
PINTA_LA_CASILLA_DEL_TURNO:
	call SUBE_BYTES_SEGURO		;4297
EMPIEZA_EL_INTENTO:
	call BORRA_LA_FILA_DE_LA_MARCA		;429a   ; borra la fila de la marca
	call PINTA_LOS_TANTOS		;429d   ; pinta los tantos
	ld hl,0e051h		;42a0   ; la marca a batir de esta ronda
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;42a3
	ld de,07877h		;42a6   ; en la casilla de QUALIFY
	call PINTA_MARCA_SIN_INTERRUPCION		;42a9
	ld hl,0e041h		;42ac   ; el record del mundo de esta prueba
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;42af
	ld de,07833h		;42b2   ; en la casilla de WORLD RECORD
	call PINTA_MARCA_SIN_INTERRUPCION		;42b5
	ld de,05a40h		;42b8   ; borra los patrones de sprite de 0x1A40
	ld b,000h		;42bb
	ld c,b			;42bd
	call REPITE_BYTE_SEGURO		;42be
	call BORRA_LOS_HUECOS_DE_CIFRA		;42c1   ; sube los ceros de la fuente a los cuatro huecos de cifra
	ld hl,0e0a0h		;42c4   ; limpia el estado de los dos atletas
	ld bc,000bfh		;42c7
	call LIMPIA_MEMORIA		;42ca
	ld hl,0e200h		;42cd   ; y el trozo de 0xE200
	ld c,01fh		;42d0
	call LIMPIA_MEMORIA		;42d2
	ld hl,00000h		;42d5   ; pone a cero el reloj de la prueba
	ld (0e028h),hl		;42d8
	ld b,002h		;42db
	ld hl,0e0f2h		;42dd
	ld a,010h		;42e0
COLOCA_LOS_DOS_ATLETAS:
	ld (hl),0cfh		;42e2   ; fila 0xCF, o sea el suelo
	inc hl			;42e4
	inc hl			;42e5
	ld (hl),a			;42e6   ; columna 0x10 el primero y 0x20 el segundo
	ld l,0f6h		;42e7   ; salta a la ficha del segundo
	ld a,020h		;42e9
	djnz COLOCA_LOS_DOS_ATLETAS		;42eb
	ld a,08fh		;42ed   ; y este arranca en 0x8F
	ld (0e0fah),a		;42ef
	call FICHA_DEL_QUE_JUEGA		;42f2   ; la ficha del atleta al que le toca
	ld (hl),078h		;42f5   ; columna 0x78
	call ES_PRUEBA_IMPAR		;42f7   ; en las pruebas impares
	jr c,COLOCA_AL_QUE_JUEGA		;42fa
	ld (hl),07dh		;42fc   ; y 0x7D en las pares
COLOCA_AL_QUE_JUEGA:
	inc hl			;42fe
	ld (hl),020h		;42ff
	inc hl			;4301
	ld (hl),010h		;4302
	call ES_PRUEBA_DE_DISTANCIA		;4304   ; en longitud y martillo se pinta la tabla de intentos
	jr z,MONTA_LOS_ACTORES_Y_SIGUE		;4307
	ld hl,05115h		;4309
	call GUION_CORTO		;430c   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
MONTA_LOS_ACTORES_Y_SIGUE:
	call L_5319		;430f   ; sube las figuras de los actores
	call MONTA_LOS_ACTORES		;4312   ; y el decorado que se mueve
	call ES_PRUEBA_DE_DISTANCIA		;4315   ; en las pruebas de distancia hay que pintar la lista de intentos
	jr z,SUBE_LOS_COLORES_DE_LOS_SPRITES		;4318
	call FILA_DEL_INTENTO		;431a   ; el intento en curso del jugador que juega
	ld b,(hl)			;431d
	ld de,07897h		;431e   ; la fila de la tabla de intentos
	ld hl,0e061h		;4321
	call FILA_DEL_MARCADOR_DE		;4324   ; y salta a la ficha de ese intento
	dec b			;4327   ; con un solo intento no hay lista que pintar
	jr z,SUBE_LOS_COLORES_DE_LOS_SPRITES		;4328
PINTA_UN_INTENTO:
	push bc			;432a
	ld a,(hl)			;432b   ; con marca a cero el intento aun no se ha hecho
	or a			;432c
	jr z,INTENTO_SIN_MARCA		;432d
	push de			;432f
	call PINTA_MARCA_SIN_INTERRUPCION		;4330   ; pinta la marca de ese intento
	pop de			;4333
	inc hl			;4334
	call BAJA_UNA_FILA		;4335   ; y baja a la fila siguiente
	jr SIGUIENTE_INTENTO_DE_LA_LISTA		;4338
INTENTO_SIN_MARCA:
	inc hl			;433a
	inc hl			;433b
	inc hl			;433c
	push hl			;433d   ; se guarda la fila
	ld hl,05137h		;433e   ; el rotulo de fallo
	ld b,006h		;4341
	call SUBE_BYTES_SEGURO		;4343   ; seis caracteres
	call BAJA_UNA_FILA		;4346
	pop hl			;4349
SIGUIENTE_INTENTO_DE_LA_LISTA:
	pop bc			;434a
	djnz PINTA_UN_INTENTO		;434b
SUBE_LOS_COLORES_DE_LOS_SPRITES:
	di			;434d
	ld hl,05158h		;434e   ; la tabla de colores de los 32 sprites
	ld de,07b00h		;4351   ; empezando en el sprite 0
	ld bc,020feh		;4354   ; 32 sprites, columna inicial 0xFE
	call FIJA_ESCRITURA		;4357
	exx			;435a
	ld a,(00006h)		;435b   ; el puerto de datos del VDP en el juego alterno
	ld c,a			;435e
	exx			;435f
UN_SPRITE:
	ld a,0d1h		;4360   ; fila 0xD1: fuera de la pantalla
	exx			;4362
	out (c),a		;4363
	exx			;4365
	ld a,c			;4366   ; la columna avanza de cuatro en cuatro
	add a,004h		;4367
	ld c,a			;4369
	exx			;436a
	out (c),a		;436b   ; columna
	exx			;436d
	push hl			;436e   ; un respiro para que al VDP le de tiempo
	pop hl			;436f
	exx			;4370
	out (c),a		;4371   ; y patron, que aqui lleva el mismo valor
	exx			;4373
	ld a,(hl)			;4374   ; el color sale de la tabla
	inc hl			;4375
	exx			;4376
	out (c),a		;4377
	exx			;4379
	djnz UN_SPRITE		;437a
	ei			;437c
ESPERA_A_QUE_ACABE_LA_MUSICA:
	ld a,(0e162h)		;437d   ; mientras el canal 1 tenga sonido, aqui se espera
	or a			;4380
	jr nz,ESPERA_A_QUE_ACABE_LA_MUSICA		;4381
	inc a			;4383
	ld (0e003h),a		;4384   ; ya hay partida
	ld (0e017h),a		;4387   ; y demo apagada
	ld a,004h		;438a   ; cuatro puntos de espera
	call ESPERA_PUNTOS		;438c
	di			;438f
	ld a,092h		;4390   ; sonido 0x92: los preparados
	call PIDE_UN_SONIDO		;4392
	ei			;4395
	xor a			;4396
	ld (0e017h),a		;4397
BUCLE_DE_LA_PRUEBA:
	call ES_LA_DEMO		;439a   ; en la demo, cualquier tecla vuelve al titulo
	jr z,PINTA_LA_MARCA		;439d
	ld hl,0e005h		;439f   ; si han tocado una tecla se vuelve al titulo
	ld a,(hl)			;43a2
	or a			;43a3
	jr z,PINTA_LA_MARCA		;43a4
	inc hl			;43a6
	ld (hl),a			;43a7
	xor a			;43a8
	ld (0e003h),a		;43a9
	jp ARRANQUE_DE_LA_PRESENTACION		;43ac   ; vuelta a la presentacion
PINTA_LA_MARCA:
	call ES_PRUEBA_DE_DISTANCIA		;43af
	jr nz,PINTA_LA_DISTANCIA		;43b2   ; en los 100 y los 400 la marca es un tiempo
	ld de,07a47h		;43b4   ; la casilla del reloj
	ld hl,0e0e3h		;43b7
	call PINTA_DOS_CARACTERES		;43ba
	ld de,07a58h		;43bd   ; y la del reloj del segundo jugador
	ld hl,0e0adh		;43c0
	call PINTA_DOS_CARACTERES		;43c3
	jp REPARTE_EL_TRABAJO_DEL_CUADRO		;43c6
PINTA_LA_DISTANCIA:
	ld hl,0e0adh		;43c9
	ld de,07af9h		;43cc   ; la casilla de los metros
	call PINTA_DOS_CARACTERES		;43cf
	dec hl			;43d2
	ld de,07ae7h		;43d3   ; y el angulo, justo antes
	ld a,(hl)			;43d6
	or a			;43d7
	jr nz,RECORTA_EL_ANGULO		;43d8   ; con angulo cero no hay flecha que pintar
	ld bc,00ee0h		;43da   ; borra los 0x0E caracteres de la barra
	inc de			;43dd
	call REPITE_BYTE_SEGURO		;43de
	dec de			;43e1
	jr PINTA_EL_TRAMO_A_MEDIAS		;43e2
RECORTA_EL_ANGULO:
	cp 010h		;43e4   ; por encima de 0x10 la barra se acorta seis
	jr c,PINTA_LA_BARRA_DEL_ANGULO		;43e6
	sub 006h		;43e8
PINTA_LA_BARRA_DEL_ANGULO:
	ld c,0e7h		;43ea   ; el caracter de la barra llena
	ld b,a			;43ec   ; tantos como diga el angulo
	push af			;43ed
	call REPITE_BYTE_SEGURO		;43ee   ; los pinta
	pop af			;43f1
	cp 00fh		;43f2   ; con quince tramos la barra esta llena
	jr z,REPARTE_EL_TRABAJO_DEL_CUADRO		;43f4
	push af			;43f6
	call BAJA_HL_EN_DE		;43f7   ; se corre al siguiente hueco
	pop af			;43fa
	ld b,a			;43fb
	ld a,00fh		;43fc   ; lo que falta hasta quince
	sub b			;43fe
	jr z,PINTA_EL_TRAMO_A_MEDIAS		;43ff
	ld b,a			;4401
	dec b			;4402   ; uno menos, que lleva el tramo a medias
	jr z,PINTA_EL_TRAMO_A_MEDIAS		;4403
	ld c,0e0h		;4405   ; caracter 0xE0: la barra vacia
	push af			;4407
	inc de			;4408   ; y se rellena el resto
	call REPITE_BYTE_SEGURO		;4409
	dec de			;440c
	pop af			;440d
PINTA_EL_TRAMO_A_MEDIAS:
	ld b,000h		;440e
	dec hl			;4410   ; la cifra de abajo del angulo
	ld a,(hl)			;4411
	or a			;4412
	jr z,PINTA_EL_TRAMO_SUELTO		;4413   ; con cero no hay tramo a medias
	ld c,015h		;4415   ; cada tramo son quince centesimas
CUENTA_LOS_TRAMOS_DE_LA_BARRA:
	inc b			;4417
	sub c			;4418   ; restando de quince en quince en BCD
	daa			;4419
	jr nc,CUENTA_LOS_TRAMOS_DE_LA_BARRA		;441a
PINTA_EL_TRAMO_SUELTO:
	ld a,0e0h		;441c   ; el primer caracter de la escala de barras
	add a,b			;441e
	ld b,001h		;441f   ; un solo caracter
	ld c,a			;4421
	call REPITE_BYTE_SEGURO		;4422
REPARTE_EL_TRABAJO_DEL_CUADRO:
	call ES_PRUEBA_DE_DISTANCIA		;4425
	jp z,CUADRO_DE_LAS_PRUEBAS_DE_TIEMPO		;4428   ; en los 100 y los 400 se va por otro lado
	ld a,(0e020h)		;442b
	bit 2,a		;442e   ; bit 2 de 0xE020: la prueba ha terminado
	jr z,MIRA_EL_ROTULO_DE_UNIDAD		;4430
	ld de,07aa5h		;4432   ; la casilla del resultado
	ld hl,0e033h		;4435
	call ES_PRUEBA_IMPAR		;4438   ; en las pruebas impares es la de la izquierda
	jr nc,PINTA_EL_RESULTADO_DEL_TIRO		;443b
	ld e,035h		;443d
PINTA_EL_RESULTADO_DEL_TIRO:
	call PINTA_UNA_CIFRA_SEGURA		;443f
MIRA_EL_ROTULO_DE_UNIDAD:
	ld a,(0e02ch)		;4442   ; bit 0 de 0xE02C: el intento ha acabado
	rrca			;4445
	jr nc,MIRA_LA_LISTA_DE_INTENTOS		;4446
	ld de,079ech		;4448   ; el rotulo de la unidad
	ld hl,0513dh		;444b
	call ES_PRUEBA_IMPAR		;444e
	jr nc,PINTA_EL_ROTULO_DE_UNIDAD		;4451
	ld e,0edh		;4453   ; o la casilla del segundo jugador
PINTA_EL_ROTULO_DE_UNIDAD:
	ld b,004h		;4455
	call SUBE_BYTES_SEGURO		;4457
	jr MIRA_SI_ACABO_EL_INTENTO		;445a
MIRA_LA_LISTA_DE_INTENTOS:
	ld a,(0e020h)		;445c
	bit 2,a		;445f
	jr z,MIRA_SI_ACABO_EL_INTENTO		;4461
	call FILA_DEL_INTENTO		;4463   ; el intento en curso
	ld a,(hl)			;4466
	ld hl,0e030h		;4467
	ld de,07877h		;446a
	push af			;446d
	ld b,a			;446e
BAJA_A_LA_FILA_DEL_INTENTO:
	call BAJA_UNA_FILA		;446f
	djnz BAJA_A_LA_FILA_DEL_INTENTO		;4472
	di			;4474
	call PINTA_UNA_MARCA		;4475   ; pinta la marca en la lista de intentos
	ld hl,0e061h		;4478
	call FILA_DEL_MARCADOR_DE		;447b
	pop af			;447e
	call SALTA_N_FILAS_DE_TRES		;447f   ; salta a la fila de ese intento
	ex de,hl			;4482
	ld hl,0e030h		;4483
	call COPIA_DOS_BYTES		;4486   ; y la guarda
	ei			;4489
MIRA_SI_ACABO_EL_INTENTO:
	ld a,(0e02eh)		;448a   ; bit 0 de 0xE02E: se acabo el intento
	rrca			;448d
	jp nc,MIRA_SI_SE_ACABO_LA_PRUEBA		;448e
	ld hl,0e06bh		;4491   ; la fila de la mejor marca del jugador
	call FILA_DEL_MARCADOR_DE		;4494
	push hl			;4497
	call FILA_DEL_MARCADOR		;4498   ; la casilla de la marca de este intento
	ex de,hl			;449b
	call FILA_DEL_INTENTO		;449c
	ex de,hl			;449f
	ld a,(de)			;44a0
	call SALTA_N_FILAS_DE_TRES		;44a1
	ex de,hl			;44a4
	pop hl			;44a5
	push de			;44a6
	call COMPARA_TRES_BYTES		;44a7   ; compara la marca nueva con la que habia
	jr c,COMPARA_CON_LA_MARCA_A_BATIR		;44aa   ; si no la mejora, no se toca
	ex de,hl			;44ac
	inc hl			;44ad
	inc de			;44ae
	call COPIA_DOS_BYTES		;44af   ; y si la mejora, la sustituye
COMPARA_CON_LA_MARCA_A_BATIR:
	pop de			;44b2
	ld hl,0e052h		;44b3   ; la marca a batir de la ronda
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;44b6
	call COMPARA_TRES_BYTES		;44b9   ; compara la marca con ella
	jp nc,INTENTO_QUE_CLASIFICA		;44bc   ; si no llega, intento fallido
	ld a,(0e02ch)		;44bf   ; bit 0 de 0xE02C: era un nulo
	rrca			;44c2
	jr nc,INTENTO_QUE_NO_CLASIFICA		;44c3
	ld hl,0e023h		;44c5
	call FILA_DEL_INTENTO_DE		;44c8   ; sube el contador de intentos
	inc (hl)			;44cb
	push hl			;44cc
	call FILA_DEL_INTENTO		;44cd
	ld b,(hl)			;44d0   ; y borra su fila
	ld de,07877h		;44d1
	ld hl,05137h		;44d4
BORRA_LA_FILA_DEL_INTENTO:
	call BAJA_UNA_FILA		;44d7
	djnz BORRA_LA_FILA_DEL_INTENTO		;44da
	ld b,006h		;44dc
	call SUBE_BYTES_SEGURO		;44de   ; con los seis caracteres del rotulo de fallo
	pop hl			;44e1
	di			;44e2
	ld a,003h		;44e3   ; resultado 3: intento nulo
	ld (0e02ah),a		;44e5
	cp (hl)			;44e8   ; con los tres intentos gastados se acabo
	jp z,GUARDA_LA_MARCA		;44e9
INTENTO_QUE_NO_CLASIFICA:
	ld a,002h		;44ec   ; resultado 2: vale pero no clasifica
	ld (0e02ah),a		;44ee
	ld hl,0e020h		;44f1
	ld b,(hl)			;44f4
	call A_QUIEN_LE_TOCA		;44f5   ; el jugador que juega
	jr z,MIRA_EL_BIT_DE_CLASIFICADO		;44f8
	rrc b		;44fa
MIRA_EL_BIT_DE_CLASIFICADO:
	rrc b		;44fc   ; mira su bit de clasificado
	jr c,GUARDA_LA_MARCA		;44fe   ; si ya estaba clasificado no se hace nada
	call FILA_DEL_INTENTO		;4500
	ld a,(hl)			;4503
	cp 003h		;4504
	jr nz,PINTA_EL_CARTEL_DE_FALLO		;4506
	ld (0e02ah),a		;4508   ; con tres intentos el resultado pasa a 3
PINTA_EL_CARTEL_DE_FALLO:
	call CASILLA_DEL_CARTEL		;450b   ; la casilla del cartel
	ld (hl),0b9h		;450e   ; caracter 0xB9: el de fallo
	jp GUARDA_LA_MARCA		;4510
INTENTO_QUE_CLASIFICA:
	ld hl,0e020h		;4513
	call A_QUIEN_LE_TOCA		;4516   ; el jugador que juega
	add a,001h		;4519
	or (hl)			;451b
	ld (hl),a			;451c   ; le pone su bit de clasificado
	ld a,001h		;451d
	ld (0e02ah),a		;451f   ; resultado 1: clasificado
	inc a			;4522
	call PIDE_UN_SONIDO		;4523   ; sonido 2: la fanfarria de clasificacion
	call CASILLA_DEL_CARTEL		;4526
	ld (hl),0bah		;4529   ; caracter 0xBA: el de clasificado
GUARDA_LA_MARCA:
	ei			;452b
	ld hl,0e02eh		;452c
	res 0,(hl)		;452f   ; baja la bandera de intento acabado
	ld hl,0e06ah		;4531   ; copia la marca del jugador 1 a su casilla de pintado
	ld de,0e08fh		;4534
	call COPIA_DOS_BYTES		;4537
	ld hl,0e07ah		;453a   ; y la del jugador 2
	ld de,0e094h		;453d
	call COPIA_DOS_BYTES		;4540
	ld de,078a7h		;4543   ; la casilla de la marca en el marcador
	ld hl,0e08fh		;4546
	ld a,(0e021h)		;4549
	bit 1,a		;454c   ; mira si el jugador 2 sigue en juego
	jr nz,PINTA_LA_MARCA_DEL_QUE_JUEGA		;454e
	ld e,0c7h		;4550   ; si no, la casilla del otro
	ld hl,0e094h		;4552
	rrca			;4555
	jr c,PINTA_LA_MARCA_DEL_QUE_JUEGA		;4556
	call PINTA_MARCA_Y_UNIDAD		;4558   ; pinta la marca del jugador 1 en su sitio
	ld hl,0e08fh		;455b
	ld de,078a7h		;455e
PINTA_LA_MARCA_DEL_QUE_JUEGA:
	call PINTA_MARCA_Y_UNIDAD		;4561
	ld hl,0e042h		;4564   ; la mejor marca de la prueba
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;4567
	push hl			;456a
	call FILA_DEL_MARCADOR		;456b   ; y la casilla donde va
	ex de,hl			;456e
	call FILA_DEL_INTENTO		;456f
	ex de,hl			;4572
	ld a,(de)			;4573
	call SALTA_N_FILAS_DE_TRES		;4574
	ex de,hl			;4577
	pop hl			;4578
	call COMPARA_TRES_BYTES		;4579   ; compara la marca nueva con el record
	jr c,MIRA_SI_SE_ACABO_LA_PRUEBA		;457c   ; si no lo bate, se acabo
	ex de,hl			;457e
GUARDA_EL_RECORD_NUEVO:
	inc hl			;457f   ; y si lo bate, lo sustituye
	inc de			;4580
	call COPIA_DOS_BYTES		;4581
	ld hl,0e041h		;4584   ; la marca del record
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;4587
	ld de,07833h		;458a   ; en la casilla de WORLD RECORD
	call PINTA_MARCA_SIN_INTERRUPCION		;458d
	di			;4590
	ld a,099h		;4591   ; sonido 0x99: la musica de record del mundo
	call PIDE_UN_SONIDO		;4593
	ei			;4596
	ld hl,0e014h		;4597   ; enciende el parpadeo del rotulo
	ld (hl),001h		;459a
	ld a,00ah		;459c   ; y espera diez puntos
	ld (0e001h),a		;459e
ESPERA_AL_ROTULO:
	ld a,(hl)			;45a1
	or a			;45a2
	jr nz,ESPERA_AL_ROTULO		;45a3
MIRA_SI_SE_ACABO_LA_PRUEBA:
	ld a,(0e02eh)		;45a5
	bit 1,a		;45a8   ; bit 1 de 0xE02E: la prueba ha terminado
	jp z,BUCLE_DE_LA_PRUEBA		;45aa   ; si no, otra vuelta
	di			;45ad
	xor a			;45ae   ; limpia las banderas de la prueba
	ld (0e02eh),a		;45af
	xor a			;45b2
	ld h,a			;45b3
	ld l,a			;45b4
	ld (0e02ah),hl		;45b5   ; y los resultados de los dos jugadores
	ld (0e02ch),hl		;45b8
	ld (0e030h),hl		;45bb
	ld (0e003h),a		;45be   ; deja de pintar el marcador
	ld (0e017h),a		;45c1
	ei			;45c4
	ld a,003h		;45c5   ; tres puntos de espera
	call ESPERA_PUNTOS		;45c7
	di			;45ca
	ld a,0a5h		;45cb   ; sonido 0xA5: la marcha del final de prueba
	call PIDE_UN_SONIDO		;45cd
	call L_7DE9		;45d0   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y para la musica
	ei			;45d3
	call ES_LA_DEMO		;45d4   ; si han tocado tecla, al titulo
	jr z,MIRA_LOS_INTENTOS_QUE_QUEDAN		;45d7
	xor a			;45d9
	ld (0e002h),a		;45da
	jp ARRANQUE_DE_LA_PRESENTACION		;45dd
MIRA_LOS_INTENTOS_QUE_QUEDAN:
	call ES_PRUEBA_DE_DISTANCIA		;45e0
	jr z,MIRA_QUIEN_SIGUE		;45e3   ; en los 100 y los 400 no hay intentos
	call FILA_DEL_INTENTO		;45e5   ; sube el intento del jugador que juega
	inc (hl)			;45e8
	call CAMBIA_DE_JUGADOR		;45e9   ; y cambia de jugador si toca
	ei			;45ec
	ld hl,0e025h		;45ed
	ld a,004h		;45f0   ; con el cuarto intento se acaba
	cp (hl)			;45f2
	jp nz,EMPIEZA_EL_INTENTO		;45f3   ; mientras quede intento al jugador 1, otra vuelta
	inc hl			;45f6
	cp (hl)			;45f7
	jp nz,EMPIEZA_EL_INTENTO		;45f8   ; o al jugador 2
MIRA_QUIEN_SIGUE:
	ld hl,0e021h		;45fb
	bit 0,(hl)		;45fe   ; el jugador 2 sigue en juego
	jr nz,MIRA_AL_JUGADOR_1		;4600
	dec hl			;4602
	bit 0,(hl)		;4603   ; si el 1 tampoco, se acabo la partida
	jp z,SE_ACABO_LA_PARTIDA		;4605
	inc hl			;4608
	bit 1,(hl)		;4609   ; y si el 2 no se ha clasificado, tambien
	jr nz,SIGUIENTE_RONDA		;460b
MIRA_AL_JUGADOR_1:
	dec hl			;460d
	bit 1,(hl)		;460e   ; el jugador 1 se ha clasificado
	jp z,SE_ACABO_LA_PARTIDA		;4610
SIGUIENTE_RONDA:
	call PINTA_LOS_TANTOS_GANADOS		;4613   ; pinta los tantos que se han ganado
	ld hl,0e015h		;4616
	inc (hl)			;4619   ; sube la ronda
	inc hl			;461a
	inc (hl)			;461b   ; y la prueba
	ld a,(hl)			;461c
	cp 005h		;461d   ; tras la cuarta prueba
	jr nz,MIRA_SI_QUEDAN_RONDAS		;461f
	ld (hl),001h		;4621   ; se vuelve a la primera
MIRA_SI_QUEDAN_RONDAS:
	dec hl			;4623
	ld a,(hl)			;4624
	cp 00dh		;4625   ; las doce rondas
	jr nc,SUENA_LA_PRUEBA_NUEVA		;4627
	ld hl,0500ch		;4629   ; la marca a batir de la ronda nueva
	dec a			;462c
	rlca			;462d   ; con dos bytes por ronda
	call SUMA_A_A_HL		;462e
	ex de,hl			;4631
	ld hl,0e051h		;4632   ; y la casilla donde va
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;4635
	ex de,hl			;4638
	call COPIA_DOS_BYTES		;4639
SUENA_LA_PRUEBA_NUEVA:
	ld a,(0e016h)		;463c
	dec a			;463f
	ld a,096h		;4640   ; sonido 0x96 en la primera prueba
	jr z,SUENA_Y_LIMPIA		;4642
	ld a,09ch		;4644   ; y 0x9C en las demas
SUENA_Y_LIMPIA:
	di			;4646
	call PIDE_UN_SONIDO		;4647
	ei			;464a
	ld hl,0e022h		;464b   ; borra los resultados del intento
	ld bc,0000fh		;464e
	call LIMPIA_MEMORIA		;4651
	ld hl,0e089h		;4654   ; y las marcas que se pintan
	ld c,010h		;4657
	call LIMPIA_MEMORIA		;4659
	ld hl,0e060h		;465c   ; y el trozo de marcador
	ld c,01bh		;465f
	call LIMPIA_MEMORIA		;4661
	xor a			;4664
	ld (0e020h),a		;4665   ; nadie clasificado todavia
ESPERA_AL_SONIDO:
	ld a,(0e162h)		;4668   ; hasta que el canal 1 se calle
	or a			;466b
	jr nz,ESPERA_AL_SONIDO		;466c
	jp MONTA_LA_PRUEBA		;466e   ; y a montar la prueba nueva
SE_ACABO_LA_PARTIDA:
	ld hl,0e022h		;4671
	ld a,(0e021h)		;4674   ; quien seguia en juego
	ld b,a			;4677
	ld a,(0e02ch)		;4678   ; y si al jugador 1 le queda intento
	rrca			;467b
	jr nc,MIRA_EL_INTENTO_DEL_JUGADOR_2		;467c
SIGUE_EL_JUGADOR_1:
	ld (hl),001h		;467e   ; marca al jugador 1 como el que sigue
	set 0,b		;4680
	jr CARTEL_DE_FIN		;4682
MIRA_EL_INTENTO_DEL_JUGADOR_2:
	ld a,(0e02dh)		;4684
	rrca			;4687
	jr nc,MIRA_QUIEN_ESTABA_EN_JUEGO		;4688
SIGUE_EL_JUGADOR_2:
	ld (hl),002h		;468a   ; marca al jugador 2
	set 1,b		;468c
	jr CARTEL_DE_FIN		;468e
MIRA_QUIEN_ESTABA_EN_JUEGO:
	ld a,b			;4690
	rrca			;4691
	jr c,SIGUE_EL_JUGADOR_2		;4692
	rrca			;4694
	jr c,SIGUE_EL_JUGADOR_1		;4695
	ld a,(0e020h)		;4697   ; los bits de clasificado
	rrca			;469a
	jr c,MIRA_AL_SEGUNDO_CLASIFICADO		;469b
	set 0,b		;469d
	set 0,(hl)		;469f
MIRA_AL_SEGUNDO_CLASIFICADO:
	rrca			;46a1
	jr c,CARTEL_DE_FIN		;46a2
	set 1,b		;46a4
	set 1,(hl)		;46a6
CARTEL_DE_FIN:
	push bc			;46a8
	di			;46a9
	ld a,09fh		;46aa   ; sonido 0x9F: la musica de fin de partida
	call PIDE_UN_SONIDO		;46ac
	ei			;46af   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,05144h		;46b0   ; el cartel de GAME OVER
	call GUION_CORTO		;46b3
	ld a,(0e022h)		;46b6   ; quien sigue
	dec a			;46b9
	jr z,ESPERA_AL_FIN		;46ba
	dec a			;46bc
	jr z,BORRA_EL_CARTEL		;46bd
	ld a,003h		;46bf   ; tres puntos de espera
	call ESPERA_PUNTOS		;46c1
	call MONTA_LOS_ACTORES		;46c4   ; vuelve a pintar el decorado
	ei			;46c7
	ld a,002h		;46c8   ; dos puntos mas
	call ESPERA_PUNTOS		;46ca
	ld hl,05144h		;46cd   ; y el cartel otra vez
	call GUION_CORTO		;46d0
BORRA_EL_CARTEL:
	ld de,0798ah		;46d3   ; la fila del cartel
	ld bc,001f2h		;46d6   ; 0x1F caracteres en blanco
	call REPITE_BYTE_SEGURO		;46d9
ESPERA_AL_FIN:
	ld a,(0e162h)		;46dc   ; hasta que se calle la musica
	or a			;46df
	jr nz,ESPERA_AL_FIN		;46e0
	pop bc			;46e2
	ld a,b			;46e3
	ld (0e021h),a		;46e4   ; deja apuntado quien sigue
	cp 003h		;46e7
	jr z,FIN_DE_LA_PARTIDA		;46e9   ; con los dos fuera se acabo del todo
	and 001h		;46eb
	ld (0e011h),a		;46ed   ; y con uno, ese pasa a ser el jugador
	ld hl,0e02ch		;46f0
	bit 0,(hl)		;46f3   ; si al jugador 1 le quedaba intento
	jp nz,L_474E		;46f5
	inc hl			;46f8
	bit 0,(hl)		;46f9   ; o al 2
	jp nz,L_474E		;46fb
	jp SIGUIENTE_RONDA		;46fe   ; se sigue jugando
FIN_DE_LA_PARTIDA:
	call PINTA_LOS_TANTOS_GANADOS		;4701   ; los tantos finales
	ld a,003h		;4704   ; tres puntos de espera
	call ESPERA_PUNTOS		;4706
	jp ARRANQUE_DE_LA_PRESENTACION		;4709   ; y a la presentacion
CUADRO_DE_LAS_PRUEBAS_DE_TIEMPO:
	ld a,(0e029h)		;470c
	rlca			;470f   ; MEDIDO: aqui solo se entra en la demo. El bit 7 de 0xE029 esta puesto tambien en partida, pero entonces manda 0xE002 y este trozo no corre
	jp nc,MIRA_EL_FIN_DEL_INTENTO		;4710
	ld hl,0e0a1h		;4713   ; la marca de la maquina
	ld de,078b4h		;4716   ; en su casilla
	call PINTA_UNA_CIFRA_SEGURA		;4719
	ld de,078b7h		;471c   ; y en la de al lado
	call PINTA_UNA_CIFRA_SEGURA		;471f
MIRA_EL_FIN_DEL_INTENTO:
	ld hl,0e023h		;4722
	ld a,(0e02ch)		;4725   ; bit 0 de 0xE02C: el jugador 1 ha llegado
	rrca			;4728
	jr c,SUBE_EL_INTENTO_DE_TIEMPO		;4729
	inc hl			;472b   ; si no, se mira el 2
	ld a,(0e02dh)		;472c
	rrca			;472f
	jr nc,MIRA_EL_FIN_DEL_TIRO		;4730
SUBE_EL_INTENTO_DE_TIEMPO:
	xor a			;4732
	ld (0e003h),a		;4733   ; deja de pintar el marcador
	inc (hl)			;4736   ; sube el intento
	ld b,(hl)			;4737
	ld de,078a7h		;4738   ; la fila del cartel
	ld a,(0e02ch)		;473b
	rrca			;473e
	jr c,PINTA_EL_CARTEL_DE_TIEMPO		;473f   ; en las pruebas impares va a la izquierda
	ld e,0c7h		;4741
PINTA_EL_CARTEL_DE_TIEMPO:
	ld c,0beh		;4743   ; caracter 0xBE
	call REPITE_BYTE_SEGURO		;4745
	ld a,(hl)			;4748   ; con tres intentos gastados se acabo
	cp 003h		;4749
	jp z,SE_ACABO_LA_PARTIDA		;474b
L_474E:
	xor a			;474e
	ld l,a			;474f
	ld h,a			;4750
	ld (0e02ch),hl		;4751
	ld (0e022h),a		;4754
	jp PINTA_EL_TURNO		;4757   ; y a montar la prueba otra vez
MIRA_EL_FIN_DEL_TIRO:
	ld a,(0e02eh)		;475a
	rrca			;475d   ; bit 0 de 0xE02E: el tiro ha acabado
	jp nc,MIRA_SI_SE_ACABO_LA_PRUEBA		;475e
	ld hl,0e0a9h		;4761   ; la marca que ha salido
	ld de,0e06ah		;4764
	push de			;4767
	call COPIA_DOS_BYTES		;4768   ; a la casilla de pintado del jugador 1
	pop hl			;476b
	ld de,0e08fh		;476c
	call COPIA_DOS_BYTES		;476f   ; y a la del 2
	ld hl,0e0a5h		;4772   ; el tiempo del tiro
	ld e,07ah		;4775
	push de			;4777
	call COPIA_DOS_BYTES		;4778
	pop hl			;477b
	ld e,094h		;477c
	call COPIA_DOS_BYTES		;477e
	ld de,078a5h		;4781   ; la fila del reloj
	ld bc,00a00h		;4784   ; diez caracteres en blanco
	call REPITE_BYTE_SEGURO		;4787
	ld e,0c5h		;478a   ; y la del segundo jugador
	ld b,00ah		;478c
	call REPITE_BYTE_SEGURO		;478e
	ld de,0e0abh		;4791   ; la marca a batir
	ld hl,0e020h		;4794
	set 7,(hl)		;4797   ; bit 7 de 0xE020, que aqui hace de "clasifica"
	ld l,0a7h		;4799
	ld b,003h		;479b
	call COMPARA_N_BYTES		;479d   ; compara los tres bytes
	jr nc,REPARTE_EL_RESULTADO		;47a0
	ld hl,0e020h		;47a2   ; y si no llega, se baja
	res 7,(hl)		;47a5
REPARTE_EL_RESULTADO:
	ld hl,0e052h		;47a7   ; la marca de este intento
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;47aa
	ex de,hl			;47ad
	ld hl,0e0aah		;47ae
	push de			;47b1
	di			;47b2
	ld a,003h		;47b3   ; resultado 3 de entrada
	ld (0e02ah),a		;47b5
	ld a,0b9h		;47b8   ; caracter 0xB9, el de fallo
	ld (0e091h),a		;47ba
	call COMPARA_TRES_BYTES		;47bd   ; compara con la marca a batir
	jr c,REPARTE_EL_DEL_JUGADOR_2		;47c0   ; si no llega, se queda con el fallo
	ld a,0bah		;47c2   ; caracter 0xBA, el de clasificado
	ld (0e091h),a		;47c4
	ld a,001h		;47c7
	ld (0e02ah),a		;47c9   ; resultado 1
	inc a			;47cc
	call PIDE_UN_SONIDO		;47cd   ; sonido 2: la fanfarria
	ld hl,0e020h		;47d0
	set 0,(hl)		;47d3   ; y le pone su bit de clasificado
REPARTE_EL_DEL_JUGADOR_2:
	pop de			;47d5
	ld hl,0e0a6h		;47d6
	ld a,003h		;47d9
	ld (0e02bh),a		;47db   ; lo mismo para el jugador 2
	ld a,0b9h		;47de
	ld (0e096h),a		;47e0
	call COMPARA_TRES_BYTES		;47e3
	jr c,REPARTE_LOS_TANTOS		;47e6
	ld a,0bah		;47e8
	ld (0e096h),a		;47ea
	ld a,001h		;47ed
	ld (0e02bh),a		;47ef
	inc a			;47f2
	call PIDE_UN_SONIDO		;47f3   ; sonido 2
	ld hl,0e020h		;47f6
	set 1,(hl)		;47f9
REPARTE_LOS_TANTOS:
	ld hl,0e02ah		;47fb
	ld a,(hl)			;47fe   ; el resultado del jugador 1
	dec a			;47ff
L_4800:
	jr nz,PINTA_LAS_DOS_MARCAS		;4800   ; con resultado 1 no se toca
	inc hl			;4802
	ld a,(hl)			;4803
MIRA_AL_SEGUNDO:
	dec a			;4804
	jr nz,PINTA_LAS_DOS_MARCAS		;4805
	ld a,(0e020h)		;4807   ; bit 7 de 0xE020
	dec hl			;480a
	inc (hl)			;480b   ; sube el resultado del jugador 1
	rlca			;480c
	jr c,PINTA_LAS_DOS_MARCAS		;480d
	dec (hl)			;480f
	inc hl			;4810
	inc (hl)			;4811   ; o el del 2
PINTA_LAS_DOS_MARCAS:
	ei			;4812
	ld hl,0e02eh		;4813
	res 0,(hl)		;4816   ; baja la bandera de intento acabado
	ld hl,0e08fh		;4818   ; la marca del jugador 1
	ld de,078a7h		;481b   ; en su casilla
	call PINTA_MARCA_Y_UNIDAD		;481e
	ld hl,0e094h		;4821   ; y la del 2
	ld de,078c7h		;4824
	call PINTA_MARCA_Y_UNIDAD		;4827
	ld hl,0e042h		;482a   ; la mejor marca de la prueba
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;482d
	ex de,hl			;4830
	ld hl,0e0a6h		;4831
	ld a,(0e021h)		;4834   ; el jugador 1 sigue en juego
	rrca			;4837
	jr c,ELIGE_LA_MARCA_A_COMPARAR		;4838
	ld hl,0e0aah		;483a
	rrca			;483d
	jr c,ELIGE_LA_MARCA_A_COMPARAR		;483e
	ld a,(0e020h)		;4840   ; bit 7 de 0xE020
	rlca			;4843
	jr nc,ELIGE_LA_MARCA_A_COMPARAR		;4844
	ld hl,0e0a6h		;4846
ELIGE_LA_MARCA_A_COMPARAR:
	call COMPARA_TRES_BYTES		;4849   ; compara la marca con el record
	jp nc,GUARDA_EL_RECORD_NUEVO		;484c   ; si lo bate, se apunta
	jp MIRA_SI_SE_ACABO_LA_PRUEBA		;484f
CASILLA_DEL_CARTEL:
	ld hl,0e091h		;4852   ; la del jugador 1
	call A_QUIEN_LE_TOCA		;4855   ; mira a quien le toca
	ret z			;4858
	ld hl,0e096h		;4859   ; y si es el 2, la suya
	ret			;485c
ES_LA_DEMO:
	ld a,(0e002h)		;485d   ; devuelve Z cuando la partida es de verdad; con 0xE002 puesto corre la demo
	or a			;4860
	ret			;4861
PINTA_LOS_TANTOS_GANADOS:
	ld hl,0e02ch		;4862
	bit 0,(hl)		;4865   ; con el jugador 1 aun en el intento
	jr nz,BORRA_LAS_DOS_FILAS		;4867
	inc hl			;4869
	bit 0,(hl)		;486a   ; o el 2
	jr nz,BORRA_LAS_DOS_FILAS		;486c
	call PUNTUA_EL_INTENTO		;486e   ; no se cuentan todavia
BORRA_LAS_DOS_FILAS:
	ld de,078a7h		;4871   ; la fila del jugador 1
	push de			;4874
	ld bc,00900h		;4875   ; nueve caracteres en blanco
	call REPITE_BYTE_SEGURO		;4878
	ld de,078c7h		;487b   ; y la del 2
	ld b,009h		;487e
	call REPITE_BYTE_SEGURO		;4880
	pop de			;4883
	ld hl,0e089h		;4884   ; los tantos del jugador 1
	ld a,(0e021h)		;4887
	ld b,a			;488a
	ld a,(0e022h)		;488b   ; quien pasa de ronda
	or a			;488e
	jr z,MIRA_SI_PINTA_A_LOS_DOS		;488f   ; nadie: se pintan los dos
	dec a			;4891
	jr nz,MIRA_SI_PINTA_AL_JUGADOR_2		;4892
	bit 1,b		;4894
	jr z,PINTA_LOS_DOS		;4896
	jr PINTA_UNOS_TANTOS		;4898
MIRA_SI_PINTA_AL_JUGADOR_2:
	ld hl,0e08ch		;489a
	dec a			;489d   ; con 0xE022 a 1 pinta la fila del jugador 2
	jr nz,PINTA_LOS_DOS		;489e
	ld de,078c7h		;48a0   ; y su casilla
	bit 0,b		;48a3   ; mientras el jugador 1 siga en juego
	jr z,PINTA_LOS_DOS		;48a5
	jr PINTA_UNOS_TANTOS		;48a7
MIRA_SI_PINTA_A_LOS_DOS:
	bit 1,b		;48a9   ; el jugador 2 sigue en juego
	jr nz,PINTA_UNOS_TANTOS		;48ab
	ld hl,0e08ch		;48ad   ; su fila del marcador
	ld de,078c7h		;48b0   ; y su casilla
	bit 0,b		;48b3   ; y el 1 tambien
	jr nz,PINTA_UNOS_TANTOS		;48b5
PINTA_LOS_DOS:
	ld hl,0e089h		;48b7   ; los tantos del jugador 1
	ld de,078a7h		;48ba   ; en su fila
	ld b,003h		;48bd
	call PINTA_CIFRAS_SEGURAS		;48bf
	ld hl,0e08ch		;48c2
	ld de,078c7h		;48c5
PINTA_UNOS_TANTOS:
	ld b,003h		;48c8
	call PINTA_CIFRAS_SEGURAS		;48ca   ; tres bytes en BCD
	ld a,(0e021h)		;48cd
	rrca			;48d0
	jr nc,SUMA_LOS_DEL_JUGADOR_1		;48d1   ; el jugador 1 sigue
	ld a,(0e022h)		;48d3
	dec a			;48d6
	jr z,SUMA_LOS_DEL_JUGADOR_1		;48d7
	cp 002h		;48d9
	jr nz,SUMA_LOS_DEL_JUGADOR_2		;48db
SUMA_LOS_DEL_JUGADOR_1:
	ld hl,0e089h		;48dd   ; le suma los tantos del intento
	ld de,0e085h		;48e0
	call SUMA_TRES_BYTES_BCD		;48e3
SUMA_LOS_DEL_JUGADOR_2:
	ld a,(0e021h)		;48e6
	bit 1,a		;48e9   ; el jugador 2 sigue en juego
	jr z,SUMA_LOS_TANTOS_DEL_2		;48eb
	ld a,(0e022h)		;48ed   ; quien pasa de ronda
	sub 002h		;48f0   ; con 2 se le suman al 2
	jr z,SUMA_LOS_TANTOS_DEL_2		;48f2
	dec a			;48f4   ; y con 3, a los dos
	jr nz,PASA_LOS_TANTOS_A_LA_CUENTA		;48f5
SUMA_LOS_TANTOS_DEL_2:
	ld hl,0e08ch		;48f7   ; los tantos del jugador 2
	ld de,0e088h		;48fa   ; a su cuenta
	call SUMA_TRES_BYTES_BCD		;48fd   ; y al jugador 2 los suyos
PASA_LOS_TANTOS_A_LA_CUENTA:
	ld de,0e082h		;4900   ; la cuenta del jugador 1
	ld hl,0e085h		;4903
	ld b,002h		;4906
UNA_CUENTA_DE_TANTOS:
	push bc			;4908
	push de			;4909
	ld b,003h		;490a   ; compara la cuenta de este intento con la del anterior
	call COMPARA_N_BYTES		;490c
	jr nc,SIGUIENTE_JUGADOR		;490f
	inc de			;4911
	inc hl			;4912
	ld bc,00003h		;4913
	ldir		;4916   ; y se queda con la mayor
SIGUIENTE_JUGADOR:
	ld hl,0e088h		;4918
	pop de			;491b
	pop bc			;491c
	djnz UNA_CUENTA_DE_TANTOS		;491d
	ld a,006h		;491f   ; seis puntos de espera
	call ESPERA_PUNTOS		;4921
	xor a			;4924
	ld (0e022h),a		;4925   ; se acabo el reparto
	call BORRA_LA_FILA_DE_LA_MARCA		;4928   ; borra la fila de la marca
	jp PINTA_LOS_TANTOS		;492b   ; y vuelve a pintar los tantos
SUMA_TRES_BYTES_BCD:
	ld a,(hl)			;492e   ; los tres bytes que hay que sumar
	inc hl			;492f
	ld b,(hl)			;4930
	inc hl			;4931
	ld c,(hl)			;4932
	inc hl			;4933
	ex de,hl			;4934
	jp SUMA_BCD_DE_TRES_BYTES		;4935   ; y a la suma en BCD
MONTA_LOS_ACTORES:
	ld hl,04f47h		;4938   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | el guion del marcador de esta prueba
	call CASILLA_DE_LA_PRUEBA		;493b
	call GUION_CORTO		;493e
	ld ix,0e120h		;4941   ; el atleta del jugador que juega
	call L_5197		;4945   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | con sus dos partes
	ld ix,0e130h		;4948   ; el del otro jugador
	call L_5197		;494c
	ld ix,0e140h		;494f   ; el objeto que vuela
	call L_5192		;4953
	ld ix,0e150h		;4956   ; y el segundo objeto
	call L_5192		;495a
	ret			;495d
SALTA_A_LA_FILA_DE_LA_PRUEBA:
	ld a,(0e016h)		;495e   ; la prueba en curso
SALTA_N_FILAS_DE_TRES:
	dec a			;4961
	ret z			;4962   ; la primera no salta nada
	ld b,a			;4963
SALTA_TRES:
	ld a,003h		;4964   ; tres bytes por fila
	call SUMA_A_A_HL		;4966
	djnz SALTA_TRES		;4969
	ret			;496b
ES_PRUEBA_DE_DISTANCIA:
	ld a,(0e016h)		;496c   ; el bit 1 de la prueba separa 2 y 3 (distancia) de 1 y 4 (tiempo)
	bit 1,a		;496f
	ret			;4971
ES_PRUEBA_IMPAR:
	ld a,(0e016h)		;4972   ; el bit 0 separa 1 y 3 de 2 y 4
	rrca			;4975
	ret			;4976
PINTA_DOS_CARACTERES:
	call PINTA_UNA_CIFRA_SEGURA		;4977   ; uno
	dec de			;497a   ; se echa dos atras
	dec de			;497b
	jp PINTA_UNA_CIFRA_SEGURA		;497c   ; y el otro
FILA_DEL_INTENTO:
	ld hl,0e025h		;497f   ; la del jugador 1
FILA_DEL_INTENTO_DE:
	call A_QUIEN_LE_TOCA		;4982   ; mira a quien le toca
	jp SUMA_A_A_HL		;4985   ; y si es el 2, salta una casilla
FILA_DEL_MARCADOR:
	ld hl,0e062h		;4988   ; la del jugador 1
FILA_DEL_MARCADOR_DE:
	call A_QUIEN_LE_TOCA		;498b
	ret z			;498e   ; el jugador 1 no salta
	ld a,010h		;498f   ; y el 2 salta 0x10
	jp SUMA_A_A_HL		;4991
COPIA_DOS_BYTES:
	ld bc,00002h		;4994
	ldir		;4997
	ret			;4999
BAJA_UNA_FILA:
	ld a,020h		;499a   ; una fila de la tabla de nombres son 0x20 caracteres
BAJA_HL_EN_DE:
	ex de,hl			;499c   ; suma A a DE, no a HL
	call SUMA_A_A_HL		;499d
	ex de,hl			;49a0
	ret			;49a1
PINTA_LOS_TANTOS:
	ld hl,0e080h		;49a2   ; los tantos del record de la partida
	ld de,07826h		;49a5   ; en la fila de arriba del marcador
	ld b,002h		;49a8   ; dos filas: record y jugador 1
	ld a,(0e010h)		;49aa
	or a			;49ad
	jr z,PINTA_UNA_FILA_DE_TANTOS		;49ae
	inc b			;49b0   ; con dos jugadores, tres
PINTA_UNA_FILA_DE_TANTOS:
	push bc			;49b1
	ld b,003h		;49b2   ; tres bytes en BCD
	call PINTA_CIFRAS_SEGURAS		;49b4
	call BAJA_UNA_FILA		;49b7   ; y baja de fila
	pop bc			;49ba
	djnz PINTA_UNA_FILA_DE_TANTOS		;49bb
	ret			;49bd
CASILLA_DE_LA_PRUEBA:
	ld a,(0e016h)		;49be   ; la prueba, de 1 a 4
	ld b,a			;49c1
SALTA_UNA_PALABRA:
	inc hl			;49c2   ; dos bytes por casilla; AVANZA ANTES DE LEER, asi que la direccion que
	inc hl			;49c3   ; le pasan esta dos bytes antes de la casilla de la prueba 1
	djnz SALTA_UNA_PALABRA		;49c4
	ld e,(hl)			;49c6   ; y saca el puntero
	inc hl			;49c7
	ld d,(hl)			;49c8
	ex de,hl			;49c9
	ret			;49ca
PINTA_MARCA_Y_UNIDAD:
	call PINTA_MARCA_SIN_INTERRUPCION		;49cb   ; los tres grupos de cifras
	inc de			;49ce   ; tres caracteres mas alla
	inc de			;49cf
	inc de			;49d0
	ld b,001h		;49d1   ; va la unidad
	jp SUBE_BYTES_SEGURO		;49d3
PINTA_UNA_MARCA:
	call PINTA_UNA_CIFRA		;49d6   ; el primer grupo, dos cifras
	inc de			;49d9
	inc de			;49da
	push hl			;49db
	ld hl,050fah		;49dc   ; el separador de las de distancia
	ld b,002h		;49df
	call ES_PRUEBA_DE_DISTANCIA		;49e1   ; en las de tiempo
	jr nz,PINTA_EL_SEPARADOR		;49e4
	ld hl,0505ah		;49e6   ; el separador es otro
PINTA_EL_SEPARADOR:
	call SUBE_BYTES_EN_DE		;49e9
	pop hl			;49ec
	inc de			;49ed   ; y detras, el ultimo grupo
	inc de			;49ee
	jp PINTA_UNA_CIFRA		;49ef
PINTA_MARCA_SIN_INTERRUPCION:
	di			;49f2   ; escribir en VRAM y dejar entrar la interrupcion no se llevan bien
	call PINTA_UNA_MARCA		;49f3
	ei			;49f6
	ret			;49f7
LEE_EL_JOYSTICK:
	ld a,00fh		;49f8   ; registro 15 del PSG: elige que puerto se lee
	call 00093h		;49fa   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;49fd   ; y el 14 lo devuelve
	call 00096h		;49ff   ; BIOS RDPSG - Reads value from PSG-register
	cpl			;4a02   ; el PSG devuelve los bits al reves
	ret			;4a03
LEE_LOS_MANDOS_DE_LOS_DOS:
	ld b,002h		;4a04   ; los dos jugadores
	ld hl,0e008h		;4a06
	ld a,(0e004h)		;4a09   ; con 0xE004 puesto se juega con joystick
	or a			;4a0c
	jr z,LEE_EL_TECLADO		;4a0d
	ld e,08fh		;4a0f   ; puerto A del joystick
LEE_UN_JOYSTICK:
	ld a,00fh		;4a11
	call LEE_EL_JOYSTICK		;4a13
	and 018h		;4a16   ; los dos botones
	rrca			;4a18
	rrca			;4a19
	rrca			;4a1a
	ld (hl),a			;4a1b   ; en los dos bits de abajo
	ld hl,0e00ch		;4a1c   ; el hueco del jugador 2
	ld e,0cfh		;4a1f   ; y su puerto
	djnz LEE_UN_JOYSTICK		;4a21
	jr GUARDA_LOS_MANDOS		;4a23
LEE_EL_TECLADO:
	ld a,008h		;4a25   ; fila 8 del teclado
LEE_UNA_FILA:
	call 00141h		;4a27   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;4a2a   ; el bit 7 (derecha) y el 0 (espacio)
	and 081h		;4a2b
	rlca			;4a2d   ; juntos en los dos de abajo
	ld (hl),a			;4a2e
	ld hl,0e00ch		;4a2f
	ld a,005h		;4a32   ; y el jugador 2 juega con la fila 5
	djnz LEE_UNA_FILA		;4a34
GUARDA_LOS_MANDOS:
	ld b,002h		;4a36   ; los dos jugadores
	ld hl,0e008h		;4a38
GUARDA_UN_MANDO:
	ld a,(hl)			;4a3b   ; lo que habia antes
	inc hl			;4a3c
	cp (hl)			;4a3d   ; contra lo que hay ahora
	ld c,a			;4a3e
	jr nz,PASA_AL_SIGUIENTE_MANDO		;4a3f   ; si ha cambiado, no hay nada que hacer
	inc hl			;4a41
	srl (hl)		;4a42   ; y si no, se va gastando la cuenta de repeticion
	ld (hl),a			;4a44
	inc hl			;4a45
	jr nc,REPITE_EL_MANDO		;4a46
	and 002h		;4a48
REPITE_EL_MANDO:
	ld (hl),a			;4a4a
	dec hl			;4a4b
	dec hl			;4a4c
PASA_AL_SIGUIENTE_MANDO:
	ld (hl),c			;4a4d
	ld hl,0e00ch		;4a4e
	djnz GUARDA_UN_MANDO		;4a51
	ret			;4a53
LEE_LOS_MANDOS:
	ld b,002h		;4a54   ; los dos puertos de joystick
	ld e,08fh		;4a56   ; el puerto A
LEE_UN_PUERTO:
	call LEE_EL_JOYSTICK		;4a58
	and 03fh		;4a5b   ; los seis bits utiles
	ld (0e005h),a		;4a5d
	or a			;4a60
	ret nz			;4a61   ; con algo pulsado ya vale
	ld e,0cfh		;4a62   ; y si no, el puerto B
	djnz LEE_UN_PUERTO		;4a64
	ld e,000h		;4a66   ; sin joystick se prueba el teclado
	ld hl,0e005h		;4a68
	ld a,007h		;4a6b   ; fila 7: la F5
	call 00141h		;4a6d   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;4a70
	bit 6,a		;4a71
	jr z,LEE_LA_FILA_8_DEL_TECLADO		;4a73
	set 5,e		;4a75   ; en el bit 5
LEE_LA_FILA_8_DEL_TECLADO:
	ld a,008h		;4a77   ; fila 8: espacio y cursores
	call 00141h		;4a79   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix
	cpl			;4a7c
	bit 0,a		;4a7d
	jr z,JUNTA_LOS_CURSORES		;4a7f   ; espacio en el bit 4
	set 4,e		;4a81
JUNTA_LOS_CURSORES:
	and 060h		;4a83   ; arriba y abajo
	rrca			;4a85   ; bajados a los dos bits de abajo
	rrca			;4a86
	rrca			;4a87
	rrca			;4a88
	rrca			;4a89
	or e			;4a8a
	ld (0e005h),a		;4a8b
	ret			;4a8e
MUEVE_LA_FLECHA:
	ld hl,0e01ch		;4a8f
	ld a,(0e005h)		;4a92   ; sin nada pulsado se suelta el antirrebote
	or a			;4a95
	jr nz,MIRA_LA_TECLA		;4a96
	ld (hl),a			;4a98
	ret			;4a99
MIRA_LA_TECLA:
	bit 0,(hl)		;4a9a   ; con el antirrebote puesto no se repite
	ret nz			;4a9c
	ld a,(0e005h)		;4a9d
	and 030h		;4aa0   ; espacio o F5
	or a			;4aa2
	scf			;4aa3   ; acarreo: han elegido
	ret nz			;4aa4
	ld a,(0e005h)		;4aa5
	and 003h		;4aa8   ; arriba o abajo
	set 0,(hl)		;4aaa   ; y baja el antirrebote
	dec a			;4aac   ; abajo va por el otro lado
	jr nz,FLECHA_ABAJO		;4aad
	dec hl			;4aaf
	ld a,(hl)			;4ab0   ; la linea elegida
	dec a			;4ab1
	or a			;4ab2   ; de la 1 se pasa a la 4
	jr nz,GUARDA_LA_LINEA_DE_ARRIBA		;4ab3
	ld a,004h		;4ab5
GUARDA_LA_LINEA_DE_ARRIBA:
	ld (hl),a			;4ab7
	dec hl			;4ab8
	dec hl			;4ab9
	ld a,(hl)			;4aba   ; y la fila de VRAM sube 0x40, o sea dos filas
	sub 040h		;4abb
	ld (hl),a			;4abd
	jr PINTA_LA_FLECHA		;4abe
FLECHA_ABAJO:
	dec hl			;4ac0
	ld a,(hl)			;4ac1   ; la linea elegida
	inc a			;4ac2
	cp 005h		;4ac3   ; de la 4 se pasa a la 1
	jr nz,GUARDA_LA_LINEA_DE_ABAJO		;4ac5
	ld a,001h		;4ac7
GUARDA_LA_LINEA_DE_ABAJO:
	ld (hl),a			;4ac9
	dec hl			;4aca
	dec hl			;4acb
	ld a,(hl)			;4acc   ; y la fila baja dos
	add a,040h		;4acd
	ld (hl),a			;4acf
PINTA_LA_FLECHA:
	di			;4ad0
	ld hl,0e019h		;4ad1   ; la fila de VRAM de la linea elegida
	ld e,(hl)			;4ad4
	inc hl			;4ad5
	ld d,(hl)			;4ad6
	ld hl,04aebh		;4ad7   ; los tres pares de caracteres de la flecha
PINTA_UNA_FILA_DE_LA_FLECHA:
	ld a,(hl)			;4ada
	cp 0ffh		;4adb   ; el 0xFF cierra la lista
	ret z			;4add
	ld b,002h		;4ade   ; dos caracteres por fila
	di			;4ae0
	call SUBE_BYTES_EN_DE		;4ae1
	ei			;4ae4
	ld a,040h		;4ae5   ; y baja una fila
	add a,e			;4ae7
	ld e,a			;4ae8
	jr PINTA_UNA_FILA_DE_LA_FLECHA		;4ae9

; ----------------------------------------------------------------------
; DATOS marca_del_menu: La flecha que senala la linea elegida del menu: tres
;   filas de dos caracteres y un 0xFF de fin. La pinta 0x4AD0 en la direccion
;   de VRAM guardada en 0xE019, bajando 0x40 por fila.
;   0x4aeb..0x4af2  (7 bytes)
DATA_marca_del_menu:
	defb 000h,000h	; 4aeb
	defb 0b6h,0b7h	; 4aed
	defb 000h,000h	; 4aef
	defb 0ffh	; 4af1

; ======================================================================
; CODIGO 0x4af2..0x4e77  (901 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  LOS INTERPRETES DE PANTALLA  ==========
; ----------------------------------------------------------------------
PINTA_EL_MARCO_DEL_MENU:
	call LIMPIA_LA_TABLA_DE_NOMBRES		;4af2   ; limpia la tabla de nombres
	ld hl,04e8bh		;4af5   ; el guion del menu
	ld b,005h		;4af8   ; y sus cinco grupos: el marco y las cuatro lineas
PINTA_UN_GRUPO_DEL_MENU:
	push bc			;4afa
	call GUION_CORTO		;4afb
	pop bc			;4afe
	djnz PINTA_UN_GRUPO_DEL_MENU		;4aff
	ret			;4b01
GUION_CORTO:
	exx			;4b02   ; el puerto de datos del VDP, en el juego alterno
	ld a,(00006h)		;4b03
	ld c,a			;4b06
	exx			;4b07
	di			;4b08   ; nadie puede interrumpir mientras se escribe en VRAM
	call FIJA_LA_VRAM_DEL_GUION		;4b09   ; los dos primeros bytes son la direccion de VRAM
GUION_CORTO_UN_BYTE:
	inc hl			;4b0c
	ld a,(hl)			;4b0d
	cp 0feh		;4b0e   ; 0xFE abre una racha
	jr nz,GUION_CORTO_MIRA_EL_FIN		;4b10
GUION_CORTO_RACHA:
	inc hl			;4b12
	ld b,(hl)			;4b13   ; cuantas veces
	inc hl			;4b14
	ld a,(hl)			;4b15   ; y que byte
	call REPITE_BYTE		;4b16
	inc hl			;4b19
	ld a,(hl)			;4b1a
	cp 0feh		;4b1b   ; detras puede venir otra racha
	jr z,GUION_CORTO_RACHA		;4b1d
GUION_CORTO_MIRA_EL_FIN:
	cp 0ffh		;4b1f   ; 0xFF cierra el bloque
	jr z,GUION_CORTO_OTRO_BLOQUE		;4b21
	exx			;4b23
	out (c),a		;4b24   ; y cualquier otro byte va tal cual a la VRAM
	exx			;4b26
	jr GUION_CORTO_UN_BYTE		;4b27
GUION_CORTO_OTRO_BLOQUE:
	inc hl			;4b29
	ld a,(hl)			;4b2a
	cp 0ffh		;4b2b   ; dos 0xFF seguidos cierran el guion
	jr nz,GUION_CORTO		;4b2d   ; y si no, viene otro bloque detras
	inc hl			;4b2f
	ei			;4b30
	ret			;4b31
PINTA_UNA_CIFRA:
	ld b,001h		;4b32   ; un solo byte, o sea dos cifras
PINTA_CIFRAS:
	call FIJA_ESCRITURA		;4b34   ; fija la direccion de VRAM
PINTA_UN_BYTE_BCD:
	ld a,(hl)			;4b37
	ld c,a			;4b38
	call CIFRA_DE_ARRIBA		;4b39   ; la cifra de arriba
	ld a,c			;4b3c
	call CIFRA_A_CARACTER		;4b3d   ; y la de abajo
	inc hl			;4b40
	djnz PINTA_UN_BYTE_BCD		;4b41
	ret			;4b43
CIFRA_DE_ARRIBA:
	rrca			;4b44   ; el nibble alto al bajo
	rrca			;4b45
	rrca			;4b46
	rrca			;4b47
CIFRA_A_CARACTER:
	and 00fh		;4b48   ; se queda con el nibble
	or 0f0h		;4b4a   ; y los caracteres de las cifras empiezan en 0xF0
	push bc			;4b4c
	push af			;4b4d
	ld a,(00006h)		;4b4e   ; el puerto de datos del VDP
	ld c,a			;4b51
	pop af			;4b52
	out (c),a		;4b53
	pop bc			;4b55
	ret			;4b56
PINTA_UNA_CIFRA_SEGURA:
	ld b,001h		;4b57
PINTA_CIFRAS_SEGURAS:
	di			;4b59   ; con la interrupcion cerrada, que va a escribir en VRAM
	call PINTA_CIFRAS		;4b5a
	ei			;4b5d
	ret			;4b5e
CAMBIA_DE_JUGADOR:
	ld hl,0e011h		;4b5f   ; el jugador al que le toca
	ld b,(hl)			;4b62
	ld a,(0e010h)		;4b63   ; con un solo jugador no hay cambio
	or a			;4b66
	ret z			;4b67
	ld (hl),a			;4b68
	ld a,(0e021h)		;4b69   ; el jugador 1 sigue en juego
	rrca			;4b6c
	ret c			;4b6d   ; entonces le toca a el
	dec (hl)			;4b6e   ; y si no, se prueba con el 2
	rrca			;4b6f
	ret c			;4b70
	ld a,b			;4b71
	inc a			;4b72   ; y si tampoco, se alterna
	and 001h		;4b73
	ld (hl),a			;4b75
	ret			;4b76
PARPADEO_DEL_RESULTADO:
	call ES_LA_DEMO		;4b77   ; en la demo no hay nada que parpadear
	ret nz			;4b7a
	ld a,(0e014h)		;4b7b   ; con 0xE014 puesto se ensena el resultado grande
	or a			;4b7e
	jp nz,ENSENA_EL_RESULTADO_GRANDE		;4b7f
	ld hl,0e012h		;4b82   ; la cuenta atras del parpadeo
	dec (hl)			;4b85
	ret nz			;4b86
	ld (hl),020h		;4b87   ; medio segundo entre cambios
	inc hl			;4b89
	ld c,0bdh		;4b8a   ; caracter 0xBD, el del rotulo encendido
	ld a,(hl)			;4b8c
	or a			;4b8d
	jr z,PARPADEA_EL_ROTULO		;4b8e   ; con la cuenta a cero se apaga
	dec (hl)			;4b90
	dec (hl)			;4b91
	ld c,000h		;4b92   ; y el rotulo se pone en blanco
PARPADEA_EL_ROTULO:
	inc (hl)			;4b94
	ld de,078a5h		;4b95   ; la fila del rotulo
	call ES_PRUEBA_DE_DISTANCIA		;4b98   ; en las de distancia solo hay un rotulo
	jr z,PARPADEA_LOS_DOS_ROTULOS		;4b9b
	call A_QUIEN_LE_TOCA		;4b9d   ; en las de tiempo, el del jugador que juega
	jr z,PINTA_UN_ROTULO		;4ba0
	ld e,0c5h		;4ba2   ; o el del otro
PINTA_UN_ROTULO:
	ld b,001h		;4ba4
	call REPITE_BYTE_CON_CANDADO		;4ba6
	jp PINTA_LA_MARCA_DEL_ROTULO		;4ba9
PARPADEA_LOS_DOS_ROTULOS:
	push bc			;4bac
	ld b,000h		;4bad
	ld a,c			;4baf
	or a			;4bb0
	jr z,PINTA_LOS_DOS_ROTULOS		;4bb1
	ld bc,0bcbdh		;4bb3   ; con la cuenta a cero los dos rotulos en blanco
PINTA_LOS_DOS_ROTULOS:
	ld h,b			;4bb6   ; caracteres 0xBC y 0xBD, uno por jugador
	ld b,001h		;4bb7
	call REPITE_BYTE_CON_CANDADO		;4bb9
	ld de,078c5h		;4bbc   ; la fila del jugador 2
	ld c,h			;4bbf
	ld b,001h		;4bc0
	call REPITE_BYTE_CON_CANDADO		;4bc2
	pop bc			;4bc5
PINTA_LA_MARCA_DEL_ROTULO:
	ld a,c			;4bc6
	or a			;4bc7
	jr z,PINTA_LA_CASILLA_APAGADA		;4bc8
	ld c,0bbh		;4bca   ; caracter 0xBB, el de la casilla apagada
PINTA_LA_CASILLA_APAGADA:
	ld de,0787dh		;4bcc
	ld b,001h		;4bcf
	call REPITE_BYTE_CON_CANDADO		;4bd1
	ret			;4bd4
ENSENA_EL_RESULTADO_GRANDE:
	ld hl,0e001h		;4bd5   ; la espera, en puntos de 32 cuadros
	ld de,07833h		;4bd8   ; la fila del resultado
	bit 0,(hl)		;4bdb   ; mientras quede espera, se pinta
	jr nz,PINTA_EL_RESULTADO_GRANDE		;4bdd
	ld a,(hl)			;4bdf
	or a			;4be0
	jr nz,BORRA_EL_RESULTADO_GRANDE		;4be1   ; con la espera agotada
	ld (0e014h),a		;4be3   ; se acabo de ensenar
	ret			;4be6
BORRA_EL_RESULTADO_GRANDE:
	ld b,006h		;4be7   ; seis caracteres
	ld c,000h		;4be9
	call REPITE_BYTE_CON_CANDADO		;4beb
	ret			;4bee
PINTA_EL_RESULTADO_GRANDE:
	ld hl,0e041h		;4bef   ; la mejor marca de la prueba
	call SALTA_A_LA_FILA_DE_LA_PRUEBA		;4bf2
	jp PINTA_UNA_MARCA		;4bf5
SUMA_BCD_DE_TRES_BYTES:
	ld d,a			;4bf8   ; A lleva el byte alto, B el medio y C el bajo
	ld a,(hl)			;4bf9
	add a,c			;4bfa
	daa			;4bfb   ; en BCD desde el byte de abajo
	ld (hl),a			;4bfc
	dec hl			;4bfd
	ld a,(hl)			;4bfe
	adc a,b			;4bff
	daa			;4c00
	ld (hl),a			;4c01
	dec hl			;4c02
	ld a,(hl)			;4c03
	adc a,d			;4c04
	daa			;4c05
	ld (hl),a			;4c06
	ret			;4c07
LIMPIA_LA_TABLA_DE_NOMBRES:
	di			;4c08
	ld de,07800h		;4c09   ; el principio de la tabla de nombres
	call FIJA_ESCRITURA		;4c0c
	ld h,003h		;4c0f   ; tres tercios
	xor a			;4c11
LIMPIA_UN_TERCIO:
	ld b,a			;4c12
	call REPITE_BYTE		;4c13   ; 256 caracteres a cero
	dec h			;4c16
	jr nz,LIMPIA_UN_TERCIO		;4c17
	ei			;4c19
	ret			;4c1a
COPIA_VRAM_A_VRAM:
	ld bc,00fffh		;4c1b   ; 0x1000 bytes, un tercio entero
	exx			;4c1e
	ld a,(00006h)		;4c1f   ; el puerto de datos
	ld d,a			;4c22
	ld a,(00007h)		;4c23   ; y el de direcciones
	ld e,a			;4c26
	exx			;4c27
COPIA_UN_BYTE_DE_VRAM:
	call FIJA_LECTURA		;4c28   ; fija la direccion de lectura
	inc de			;4c2b
	exx			;4c2c
	ld c,e			;4c2d   ; lee un byte
	in a,(c)		;4c2e
	exx			;4c30
	ex de,hl			;4c31
	push af			;4c32
	call FIJA_ESCRITURA		;4c33   ; fija la de escritura
	inc de			;4c36
	pop af			;4c37
	exx			;4c38
	ld c,d			;4c39
	out (c),a		;4c3a   ; y lo suelta
	exx			;4c3c
	ex de,hl			;4c3d
	dec bc			;4c3e
	ld a,b			;4c3f
	or c			;4c40
	jr nz,COPIA_UN_BYTE_DE_VRAM		;4c41
	ret			;4c43
ESPERA_PUNTOS:
	ld hl,0e001h		;4c44   ; A puntos de espera; cada punto son 32 cuadros, o sea 0,64 segundos
	ld (hl),a			;4c47   ; la interrupcion los va bajando
ESPERA_A_QUE_LLEGUE_A_CERO:
	ld a,(hl)			;4c48
	or a			;4c49
	jr nz,ESPERA_A_QUE_LLEGUE_A_CERO		;4c4a
	ret			;4c4c

; ----------------------------------------------------------------------
; ==========  LAS LETRAS GRANDES  ==========
; Un rotulo de letra grande no esta dibujado en la ROM: se monta. Se
; copian los glifos normales a 0xE230, se suben tal cual, y luego se dan
; TRES PASADAS que van sacando los dos bits altos de cada byte y
; metiendolos en el byte de ocho posiciones antes. Con eso una fila de
; ocho glifos da cuatro filas de patron: la letra sale al doble.
; ----------------------------------------------------------------------
MONTA_UN_ROTULO:
	call LLENA_EL_PAPEL		;4c4d   ; llena 0xE230 con los glifos del rotulo
	ex de,hl			;4c50   ; DE quedo en el final del papel
	ld de,00008h		;4c51
	or a			;4c54
	sbc hl,de		;4c55   ; ocho bytes antes
	ld a,(hl)			;4c57
	ld (hl),011h		;4c58   ; le pone la marca de fin
	push af			;4c5a
	ld hl,0e230h		;4c5b
	call SUBE_EL_PAPEL		;4c5e   ; y sube a la VRAM lo que queda por delante
	pop af			;4c61
	ld (hl),a			;4c62   ; devuelve el byte que habia pisado
	call ESTIRA_LAS_LETRAS		;4c63   ; y estira las letras
	ret			;4c66
LLENA_EL_PAPEL:
	ld de,0e230h		;4c67   ; el papel donde se monta el rotulo
	ld a,(hl)			;4c6a   ; el primer byte dice de que tipo es
	inc hl			;4c6b
	or a			;4c6c
	jr nz,ROTULO_DE_GLIFOS		;4c6d   ; tipo 0: bytes tal cual
	ld c,(hl)			;4c6f   ; cuantos bytes salen
ROTULO_UN_BYTE:
	inc hl			;4c70
	ld a,(hl)			;4c71
	cp 011h		;4c72   ; 0x11 abre una racha
	jr z,ROTULO_RACHA		;4c74
	ld (de),a			;4c76
	inc de			;4c77
	dec c			;4c78
	jr nz,ROTULO_UN_BYTE		;4c79
ROTULO_FIN:
	ld a,011h		;4c7b   ; la marca de fin del papel
	ld (de),a			;4c7d
	ret			;4c7e
ROTULO_RACHA:
	inc hl			;4c7f
	ld b,(hl)			;4c80   ; cuantas veces
	inc hl			;4c81
ROTULO_REPITE:
	ld a,(hl)			;4c82
	ld (de),a			;4c83
	inc de			;4c84
	dec c			;4c85   ; la cuenta manda sobre la racha
	jr z,ROTULO_FIN		;4c86
	djnz ROTULO_REPITE		;4c88
	jr ROTULO_UN_BYTE		;4c8a
ROTULO_DE_GLIFOS:
	ld b,(hl)			;4c8c   ; el indice del glifo
	push hl			;4c8d
	ld hl,073cfh		;4c8e   ; la fuente
	inc b			;4c91   ; el glifo 0 no salta nada
	dec b			;4c92
	jr z,COPIA_EL_GLIFO		;4c93
SALTA_UN_GLIFO:
	ld a,008h		;4c95   ; ocho bytes por glifo
	add a,l			;4c97
	ld l,a			;4c98
	jr nc,SIGUE_SALTANDO_GLIFOS		;4c99
	inc h			;4c9b
SIGUE_SALTANDO_GLIFOS:
	djnz SALTA_UN_GLIFO		;4c9c
COPIA_EL_GLIFO:
	ld bc,00008h		;4c9e   ; ocho bytes al papel
	ldir		;4ca1
	pop hl			;4ca3
	inc hl			;4ca4
	ld a,0ffh		;4ca5   ; 0xFF cierra la lista de glifos
	cp (hl)			;4ca7
	jr nz,ROTULO_DE_GLIFOS		;4ca8
	ld a,011h		;4caa   ; y se cierra el papel
	ld (de),a			;4cac
	inc hl			;4cad
	ret			;4cae
ESTIRA_LAS_LETRAS:
	ld b,003h		;4caf   ; tres pasadas
UNA_PASADA:
	push bc			;4cb1
	ld hl,0e230h		;4cb2   ; desde el principio del papel
UNA_FILA_DE_OCHO:
	ld b,008h		;4cb5   ; ocho bytes por fila
UN_BYTE_DE_LA_FILA:
	push bc			;4cb7
	xor a			;4cb8
	ld c,a			;4cb9   ; aqui se recogen los dos bits
	ld b,002h		;4cba   ; dos bits por byte y pasada
SACA_DOS_BITS:
	sla (hl)		;4cbc   ; saca el bit alto del byte
	rl c		;4cbe   ; y lo mete en C
	djnz SACA_DOS_BITS		;4cc0
	ld de,00008h		;4cc2
	or a			;4cc5
	sbc hl,de		;4cc6   ; ocho posiciones antes
	ld a,(hl)			;4cc8
	or c			;4cc9   ; alli se meten los dos bits
	ld (hl),a			;4cca
	add hl,de			;4ccb   ; y se vuelve al byte siguiente
	inc hl			;4ccc
	pop bc			;4ccd
	djnz UN_BYTE_DE_LA_FILA		;4cce
	ld a,011h		;4cd0   ; la marca cierra el papel
	cp (hl)			;4cd2
	jr nz,UNA_FILA_DE_OCHO		;4cd3
	ld de,00008h		;4cd5   ; otra vez ocho antes
	or a			;4cd8
	sbc hl,de		;4cd9
	ld a,(hl)			;4cdb
	push af			;4cdc
	ld (hl),011h		;4cdd   ; marca de fin provisional
	ld hl,0e230h		;4cdf
	call SUBE_EL_PAPEL		;4ce2   ; sube a la VRAM lo que quede por delante
	pop af			;4ce5
	ld (hl),a			;4ce6   ; devuelve el byte pisado
	add hl,de			;4ce7
	ld (hl),011h		;4ce8   ; y corre la marca ocho mas
	pop bc			;4cea
	djnz UNA_PASADA		;4ceb
	ld hl,0e230h		;4ced   ; al acabar, el papel se deja limpio
	ld bc,000a0h		;4cf0   ; sus 0xA0 bytes
	call LIMPIA_MEMORIA		;4cf3
	ret			;4cf6
SUBE_EL_PAPEL:
	ld b,008h		;4cf7   ; de ocho en ocho
SUBE_OCHO:
	ld a,(hl)			;4cf9
	push bc			;4cfa
	push af			;4cfb
	ld a,(00006h)		;4cfc   ; el puerto de datos del VDP
	ld c,a			;4cff
	pop af			;4d00
	out (c),a		;4d01
	pop bc			;4d03
	inc hl			;4d04
	djnz SUBE_OCHO		;4d05
	ld a,011h		;4d07
	cp (hl)			;4d09   ; hasta la marca de fin
	jr nz,SUBE_EL_PAPEL		;4d0a
	ret			;4d0c

; ----------------------------------------------------------------------
; ==========  EL GUION LARGO  ==========
; [N] y detras N ordenes. La primera de cada una dice de que tipo es:
; 0  bytes a VRAM, con 0x11 cuenta valor para las rachas
; 1  tiras de glifos de la fuente, subidos como patron
; 2  rotulos de letra grande
; 3  rellenos de un byte
; 4+ repetir un patron de ocho bytes N veces
; ----------------------------------------------------------------------
GUION_LARGO:
	ld b,(hl)			;4d0d   ; cuantas ordenes
	inc hl			;4d0e
UNA_ORDEN:
	push bc			;4d0f
	ld a,(hl)			;4d10   ; el tipo
	inc hl			;4d11   ; y detras van sus datos
	or a			;4d12
	jr z,ORDEN_DE_BYTES		;4d13   ; tipo 0
	dec a			;4d15
	jr z,ORDEN_DE_GLIFOS		;4d16   ; tipo 1
	dec a			;4d18
	jr z,ORDEN_DE_ROTULOS		;4d19   ; tipo 2
	dec a			;4d1b
	jr z,ORDEN_DE_RELLENOS		;4d1c   ; tipo 3
	jp ORDEN_DE_PATRON_REPETIDO		;4d1e   ; y cualquier otro va al tipo 4
SIGUIENTE_ORDEN:
	pop bc			;4d21
	djnz UNA_ORDEN		;4d22   ; una orden menos
	ret			;4d24
ORDEN_DE_BYTES:
	ld b,(hl)			;4d25   ; cuantos bloques
	inc hl			;4d26
UN_BLOQUE_DE_BYTES:
	push bc			;4d27
	call FIJA_LA_VRAM_DEL_GUION		;4d28   ; la direccion de VRAM
	inc hl			;4d2b
	ld c,(hl)			;4d2c   ; y cuantos bytes; cero significa 256
	inc hl			;4d2d
UN_BYTE_DEL_BLOQUE:
	ld a,(hl)			;4d2e
	cp 011h		;4d2f   ; 0x11 abre una racha
	jr z,RACHA_DE_BYTES		;4d31
	ex af,af'			;4d33
	exx			;4d34
	ld a,(00006h)		;4d35   ; el puerto de datos del VDP
	ld c,a			;4d38
	ex af,af'			;4d39
	out (c),a		;4d3a
	exx			;4d3c
	inc hl			;4d3d
	dec c			;4d3e
	jr nz,UN_BYTE_DEL_BLOQUE		;4d3f
SIGUIENTE_BLOQUE_DE_BYTES:
	pop bc			;4d41
	djnz UN_BLOQUE_DE_BYTES		;4d42
	jr SIGUIENTE_ORDEN		;4d44
RACHA_DE_BYTES:
	inc hl			;4d46
	ld b,(hl)			;4d47   ; cuantas veces
	inc hl			;4d48
	ld a,(hl)			;4d49   ; y que byte
	inc hl			;4d4a
SUELTA_LA_RACHA:
	ex af,af'			;4d4b
	exx			;4d4c
	ld a,(00006h)		;4d4d   ; el puerto de datos del VDP
	ld c,a			;4d50
	ex af,af'			;4d51
	out (c),a		;4d52
	exx			;4d54
	dec c			;4d55   ; la cuenta del bloque manda sobre la de la racha
	jr z,SIGUIENTE_BLOQUE_DE_BYTES		;4d56
	djnz SUELTA_LA_RACHA		;4d58   ; y mientras la racha aguante
	jr UN_BYTE_DEL_BLOQUE		;4d5a
ORDEN_DE_GLIFOS:
	ld b,(hl)			;4d5c   ; cuantos bloques
UN_BLOQUE_DE_GLIFOS:
	push bc			;4d5d
	inc hl			;4d5e
	call FIJA_LA_VRAM_DEL_GUION		;4d5f   ; la direccion de VRAM
	inc hl			;4d62
UN_GLIFO:
	ld b,(hl)			;4d63   ; el indice
	push hl			;4d64
	ld hl,073cfh		;4d65   ; la fuente
	ld a,b			;4d68
	or a			;4d69
	jr z,SUELTA_EL_GLIFO		;4d6a
SALTA_GLIFOS:
	ld a,008h		;4d6c   ; ocho bytes por glifo
	add a,l			;4d6e
	ld l,a			;4d6f
	jr nc,ACABA_DE_SALTAR_GLIFOS		;4d70
	inc h			;4d72
ACABA_DE_SALTAR_GLIFOS:
	djnz SALTA_GLIFOS		;4d73
SUELTA_EL_GLIFO:
	ld b,008h		;4d75   ; sus ocho bytes
	call SUBE_BYTES		;4d77
	pop hl			;4d7a
	inc hl			;4d7b
	ld a,0ffh		;4d7c
	cp (hl)			;4d7e   ; 0xFF cierra la tira
	jr nz,UN_GLIFO		;4d7f
	pop bc			;4d81
	djnz UN_BLOQUE_DE_GLIFOS		;4d82
	inc hl			;4d84
VUELVE_A_LA_SIGUIENTE_ORDEN:
	jr SIGUIENTE_ORDEN		;4d85
ORDEN_DE_ROTULOS:
	ld b,(hl)			;4d87   ; cuantos rotulos
	inc hl			;4d88
	call FIJA_LA_VRAM_DEL_GUION		;4d89   ; la direccion de VRAM, que vale para todos
	inc hl			;4d8c
UN_ROTULO:
	push bc			;4d8d
	ld e,(hl)			;4d8e   ; el puntero al rotulo
	inc hl			;4d8f
	ld d,(hl)			;4d90
	inc hl			;4d91
	push hl			;4d92
	ex de,hl			;4d93
	call MONTA_UN_ROTULO		;4d94   ; y a montarlo
	pop hl			;4d97
	pop bc			;4d98
	djnz UN_ROTULO		;4d99
	jr SIGUIENTE_ORDEN		;4d9b
ORDEN_DE_RELLENOS:
	ld b,(hl)			;4d9d   ; cuantos rellenos
	inc hl			;4d9e
	call FIJA_LA_VRAM_DEL_GUION		;4d9f   ; la direccion de VRAM
UN_RELLENO:
	push bc			;4da2
	inc hl			;4da3
	ld b,(hl)			;4da4   ; cuantas veces
	inc hl			;4da5
	ld a,(hl)			;4da6   ; y que byte
	call REPITE_BYTE		;4da7
	pop bc			;4daa
	djnz UN_RELLENO		;4dab
	inc hl			;4dad
	jr VUELVE_A_LA_SIGUIENTE_ORDEN		;4dae
ORDEN_DE_PATRON_REPETIDO:
	call FIJA_LA_VRAM_DEL_GUION		;4db0   ; la direccion de VRAM
	inc hl			;4db3
	ld b,(hl)			;4db4   ; cuantas veces
	inc hl			;4db5
	ld e,(hl)			;4db6   ; y de donde sale el patron
	inc hl			;4db7
	ld d,(hl)			;4db8
	push hl			;4db9
	push de			;4dba
	pop hl			;4dbb
REPITE_EL_PATRON:
	push bc			;4dbc
	push hl			;4dbd
	ld b,008h		;4dbe   ; ocho bytes cada vez, siempre los mismos
	call SUBE_BYTES		;4dc0
	pop hl			;4dc3
	pop bc			;4dc4
	djnz REPITE_EL_PATRON		;4dc5
	pop hl			;4dc7
	inc hl			;4dc8
	jr VUELVE_A_LA_SIGUIENTE_ORDEN		;4dc9
FIJA_LA_VRAM_DEL_GUION:
	ld d,(hl)			;4dcb   ; los guiones guardan la direccion de VRAM al reves, byte alto primero
	inc hl			;4dcc
	ld e,(hl)			;4dcd
	jp FIJA_ESCRITURA		;4dce
SUBE_CODIGOS_CORRELATIVOS:
	push af			;4dd1
	call FIJA_ESCRITURA		;4dd2   ; fija la direccion
	pop af			;4dd5
UN_CODIGO_MAS:
	ex af,af'			;4dd6
	exx			;4dd7
	ld a,(00006h)		;4dd8   ; el puerto de datos
	ld c,a			;4ddb
	ex af,af'			;4ddc
	out (c),a		;4ddd
	exx			;4ddf
	inc a			;4de0   ; cada caracter es el siguiente del anterior
	djnz UN_CODIGO_MAS		;4de1
	ex de,hl			;4de3
	ld de,00020h		;4de4   ; y al acabar baja una fila
	add hl,de			;4de7
	ex de,hl			;4de8
	ret			;4de9
LIMPIA_MEMORIA:
	push hl			;4dea
	pop de			;4deb   ; el clasico relleno con LDIR desplazado un byte
	inc de			;4dec
	ld (hl),000h		;4ded
	ldir		;4def
	ret			;4df1
BORRA_LA_FILA_DE_LA_MARCA:
	ld de,07b00h		;4df2   ; la fila 0x3B00 de la tabla de nombres
	ld bc,080cfh		;4df5   ; 0x80 caracteres a 0xCF
	jp REPITE_BYTE_SEGURO		;4df8
SUMA_A_A_HL:
	add a,l			;4dfb   ; con acarreo al byte alto
	ld l,a			;4dfc
	ret nc			;4dfd
	inc h			;4dfe
	ret			;4dff

; ----------------------------------------------------------------------
; ==========  FIJAR DIRECCION DE VRAM SIN QUE LA INTERRUPCION LA PISE
; El VDP lleva la direccion en un registro suyo, y la interrupcion
; tambien escribe. Estas rutinas borran 0xE01D, fijan la direccion y
; comprueban si la interrupcion ha entrado por en medio: si ha entrado,
; vuelven a fijarla. Es el mismo truco en las cuatro variantes.
; ----------------------------------------------------------------------
FIJA_ESCRITURA_CON_CANDADO:
	xor a			;4e00
	ld (0e01dh),a		;4e01   ; baja la marca de "ha entrado la interrupcion"
	inc a			;4e04
	ld (0e01eh),a		;4e05   ; y sube el candado
	ex de,hl			;4e08
	call 00053h		;4e09   ; BIOS SETWRT - Enables VDP to write | la BIOS fija la direccion de escritura
	di			;4e0c
	ex de,hl			;4e0d
	ld a,(0e01dh)		;4e0e   ; si la interrupcion se colo, se repite
	or a			;4e11
	jr nz,FIJA_ESCRITURA_CON_CANDADO		;4e12
	ld (0e01eh),a		;4e14   ; y al salir se quita el candado
	ret			;4e17
FIJA_LECTURA:
	xor a			;4e18
	ld (0e01dh),a		;4e19   ; baja la marca
	ex de,hl			;4e1c
	call 00050h		;4e1d   ; BIOS SETRD - Enables VDP to read | la BIOS fija la direccion de lectura
	di			;4e20
	ex de,hl			;4e21
	ld a,(0e01dh)		;4e22   ; y si se colo la interrupcion, otra vez
	or a			;4e25
	jr nz,FIJA_LECTURA		;4e26
	ret			;4e28
FIJA_ESCRITURA:
	xor a			;4e29
	ld (0e01dh),a		;4e2a   ; baja la marca
	ex de,hl			;4e2d
	call 00053h		;4e2e   ; BIOS SETWRT - Enables VDP to write | la BIOS fija la direccion de escritura
	di			;4e31
	ex de,hl			;4e32
	ld a,(0e01dh)		;4e33   ; y si se colo la interrupcion, otra vez
	or a			;4e36
	jr nz,FIJA_ESCRITURA		;4e37
	ret			;4e39
SUBE_BYTES_CON_DIRECCION:
	call FIJA_ESCRITURA_CON_CANDADO		;4e3a
SUBE_BYTES:
	push bc			;4e3d
	ld a,(00006h)		;4e3e   ; el puerto de datos del VDP
	ld c,a			;4e41
	ld a,(hl)			;4e42   ; byte a byte desde HL
	out (c),a		;4e43
	inc hl			;4e45
	pop bc			;4e46
	djnz SUBE_BYTES		;4e47
	ret			;4e49
SUBE_BYTES_EN_DE:
	call FIJA_ESCRITURA		;4e4a   ; fija la direccion y suelta B bytes
	jr SUBE_BYTES		;4e4d
REPITE_BYTE_CON_CANDADO:
	call FIJA_ESCRITURA_CON_CANDADO		;4e4f
	ld a,c			;4e52
REPITE_BYTE:
	push bc			;4e53
	push af			;4e54
	ld a,(00006h)		;4e55   ; el puerto de datos
	ld c,a			;4e58
	pop af			;4e59
	out (c),a		;4e5a   ; el mismo byte B veces
	pop bc			;4e5c
	djnz REPITE_BYTE		;4e5d
	ret			;4e5f
REPITE_BYTE_EN_DE:
	call FIJA_ESCRITURA		;4e60
	ld a,c			;4e63
	jr REPITE_BYTE		;4e64
A_QUIEN_LE_TOCA:
	ld a,(0e011h)		;4e66   ; devuelve Z si le toca al jugador 1
	or a			;4e69
	ret			;4e6a
SUBE_BYTES_SEGURO:
	di			;4e6b   ; escribir en VRAM con la interrupcion abierta sale mal
	call SUBE_BYTES_EN_DE		;4e6c
	ei			;4e6f
	ret			;4e70
REPITE_BYTE_SEGURO:
	di			;4e71
	call REPITE_BYTE_EN_DE		;4e72
	ei			;4e75
	ret			;4e76

; ----------------------------------------------------------------------
; DATOS registros_del_vdp: Los ocho registros del VDP tal cual los escribe
;   0x4110. Dan SCREEN 2 con nombres en 0x3800, color en 0x0000, patrones en
;   0x2000, atributos de sprite en 0x3B00 y patrones de sprite en 0x1800
;   (16x16, sin ampliar).
;   0x4e77..0x4e7f  (8 bytes)
DATA_registros_del_vdp:
	defb 002h,0e2h,00eh,07fh,007h,076h,003h,0e1h	; 4e77  .....v..

; ----------------------------------------------------------------------
; DATOS restos_sin_uso: Tres grupos de cuatro bytes con pinta de atributos de
;   sprite (y, x, patron, color). NADIE los lee: ningun puntero de la ROM cae
;   aqui y 0x4110 solo sube los ocho registros de arriba.
;   0x4e7f..0x4e8b  (12 bytes)
DATA_restos_sin_uso:
	defb 000h,070h,038h,070h	; 4e7f
	defb 000h,0a0h,038h,070h	; 4e83
	defb 000h,0f0h,038h,0f0h	; 4e87

; ----------------------------------------------------------------------
; DATOS pantalla_del_menu: Guion corto de SEIS bloques, y los cuatro PRIMEROS
;   colocan el LOGOTIPO del juego (filas 3-6, columnas 12-21); PLAY SELECT y
;   los cuatro numeros de la izquierda son los dos de detras, a VRAM 0x390B y
;   0x39AB. Medido ejecutando el guion al comparar las dos compilaciones del
;   cartucho (ver docs/es/COMPARATIVA-TRACK-AND-FIELD.md).
;   0x4e8b..0x4ed9  (78 bytes)
DATA_pantalla_del_menu:
	defb 078h,06ch,020h,021h,022h,023h,024h,025h	; 4e8b  xl !"#$%
	defb 026h,03fh,040h,0ffh,078h,08ch,030h,031h	; 4e93  &?@.x.01	DISCO: datos distintos del cartucho (desde 0x4E94, 39 bytes)
	defb 032h,033h,034h,035h,036h,041h,042h,0ffh	; 4e9b  23456AB.
	defb 078h,0ach,027h,028h,029h,022h,02ah,02bh	; 4ea3  x.'()"*+
	defb 02ch,02dh,02eh,02fh,0ffh,078h,0cch,037h	; 4eab  ,-./.x.7
	defb 038h,039h,032h,03ah,03bh,03ch,03dh,03eh	; 4eb3  892:.<=>
	defb 0ffh,079h,00bh,0eah,0ebh,0ech,0edh,0eeh	; 4ebb  .y......
	defb 0efh,000h,0f1h,0f9h,0f8h,0f4h,0ffh,079h	; 4ec3  .......y
	defb 0abh,0cfh,0cbh,0c0h,0d6h,000h,0d1h,0c4h	; 4ecb  ........
	defb 0cbh,0c4h,0c2h,0d2h,0ffh,0ffh	; 4ed3

; ----------------------------------------------------------------------
; DATOS linea_de_menu_1: "1PLAYER with JOYSTICK", en la fila 0x3A07 de la
;   tabla de nombres.
;   0x4ed9..0x4ef1  (24 bytes)
DATA_linea_de_menu_1:
	defb 07ah,007h,0a1h,0adh,0aeh,0afh,0b0h,0b1h	; 4ed9  z.......
	defb 0b2h,000h,000h,0b4h,0b5h,000h,0a7h,0a8h	; 4ee1  ........
	defb 0b0h,0b3h,0a9h,0aah,0abh,0ach,0ffh,0ffh	; 4ee9  ........

; ----------------------------------------------------------------------
; DATOS linea_de_menu_2: "2PLAYERS with JOYSTICK", en 0x3A47.
;   0x4ef1..0x4f09  (24 bytes)
DATA_linea_de_menu_2:
	defb 07ah,047h,0a2h,0adh,0aeh,0afh,0b0h,0b1h	; 4ef1  zG......
	defb 0b2h,0b3h,000h,0b4h,0b5h,000h,0a7h,0a8h	; 4ef9  ........
	defb 0b0h,0b3h,0a9h,0aah,0abh,0ach,0ffh,0ffh	; 4f01  ........

; ----------------------------------------------------------------------
; DATOS linea_de_menu_3: "1PLAYER with KEYBOARD", en 0x3A87.
;   0x4f09..0x4f21  (24 bytes)
DATA_linea_de_menu_3:
	defb 07ah,087h,0a1h,0adh,0aeh,0afh,0b0h,0b1h	; 4f09  z.......
	defb 0b2h,000h,000h,0b4h,0b5h,000h,0ach,0b1h	; 4f11  ........
	defb 0b0h,0a5h,0a8h,0afh,0b2h,0a6h,0ffh,0ffh	; 4f19  ........

; ----------------------------------------------------------------------
; DATOS linea_de_menu_4: "2PLAYERS with KEYBOARD", en 0x3AC7. El 0xFF 0xFF del
;   final le sirve tambien de casilla cero a la tabla de abajo.
;   0x4f21..0x4f39  (24 bytes)
DATA_linea_de_menu_4:
	defb 07ah,0c7h,0a2h,0adh,0aeh,0afh,0b0h,0b1h	; 4f21  z.......
	defb 0b2h,0b3h,000h,0b4h,0b5h,000h,0ach,0b1h	; 4f29  ........
	defb 0b0h,0a5h,0a8h,0afh,0b2h,0a6h,0ffh,0ffh	; 4f31  ........

; ----------------------------------------------------------------------
; DATOS tablas_por_prueba: Tres tablas de cuatro punteros, uno por prueba (1 a
;   4: 100 metros, longitud, martillo, 400 metros), leidas por
;   CASILLA_DE_LA_PRUEBA desde dos bytes antes: desde 0x4F37 (0x4269) el
;   rotulo de la pizarra (0x7A24, 0x7A2B, 0x7A32, 0x7A55); desde 0x4F3F
;   (0x4258) la lista de pantallas (0x7796, 0x785A, 0x785A, 0x7796); desde
;   0x4F47 (0x4938) el marcador (0x7810, 0x7987, 0x79D0, 0x7810)
;   0x4f39..0x4f51  (24 bytes)
DATA_tablas_por_prueba:
	defb 024h,07ah,02bh,07ah,032h,07ah,055h,07ah,096h,077h,05ah,078h,05ah,078h,096h,077h	; 4f39  $z+z2zUz.wZxZx.w	DISCO: datos distintos del cartucho (desde 0x4F3B, 4 bytes)
	defb 010h,078h,087h,079h,0d0h,079h,010h,078h	; 4f49  .x.y.y.x

; ======================================================================
; CODIGO 0x4f51..0x500c  (187 bytes)
; ======================================================================


PUNTUA_EL_INTENTO:
	ld hl,05024h		;4f51   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | la tabla de referencias
	ld a,(0e016h)		;4f54   ; la prueba en curso
	push af			;4f57
	dec a			;4f58
	call SUMA_A_A_HL		;4f59   ; una referencia por prueba
	ex de,hl			;4f5c   ; DE apunta a la referencia
	pop af			;4f5d
	bit 1,a		;4f5e
	jp nz,PUNTUA_POR_DISTANCIA		;4f60   ; pruebas 2 y 3: se puntua por distancia
	push de			;4f63   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,0e06bh		;4f64   ; la marca del jugador 1
	call REFERENCIA_MENOS_MARCA		;4f67   ; referencia menos marca, en BCD
	jr c,PUNTUA_AL_JUGADOR_2		;4f6a   ; si la marca se pasa, cero puntos
	ld hl,0e08ah		;4f6c   ; los puntos del jugador 1
	call GUARDA_Y_ESCALA		;4f6f
	call c,DOBLA_LOS_PUNTOS		;4f72   ; en las pruebas impares se dobla
PUNTUA_AL_JUGADOR_2:
	pop de			;4f75
	ld hl,0e07bh		;4f76   ; la marca del jugador 2
	call REFERENCIA_MENOS_MARCA		;4f79
	ret c			;4f7c
	ld hl,0e08dh		;4f7d   ; si se pasa, cero
	call GUARDA_Y_ESCALA		;4f80
	ret nc			;4f83
	jp DOBLA_LOS_PUNTOS		;4f84   ; y su doble en las impares
PUNTUA_POR_DISTANCIA:
	ld a,(de)			;4f87   ; la referencia
	ld b,a			;4f88
	ld a,(0e010h)		;4f89   ; con un solo jugador se salta el segundo
	or a			;4f8c
	jr z,PUNTUA_POR_DISTANCIA_AL_1		;4f8d
	push bc			;4f8f
	ld hl,0e07bh		;4f90   ; la marca del jugador 2
	call MARCA_MENOS_REFERENCIA		;4f93   ; marca menos referencia
	jr c,RECUPERA_LA_REFERENCIA		;4f96   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | si no llega, cero puntos
	ld hl,0e08dh		;4f98
	call GUARDA_Y_ESCALA		;4f9b
	call nc,MULTIPLICA_POR_DIECISEIS		;4f9e   ; en distancia hay que escalar aparte
	call DOBLA_LOS_PUNTOS		;4fa1
RECUPERA_LA_REFERENCIA:
	pop bc			;4fa4
PUNTUA_POR_DISTANCIA_AL_1:
	ld hl,0e06bh		;4fa5   ; la marca del jugador 1
	call MARCA_MENOS_REFERENCIA		;4fa8
	ret c			;4fab
	ld hl,0e08ah		;4fac
	call GUARDA_Y_ESCALA		;4faf
	call nc,MULTIPLICA_POR_DIECISEIS		;4fb2
	jp DOBLA_LOS_PUNTOS		;4fb5
MULTIPLICA_POR_DIECISEIS:
	xor a			;4fb8
	ld d,004h		;4fb9   ; cuatro desplazamientos
UN_DESPLAZAMIENTO:
	sla c		;4fbb   ; BC a la izquierda, y lo que se sale va a A
	rl b		;4fbd
	rla			;4fbf
	dec d			;4fc0
	jr nz,UN_DESPLAZAMIENTO		;4fc1
	push hl			;4fc3
	ld (hl),c			;4fc4   ; los tres bytes del resultado
	dec hl			;4fc5
	ld (hl),b			;4fc6
	dec hl			;4fc7
	ld (hl),a			;4fc8
	pop hl			;4fc9
	ret			;4fca
DOBLA_LOS_PUNTOS:
	ld a,(hl)			;4fcb   ; el byte de abajo
	add a,a			;4fcc
	daa			;4fcd
	ld (hl),a			;4fce
	ld b,002h		;4fcf   ; y los dos de arriba, con acarreo
DOBLA_UN_BYTE:
	dec hl			;4fd1
	ld a,(hl)			;4fd2   ; el byte siguiente, con el acarreo del anterior
	adc a,(hl)			;4fd3   ; sumarse a si mismo es doblar
	daa			;4fd4
	ld (hl),a			;4fd5
	djnz DOBLA_UN_BYTE		;4fd6
	ret			;4fd8
REFERENCIA_MENOS_MARCA:
	ld c,(hl)			;4fd9   ; la marca, dos bytes
	dec hl			;4fda
	ld b,(hl)			;4fdb
	xor a			;4fdc   ; cero menos la marca, en BCD
	sub c			;4fdd
	daa			;4fde
	ld c,a			;4fdf
	ld a,(de)			;4fe0   ; y la referencia por encima
	sbc a,b			;4fe1
	daa			;4fe2
	ld b,a			;4fe3
	ret			;4fe4
GUARDA_Y_ESCALA:
	ld (hl),b			;4fe5   ; deja la diferencia donde va
	inc hl			;4fe6
	ld (hl),c			;4fe7
	call ES_PRUEBA_DE_DISTANCIA		;4fe8   ; en las de distancia no se escala aqui
	jr nz,DEVUELVE_SI_ES_IMPAR		;4feb
	call MULTIPLICA_POR_DIECISEIS		;4fed   ; y en las de tiempo, por dieciseis
DEVUELVE_SI_ES_IMPAR:
	jp ES_PRUEBA_IMPAR		;4ff0
MARCA_MENOS_REFERENCIA:
	call ES_PRUEBA_IMPAR		;4ff3   ; en las pares se tira la cifra de abajo
	ld a,(hl)			;4ff6
	jr nc,GUARDA_LA_DIFERENCIA		;4ff7
	and 0f0h		;4ff9
GUARDA_LA_DIFERENCIA:
	ld c,a			;4ffb
	dec hl			;4ffc
	ld a,(hl)			;4ffd   ; y la diferencia contra la referencia
	sub b			;4ffe
	daa			;4fff
	ld b,a			;5000
	ret			;5001
COMPARA_TRES_BYTES:
	ld b,002h		;5002
COMPARA_N_BYTES:
	or a			;5004   ; acarreo limpio para la primera resta
UNA_RESTA:
	ld a,(de)			;5005   ; (DE) menos (HL) desde el byte de abajo; solo interesa el acarreo
	sbc a,(hl)			;5006
	dec hl			;5007
	dec de			;5008
	djnz UNA_RESTA		;5009
	ret			;500b

; ----------------------------------------------------------------------
; DATOS marcas_de_clasificacion: La marca que hay que batir en cada una de las
;   DOCE rondas, dos bytes en BCD. 0x4629 la lee con 2*(ronda-1). Salen 14.00
;   06.00 80.00 55.00 / 12.00 07.00 85.00 50.00 / 11.00 08.00 95.00 40.00: las
;   cuatro pruebas se repiten tres veces y cada vuelta aprieta.
;   0x500c..0x5024  (24 bytes)
DATA_marcas_de_clasificacion:
	defw 00014h	; 500c
	defw 00006h	; 500e
	defw 00080h	; 5010
	defw 00055h	; 5012
	defw 00012h	; 5014
	defw 00007h	; 5016
	defw 00085h	; 5018
	defw 00050h	; 501a
	defw 00011h	; 501c
	defw 00008h	; 501e
	defw 00095h	; 5020
	defw 00040h	; 5022

; ----------------------------------------------------------------------
; DATOS marca_de_referencia: La marca desde la que se cuentan los puntos, una
;   por prueba (0x4F4D del cartucho). En las de tiempo se resta de ella (0x15
;   en los 100 m, 0x60 en los 400); en las de distancia se resta ella del
;   resultado (0x03 en longitud, 0x30 en martillo).
;   0x5024..0x5028  (4 bytes)
DATA_marca_de_referencia:
	defb 015h,003h,030h,060h	; 5024

; ----------------------------------------------------------------------
; DATOS marco_del_marcador: El recuadro de arriba con SCORE, WORLD RECORD y
;   QUALIFY. Guion corto de ocho bloques.
;   0x5028..0x50f8  (208 bytes)
DATA_marco_del_marcador:
	defb 078h,000h,0a0h,07bh,083h,086h,086h,09bh	; 5028  x..{....
	defb 09ch,09dh,09eh,09fh,086h,086h,086h,087h	; 5030  ........
	defb 083h,086h,09ah,09dh,09eh,099h,098h,000h	; 5038  ........
	defb 09eh,09fh,09ch,09dh,09eh,098h,086h,087h	; 5040  ........
	defb 07dh,0a0h,0ffh,078h,020h,0a0h,07bh,084h	; 5048  }..x .{.
	defb 0c7h,0c8h,0feh,008h,000h,088h,084h,0feh	; 5050  ........
	defb 006h,000h,0deh,0dfh,0feh,006h,000h,088h	; 5058  ........
	defb 07dh,0a0h,0ffh,078h,040h,0a0h,07bh,084h	; 5060  }..x@.{.
	defb 0f1h,0cfh,0feh,008h,000h,088h,085h,0feh	; 5068  ........
	defb 00eh,086h,089h,07dh,0a0h,0ffh,078h,060h	; 5070  ...}..x`
	defb 0a0h,07bh,084h,0f2h,0cfh,0feh,008h,000h	; 5078  .{......
	defb 088h,000h,0e3h,0e4h,0e5h,0e6h,0e7h,0e8h	; 5080  ........
	defb 0e9h,000h,000h,000h,0deh,0dfh,000h,000h	; 5088  ........
	defb 000h,07dh,0a0h,0ffh,078h,080h,0a0h,07bh	; 5090  .}..x..{
	defb 085h,0feh,00ah,086h,089h,0feh,004h,000h	; 5098  ........
	defb 08ah,08dh,0feh,005h,090h,092h,095h,000h	; 50a0  ........
	defb 000h,000h,07dh,0a0h,0ffh,078h,0a0h,0a0h	; 50a8  ..}..x..
	defb 07bh,0f1h,0cfh,000h,000h,000h,0feh,003h	; 50b0  {.......
	defb 0bfh,000h,000h,0feh,006h,000h,08bh,08eh	; 50b8  ........
	defb 0f0h,0f0h,0e2h,0f0h,0f0h,093h,096h,000h	; 50c0  ........
	defb 000h,000h,07dh,0a0h,0ffh,078h,0c0h,0a0h	; 50c8  ..}..x..
	defb 07bh,0f2h,0cfh,000h,000h,000h,0feh,003h	; 50d0  {.......
	defb 0bfh,000h,000h,0feh,006h,000h,08ch,08fh	; 50d8  ........
	defb 0feh,005h,091h,094h,097h,000h,000h,000h	; 50e0  ........
	defb 07dh,0a0h,0ffh,078h,0e0h,0a0h,07ch,07fh	; 50e8  }..x..|.
	defb 0feh,01ah,081h,080h,07eh,0a0h,0ffh,0ffh	; 50f0  ....~...

; ----------------------------------------------------------------------
; DATOS rotulo_de_dos_jugadores: Lo que se anade al marcador cuando juegan
;   dos.
;   0x50f8..0x5115  (29 bytes)
DATA_rotulo_de_dos_jugadores:
	defb 078h,035h,0dch,0ddh,0ffh,078h,079h,0dch	; 50f8  x5...xy.
	defb 0ddh,0ffh,078h,090h,0feh,00dh,000h,0ffh	; 5100  ..x.....
	defb 078h,0a5h,0feh,018h,000h,0ffh,078h,0c5h	; 5108  x.....x.
	defb 0feh,018h,000h,0ffh,0ffh	; 5110

; ----------------------------------------------------------------------
; DATOS rotulo_de_intentos: La columna de TRY del marcador de las pruebas de
;   distancia.
;   0x5115..0x5137  (34 bytes)
DATA_rotulo_de_intentos:
	defb 078h,090h,0f1h,000h,0d2h,0d0h,0d6h,0feh	; 5115  x.......
	defb 008h,000h,0ffh,078h,0b0h,0f2h,000h,0d2h	; 511d  ...x....
	defb 0d0h,0d6h,0feh,008h,000h,0ffh,078h,0d0h	; 5125  ......x.
	defb 0f3h,000h,0d2h,0d0h,0d6h,0feh,008h,000h	; 512d  ........
	defb 0ffh,0ffh	; 5135

; ----------------------------------------------------------------------
; DATOS rotulo_de_fallo: Seis codigos de caracter que 0x433E y 0x44D0 del
;   cartucho escriben cuando un intento no vale.
;   0x5137..0x513d  (6 bytes)
DATA_rotulo_de_fallo:
	defb 000h,0c5h,0ceh,0d3h,0cbh,000h	; 5137

; ----------------------------------------------------------------------
; DATOS rotulo_de_unidad: Cuatro codigos de caracter que 0x4448 pone al lado
;   del resultado.
;   0x513d..0x5141  (4 bytes)
DATA_rotulo_de_unidad:
	defb 0dch,0ddh,0deh,0dfh	; 513d

; ----------------------------------------------------------------------
; DATOS rotulo_de_turno: Tres codigos de caracter que 0x4280 del cartucho pone
;   en 0x38A2 o en 0x38C2 segun a quien le toque.
;   0x5141..0x5144  (3 bytes)
DATA_rotulo_de_turno:
	defb 0c2h,0cfh,0d3h	; 5141

; ----------------------------------------------------------------------
; DATOS pantalla_de_fin_de_ronda: Guion corto de un bloque que 0x46AC del
;   cartucho saca al acabar la vuelta.
;   0x5144..0x5158  (20 bytes)
DATA_pantalla_de_fin_de_ronda:
	defb 079h,089h,000h,0f1h,0e4h,000h,000h,0eah	; 5144  y.......
	defb 0e6h,0ebh,0e8h,000h,0ech,0edh,0e8h,0e9h	; 514c  ........
	defb 000h,000h,0ffh,0ffh	; 5154

; ----------------------------------------------------------------------
; DATOS colores_de_los_sprites: Un color por cada uno de los 32 sprites; los
;   sube 0x434A del cartucho a la tabla de atributos con la Y a 0xD1, o sea
;   escondidos.
;   0x5158..0x5178  (32 bytes)
DATA_colores_de_los_sprites:
	defb 006h,006h,006h,006h,00bh,006h,00fh,00bh	; 5158  ........
	defb 001h,00bh,001h,006h,001h,007h,006h,00fh	; 5160  ........
	defb 006h,00fh,001h,001h,001h,001h,001h,001h	; 5168  ........
	defb 001h,001h,004h,009h,00bh,00fh,001h,001h	; 5170  ........

; ----------------------------------------------------------------------
; DATOS records_del_mundo: Los cuatro records del mundo, tres bytes en BCD por
;   prueba, copiados a 0xE040 por 0x40BC: 09.95 en los 100 m, 8.90 en
;   longitud, 83.98 en martillo y 43.86 en los 400 m. Son marcas reales, pero
;   ANTERIORES a la temporada de 1983: cuando el cartucho salio, los 9.95 y
;   los 83.98 ya estaban batidos. Ver docs/es/HALLAZGOS.md.
;   0x5178..0x5184  (12 bytes)
DATA_records_del_mundo:
	defb 000h,009h,095h	; 5178
	defb 000h,008h,090h	; 517b
	defb 000h,083h,098h	; 517e
	defb 000h,043h,086h	; 5181

; ======================================================================
; CODIGO 0x5184..0x5315  (401 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  LOS ACTORES  ==========
; Un actor es una ficha de dieciseis bytes en RAM (0xE120, 0xE130,
; 0xE140 y 0xE150) con: +0 banderas, +1 cuenta, +2 escalon, +6 columna
; dentro de la figura, +7/+8 direccion de VRAM, +9/+0A la ficha que le
; releva, +0B la fila de la tabla de ajuste, +0C columna calculada,
; +0D/+0E la figura y +0F cuantos caracteres se pintan.
; Las cuatro fichas van SEGUIDAS en memoria, y de ahi el truco: el bit 2
; hace que el actor empuje al de DELANTE y el bit 3 al de DETRAS,
; sumando o restando 0x11 al puntero. Asi se arrastran unos a otros.
; ----------------------------------------------------------------------
MUEVE_Y_PINTA_UN_ACTOR:
	push hl			;5184   ; IX apunta a la ficha
	pop ix		;5185
	inc hl			;5187
	ld a,(hl)			;5188   ; la cuenta
	cp 002h		;5189
	ret c			;518b   ; por debajo de dos no se mueve
	call ADELANTA_LA_ANIMACION		;518c   ; adelanta la animacion
	call CALCULA_LA_COLUMNA		;518f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
L_5192:
	bit 0,(ix+000h)		;5192
	ret z			;5196
L_5197:
	call MONTA_LA_FIGURA		;5197
	jp SUBE_LA_FIGURA		;519a
ADELANTA_LA_ANIMACION:
	push ix		;519d
	pop hl			;519f
	inc hl			;51a0   ; la cuenta
	ld a,(hl)			;51a1
	cp 002h		;51a2
	ret c			;51a4   ; por debajo de dos se acabo
	dec (hl)			;51a5   ; baja de dos en dos
	dec (hl)			;51a6
	inc hl			;51a7
	inc (hl)			;51a8   ; y el escalon sube de uno en uno
	bit 2,(ix+000h)		;51a9   ; bit 2: empuja al actor de delante
	jr nz,MIRA_SI_EMPUJA_AL_DE_DETRAS		;51ad
	push hl			;51af
	ld de,00011h		;51b0   ; 0x11 hacia atras es la cuenta de la ficha anterior
	sbc hl,de		;51b3
	ld a,l			;51b5
	cp 011h		;51b6   ; salvo en la primera, que no tiene anterior
	jr z,NO_HAY_ACTOR_DELANTE		;51b8
	inc (hl)			;51ba
NO_HAY_ACTOR_DELANTE:
	pop hl			;51bb
MIRA_SI_EMPUJA_AL_DE_DETRAS:
	bit 3,(ix+000h)		;51bc   ; bit 3: empuja al de detras
	jr z,MIRA_EL_ESCALON		;51c0
	push hl			;51c2
	ld de,0000fh		;51c3   ; 0x0F hacia delante es la cuenta de la siguiente
	add hl,de			;51c6
	inc (hl)			;51c7   ; y la sube de dos en dos
	inc (hl)			;51c8
	pop hl			;51c9
MIRA_EL_ESCALON:
	ld a,(hl)			;51ca   ; el escalon
	inc hl			;51cb
	inc (hl)			;51cc   ; la columna sube de dos en dos
	inc (hl)			;51cd
	cp 004h		;51ce   ; hasta cuatro escalones se sigue moviendo
	jr c,ADELANTA_LA_ANIMACION		;51d0
	dec hl			;51d2
	xor a			;51d3   ; el escalon se reinicia
	ld (hl),a			;51d4
	bit 1,(ix+000h)		;51d5   ; bit 1: el actor solo se dibuja, no se anima
	ret nz			;51d9
	bit 0,(ix+000h)		;51da   ; bit 0: encendido
	jr z,GASTA_LA_ESPERA_DEL_ACTOR		;51de
	dec (ix+00fh)		;51e0
	jr nz,DESPLAZA_EL_ACTOR		;51e3
	inc (ix+00fh)		;51e5
DESPLAZA_EL_ACTOR:
	ld bc,00005h		;51e8   ; cinco bytes mas alla
	add hl,bc			;51eb
	dec (hl)			;51ec   ; la parte baja de la direccion de VRAM
	ld a,(hl)			;51ed
	and 01fh		;51ee   ; los cinco bits de la fila
	cp 01fh		;51f0
	jr nz,ADELANTA_LA_ANIMACION		;51f2
	inc (hl)			;51f4   ; al pasar de 0x1F se sube una fila
	dec hl			;51f5
	inc (hl)			;51f6
	jr ADELANTA_LA_ANIMACION		;51f7
GASTA_LA_ESPERA_DEL_ACTOR:
	inc hl			;51f9
	inc hl			;51fa
	dec (hl)			;51fb   ; la espera corta
	jr nz,ADELANTA_LA_ANIMACION		;51fc
	inc hl			;51fe
	ld a,(hl)			;51ff   ; y la larga
	or a			;5200
	jr z,L_5206		;5201
	dec (hl)			;5203
	jr nz,ADELANTA_LA_ANIMACION		;5204
L_5206:
	set 0,(ix+000h)		;5206   ; al acabarse, el actor se enciende
	jr ADELANTA_LA_ANIMACION		;520a
MONTA_LA_FIGURA:
	ld l,(ix+00dh)		;520c   ; el puntero a la figura
	ld h,(ix+00eh)		;520f
	ld de,0e230h		;5212   ; el papel donde se monta
UNA_ORDEN_DE_LA_FIGURA:
	ld a,(hl)			;5215
	or a			;5216
	jr z,REPITE_UN_CODIGO		;5217   ; 0x00 repite un codigo
	cp 001h		;5219
	jr z,REPITE_SUBIENDO		;521b   ; 0x01 lo repite subiendo
	cp 002h		;521d
	jr z,CAMBIA_EL_DESPLAZAMIENTO		;521f   ; 0x02 cambia el desplazamiento
	cp 0ffh		;5221   ; 0xFF acaba la fila
	jr z,ACABA_LA_FILA		;5223
	add a,c			;5225   ; y cualquier otro va con su desplazamiento
	ld (de),a			;5226
	inc de			;5227
	inc hl			;5228
	jr UNA_ORDEN_DE_LA_FIGURA		;5229
REPITE_UN_CODIGO:
	inc hl			;522b
	ld a,(hl)			;522c   ; el codigo
	inc hl			;522d
	ld b,(hl)			;522e   ; y cuantas veces
	add a,c			;522f
SUELTA_EL_CODIGO:
	ld (de),a			;5230
	inc de			;5231
	djnz SUELTA_EL_CODIGO		;5232
	inc hl			;5234
	jr UNA_ORDEN_DE_LA_FIGURA		;5235
REPITE_SUBIENDO:
	inc hl			;5237
	ld a,(hl)			;5238   ; el primer codigo
	inc hl			;5239
	ld b,(hl)			;523a   ; y cuantos
	add a,c			;523b
SUELTA_UNO_MAS:
	ld (de),a			;523c
	inc a			;523d   ; cada uno es el siguiente del anterior
	inc de			;523e
	djnz SUELTA_UNO_MAS		;523f
	inc hl			;5241
	jr UNA_ORDEN_DE_LA_FIGURA		;5242
CAMBIA_EL_DESPLAZAMIENTO:
	inc hl			;5244
	ld c,(hl)			;5245   ; el paso
	ld b,(ix+002h)		;5246   ; por el escalon del actor
	xor a			;5249
	inc b			;524a
	dec b			;524b
	jr z,GUARDA_EL_DESPLAZAMIENTO		;524c
MULTIPLICA_EL_PASO:
	add a,c			;524e
	djnz MULTIPLICA_EL_PASO		;524f
GUARDA_EL_DESPLAZAMIENTO:
	ld c,a			;5251
	inc hl			;5252
	jr UNA_ORDEN_DE_LA_FIGURA		;5253
ACABA_LA_FILA:
	ld (de),a			;5255   ; dos 0xFF cierran la fila
	inc de			;5256
	ld (de),a			;5257
	inc hl			;5258
	inc de			;5259
	ld a,(hl)			;525a   ; y otro 0xFF detras cierra la figura
	inc a			;525b
	jr nz,UNA_ORDEN_DE_LA_FIGURA		;525c
	dec a			;525e
	ld (de),a			;525f   ; con un tercero de cierre
	ret			;5260
SUBE_LA_FIGURA:
	exx			;5261
	ld a,(00006h)		;5262   ; el puerto de datos del VDP
	ld c,a			;5265
	exx			;5266
	ld hl,0e230h		;5267   ; el papel
	ld a,(ix+006h)		;526a   ; empezando en la columna del actor
	call SUMA_A_A_HL		;526d
	ld b,(ix+00fh)		;5270   ; cuantos caracteres caben
	ld a,(hl)			;5273
	inc a			;5274   ; con 0xFF ya no hay figura
	jr z,MIRA_LA_FICHA_DE_RELEVO		;5275
	ld e,(ix+007h)		;5277   ; la direccion de VRAM del actor
	ld d,(ix+008h)		;527a
	call FIJA_ESCRITURA_CON_CANDADO		;527d
	bit 1,(ix+000h)		;5280   ; bit 1: se sube tal cual, sin recortar
	jr nz,SUBE_LA_FIGURA_ENTERA		;5284
SUBE_UNA_FILA_DE_LA_FIGURA:
	ld a,(hl)			;5286
	cp 0ffh		;5287   ; 0xFF acaba la fila
	jr z,SIGUIENTE_FILA		;5289
	inc b			;528b
	dec b			;528c   ; mientras el ancho no se agote
	jr z,SIGUIENTE_CARACTER_DE_LA_FILA		;528d
	inc b			;528f
	exx			;5290
	out (c),a		;5291   ; el codigo va a la VRAM
	exx			;5293
SIGUIENTE_CARACTER_DE_LA_FILA:
	inc hl			;5294
	jr SUBE_UNA_FILA_DE_LA_FIGURA		;5295
SIGUIENTE_FILA:
	inc hl			;5297
	inc hl			;5298
	ld a,(hl)			;5299   ; otro 0xFF cierra la figura
	inc a			;529a
	ret z			;529b
	ld b,(ix+00fh)		;529c   ; el ancho otra vez
	call BAJA_UNA_FILA		;529f   ; baja una fila en la VRAM
	call FIJA_ESCRITURA_CON_CANDADO		;52a2
	ld a,(ix+006h)		;52a5   ; y vuelve a la columna del actor
	call SUMA_A_A_HL		;52a8
	jr SUBE_UNA_FILA_DE_LA_FIGURA		;52ab
MIRA_LA_FICHA_DE_RELEVO:
	ld l,(ix+009h)		;52ad   ; la ficha que releva a esta
	ld h,(ix+00ah)		;52b0
	ld a,h			;52b3
	inc a			;52b4   ; 0xFFxx: hay que borrar
	jr z,BORRA_EL_ACTOR		;52b5
	dec a			;52b7
	jr z,APAGA_EL_ACTOR		;52b8   ; 0x00xx: hay que apagar
	push ix		;52ba
	pop de			;52bc
	jp COPIA_UNA_FICHA		;52bd   ; y si no, se carga encima
BORRA_EL_ACTOR:
	ld a,(ix+007h)		;52c0
	or 01fh		;52c3   ; la columna se lleva al final de la fila
	ld (ix+007h),a		;52c5
	xor a			;52c8
	ld (ix+006h),a		;52c9   ; y el actor se queda sin figura
	dec a			;52cc
	ld (ix+00fh),a		;52cd   ; con el ancho a 0xFF
	ret			;52d0
APAGA_EL_ACTOR:
	ld a,0ffh		;52d1
	ld (ix+006h),a		;52d3   ; sin figura
	res 0,(ix+000h)		;52d6   ; y apagado
	ret			;52da
SUBE_LA_FIGURA_ENTERA:
	ld a,(hl)			;52db
	ld b,020h		;52dc   ; 0x20 caracteres, la fila entera
	call REPITE_BYTE		;52de
	inc hl			;52e1
	ld a,(hl)			;52e2
	inc a			;52e3   ; hasta el 0xFF
	jr nz,SUBE_LA_FIGURA_ENTERA		;52e4
	ret			;52e6
CALCULA_LA_COLUMNA:
	bit 0,(ix+000h)		;52e7   ; bit 0: apagado
	jr nz,COLUMNA_DEL_ACTOR		;52eb
	ld (ix+00ch),0ffh		;52ed   ; y entonces no se pinta nada
	ret			;52f1
COLUMNA_DEL_ACTOR:
	ld a,(ix+007h)		;52f2   ; la parte baja de la direccion de VRAM
	and 01fh		;52f5   ; los cinco bits de la columna
	cp 01eh		;52f7   ; de 0x1E en adelante no cabe
	ret nc			;52f9
	rlca			;52fa   ; por ocho
	rlca			;52fb
	rlca			;52fc
	ld c,a			;52fd
	ld hl,05315h		;52fe   ; la tabla de ajuste
	ld a,(ix+00bh)		;5301   ; con la fila que diga la ficha
	call SUMA_A_A_HL		;5304
	ld a,(hl)			;5307   ; se le suma
	add a,c			;5308
	ld c,a			;5309
	ld a,(ix+002h)		;530a   ; y el escalon cuenta doble
	add a,a			;530d
	ld b,a			;530e
	ld a,c			;530f
	sub b			;5310
	ld (ix+00ch),a		;5311
	ret			;5314

; ----------------------------------------------------------------------
; DATOS ajuste_de_la_figura: Cuatro bytes que 0x52FE suma al calcular en que
;   columna cae la figura.
;   0x5315..0x5319  (4 bytes)
DATA_ajuste_de_la_figura:
	defb 000h,000h,010h,004h	; 5315

; ======================================================================
; CODIGO 0x5319..0x5333  (26 bytes)
; ======================================================================


L_5319:
	ld hl,053e8h		;5319   ; DISCO: la misma instruccion que en la ROM, con el destino recolocado (el disco lleva el codigo en otro orden): `ld hl,07bdch` -> `ld hl,053e8h`; `call 07b2fh` -> `call COPIA_UNA_FICHA`; `ld hl,07b25h` -> `ld hl,05331h`; `call 049beh` -> `call CASILLA_DE_LA_PRUEBA`; `call 07b2fh` -> `call COPIA_UNA_FICHA`; `jr nz,$-5` -> `jr nz,L_532B`
	ld de,0e120h		;531c
	call COPIA_UNA_FICHA		;531f
	ld hl,05331h		;5322
	call CASILLA_DE_LA_PRUEBA		;5325
	ld de,0e130h		;5328
L_532B:
	call COPIA_UNA_FICHA		;532b
	ld a,(hl)			;532e
	inc a			;532f
	jr nz,L_532B		;5330
	ret			;5332

; ----------------------------------------------------------------------
; DATOS fichas_de_la_prueba: Un puntero por prueba a su cadena de fichas de
;   actor (0x53F3, 0x53BD, 0x5496, 0x54D5); 0x5322 la lee desde 0x5331 con
;   CASILLA_DE_LA_PRUEBA. En el cartucho, fichas_de_la_prueba de 0x7B46
;   0x5333..0x533b  (8 bytes)
DATA_fichas_de_la_prueba:
	defb 0f3h,053h,0bdh,053h,096h,054h,0d5h,054h	; 5333  .S.S.T.T

; ======================================================================
; CODIGO 0x533b..0x5352  (23 bytes)
; ======================================================================


COPIA_UNA_FICHA:
	ld c,010h		;533b   ; dieciseis bytes por ficha
UN_BYTE_DE_LA_FICHA:
	ld a,(hl)			;533d
	or a			;533e   ; el cero abre una racha
	jr z,RACHA_DE_CEROS		;533f
	ld (de),a			;5341
	inc de			;5342
	inc hl			;5343
	dec c			;5344
	jr nz,UN_BYTE_DE_LA_FICHA		;5345
	ret			;5347
RACHA_DE_CEROS:
	inc hl			;5348
	ld b,(hl)			;5349   ; cuantos
	inc hl			;534a
SUELTA_UN_CERO:
	ld (de),a			;534b
	dec c			;534c
	inc de			;534d
	djnz SUELTA_UN_CERO		;534e
	jr UN_BYTE_DE_LA_FICHA		;5350

; ----------------------------------------------------------------------
; DATOS figuras_del_decorado: Las figuras que 0x520C expande a codigos de
;   caracter: 0x00 repite uno, 0x01 los repite subiendo, 0x02 cambia el
;   desplazamiento, 0xFF acaba fila y 0xFF 0xFF acaba la figura.
;   0x5352..0x53bd  (107 bytes)
DATA_figuras_del_decorado:
	defb 002h,00ah,001h,038h,00ah,002h,000h,038h	; 5352  ...8...8
	defb 038h,038h,002h,005h,001h,020h,005h,002h	; 535a  88... ..
	defb 000h,038h,0ffh,0ffh,002h,000h,05ch,05ch	; 5362  .8....\\
	defb 002h,011h,001h,05ch,011h,002h,000h,05ch	; 536a  ...\...\
	defb 05ch,0ffh,0ffh,002h,000h,028h,028h,002h	; 5372  \....((.
	defb 002h,028h,029h,002h,000h,02fh,02fh,0ffh	; 537a  .()..//.
	defb 002h,003h,004h,005h,030h,031h,032h,002h	; 5382  ....012.
	defb 001h,0b1h,0ffh,002h,003h,010h,011h,012h	; 538a  ........
	defb 03ch,03dh,03eh,002h,001h,0b1h,0ffh,002h	; 5392  <=>.....
	defb 000h,01ch,002h,003h,01ch,01dh,01eh,048h	; 539a  .......H
	defb 049h,04ah,002h,001h,0b1h,0ffh,002h,001h	; 53a2  IJ......
	defb 000h,0adh,005h,002h,002h,054h,055h,002h	; 53aa  .....TU.
	defb 000h,05bh,0ffh,0ffh,002h,002h,004h,00ch	; 53b2  .[......
	defb 014h,0ffh,0ffh	; 53ba

; ----------------------------------------------------------------------
; DATOS fichas_del_salto_de_longitud: Cadena de tres fichas de actor de
;   dieciseis bytes, comprimidas con rachas de ceros (en el cartucho, 0x7BD0)
;   0x53bd..0x53e8  (43 bytes)
DATA_fichas_del_salto_de_longitud:
	defb 001h,000h,006h,082h,079h,0ffh,0ffh,000h	; 53bd  ....y...
	defb 002h,052h,053h,001h,008h,000h,003h,03eh	; 53c5  .RS....>
	defb 000h,002h,01fh,07ah,0c9h,053h,002h,0ffh	; 53cd  ...z.S..	DISCO: datos distintos del cartucho (desde 0x53D3, 2 bytes)
	defb 066h,053h,0ffh,004h,000h,003h,038h,000h	; 53d5  fS....8.
	defb 002h,03fh,07ah,0d8h,053h,002h,0ffh,075h	; 53dd  .?z.S..u	DISCO: datos distintos del cartucho (desde 0x53E2, 14 bytes)
	defb 053h,0ffh,0ffh	; 53e5

; ----------------------------------------------------------------------
; DATOS ficha_del_atleta: La ficha que 0x5319 copia siempre a 0xE120 (en el
;   cartucho, 0x7BFB)
;   0x53e8..0x53f3  (11 bytes)
DATA_ficha_del_atleta:
	defb 003h,000h,007h,079h,0e8h,053h,000h,002h,0b6h,053h,001h	; 53e8  ...y.S...S.

; ----------------------------------------------------------------------
; DATOS fichas_de_los_100_metros: Cadena de tres fichas para 0xE130, 0xE140 y
;   0xE150.
;   0x53f3..0x5418  (37 bytes)
DATA_fichas_de_los_100_metros:
	defb 001h,000h,006h,084h,079h,0ffh,0ffh,000h	; 53f3  ....y...
	defb 002h,035h,054h,001h,001h,000h,006h,0eah	; 53fb  .5T.....	DISCO: datos distintos del cartucho (desde 0x53FE, 22 bytes)
	defb 079h,018h,054h,000h,002h,04ah,054h,001h	; 5403  y.T..JT.
	defb 005h,000h,006h,0aah,07ah,026h,054h,000h	; 540b  ....z&T.
	defb 002h,070h,054h,001h,0ffh	; 5413

; ----------------------------------------------------------------------
; DATOS fichas_de_relevo: Las fichas que 0x52AD carga encima de otra cuando la
;   animacion cambia.
;   0x5418..0x5435  (29 bytes)
DATA_fichas_de_relevo:
	defb 000h,004h,09ah,000h,002h,0ffh,079h,070h	; 5418  ......yp
	defb 054h,001h,0ffh,04ah,054h,0ffh,004h,000h	; 5420  T..JT...	DISCO: datos distintos del cartucho (desde 0x5421, 2 bytes)
	defb 003h,09ah,000h,002h,0bfh,07ah,026h,054h	; 5428  .....z&T
	defb 001h,0ffh,070h,054h,0ffh	; 5430	DISCO: datos distintos del cartucho (desde 0x5430, 2 bytes)

; ----------------------------------------------------------------------
; DATOS figuras_de_los_100_metros: Mas figuras del decorado de las pruebas de
;   carrera.
;   0x5435..0x5496  (97 bytes)
DATA_figuras_de_los_100_metros:
	defb 002h,00fh,001h,0a8h,00fh,002h,000h,000h	; 5435  ........
	defb 0a8h,002h,002h,005h,001h,094h,005h,002h	; 543d  ........
	defb 000h,0a8h,0a8h,0ffh,0ffh,002h,003h,01ch	; 5445  ........
	defb 01dh,01eh,002h,001h,058h,002h,000h,05bh	; 544d  ....X..[
	defb 05bh,0ffh,002h,003h,010h,011h,012h,002h	; 5455  [.......
	defb 001h,0d2h,002h,000h,0d5h,0ffh,002h,000h	; 545d  ........
	defb 01ch,002h,003h,01ch,01dh,01eh,002h,001h	; 5465  ........
	defb 0d6h,0ffh,0ffh,002h,003h,004h,005h,006h	; 546d  ........
	defb 002h,001h,0ceh,002h,000h,0d1h,0d1h,0ffh	; 5475  ........
	defb 002h,003h,010h,011h,012h,002h,001h,0d2h	; 547d  ........
	defb 002h,000h,0d5h,0ffh,002h,000h,01ch,002h	; 5485  ........
	defb 003h,01ch,01dh,01eh,002h,001h,0d6h,0ffh	; 548d  ........
	defb 0ffh	; 5495

; ----------------------------------------------------------------------
; DATOS fichas_del_martillo: Cadena de dos fichas para 0xE130 y 0xE140.
;   0x5496..0x54af  (25 bytes)
DATA_fichas_del_martillo:
	defb 001h,000h,006h,0a4h,079h,0ffh,0ffh,000h	; 5496  ....y...
	defb 002h,0afh,054h,001h,001h,000h,006h,06ah	; 549e  ..T....j
	defb 07ah,000h,002h,003h,0ffh,0c4h,054h,001h	; 54a6  z.....T.
	defb 0ffh	; 54ae

; ----------------------------------------------------------------------
; DATOS figuras_del_martillo: Las figuras del circulo y la jaula.
;   0x54af..0x54d5  (38 bytes)
DATA_figuras_del_martillo:
	defb 002h,00eh,001h,038h,00eh,002h,000h,038h	; 54af  ...8...8
	defb 038h,038h,002h,005h,001h,020h,005h,002h	; 54b7  88... ..
	defb 000h,038h,038h,0ffh,0ffh,002h,002h,0c0h	; 54bf  .88.....
	defb 0c1h,0ffh,0c8h,0c9h,0ffh,0d0h,0d1h,0ffh	; 54c7  ........
	defb 0d8h,0d9h,0ffh,0ffh,0ffh,0ffh	; 54cf

; ----------------------------------------------------------------------
; DATOS fichas_de_los_400_metros: Cadena de tres fichas.
;   0x54d5..0x54fa  (37 bytes)
DATA_fichas_de_los_400_metros:
	defb 001h,000h,006h,084h,079h,0ffh,0ffh,000h	; 54d5  ....y...
	defb 002h,035h,054h,001h,001h,000h,006h,0eah	; 54dd  .5T.....	DISCO: datos distintos del cartucho (desde 0x54E0, 22 bytes)
	defb 079h,0fah,054h,000h,002h,04ah,054h,001h	; 54e5  y.T..JT.
	defb 005h,000h,006h,0aah,07ah,009h,055h,000h	; 54ed  ....z.U.
	defb 002h,070h,054h,001h,0ffh	; 54f5

; ----------------------------------------------------------------------
; DATOS mas_fichas: Mas fichas de actor del mismo formato que las de 0x53BD,
;   con sus punteros de cadena (0x544A, 0x54FA, 0x5509...); el principio casa
;   con fichas_de_relevo_2 del cartucho (0x7D0D)
;   0x54fa..0x568a  (400 bytes)
DATA_mas_fichas:
	defb 000h,004h,0e2h,003h,000h,001h,0ffh,079h	; 54fa  .......y
	defb 0fah,054h,001h,0ffh,04ah,054h,0ffh,004h	; 5502  .T..JT..	DISCO: datos distintos del cartucho (desde 0x5504, 2 bytes)
	defb 000h,003h,0e2h,003h,000h,001h,0bfh,07ah	; 550a  .......z
	defb 009h,055h,001h,0ffh,070h,054h,0ffh,073h	; 5512  .U..pT.s	DISCO: datos distintos del cartucho (desde 0x5514, 374 bytes)
	defb 055h,05fh,055h,04bh,055h,080h,055h,06ch	; 551a  U_UKU.Ul
	defb 055h,058h,055h,0aeh,055h,0bdh,055h,0cch	; 5522  UXU.U.U.
	defb 055h,0d9h,055h,0e6h,055h,0f3h,055h,004h	; 552a  U.U.U.U.
	defb 056h,015h,056h,022h,056h,02fh,056h,03ch	; 5532  V.V"V/V<
	defb 056h,087h,055h,094h,055h,0a1h,055h,049h	; 553a  V.U.U.UI
	defb 056h,056h,056h,063h,056h,070h,056h,07dh	; 5542  VVVcVpV}
	defb 056h,005h,0cbh,058h,0ceh,057h,0e5h,058h	; 554a  V..X.W.X
	defb 09fh,058h,06dh,05ah,0a2h,056h,002h,004h	; 5552  .XmZ.V..
	defb 058h,0ddh,05ah,0a2h,056h,005h,01fh,058h	; 555a  X.Z.V..X
	defb 011h,05dh,0e5h,058h,041h,058h,0bbh,05ah	; 5562  .].XAX.Z
	defb 096h,056h,002h,087h,058h,011h,05dh,096h	; 556a  .V..X.].
	defb 056h,005h,097h,057h,06fh,058h,0e5h,058h	; 5572  V..WoX.X
	defb 0e8h,057h,018h,05ah,08ah,056h,002h,0b4h	; 557a  .W.Z.V..
	defb 057h,06fh,058h,08ah,056h,005h,06dh,05bh	; 5582  WoX.V.m[
	defb 083h,05bh,097h,05bh,0fdh,059h,09dh,05bh	; 558a  .[.[.Y.[
	defb 037h,057h,005h,082h,059h,09dh,05ah,0aah	; 5592  7W..Y.Z.
	defb 05bh,0b1h,05bh,0b5h,05bh,043h,057h,005h	; 559a  [.[.[CW.
	defb 0bbh,05bh,067h,059h,0cfh,05bh,021h,05ah	; 55a2  .[gY.[!Z
	defb 0d8h,05bh,04fh,057h,006h,034h,058h,058h	; 55aa  .[OW.4XX
	defb 058h,017h,05bh,07eh,05ah,010h,05ah,020h	; 55b2  X.[~Z.Z
	defb 05bh,0aeh,056h,006h,08fh,05ah,0e1h,05dh	; 55ba  [.V..Z.]
	defb 0eah,058h,053h,059h,0c1h,05ah,0f8h,05ah	; 55c2  .XSY.Z.Z
	defb 0bbh,056h,005h,0e3h,059h,0f9h,05dh,02ah	; 55ca  .V..Y.]*
	defb 05bh,033h,05bh,067h,05bh,0c8h,056h,005h	; 55d2  [3[g[.V.
	defb 034h,059h,0f7h,05ch,02eh,059h,04fh,05ah	; 55da  4Y.\.YOZ
	defb 0ech,05ch,0d4h,056h,005h,0b2h,059h,0f7h	; 55e2  .\.V..Y.
	defb 05ch,02eh,059h,023h,05dh,018h,059h,0e0h	; 55ea  \.Y#].Y.
	defb 056h,007h,0c9h,059h,0f7h,05ch,02dh,05ah	; 55f2  V..Y.\-Z
	defb 0a2h,059h,035h,05ah,03ch,05ah,009h,05dh	; 55fa  .Y5Z<Z.]
	defb 0ech,056h,007h,08ch,05dh,0f7h,05ch,02eh	; 5602  .V..].\.
	defb 059h,0abh,05dh,004h,05bh,000h,000h,0c2h	; 560a  Y.].[...
	defb 05dh,0fah,056h,005h,045h,05bh,0f7h,05ch	; 5612  ].V.E[.\
	defb 02eh,059h,0c9h,05dh,047h,05ah,007h,057h	; 561a  .Y.]GZ.W
	defb 005h,058h,05dh,0f7h,05ch,02eh,059h,009h	; 5622  .X].\.Y.
	defb 05bh,073h,05ah,013h,057h,005h,0b8h,058h	; 562a  [sZ.W..X
	defb 011h,05dh,0e5h,058h,0f3h,058h,024h,059h	; 5632  .].X.X$Y
	defb 01fh,057h,005h,0fbh,05bh,0f7h,05ch,02eh	; 563a  .W..[.\.
	defb 059h,0ddh,05bh,05dh,05bh,02bh,057h,005h	; 5642  Y.[][+W.
	defb 0eah,05bh,0cbh,05ah,0b4h,05ah,03dh,05dh	; 564a  .[.Z.Z=]
	defb 012h,05ch,05bh,057h,005h,01dh,05ch,034h	; 5652  .\[W..\4
	defb 05ch,044h,05ch,04ah,05ch,057h,05ch,067h	; 565a  \D\J\W\g
	defb 057h,005h,074h,05dh,063h,05ch,05dh,05ch	; 5662  W.t]c\]\
	defb 093h,05ch,065h,05ah,073h,057h,005h,07ah	; 566a  .\eZsW.z
	defb 05ch,0a8h,05ch,044h,05ch,0b8h,05ch,0c4h	; 5672  \.\D\.\.
	defb 05ch,07fh,057h,005h,0d3h,05ch,028h,05eh	; 567a  \.W..\(^
	defb 097h,05bh,014h,05eh,0c9h,05ch,08bh,057h	; 5682  .[.^.\.W

; ----------------------------------------------------------------------
; DATOS atributos_de_las_posturas: Siete sprites por postura, cuatro bytes
;   cada uno. Las listas se solapan entre si: donde dos posturas comparten las
;   ultimas filas, comparten los mismos bytes.
;   0x568a..0x5797  (269 bytes)
DATA_atributos_de_las_posturas:
	defb 001h,004h,0ffh,007h	; 568a
	defb 00fh,007h,012h,003h	; 568e
	defb 010h,002h,0cfh,0cfh	; 5692
	defb 003h,007h,0ffh,008h	; 5696
	defb 00fh,009h,012h,006h	; 569a
	defb 010h,007h,0cfh,0cfh	; 569e
	defb 000h,004h,0ffh,003h	; 56a2
	defb 00fh,009h,012h,007h	; 56a6
	defb 010h,007h,0cfh,0cfh	; 56aa
	defb 008h,011h,008h,00bh	; 56ae
	defb 014h,007h,018h,002h	; 56b2
	defb 01ch,000h,018h,011h	; 56b6
	defb 0cfh,006h,011h,00ch	; 56ba
	defb 00ch,010h,006h,016h	; 56be
	defb 001h,01ch,000h,016h	; 56c2
	defb 011h,0cfh,006h,011h	; 56c6
	defb 004h,011h,00fh,00fh	; 56ca
	defb 013h,010h,01ch,00fh	; 56ce
	defb 0cfh,0cfh,003h,006h	; 56d2
	defb 0ffh,008h,00eh,009h	; 56d6
	defb 012h,007h,010h,006h	; 56da
	defb 0cfh,0cfh,003h,008h	; 56de
	defb 0ffh,008h,00fh,009h	; 56e2
	defb 011h,005h,011h,004h	; 56e6
	defb 0cfh,0cfh,003h,005h	; 56ea
	defb 0ffh,008h,003h,009h	; 56ee
	defb 012h,0ffh,015h,0fdh	; 56f2
	defb 012h,00fh,013h,014h	; 56f6
	defb 003h,005h,0ffh,008h	; 56fa
	defb 00fh,009h,012h,002h	; 56fe
	defb 012h,000h,0cfh,013h	; 5702
	defb 010h,003h,008h,0ffh	; 5706
	defb 008h,00fh,009h,012h	; 570a
	defb 006h,011h,004h,0cfh	; 570e
	defb 0cfh,003h,005h,0ffh	; 5712
	defb 008h,00fh,009h,012h	; 5716
	defb 008h,011h,005h,0cfh	; 571a
	defb 0cfh,003h,008h,0ffh	; 571e
	defb 008h,00fh,009h,012h	; 5722
	defb 007h,010h,006h,0cfh	; 5726
	defb 0cfh,003h,007h,0ffh	; 572a
	defb 008h,00fh,009h,013h	; 572e
	defb 006h,01ch,005h,0cfh	; 5732
	defb 0cfh,000h,004h,001h	; 5736
	defb 008h,00eh,00ah,012h	; 573a
	defb 005h,012h,004h,0cfh	; 573e
	defb 0cfh,005h,00dh,003h	; 5742
	defb 00ah,00fh,00ah,010h	; 5746
	defb 01dh,00fh,01eh,0cfh	; 574a
	defb 0cfh,008h,012h,006h	; 574e
	defb 00fh,012h,00ch,016h	; 5752
	defb 010h,01dh,00fh,0cfh	; 5756
	defb 0cfh,004h,006h,002h	; 575a
	defb 004h,010h,006h,012h	; 575e
	defb 008h,01ch,00ch,0cfh	; 5762
	defb 0cfh,006h,00eh,002h	; 5766
	defb 00fh,010h,00fh,014h	; 576a
	defb 00fh,01ch,010h,0cfh	; 576e
	defb 0cfh,004h,010h,002h	; 5772
	defb 013h,010h,012h,012h	; 5776
	defb 00dh,01ch,00bh,0cfh	; 577a
	defb 0cfh,005h,00ch,002h	; 577e
	defb 00dh,010h,00dh,014h	; 5782
	defb 00dh,01dh,00eh,0cfh	; 5786
	defb 0cfh,000h,012h,000h	; 578a
	defb 010h,00eh,011h,011h	; 578e
	defb 00fh,018h,00eh,0cfh	; 5792
	defb 0cfh	; 5796

; ----------------------------------------------------------------------
; DATOS patrones_del_atleta: Los patrones de sprite de 16x16 comprimidos con
;   la racha de ceros de 0x6E45 ([0x00][cuantos]). Tambien se solapan: donde
;   dos figuras acaban igual, comparten bytes.
;   0x5797..0x5e38  (1697 bytes)
DATA_patrones_del_atleta:
	defb 000h,002h,005h,00dh,01fh,01bh,001h,006h	; 5797  ........
	defb 0e0h,0e0h,080h,0c0h,0e0h,070h,020h,000h	; 579f  .....p .
	defb 005h,040h,0c0h,080h,000h,001h,040h,0e7h	; 57a7  .@....@.
	defb 0f7h,073h,077h,03eh,01ch,000h,001h,0e0h	; 57af  .sw>....
	defb 0e5h,0cdh,0dfh,0dbh,0e1h,06eh,078h,030h	; 57b7  .....nx0
	defb 020h,000h,005h,00eh,00eh,006h,006h,046h	; 57bf   ......F
	defb 0ceh,09eh,03ch,07ch,0f8h,0e0h,060h,000h	; 57c7  ..<|..`.
	defb 004h,03ch,07eh,0f3h,0f9h,0c1h,0c3h,0c7h	; 57cf  .<~.....
	defb 047h,007h,007h,003h,003h,000h,006h,080h	; 57d7  G.......
	defb 000h,002h,080h,080h,080h,0c0h,0c0h,0c0h	; 57df  ........
	defb 0e0h,006h,00fh,00fh,00eh,01eh,01ch,01ch	; 57e7  ........
	defb 038h,038h,038h,030h,070h,0e0h,020h,000h	; 57ef  8880p. .
	defb 003h,070h,078h,038h,03ch,01ch,01ch,038h	; 57f7  .px8<..8
	defb 038h,070h,070h,0e0h,0c0h,000h,003h,018h	; 57ff  8pp.....
	defb 00eh,07ch,019h,071h,038h,010h,0c0h,0e0h	; 5807  .|.q8...
	defb 0f0h,038h,008h,000h,006h,0c0h,0e0h,0e0h	; 580f  .8......
	defb 0e0h,0e0h,0e0h,060h,060h,078h,038h,018h	; 5817  ...``x8.
	defb 028h,069h,0fbh,0dfh,00ch,031h,003h,003h	; 581f  (i...1..
	defb 031h,070h,0f0h,0c0h,000h,006h,080h,0e0h	; 5827  1p......
	defb 070h,0b8h,0f8h,0f0h,0e0h,000h,007h,030h	; 582f  p......0
	defb 060h,03ch,030h,01ch,018h,0d0h,0e0h,0e0h	; 5837  `<0.....
	defb 000h,010h,030h,07bh,07bh,0f1h,0e0h,0e0h	; 583f  ..0{{...
	defb 071h,071h,03bh,03bh,01bh,01bh,000h,005h	; 5847  qq......
	defb 0c0h,0c0h,0e0h,0e0h,0e0h,0c0h,0c0h,080h	; 584f  ........
	defb 080h,000h,006h,001h,001h,006h,01fh,03fh	; 5857  .......?
	defb 0ffh,0ffh,07ch,03ch,010h,000h,005h,0f0h	; 585f  ..|<....
	defb 0f8h,03ch,07ch,00ch,00ch,08ch,088h,080h	; 5867  .<|.....
	defb 000h,002h,03eh,07fh,007h,007h,005h,021h	; 586f  ..>....!
	defb 073h,00eh,03eh,07eh,0feh,0feh,0feh,07eh	; 5877  s.>~...~
	defb 000h,004h,080h,080h,080h,080h,000h,008h	; 587f  ........
	defb 029h,068h,0fah,0deh,00ch,030h,003h,01bh	; 5887  )h...0..
	defb 038h,078h,0e0h,0c0h,000h,004h,0c0h,0e0h	; 588f  8x......
	defb 070h,038h,078h,0f0h,0e0h,0c0h,000h,008h	; 5897  p8x.....
	defb 020h,07fh,07fh,0ffh,0f7h,0e3h,0e3h,073h	; 589f   ......s
	defb 071h,071h,030h,030h,000h,007h,080h,080h	; 58a7  qq00....
	defb 080h,080h,080h,0c0h,0e0h,060h,040h,000h	; 58af  .....`@.
	defb 004h,028h,068h,0fah,0deh,00ch,030h,006h	; 58b7  .(h...0.
	defb 007h,007h,003h,043h,0c7h,0deh,01ch,018h	; 58bf  ...C....
	defb 000h,00ah,080h,080h,000h,005h,018h,00dh	; 58c7  ........
	defb 07dh,018h,070h,030h,0d0h,0e0h,0f8h,038h	; 58cf  }.p0...8
	defb 008h,000h,005h,0c0h,0e0h,0e0h,0e0h,0e0h	; 58d7  ........
	defb 0e0h,060h,060h,078h,038h,018h,0fch,0fch	; 58df  .``x8...
	defb 0fch,07ch,000h,01ch,03eh,07eh,0fch,0fch	; 58e7  .|..>~..
	defb 0fch,070h,000h,019h,020h,03fh,03fh,03fh	; 58ef  .p.. ???
	defb 03fh,01fh,01fh,01fh,01dh,00fh,00eh,00ch	; 58f7  ?.......
	defb 000h,009h,080h,080h,080h,0c0h,0c0h,0c0h	; 58ff  ........
	defb 0c0h,080h,000h,003h,04fh,038h,040h,0e0h	; 5907  ....O8@.
	defb 000h,009h,038h,07ch,0fch,074h,038h,000h	; 590f  ..8|.t8.
	defb 00bh,000h,00ch,080h,0e0h,070h,000h,00ah	; 5917  .....p..
	defb 0c0h,060h,030h,000h,004h,000h,00dh,006h	; 591f  .`0.....
	defb 007h,00fh,000h,00dh,010h,030h,0e0h,0fch	; 5927  .....0..
	defb 0fch,0fch,0f8h,000h,01ch,002h,002h,00bh	; 592f  ........
	defb 00fh,006h,009h,01ch,038h,070h,0e0h,0e0h	; 5937  ....8p..
	defb 070h,038h,038h,000h,002h,080h,0c0h,0e0h	; 593f  p88.....
	defb 060h,000h,001h,080h,000h,001h,018h,018h	; 5947  `.......
	defb 078h,070h,040h,000h,004h,00fh,00fh,01eh	; 594f  xp@.....
	defb 03ch,078h,0e0h,0c0h,000h,008h,070h,0f8h	; 5957  <x....p.
	defb 07ch,03eh,01eh,03ch,078h,0e0h,0c0h,000h	; 595f  |>.<x...
	defb 007h,00fh,01eh,01eh,01ah,018h,004h,01fh	; 5967  ........
	defb 038h,070h,071h,0e1h,060h,020h,000h,002h	; 596f  8pq.` ..
	defb 0c0h,0e0h,000h,003h,040h,0e0h,000h,001h	; 5977  ....@...
	defb 080h,000h,007h,005h,005h,017h,002h,018h	; 597f  ........
	defb 03eh,01fh,007h,001h,000h,002h,07fh,0ffh	; 5987  >.......
	defb 0ffh,0fch,000h,002h,080h,0c0h,0c0h,000h	; 598f  ........
	defb 001h,00ch,0fch,0fch,080h,000h,001h,030h	; 5997  .......0
	defb 0ffh,0ffh,0deh,000h,002h,001h,01dh,0ffh	; 599f  ........
	defb 0ffh,00fh,000h,009h,041h,0ffh,0f3h,0e0h	; 59a7  ....A...
	defb 0c0h,080h,000h,00ah,00bh,02fh,03dh,018h	; 59af  ...../=.
	defb 006h,018h,038h,0b8h,09ch,09fh,08fh,000h	; 59b7  ..8.....
	defb 006h,080h,080h,000h,005h,0c0h,0c0h,0c0h	; 59bf  ........
	defb 000h,004h,001h,001h,005h,007h,003h,018h	; 59c7  ........
	defb 071h,0f3h,0c3h,0e1h,070h,030h,030h,000h	; 59cf  q...p00.
	defb 003h,040h,060h,0f0h,0b0h,00eh,00eh,016h	; 59d7  .@`.....
	defb 01ch,0dch,0f8h,070h,000h,005h,070h,061h	; 59df  ...p..pa
	defb 083h,007h,006h,007h,003h,001h,000h,003h	; 59e7  ........
	defb 028h,02ch,0beh,0f6h,060h,078h,080h,080h	; 59ef  (,..`x..
	defb 080h,030h,070h,0f0h,080h,000h,003h,063h	; 59f7  .0p....c
	defb 073h,03fh,01fh,007h,03ch,078h,0e0h,0c0h	; 59ff  s?..<x..
	defb 000h,006h,0e0h,0c0h,0c0h,080h,080h,000h	; 5a07  ........
	defb 00bh,0c0h,0c0h,0c0h,060h,000h,00eh,008h	; 5a0f  ....`...
	defb 01eh,000h,00ch,080h,080h,0e0h,070h,000h	; 5a17  ......p.
	defb 00eh,038h,03ch,07fh,07fh,037h,01fh,03eh	; 5a1f  .8<..7.>
	defb 07ch,0f0h,000h,00ah,080h,080h,000h,00ch	; 5a27  |.......
	defb 0fch,0fch,0fch,0f8h,000h,010h,060h,0c0h	; 5a2f  ......`.
	defb 0c0h,0c0h,080h,000h,01bh,0e0h,0f0h,0f8h	; 5a37  ........
	defb 078h,038h,03ch,01ch,00eh,004h,000h,017h	; 5a3f  x8<.....
	defb 030h,070h,0c0h,040h,000h,019h,038h,03ch	; 5a47  0p.@..8<
	defb 000h,001h,03fh,03fh,03dh,03fh,03fh,07fh	; 5a4f  ..??=??.
	defb 06ch,060h,060h,0c0h,040h,000h,004h,0c0h	; 5a57  l``.@...
	defb 0e0h,0e0h,0e0h,0c0h,000h,00bh,080h,0c1h	; 5a5f  ........
	defb 0e3h,077h,000h,00ch,080h,080h,000h,00eh	; 5a67  .w......
	defb 070h,0f0h,000h,00dh,030h,070h,0e0h,040h	; 5a6f  p...0p.@
	defb 000h,009h,007h,007h,000h,00fh,080h,000h	; 5a77  ........
	defb 001h,004h,006h,037h,0ffh,0ffh,00eh,000h	; 5a7f  ...7....
	defb 009h,01eh,03eh,076h,09ch,03ch,038h,010h	; 5a87  ..>v.<8.
	defb 000h,009h,00ah,00bh,02fh,03dh,018h,0deh	; 5a8f  ..../=..
	defb 0e0h,000h,00bh,080h,080h,000h,003h,007h	; 5a97  ........
	defb 00fh,00fh,00dh,00fh,00ch,018h,03ch,07fh	; 5a9f  ......<.
	defb 0ffh,0feh,080h,000h,003h,0e0h,0f0h,000h	; 5aa7  ........
	defb 003h,0a0h,0f0h,000h,009h,0ffh,0ffh,0ffh	; 5aaf  ........
	defb 07ch,000h,00dh,080h,000h,00eh,077h,0f7h	; 5ab7  |.....w.
	defb 000h,00fh,080h,080h,0c0h,0e0h,000h,00eh	; 5abf  ........
	defb 080h,0f0h,000h,00ch,03eh,07fh,0f0h,0f0h	; 5ac7  ....>...
	defb 0d0h,0c2h,067h,008h,044h,040h,060h,07ch	; 5acf  ..g.D@`|
	defb 07fh,03fh,018h,000h,00eh,080h,000h,002h	; 5ad7  .?......
	defb 03ch,07eh,0f2h,0f8h,0c1h,0c3h,0c7h,043h	; 5adf  <~.....C
	defb 007h,007h,007h,007h,003h,003h,000h,006h	; 5ae7  ........
	defb 080h,000h,002h,080h,080h,080h,0c0h,0c0h	; 5aef  ........
	defb 0c0h,0e0h,0e0h,0e0h,0c0h,0e0h,0e0h,060h	; 5af7  .......`
	defb 060h,060h,0b0h,000h,016h,038h,070h,0c0h	; 5aff  ``...8p.
	defb 000h,01dh,002h,0deh,0feh,0feh,07eh,07ch	; 5b07  ......~|
	defb 03ch,01ch,018h,018h,038h,030h,000h,014h	; 5b0f  <...80..
	defb 030h,0f8h,0fch,0ffh,0fch,078h,030h,000h	; 5b17  0....x0.
	defb 019h,0e0h,0c0h,0e0h,0e0h,060h,060h,060h	; 5b1f  .....```
	defb 0e0h,000h,018h,040h,0f0h,0f8h,0fch,0f8h	; 5b27  ...@....
	defb 070h,010h,000h,019h,00eh,01fh,01fh,00fh	; 5b2f  p.......
	defb 00bh,00fh,01fh,03ch,078h,0e0h,040h,000h	; 5b37  ...<x.@.
	defb 007h,080h,0c0h,0c0h,080h,000h,00ah,00bh	; 5b3f  ........
	defb 02fh,03dh,018h,006h,0c0h,070h,0f0h,0e0h	; 5b47  /=...p..
	defb 0e1h,071h,03dh,01ch,00ch,000h,003h,080h	; 5b4f  .q=.....
	defb 080h,000h,007h,080h,080h,000h,003h,018h	; 5b57  ........
	defb 00dh,001h,000h,00eh,0c0h,0e0h,000h,00ch	; 5b5f  ........
	defb 08dh,0c6h,0e0h,070h,000h,01ch,0a1h,0e0h	; 5b67  ...p....
	defb 0f0h,038h,01ch,00eh,007h,003h,003h,000h	; 5b6f  .8......
	defb 007h,040h,000h,002h,0a0h,0f0h,0f8h,0d8h	; 5b77  .@......
	defb 080h,060h,000h,007h,03eh,07fh,070h,030h	; 5b7f  .`..>.p0
	defb 010h,082h,047h,008h,03eh,03fh,03fh,01fh	; 5b87  ..G.>??.
	defb 01fh,000h,00dh,080h,080h,080h,000h,003h	; 5b8f  ........
	defb 0feh,0feh,0feh,07ch,000h,01ch,060h,0c0h	; 5b97  ...|..`.
	defb 0c0h,0c0h,080h,000h,003h,080h,080h,0c0h	; 5b9f  ........
	defb 0c0h,000h,014h,07ch,0f0h,0e0h,0e0h,060h	; 5ba7  ...|...`
	defb 000h,01bh,080h,080h,000h,01eh,040h,0c0h	; 5baf  ......@.
	defb 0c0h,0c0h,000h,01ch,00ah,00bh,02fh,03dh	; 5bb7  ....../=
	defb 018h,006h,038h,078h,073h,0e7h,0ffh,0f8h	; 5bbf  ..8xs...
	defb 070h,040h,000h,004h,080h,080h,000h,00ch	; 5bc7  p@......
	defb 030h,078h,07eh,0feh,0fch,0f8h,078h,000h	; 5bcf  0x~...x.
	defb 019h,080h,0c0h,0e0h,000h,01dh,03eh,03eh	; 5bd7  ......>>
	defb 01eh,00eh,01ch,01ch,03ch,07ch,07ch,06ch	; 5bdf  ....<||l
	defb 00ch,000h,015h,028h,02ch,0beh,0f6h,060h	; 5be7  ...(,..`
	defb 0d8h,0e0h,0fch,07fh,00fh,000h,00dh,020h	; 5bef  .......
	defb 0f0h,0f0h,070h,000h,005h,005h,017h,01eh	; 5bf7  ..p.....
	defb 00ch,003h,018h,01ch,038h,070h,060h,070h	; 5bff  ....8p`p
	defb 030h,038h,018h,018h,000h,001h,080h,0c0h	; 5c07  08......
	defb 0c0h,000h,00ch,080h,0c1h,063h,077h,000h	; 5c0f  .....cw.
	defb 00ch,080h,080h,080h,000h,00dh,040h,040h	; 5c17  ......@@
	defb 00ch,080h,080h,080h,080h,080h,0c0h,000h	; 5c1f  ........
	defb 007h,080h,080h,000h,001h,040h,040h,040h	; 5c27  .....@@@
	defb 040h,040h,0c0h,000h,007h,03ch,07eh,0ffh	; 5c2f  @@...<~.
	defb 0ffh,07eh,07eh,024h,0ffh,0ffh,0ffh,0ffh	; 5c37  .~~$....
	defb 0ffh,07eh,07eh,000h,012h,0feh,0feh,0feh	; 5c3f  .~~.....
	defb 0feh,000h,01ch,0ffh,0ffh,0ffh,07eh,03eh	; 5c47  ......~>
	defb 07eh,06ch,06ch,00ch,00ch,00ch,000h,015h	; 5c4f  ~ll.....
	defb 0c0h,0c4h,0e4h,018h,000h,01ch,0feh,0ffh	; 5c57  ........
	defb 07fh,01fh,000h,01ch,03eh,07fh,007h,007h	; 5c5f  ....>...
	defb 005h,021h,073h,008h,011h,001h,003h,01fh	; 5c67  .!s.....
	defb 07fh,0feh,00ch,000h,003h,080h,080h,080h	; 5c6f  ........
	defb 080h,000h,00ah,02dh,06dh,07fh,02dh,0b2h	; 5c77  ...-m.-.
	defb 0cch,0c0h,0c0h,0e1h,073h,033h,03fh,000h	; 5c7f  ....s3?.
	defb 005h,080h,080h,000h,001h,0c0h,0c0h,0c0h	; 5c87  ........
	defb 0c0h,0c0h,080h,000h,006h,00fh,01fh,03fh	; 5c8f  .......?
	defb 03bh,03fh,01fh,01eh,01ch,01ch,03eh,074h	; 5c97  .?....>t
	defb 020h,000h,005h,0f0h,0e0h,0c0h,080h,000h	; 5c9f   .......
	defb 00ah,03ch,07eh,0ffh,081h,000h,002h,024h	; 5ca7  .<~....$
	defb 05ah,066h,07eh,07eh,03ch,018h,05ah,000h	; 5caf  Zf~~<.Z.
	defb 012h,0ffh,0ffh,0ffh,07eh,07ch,07eh,03eh	; 5cb7  ....~|~>
	defb 036h,036h,010h,000h,016h,0dch,0e0h,060h	; 5cbf  66.....`
	defb 000h,01dh,060h,060h,060h,000h,001h,080h	; 5cc7  ..```...
	defb 0e0h,070h,000h,019h,000h,001h,003h,02bh	; 5ccf  .p.....+
	defb 02ch,0beh,0f6h,067h,07fh,0fch,0f8h,0e0h	; 5cd7  ,..g....
	defb 000h,005h,0f0h,0f8h,018h,000h,001h,020h	; 5cdf  .......
	defb 0f8h,0f0h,080h,000h,008h,000h,009h,008h	; 5ce7  ........
	defb 00ch,006h,080h,0c0h,060h,030h,000h,010h	; 5cef  ....`0..
	defb 000h,002h,03eh,07fh,0f0h,0f0h,0d0h,0c2h	; 5cf7  ..>.....
	defb 067h,038h,07ch,07eh,07eh,07eh,07eh,07eh	; 5cff  g8|~~~~~
	defb 000h,010h,000h,005h,010h,030h,060h,0c0h	; 5d07  .....0`.
	defb 000h,017h,000h,002h,07ch,0feh,00fh,00fh	; 5d0f  ....|...
	defb 00bh,043h,0e6h,01ch,03eh,07eh,07eh,07eh	; 5d17  .C..>~~~
	defb 07eh,07eh,000h,010h,000h,002h,00fh,01eh	; 5d1f  ~~......
	defb 01eh,01ch,03ch,038h,078h,070h,0e0h,0c0h	; 5d27  ..<8xp..
	defb 0c0h,000h,003h,030h,078h,0fch,07ch,01ch	; 5d2f  ...0x.|.
	defb 038h,078h,070h,0e0h,040h,000h,006h,00fh	; 5d37  8xp.@...
	defb 0ffh,07bh,03dh,01fh,00fh,007h,003h,003h	; 5d3f  .{=.....
	defb 007h,002h,000h,006h,080h,0c0h,0c0h,0c0h	; 5d47  ........
	defb 080h,080h,080h,080h,0c0h,0e0h,040h,000h	; 5d4f  ......@.
	defb 003h,001h,001h,005h,007h,003h,000h,001h	; 5d57  ........
	defb 03ch,07eh,0e0h,0c0h,0d8h,0f8h,038h,000h	; 5d5f  <~....8.
	defb 003h,040h,060h,0f0h,0beh,00eh,0c6h,00eh	; 5d67  .@`.....
	defb 01ch,038h,038h,030h,000h,005h,00dh,01fh	; 5d6f  .880....
	defb 01bh,001h,006h,001h,007h,01fh,03ch,0f0h	; 5d77  ......<.
	defb 0c0h,0c0h,000h,005h,040h,0c0h,080h,0c0h	; 5d7f  ....@...
	defb 0c0h,0c0h,080h,000h,007h,001h,001h,005h	; 5d87  ........
	defb 007h,003h,000h,001h,011h,033h,073h,0e1h	; 5d8f  .....3s.
	defb 061h,070h,030h,000h,003h,040h,060h,0f0h	; 5d97  ap0..@`.
	defb 0b0h,000h,001h,0c0h,080h,01eh,01eh,0deh	; 5d9f  ........
	defb 0f8h,0f0h,000h,004h,000h,001h,023h,0e7h	; 5da7  ......#.
	defb 077h,07fh,03fh,01eh,00ch,000h,008h,00ch	; 5daf  w.?.....
	defb 0fch,09ch,09eh,00eh,00eh,00eh,007h,003h	; 5db7  ........
	defb 003h,000h,006h,000h,008h,010h,0f0h,0e0h	; 5dbf  ........
	defb 000h,015h,000h,001h,0dfh,0dfh,0fdh,079h	; 5dc7  .......y
	defb 078h,030h,000h,009h,080h,0c0h,0c0h,0e0h	; 5dcf  x0......
	defb 0e0h,0f0h,070h,0e0h,0e0h,0c0h,0c0h,0c0h	; 5dd7  ..p.....
	defb 000h,004h,000h,001h,001h,003h,007h,007h	; 5ddf  ........
	defb 05eh,07eh,0ffh,0f9h,0f8h,078h,008h,000h	; 5de7  ^~...x..
	defb 005h,0f0h,0f8h,080h,080h,080h,010h,038h	; 5def  .......8
	defb 000h,008h,000h,001h,001h,003h,003h,003h	; 5df7  ........
	defb 003h,007h,00fh,01eh,07ch,0f8h,0f8h,038h	; 5dff  ....|..8
	defb 018h,000h,002h,0f8h,0fch,0c0h,0c0h,040h	; 5e07  .......@
	defb 008h,09ch,080h,000h,008h,000h,001h,01fh	; 5e0f  ........
	defb 01fh,01fh,01fh,01eh,01eh,03ch,038h,070h	; 5e17  .....<8p
	defb 0e0h,0c0h,000h,004h,080h,080h,080h,000h	; 5e1f  ........
	defb 00dh,03eh,07fh,0f0h,0f0h,0d0h,0c2h,066h	; 5e27  .>.....f
	defb 020h,040h,040h,046h,03fh,03fh,03fh,000h	; 5e2f   @@F???.
	defb 012h	; 5e37

; ----------------------------------------------------------------------
; DATOS tabla_de_patrones_del_objeto: Seis punteros que 0x5E95 indexa para
;   saber que patron del objeto toca (0x5E44 es el primero,
;   DATA_patrones_del_objeto)
;   0x5e38..0x5e44  (12 bytes)
DATA_tabla_de_patrones_del_objeto:
	defb 044h,05eh,054h,05eh,065h,05eh,067h,05eh,076h,05eh,009h,059h	; 5e38  D^T^e^g^v^.Y

; ----------------------------------------------------------------------
; DATOS patrones_del_objeto: Los patrones del objeto que vuela, comprimidos
;   igual.
;   0x5e44..0x5e7d  (57 bytes)
DATA_patrones_del_objeto:
	defb 000h,005h,0c0h,0a0h,0bfh,0a0h,0c0h,000h	; 5e44  ........
	defb 00bh,01ch,03eh,0feh,03ah,01ch,000h,006h	; 5e4c  ..>.:...
	defb 020h,020h,020h,0f0h,010h,010h,010h,010h	; 5e54     .....
	defb 010h,010h,038h,07ch,07ch,074h,038h,000h	; 5e5c  ..8||t8.
	defb 011h,000h,020h,000h,002h,070h,0fbh,0feh	; 5e64  .. ..p..
	defb 0e8h,070h,000h,009h,00ch,010h,070h,0d8h	; 5e6c  .p....p.
	defb 000h,00ch,070h,0f8h,0f8h,0e8h,070h,000h	; 5e74  ..p...p.
	defb 01bh	; 5e7c

; ----------------------------------------------------------------------
; DATOS patron_en_blanco: Un patron de sprite entero a cero (0x66F7 del
;   cartucho), para borrar.
;   0x5e7d..0x5e82  (5 bytes)
DATA_patron_en_blanco:
	defb 0f0h,0fch,078h,000h,01dh	; 5e7d

; ======================================================================
; CODIGO 0x5e82..0x60d5  (595 bytes)
; ======================================================================


SUBE_EL_PATRON_DEL_OBJETO:
	ld a,(0e106h)		;5e82
	rlca			;5e85   ; con el bit alto de la altura puesto
	jr nc,L_5E8D		;5e86
	ld a,002h		;5e88
	ld (0e190h),a		;5e8a   ; modo 2 de la musica
L_5E8D:
	ld a,004h		;5e8d   ; patron 4 del objeto
	ld (0e20ah),a		;5e8f
SUBE_UN_PATRON_DEL_OBJETO:
	ld a,(0e20ah)		;5e92   ; que patron toca
	ld hl,05e38h		;5e95   ; la tabla de patrones del objeto
	rlca			;5e98
	call SUMA_A_A_HL		;5e99
	ld e,(hl)			;5e9c   ; el puntero
	inc hl			;5e9d
	ld d,(hl)			;5e9e
	ld hl,05800h		;5e9f   ; al sprite de 0x1800
	ex de,hl			;5ea2
	call SUBE_UN_PATRON_DE_SPRITE		;5ea3   ; y se sube comprimido
	ld hl,0e208h		;5ea6   ; la fila y la columna del objeto
	ld de,07b00h		;5ea9   ; a la tabla de atributos
	ld b,002h		;5eac
	call SUBE_BYTES_CON_DIRECCION		;5eae
	ret			;5eb1
MUEVE_EL_SALTO:
	ld a,(0e200h)		;5eb2   ; con 0xE200 a cero aun no ha saltado
	or a			;5eb5
	jr nz,AVANZA_EL_VUELO		;5eb6
	call L_651A		;5eb8   ; cuenta el angulo con el boton
	jr nz,AVANZA_EL_VUELO		;5ebb
	ld a,001h		;5ebd   ; y a partir de ahi ya esta en el aire
	ld (0e200h),a		;5ebf
AVANZA_EL_VUELO:
	exx			;5ec2
	ld bc,06660h		;5ec3   ; sonido de fondo del vuelo
	ld d,01ch		;5ec6
	exx			;5ec8
	ld a,(0e000h)		;5ec9   ; solo en los cuadros impares
	rrca			;5ecc
	jr nc,L_5F11		;5ecd
	call AVANZA_EL_TIRO		;5ecf   ; avanza el tiro
	call FICHA_DEL_QUE_JUEGA		;5ed2   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ex de,hl			;5ed5
	ld hl,0e117h		;5ed6
	ld a,(de)			;5ed9   ; con la fila en 0xCF ya esta en el suelo
	cp 0cfh		;5eda
	jr z,SUMA_EL_AVANCE_DEL_VUELO		;5edc
	inc de			;5ede
	ld a,(de)			;5edf
	sub (hl)			;5ee0   ; le resta la altura del cuadro
	ld (de),a			;5ee1
	jr nc,SUMA_EL_AVANCE_DEL_VUELO		;5ee2
	dec de			;5ee4
	ld a,0cfh		;5ee5   ; y si se pasa, se planta en el suelo
	ld (de),a			;5ee7
SUMA_EL_AVANCE_DEL_VUELO:
	ld de,0e141h		;5ee8   ; la columna del primer objeto
	ld a,(de)			;5eeb
	add a,(hl)			;5eec
	ld (de),a			;5eed
	ld hl,0e201h		;5eee   ; el contador del vuelo
	ld a,(0e116h)		;5ef1   ; el avance acumulado
	sub (hl)			;5ef4
	neg		;5ef5
	ld (0e208h),a		;5ef7   ; da la columna del atleta
	cp 0f0h		;5efa   ; fuera del tramo 0x98..0xEF
	jr nc,L_5F02		;5efc
	cp 098h		;5efe
	jr nc,GUARDA_EL_AVANCE		;5f00
L_5F02:
	call SUBE_EL_PATRON_DEL_OBJETO		;5f02
GUARDA_EL_AVANCE:
	ld a,(0e02ch)		;5f05
	rrca			;5f08   ; bit 0 de 0xE02C: intento acabado
	jr c,L_5F11		;5f09
	ld hl,(0e11ah)		;5f0b   ; el avance del cuadro
	ld (0e030h),hl		;5f0e
L_5F11:
	call PINTA_A_LOS_DOS_ATLETAS		;5f11
	ld a,(0e116h)		;5f14   ; el avance acumulado
	cp 0e0h		;5f17   ; por debajo de 0xE0 no ha caido
	ret c			;5f19
	cp 0eah		;5f1a   ; y por encima de 0xEA tampoco
	ccf			;5f1c
	ret			;5f1d

; ----------------------------------------------------------------------
; ==========  MOTOR DEL LANZAMIENTO DE MARTILLO  ==========
; El atleta da vueltas al martillo mientras se pulsa el boton, y al
; soltarlo lo suelta con el angulo que marque la flecha. El vuelo lo
; calcula el mismo trozo de 0x60FD que el salto de longitud.
; ----------------------------------------------------------------------
MOTOR_DEL_MARTILLO:
	ld a,(0e02eh)		;5f1e
	bit 1,a		;5f21   ; bit 1 de 0xE02E: la prueba ya acabo
	ret nz			;5f23
	ld a,(0e206h)		;5f24   ; con 0xE206 puesto ya esta lanzando
	or a			;5f27
	jr nz,MIRA_LA_FASE_DEL_LANZAMIENTO		;5f28
	call FICHA_DEL_QUE_JUEGA		;5f2a   ; la ficha del que juega
	ld a,b			;5f2d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call PINTA_AL_ATLETA		;5f2e   ; lo pinta
	ld hl,03088h		;5f31   ; el martillo empieza en fila 0x88, columna 0x30
	ld (0e208h),hl		;5f34
	ld a,001h		;5f37   ; patron 1 del objeto
	ld (0e20ah),a		;5f39
	call SUBE_UN_PATRON_DEL_OBJETO		;5f3c   ; y se sube
	ld a,(0e017h)		;5f3f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	or a			;5f42
	ret nz			;5f43
	call MUEVE_LA_TABLA_DE_BATIDA		;5f44   ; cuenta el angulo con el boton
	ld a,(0e02ch)		;5f47   ; bit 0 de 0xE02C: intento acabado
	rrca			;5f4a
	jr c,MIRA_LA_FASE_DEL_LANZAMIENTO		;5f4b
	ld hl,02014h		;5f4d   ; sonido de fondo del giro
	ld (0e032h),hl		;5f50
	ld hl,00405h		;5f53   ; fase 4 y cuenta 5 del giro
	ld (0e210h),hl		;5f56
	ld a,020h		;5f59   ; y 0x20 cuadros de giro
	ld (0e214h),a		;5f5b
	call BOTON_DEL_QUE_JUEGA		;5f5e   ; el boton del que juega
	bit 0,(hl)		;5f61   ; sin pulsar no se lanza
	ret z			;5f63
	ld a,001h		;5f64   ; a partir de aqui esta lanzando
	ld (0e206h),a		;5f66
	ld hl,0e0aeh		;5f69   ; velocidad inicial 0x05F4, distancia 1
	ld (hl),005h		;5f6c
	inc hl			;5f6e
	ld (hl),0f4h		;5f6f
	inc hl			;5f71
	ld (hl),001h		;5f72
MIRA_LA_FASE_DEL_LANZAMIENTO:
	ld a,(0e207h)		;5f74   ; la fase
	cp 001h		;5f77
	jp z,ESPERA_A_QUE_ACABE_EL_GOLPE		;5f79   ; fase 1: el martillo vuela
	cp 002h		;5f7c   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	jp z,ANIMACION_FINAL		;5f7e   ; fase 2: ya cayo
	ld a,(0e02ch)		;5f81   ; bit 0 de 0xE02C
	rrca			;5f84
	jp c,L_6000		;5f85
	ld hl,0e020h		;5f88
	bit 2,(hl)		;5f8b   ; bit 2 de 0xE020: el martillo esta en el aire
	jp nz,L_5FCD		;5f8d
	ld hl,0e212h		;5f90   ; la vuelta que lleva
	ld a,(hl)			;5f93
	cp 007h		;5f94   ; con siete vueltas se acabo
	jp nz,L_5F9F		;5f96
L_5F99:
	ld hl,0e02ch		;5f99
	set 0,(hl)		;5f9c
	ret			;5f9e
L_5F9F:
	call BOTON_DEL_QUE_JUEGA		;5f9f
	bit 1,(hl)		;5fa2
	jp z,CUENTA_LA_VUELTA		;5fa4
	ld hl,0e020h		;5fa7
	set 2,(hl)		;5faa   ; bit 2 de 0xE020: el martillo sale despedido
	ld hl,0e211h		;5fac   ; el giro que lleva
	ld a,(hl)			;5faf
	inc hl			;5fb0
	cp 018h		;5fb1   ; por debajo de 0x18 el lanzamiento no vale
	jr c,L_5F99		;5fb3
	ld a,001h		;5fb5
	call PIDE_UN_SONIDO		;5fb7
	push hl			;5fba
	ld hl,(0e208h)		;5fbb   ; la posicion del martillo
	ld l,07ch		;5fbe   ; fila 0x7C
	ld (0e201h),hl		;5fc0
	pop hl			;5fc3
	ld a,(hl)			;5fc4   ; la vuelta en la que se solto
	cp 006h		;5fc5   ; con seis vueltas
	ret nz			;5fc7
	inc hl			;5fc8
	ld (hl),001h		;5fc9   ; se pasa a la septima
	jr L_5F99		;5fcb
L_5FCD:
	call L_6336		;5fcd   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld (hl),018h		;5fd0
	call MUEVE_EL_SALTO		;5fd2
	ret c			;5fd5
	ld a,04fh		;5fd6
	call PIDE_UN_SONIDO		;5fd8
	xor a			;5fdb
	ld (0e190h),a		;5fdc   ; musica normal
PASA_A_LA_FASE_1:
	ld a,001h		;5fdf
	ld (0e207h),a		;5fe1
ESPERA_A_QUE_ACABE_EL_GOLPE:
	ld a,(0e178h)		;5fe4   ; mientras el canal 3 suene, se espera
	or a			;5fe7
	ret nz			;5fe8
	ld a,002h		;5fe9   ; fase 2
	ld (0e207h),a		;5feb
	call ACABA_EL_INTENTO_Y_ANIMA		;5fee   ; la casilla de la animacion final
	ld (hl),080h		;5ff1   ; 0x80 cuadros
ANIMACION_FINAL:
	ld a,(0e02ah)		;5ff3
	or a			;5ff6   ; sin resultado no hay animacion
	ret z			;5ff7
	push af			;5ff8
	call CUENTA_DE_ANIMACION		;5ff9   ; la cuenta del jugador que juega
	pop af			;5ffc   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jp ANIMA_LA_LLEGADA		;5ffd   ; y a animarla
L_6000:
	ld a,(0e213h)		;6000
	or a			;6003
	jp nz,L_5FCD		;6004
	ld hl,0e215h		;6007   ; la cuenta del cambio de figura
	ld a,(hl)			;600a
	or a			;600b
	jr nz,GASTA_LA_CUENTA_DEL_GIRO		;600c
	ld (hl),001h		;600e
	call FICHA_DEL_QUE_JUEGA		;6010
	ex de,hl			;6013
	ld a,(0e211h)		;6014   ; la fase del giro
	and 01ch		;6017   ; tres bits
	rrca			;6019
	rrca			;601a
	ld hl,060f5h		;601b
	call SUMA_A_A_HL		;601e
	ld de,0e208h		;6021
	ld a,(de)			;6024   ; se suma a la fila
	add a,(hl)			;6025
	ld (de),a			;6026
	inc hl			;6027
	inc de			;6028
	ld a,(de)			;6029   ; y a la columna
	add a,(hl)			;602a
	ld (de),a			;602b
	inc de			;602c
	ld a,001h		;602d   ; patron 1
	ld (de),a			;602f
	jp SUBE_UN_PATRON_DEL_OBJETO		;6030
GASTA_LA_CUENTA_DEL_GIRO:
	dec hl			;6033
	dec (hl)			;6034   ; la cuenta
	ret nz			;6035
	ld (hl),020h		;6036   ; 0x20 cuadros por figura
	inc hl			;6038
	ld a,(hl)			;6039   ; la figura
	inc a			;603a
	cp 003h		;603b
	jp z,PASA_A_LA_FASE_1		;603d   ; con tres se pasa a la fase 1
	ld (hl),a			;6040
	ld hl,0e208h		;6041   ; la posicion del martillo
	ld a,(hl)			;6044
	add a,008h		;6045   ; ocho columnas
	ld (hl),a			;6047
	inc hl			;6048
	ld a,(hl)			;6049   ; y catorce filas menos
	sub 00eh		;604a
	ld (hl),a			;604c
	inc hl			;604d
	ld (hl),000h		;604e
	jp SUBE_UN_PATRON_DEL_OBJETO		;6050
CUENTA_LA_VUELTA:
	ld hl,0e210h		;6053   ; la cuenta del giro
	dec (hl)			;6056
	jr nz,CUENTA_LOS_ESCALONES		;6057
	push hl			;6059
	inc hl			;605a
	inc (hl)			;605b   ; la fase del giro
	ld a,(hl)			;605c
	cp 020h		;605d   ; con 0x20 se completa la vuelta
	jr nz,L_606A		;605f
	ld (hl),000h		;6061
	ld a,045h		;6063   ; sonido 0x45: el zumbido
	call PIDE_UN_SONIDO		;6065
	inc hl			;6068   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc (hl)			;6069
L_606A:
	ld hl,060edh		;606a
	pop de			;606d
	ld a,(0e212h)		;606e
	push af			;6071
	call SUMA_A_A_HL		;6072
	ld a,(hl)			;6075
	ld (de),a			;6076
	ld de,0e0adh		;6077
	ld hl,060e5h		;607a
	pop af			;607d
	call SUMA_A_A_HL		;607e
	ex de,hl			;6081
	ld a,(de)			;6082   ; se suma en BCD
	add a,(hl)			;6083
	daa			;6084
	ld (hl),a			;6085
	inc hl			;6086
	ld a,(hl)			;6087
	adc a,000h		;6088
	daa			;608a
	ld (hl),a			;608b
	inc hl			;608c
	ld a,(de)			;608d   ; y la distancia en binario
	add a,(hl)			;608e
	ld (hl),a			;608f
	inc hl			;6090
	ld a,(hl)			;6091
	adc a,000h		;6092
	ld (hl),a			;6094
CUENTA_LOS_ESCALONES:
	ld de,0e211h		;6095   ; la fase del giro
	ld c,000h		;6098
	ld a,(de)			;609a   ; con cero no hay escalon
	or a			;609b
	jr z,L_60A6		;609c
UN_ESCALON:
	inc c			;609e
	sub 008h		;609f   ; de ocho en ocho
	jr z,L_60A6		;60a1
	jr nc,UN_ESCALON		;60a3
	ret			;60a5
L_60A6:
	call L_6331		;60a6
	push hl			;60a9   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	inc (hl)			;60aa
	ex de,hl			;60ab
	ld hl,060d5h		;60ac
	ld a,c			;60af
	rlca			;60b0
	rlca			;60b1
	call SUMA_A_A_HL		;60b2
	ld a,(hl)			;60b5
	ex de,hl			;60b6
	inc hl			;60b7
	ld (hl),a			;60b8   ; la figura que toca
	ld a,b			;60b9
	push de			;60ba
	call PINTA_AL_ATLETA		;60bb
	pop de			;60be
	inc de			;60bf
	pop hl			;60c0
	dec hl			;60c1
	ld bc,0e208h		;60c2   ; la posicion del martillo
	ld a,(de)			;60c5   ; fila
	add a,(hl)			;60c6
	ld (bc),a			;60c7
	inc hl			;60c8
	inc de			;60c9
	inc bc			;60ca
	ld a,(de)			;60cb   ; columna
	add a,(hl)			;60cc
	ld (bc),a			;60cd
	inc de			;60ce
	inc bc			;60cf
	ld a,(de)			;60d0
	ld (bc),a			;60d1
	jp SUBE_UN_PATRON_DEL_OBJETO		;60d2

; ----------------------------------------------------------------------
; DATOS escalones_de_esfuerzo: Dos tiras de ocho que 0x6A41 del cartucho lee
;   con el nivel de esfuerzo del atleta.
;   0x60d5..0x60e5  (16 bytes)
DATA_escalones_de_esfuerzo:
	defb 014h,009h,010h,005h,015h,000h,000h,002h	; 60d5  ........
	defb 016h,00eh,005h,003h,017h,012h,00eh,004h	; 60dd  ........

; ----------------------------------------------------------------------
; DATOS suma_de_la_marca: Cuanto sube la marca en cada escalon (0x6A0F del
;   cartucho).
;   0x60e5..0x60ed  (8 bytes)
DATA_suma_de_la_marca:
	defb 001h,003h,004h,006h,007h,007h,001h,001h	; 60e5  ........

; ----------------------------------------------------------------------
; DATOS figura_del_paso: Que figura toca en cada escalon (0x69FF del
;   cartucho).
;   0x60ed..0x60f5  (8 bytes)
DATA_figura_del_paso:
	defb 003h,002h,002h,001h,001h,001h,001h,001h	; 60ed  ........

; ----------------------------------------------------------------------
; DATOS salto_del_objeto: Los pares de desplazamiento que 0x601B suma a la
;   posicion del objeto que vuela.
;   0x60f5..0x60fd  (8 bytes)
DATA_salto_del_objeto:
	defb 006h,004h	; 60f5
	defb 004h,000h	; 60f7
	defb 000h,002h	; 60f9
	defb 006h,003h	; 60fb

; ======================================================================
; CODIGO 0x60fd..0x62c7  (458 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  EL VUELO DEL SALTO Y DEL MARTILLO  ==========
; La unica cuenta de verdad del cartucho. Con la velocidad de carrera y
; el angulo saca el avance y la altura de cada cuadro, y la marca en
; metros. Se apoya en tres rutinas de aritmetica escritas a mano:
; 0x6247 divide desplazando y restando, 0x6265 multiplica desplazando y
; sumando, y 0x6289 pasa un numero binario a BCD doblandolo en BCD.
; El seno sale de la tabla de 0x62C7, un byte por grado.
; ----------------------------------------------------------------------
AVANZA_EL_TIRO:
	ld hl,(0e0afh)		;60fd   ; la velocidad de salida
	push hl			;6100
	ld de,00546h		;6101   ; el tope es 0x546
	sbc hl,de		;6104
	pop hl			;6106
	jr c,CALCULA_EL_TIRO		;6107   ; y si se pasa, se usa el tope
	ex de,hl			;6109
CALCULA_EL_TIRO:
	ld a,l			;610a   ; al reves, que es como lo quiere la division
	ld l,h			;610b
	ld h,a			;610c
	ld (0e220h),hl		;610d
	ld hl,0e222h		;6110   ; el divisor
	ld (hl),000h		;6113
	inc hl			;6115
	exx			;6116
	ld a,d			;6117
	exx			;6118
	ld (hl),a			;6119
	call DIVIDE		;611a   ; divide
	ld hl,(0e221h)		;611d   ; el cociente
	ld (0e100h),hl		;6120
	ld a,(0e032h)		;6123   ; el angulo
	push af			;6126
	add a,0a5h		;6127   ; su complemento a 90 grados
	cpl			;6129
	ld de,0e103h		;612a   ; y de ahi sale el coseno
	call L_6225		;612d
	ld hl,(0e220h)		;6130   ; la velocidad
	ld (0e104h),hl		;6133
	ld hl,0e109h		;6136   ; el ajuste de 0x41
	ld a,(hl)			;6139
	add a,041h		;613a
	ld (hl),a			;613c
	dec hl			;613d
	ld a,(hl)			;613e
	adc a,000h		;613f
	ld (hl),a			;6141
	ld de,0e102h		;6142   ; el angulo tal cual
	pop af			;6145
	call L_6225		;6146   ; da el seno
	ld de,0e221h		;6149   ; y la parte vertical sale de restarlo
	ld hl,0e109h		;614c
	ld a,(de)			;614f
	sub (hl)			;6150
	ld (de),a			;6151
	dec de			;6152
	dec hl			;6153
	ld a,(de)			;6154
	sbc a,(hl)			;6155
	ld (de),a			;6156
	ld hl,(0e220h)		;6157   ; la velocidad otra vez
	ld (0e106h),hl		;615a
	ld hl,0e10ch		;615d
	ld b,002h		;6160
ACUMULA_LAS_DOS_COMPONENTES:
	or a			;6162
	ld de,0e105h		;6163   ; el avance del cuadro
	call L_623E		;6166   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,000h		;6169
	adc a,(hl)			;616b
	ld (hl),a			;616c
	ld hl,0e112h		;616d   ; y la altura
	djnz ACUMULA_LAS_DOS_COMPONENTES		;6170
ACUMULA_LA_ALTURA:
	ld hl,0e10fh		;6172
	ld de,0e107h		;6175   ; la componente vertical
	call L_623E		;6178   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	push af			;617b
	ld a,(de)			;617c   ; el signo manda en el acarreo
	bit 7,a		;617d
	jr z,PASA_EL_TIRO_A_METROS		;617f
	dec b			;6181
PASA_EL_TIRO_A_METROS:
	pop af			;6182
	ld a,b			;6183
	adc a,(hl)			;6184
	ld (hl),a			;6185
	ld de,0e220h		;6186   ; el avance acumulado
	ld hl,0e10ah		;6189
	ld bc,00003h		;618c
	ldir		;618f
	exx			;6191
	ld a,b			;6192
	exx			;6193
	ld (de),a			;6194
	call DIVIDE		;6195   ; lo divide
	ld hl,0e221h		;6198
	ld a,(hl)			;619b
	inc hl			;619c
	rrd		;619d   ; mueve el nibble de sitio
	ld a,(hl)			;619f
	ld de,0e114h		;61a0
	ex de,hl			;61a3
	sub (hl)			;61a4   ; la altura de este cuadro
	ld (0e117h),a		;61a5
	ld a,(de)			;61a8
	ld (hl),a			;61a9
	dec hl			;61aa
	dec de			;61ab
	ld a,(de)			;61ac   ; los cuatro bits de arriba
	and 0f0h		;61ad
	rrca			;61af
	rrca			;61b0
	rrca			;61b1
	rrca			;61b2
	ld (hl),a			;61b3
	dec de			;61b4
	ld hl,0e10dh		;61b5
	bit 7,(hl)		;61b8   ; con el bit 7 puesto el tiro baja
	jr z,TIRO_QUE_BAJA		;61ba
	inc b			;61bc
TIRO_QUE_BAJA:
	push bc			;61bd
	jr z,TIRO_QUE_SUBE		;61be   ; si baja, se cambia de signo
	inc hl			;61c0
	inc hl			;61c1
	inc de			;61c2
	inc de			;61c3
	ld b,003h		;61c4
	scf			;61c6
CAMBIA_DE_SIGNO:
	ld a,(hl)			;61c7
	cpl			;61c8   ; complemento a dos de tres bytes
	adc a,000h		;61c9
	ld (de),a			;61cb
	dec de			;61cc
	dec hl			;61cd
	djnz CAMBIA_DE_SIGNO		;61ce
	ld de,0e223h		;61d0
	jr GUARDA_EL_TIRO		;61d3
TIRO_QUE_SUBE:
	ld c,003h		;61d5   ; tres bytes tal cual
	ldir		;61d7
GUARDA_EL_TIRO:
	exx			;61d9
	ld a,c			;61da
	exx			;61db
	ld (de),a			;61dc
	call DIVIDE		;61dd   ; el divisor
	ld hl,0e221h		;61e0   ; el dividendo
	ld b,002h		;61e3
	ld c,(hl)			;61e5
	ld (hl),000h		;61e6
	inc hl			;61e8
	ld a,(hl)			;61e9
	ld (hl),c			;61ea
DESPLAZA_EL_RESULTADO:
	rlca			;61eb   ; dos desplazamientos a la izquierda, o sea por cuatro
	rl (hl)		;61ec
	dec hl			;61ee
	rl (hl)		;61ef
	inc hl			;61f1
	djnz DESPLAZA_EL_RESULTADO		;61f2
	ld de,0e116h		;61f4
	ex de,hl			;61f7
	pop bc			;61f8
	ld a,b			;61f9   ; con signo, la altura va restando
	or a			;61fa
	jr z,ALTURA_QUE_SUBE		;61fb
	ld a,(de)			;61fd   ; cambiada de signo
	neg		;61fe
	sub (hl)			;6200
	ld (0e118h),a		;6201
	ld a,(de)			;6204
	neg		;6205
	jr GUARDA_LA_ALTURA		;6207
ALTURA_QUE_SUBE:
	ld a,(de)			;6209
	sub (hl)			;620a   ; la altura de este cuadro
	ld (0e118h),a		;620b
	ld a,(de)			;620e
GUARDA_LA_ALTURA:
	ld (hl),a			;620f
	ld hl,(0e110h)		;6210   ; la marca acumulada
	ld (0e220h),hl		;6213
	call PASA_A_BCD		;6216   ; se pasa a BCD
	ld hl,0e222h		;6219   ; y se guarda en metros
	ld de,0e119h		;621c
	ld bc,00003h		;621f
	ldir		;6222
	ret			;6224
L_6225:
	ld hl,062c7h		;6225
	call SUMA_A_A_HL		;6228
	ld a,(hl)			;622b   ; el valor del angulo
	ld (de),a			;622c
	ld hl,(0e100h)		;622d   ; la velocidad
	ld (0e220h),hl		;6230
	ld hl,0e222h		;6233
	ld (hl),000h		;6236
	inc hl			;6238
	ld a,(de)			;6239
	ld (hl),a			;623a
	jp MULTIPLICA		;623b
L_623E:
	call SUMA_UN_BYTE		;623e   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	dec de			;6241
SUMA_UN_BYTE:
	ld a,(de)			;6242
	adc a,(hl)			;6243
	ld (hl),a			;6244
	dec hl			;6245
	ret			;6246
DIVIDE:
	ld c,010h		;6247   ; dieciseis vueltas, un bit de cociente por vuelta
UNA_VUELTA_DE_DIVISION:
	ld hl,0e222h		;6249
	or a			;624c
	ld b,003h		;624d   ; tres bytes de dividendo
DESPLAZA_EL_DIVIDENDO:
	rl (hl)		;624f
	dec hl			;6251
	djnz DESPLAZA_EL_DIVIDENDO		;6252
	inc hl			;6254
	ex de,hl			;6255
	ld hl,0e223h		;6256   ; el divisor
	ld a,(de)			;6259   ; se resta si cabe
	sub (hl)			;625a
	jr c,SIGUIENTE_VUELTA_DE_DIVISION		;625b
	ld (de),a			;625d
	dec hl			;625e
	set 0,(hl)		;625f   ; y se apunta el bit del cociente
SIGUIENTE_VUELTA_DE_DIVISION:
	dec c			;6261
	jr nz,UNA_VUELTA_DE_DIVISION		;6262
	ret			;6264
MULTIPLICA:
	ld b,010h		;6265   ; dieciseis vueltas
UNA_VUELTA_DE_MULTIPLICACION:
	ld hl,0e222h		;6267
	or a			;626a
	rl (hl)		;626b   ; tres bytes a la izquierda
	dec hl			;626d
	rl (hl)		;626e
	dec hl			;6270
	rl (hl)		;6271
	jr nc,SIGUIENTE_VUELTA_DE_MULTIPLICACION		;6273   ; si sale un uno, se suma el multiplicando
	ld hl,0e223h		;6275
	ld a,(hl)			;6278   ; tres bytes con acarreo
	dec hl			;6279
	add a,(hl)			;627a
	ld (hl),a			;627b
	dec hl			;627c
	ld a,(hl)			;627d
	adc a,000h		;627e
	ld (hl),a			;6280
	dec hl			;6281
	ld a,(hl)			;6282
	adc a,000h		;6283
	ld (hl),a			;6285
SIGUIENTE_VUELTA_DE_MULTIPLICACION:
	djnz UNA_VUELTA_DE_MULTIPLICACION		;6286
	ret			;6288
PASA_A_BCD:
	ld hl,0e222h		;6289   ; el acumulador
	ld b,005h		;628c   ; cinco bytes a cero
LIMPIA_EL_ACUMULADOR:
	ld (hl),000h		;628e
	inc hl			;6290
	djnz LIMPIA_EL_ACUMULADOR		;6291
	ld (hl),001h		;6293   ; y el ultimo a uno, que es la primera potencia
	ex de,hl			;6295
	ld hl,0e224h		;6296
	exx			;6299
	ld b,010h		;629a   ; dieciseis bits
UN_BIT_A_BCD:
	ld hl,0e220h		;629c   ; el numero, dos bytes
	or a			;629f
	rr (hl)		;62a0   ; a la derecha
	inc hl			;62a2
	rr (hl)		;62a3
	exx			;62a5
	jr nc,DOBLA_LA_POTENCIA		;62a6   ; con el bit a cero solo se dobla la potencia
	push hl			;62a8
	push de			;62a9
	ld b,003h		;62aa   ; tres bytes
	or a			;62ac
SUMA_LA_POTENCIA:
	ld a,(de)			;62ad   ; en BCD
	adc a,(hl)			;62ae
	daa			;62af
	ld (hl),a			;62b0
	dec de			;62b1
	dec hl			;62b2
	djnz SUMA_LA_POTENCIA		;62b3
	pop de			;62b5
	pop hl			;62b6
DOBLA_LA_POTENCIA:
	push de			;62b7
	ld b,003h		;62b8   ; tres bytes
	or a			;62ba
DOBLA_UN_BYTE_BCD:
	ld a,(de)			;62bb   ; sumarse a si mismo es doblar
	adc a,a			;62bc
	daa			;62bd
	ld (de),a			;62be
	dec de			;62bf
	djnz DOBLA_UN_BYTE_BCD		;62c0
	pop de			;62c2
	exx			;62c3
	djnz UN_BIT_A_BCD		;62c4
	ret			;62c6

; ----------------------------------------------------------------------
; DATOS seno: El seno de 0 a 91 grados por 255, un byte por grado. Lo lee
;   0x6225 con el angulo de lanzamiento para partir el tiro en avance y
;   altura.
;   0x62c7..0x6323  (92 bytes)
DATA_seno:
	defb 000h,004h,009h,00dh,012h,016h,01bh,01fh,023h,028h,02ch,031h,035h,039h,03eh,042h	; 62c7  ........#(,159>B
	defb 046h,04bh,04fh,053h,057h,05bh,060h,064h,068h,06ch,070h,074h,078h,07ch,080h,083h	; 62d7  FKOSW[`dhlptx|..
	defb 087h,08bh,08fh,092h,096h,099h,09dh,0a0h,0a4h,0a7h,0abh,0adh,0b1h,0b3h,0b7h,0bah	; 62e7  ................
	defb 0beh,0c0h,0c3h,0c6h,0c9h,0cch,0ceh,0d1h,0d3h,0d6h,0d8h,0dbh,0ddh,0dfh,0e1h,0e3h	; 62f7  ................
	defb 0e5h,0e7h,0e9h,0ebh,0ech,0eeh,0f0h,0f1h,0f3h,0f4h,0f5h,0f6h,0f7h,0f8h,0f9h,0fah	; 6307  ................
	defb 0fbh,0fch,0fdh,0fdh,0feh,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh	; 6317  ............

; ======================================================================
; CODIGO 0x6323..0x6777  (1108 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  MONTAR EL SPRITE DEL ATLETA  ==========
; El atleta no es un sprite: son SIETE, y cada postura los coloca a mano.
; 0x6357 sube los patrones que hagan falta y despues escribe las siete
; filas de la tabla de atributos, sumando a cada una la fila y la
; columna del atleta.
; ----------------------------------------------------------------------
FICHA_DEL_QUE_JUEGA:
	ld hl,0e0b4h		;6323   ; la del jugador 1
	ld b,001h		;6326   ; y su numero de atleta
	call A_QUIEN_LE_TOCA		;6328
	ret z			;632b
	ld hl,0e0eah		;632c   ; o la del jugador 2
	dec b			;632f
	ret			;6330
L_6331:
	call FICHA_DEL_QUE_JUEGA		;6331
	inc hl			;6334   ; DISCO: L_6331 y L_6336 son las rutinas 0x7F41 y 0x7F46 de la ROM japonesa (la ficha del que juega, mas uno o mas dos) traidas aqui; la clase "gancho" de clasifica_cambios es un falso positivo (el 0xC9 del `ret` seguido de un `call`): no se llama al gancho
	ret			;6335
L_6336:
	call FICHA_DEL_QUE_JUEGA		;6336
	inc hl			;6339
	inc hl			;633a
	ret			;633b
BOTON_DEL_QUE_JUEGA:
	ld hl,0e00bh		;633c   ; el del jugador 1
	call A_QUIEN_LE_TOCA		;633f
	ret z			;6342
	ld hl,0e00fh		;6343   ; o el del 2
	ret			;6346
ACABA_EL_INTENTO_Y_ANIMA:
	ld hl,0e02eh		;6347
	set 0,(hl)		;634a   ; bit 0 de 0xE02E: intento acabado
CUENTA_DE_ANIMACION:
	ld hl,0e0bbh		;634c   ; la del jugador 1
	call A_QUIEN_LE_TOCA		;634f
	ret z			;6352
	ld hl,0e0f1h		;6353   ; o la del 2
	ret			;6356
PINTA_AL_ATLETA:
	exx			;6357
	ld hl,07b10h		;6358   ; la fila de atributos del jugador 2
	ld de,05880h		;635b   ; y sus patrones de sprite
	ld bc,0e0b6h		;635e   ; y su postura
	or a			;6361
	jr nz,SUBE_LOS_PATRONES		;6362
	ld hl,07b2ch		;6364   ; o los del jugador 1
	ld de,05960h		;6367
	ld bc,0e0ech		;636a
SUBE_LOS_PATRONES:
	ld a,(bc)			;636d   ; la postura
	dec bc			;636e   ; y de paso deja BC en la fila y la columna
	dec bc			;636f
	push bc			;6370
	push hl			;6371
	ld hl,05519h		;6372   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	rlca			;6375
	call SUMA_A_A_HL		;6376
	ld a,(hl)			;6379   ; el registro de la postura
	inc hl			;637a
	ld h,(hl)			;637b
	ld l,a			;637c
	ld b,(hl)			;637d   ; cuantos trozos lleva
	inc hl			;637e
UN_TROZO_DEL_ATLETA:
	push bc			;637f
	push hl			;6380
	ld a,(hl)			;6381   ; el puntero al patron
	inc hl			;6382
	ld h,(hl)			;6383
	ld l,a			;6384
	xor a			;6385
	cp h			;6386   ; con el byte alto a cero no hay patron que subir
	jr z,SIGUIENTE_TROZO		;6387
	call SUBE_UN_PATRON_DE_SPRITE		;6389   ; y si lo hay, se sube comprimido
SIGUIENTE_TROZO:
	ld hl,00020h		;638c   ; cada patron ocupa 0x20 bytes de VRAM
	add hl,de			;638f
	ex de,hl			;6390
	pop hl			;6391
	inc hl			;6392
	inc hl			;6393
	pop bc			;6394
	djnz UN_TROZO_DEL_ATLETA		;6395
	ld a,(hl)			;6397   ; detras del ultimo trozo va la lista de atributos
	inc hl			;6398
	ld h,(hl)			;6399
	ld l,a			;639a
	pop de			;639b
	pop bc			;639c
	exx			;639d
	push bc			;639e
	ld a,(00006h)		;639f   ; el puerto de datos del VDP
	ld c,a			;63a2
	exx			;63a3
	ld a,007h		;63a4   ; siete sprites
L_63A6:
	ex af,af'			;63a6
	call FIJA_ESCRITURA_CON_CANDADO		;63a7
	ld a,(hl)			;63aa
	cp 0cfh		;63ab   ; 0xCF es "no pintar"
	jr z,SUELTA_LA_COLUMNA		;63ad
	ld a,(bc)			;63af   ; la fila de la lista mas la del atleta
	add a,(hl)			;63b0
	cp 0d0h		;63b1   ; y 0xD0 se cambia por 0xCF para no esconderlo
	jr nz,SUELTA_LA_FILA		;63b3
	ld a,0cfh		;63b5
SUELTA_LA_FILA:
	exx			;63b7
	out (c),a		;63b8
	exx			;63ba
	inc bc			;63bb   ; la columna, sumada igual
	inc hl			;63bc
	ld a,(bc)			;63bd
	add a,(hl)			;63be
	dec bc			;63bf
SUELTA_LA_COLUMNA:
	exx			;63c0
	out (c),a		;63c1   ; la suelta
	exx			;63c3
	inc hl			;63c4   ; el siguiente byte de la lista
	inc de			;63c5   ; cuatro bytes por sprite
	inc de			;63c6
	inc de			;63c7
	inc de			;63c8
	ex af,af'			;63c9
	dec a			;63ca   ; hasta los siete sprites
	jr nz,L_63A6		;63cb
	exx			;63cd
	pop bc			;63ce
	ret			;63cf

; ----------------------------------------------------------------------
; ==========  MOTOR DEL SALTO DE LONGITUD  ==========
; Aqui el atleta corre, salta y cae. La carrera reaprovecha el motor de
; los 100 metros; lo propio de la prueba es el tiro, que sale del trozo
; de 0x60FD, y la caida.
; ----------------------------------------------------------------------
MOTOR_DEL_SALTO:
	ld a,(0e02eh)		;63d0
	bit 1,a		;63d3   ; bit 1 de 0xE02E: la prueba ya acabo
	ret nz			;63d5
	ld a,(0e020h)		;63d6   ; bit 2 de 0xE020: el salto esta en el aire
	bit 2,a		;63d9
	jr nz,SALTO_EN_EL_AIRE		;63db
	ld a,(0e02ch)		;63dd   ; bit 0 de 0xE02C: el intento ha terminado
	rrca			;63e0
	jp c,MARCA_EL_FIN_DEL_VUELO		;63e1
	call BOTON_DEL_QUE_JUEGA		;63e4   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(0e017h)		;63e7   ; en la demo no se hace caso al boton
	or a			;63ea
	ld a,000h		;63eb
	jr nz,L_63F0		;63ed
	ld a,(hl)			;63ef
L_63F0:
	ld (0e0c5h),a		;63f0   ; queda apuntado
	ld hl,0e0adh		;63f3   ; gasta la velocidad
	call GASTA_Y_APUNTA		;63f6
	ld de,0e0b8h		;63f9   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call MULTIPLICA_LA_VELOCIDAD		;63fc
	call PINTA_A_LOS_DOS_ATLETAS		;63ff
	call MUEVE_LA_TABLA_DE_BATIDA		;6402
	ld hl,02014h		;6405   ; sonido de fondo 0x14/0x20
	ld (0e032h),hl		;6408
	ld a,(0e020h)		;640b
	bit 2,a		;640e   ; sin salto en el aire se acaba aqui
	ret z			;6410
	ld de,0e206h		;6411   ; la posicion del objeto que vuela
	call FICHA_DEL_QUE_JUEGA		;6414
	ld a,(hl)			;6417
	ld (de),a			;6418
	inc hl			;6419
	inc de			;641a
	ld a,(hl)			;641b
	ld (de),a			;641c
	ld de,07b78h		;641d   ; la fila de sprites del salto
	call FIJA_ESCRITURA_CON_CANDADO		;6420
	ld a,(00006h)		;6423
	ld c,a			;6426
	ld a,09ch		;6427   ; fila 0x9C
	out (c),a		;6429
	ld a,(hl)			;642b
	add a,004h		;642c   ; y la columna, cuatro mas alla
	out (c),a		;642e
	ld b,a			;6430
	ld a,(0e15ch)		;6431   ; la columna del segundo objeto
	cp b			;6434
	call c,L_5F99		;6435   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld hl,05e7dh		;6438
	ld de,05bc0h		;643b
	call SUBE_UN_PATRON_DE_SPRITE		;643e
	ld a,001h		;6441
	jp PIDE_UN_SONIDO		;6443
SALTO_EN_EL_AIRE:
	ld hl,0e200h		;6446
	bit 2,(hl)		;6449   ; bit 2 de 0xE200: ya se ha contado
	jr nz,L_6456		;644b
	push hl			;644d
	call L_651A		;644e   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	pop hl			;6451
	jr nz,L_6456		;6452
	set 2,(hl)		;6454   ; y se marca
L_6456:
	bit 0,(hl)		;6456
	jp nz,L_6506		;6458   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	exx			;645b
	ld bc,06415h		;645c   ; patron 0x15 y color 0x64
	ld d,057h		;645f   ; columna 0x57
	ld a,(0e02ch)		;6461
	rrca			;6464
	jr nc,CUENTA_LOS_CUADROS_DEL_VUELO		;6465
	ld d,05bh		;6467   ; o 0x5B en las pruebas impares
CUENTA_LOS_CUADROS_DEL_VUELO:
	exx			;6469
	ld hl,0e201h		;646a   ; el contador del vuelo
	inc (hl)			;646d
	bit 1,(hl)		;646e   ; uno de cada dos cuadros
	ret z			;6470
	ld (hl),000h		;6471
	call AVANZA_EL_TIRO		;6473   ; avanza el tiro
	call L_6331		;6476   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;6479
	add a,004h		;647a   ; cuatro columnas mas
	ld b,a			;647c
	ld a,(0e15ch)		;647d   ; contra la del objeto
	sub b			;6480
	jr c,PINTA_EL_VUELO		;6481
	xor a			;6483
	ld h,a			;6484   ; y si lo pasa, se para el tiro
	ld l,a			;6485
	ld (0e110h),hl		;6486
	ld (0e112h),a		;6489
PINTA_EL_VUELO:
	ld hl,(0e11ah)		;648c   ; la posicion del vuelo
	ld (0e030h),hl		;648f
	call FICHA_DEL_QUE_JUEGA		;6492   ; la ficha del que juega
	ex de,hl			;6495
	ld hl,0e206h		;6496
	ld a,(0e116h)		;6499   ; la altura, cambiada de signo
	neg		;649c
	add a,(hl)			;649e
	ld (de),a			;649f
	inc hl			;64a0
	inc de			;64a1
	ld a,(0e114h)		;64a2   ; y el avance
	add a,(hl)			;64a5
	ld (de),a			;64a6
	ld hl,0e106h		;64a7   ; la velocidad vertical
	ld d,(hl)			;64aa
	inc hl			;64ab
	ld e,(hl)			;64ac
	ld c,012h		;64ad   ; color 0x12
	ld hl,0fc00h		;64af   ; por debajo de 0xFC00
	sbc hl,de		;64b2
	jr nc,L_64BD		;64b4
	ld a,002h		;64b6   ; modo 2 de la musica: el silbido de bajada
	ld (0e190h),a		;64b8
	jr L_64CB		;64bb
L_64BD:
	ld hl,00400h		;64bd   ; y por encima de 0x400
	sbc hl,de		;64c0
	jr nc,L_64CB		;64c2
	inc c			;64c4   ; color 0x13 si sube
	bit 7,d		;64c5
	jr nz,L_64CB		;64c7
	dec c			;64c9
	dec c			;64ca
L_64CB:
	call L_64FE		;64cb
	ld a,(0e116h)		;64ce
	cp 0f5h		;64d1   ; por encima de 0xF5 de altura, aun vuela
	ret c			;64d3
	ld a,04fh		;64d4
	call PIDE_UN_SONIDO		;64d6
	xor a			;64d9   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld (0e190h),a		;64da
	call L_6331		;64dd
	ld a,(hl)			;64e0   ; la columna del atleta
	add a,010h		;64e1
	ld b,a			;64e3   ; mas 0x10
	ld a,(0e15ch)		;64e4
	sub b			;64e7
	jr nc,L_64EE		;64e8   ; contra la del objeto
	cp 0e0h		;64ea
	jr c,MARCA_EL_FIN_DEL_VUELO		;64ec
L_64EE:
	call L_5F99		;64ee   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
MARCA_EL_FIN_DEL_VUELO:
	ld hl,0e200h		;64f1
	bit 0,(hl)		;64f4   ; bit 0 de 0xE200: ya estaba marcado
	jr nz,L_6506		;64f6
	set 0,(hl)		;64f8
	inc hl			;64fa
	ld (hl),010h		;64fb   ; 0x10 cuadros de espera
	ret			;64fd
L_64FE:
	call L_6336		;64fe   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld (hl),c			;6501
	ld a,b			;6502
	jp PINTA_AL_ATLETA		;6503
L_6506:
	ld hl,0e200h		;6506
	bit 3,(hl)		;6509
	jp nz,ANIMACION_FINAL		;650b
	inc hl			;650e
	dec (hl)			;650f
	ret nz			;6510
	dec hl			;6511
	set 3,(hl)		;6512
	call ACABA_EL_INTENTO_Y_ANIMA		;6514
	ld (hl),080h		;6517
	ret			;6519
L_651A:
	call BOTON_DEL_QUE_JUEGA		;651a
	bit 1,(hl)		;651d   ; sin pulsar no sube
	ret z			;651f
	ld hl,0e033h		;6520   ; el angulo en BCD
	ld a,(hl)			;6523
	inc a			;6524
	daa			;6525
	ld (hl),a			;6526
	dec hl			;6527
	inc (hl)			;6528   ; y su cuenta en binario
	ld a,(hl)			;6529
	cp 050h		;652a   ; el tope son 50 grados
	ret			;652c
MUEVE_LA_TABLA_DE_BATIDA:
	ld a,(0e000h)		;652d
	rrca			;6530   ; solo en los cuadros pares
	ret c			;6531
	call BOTON_DEL_QUE_JUEGA		;6532   ; el boton del que juega
	ld a,(hl)			;6535
	ld hl,0e21eh		;6536   ; la cuenta de la tabla
	or a			;6539
	jr z,GASTA_LA_CUENTA		;653a   ; con el boton pulsado se reinicia
	xor a			;653c
	ld (hl),a			;653d
	inc hl			;653e
	ld (hl),a			;653f
	dec hl			;6540
GASTA_LA_CUENTA:
	dec (hl)			;6541
	ret nz			;6542   ; mientras quede, nada
	inc hl			;6543
	ld a,(hl)			;6544   ; la fase de la tabla
	or a			;6545
	jr nz,L_6552		;6546
	ld (hl),001h		;6548   ; primera fase
	dec hl			;654a
	ld (hl),040h		;654b   ; 0x40 cuadros
	ld a,004h		;654d   ; sonido 4: el crujido de la tabla
	jp PIDE_UN_SONIDO		;654f
L_6552:
	ld hl,0e02ch		;6552   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	set 0,(hl)		;6555
	ret			;6557

; ----------------------------------------------------------------------
; ==========  MOTOR DE LOS 100 Y LOS 400 METROS  ==========
; Lo llama la interrupcion una vez por cuadro. Los dos atletas NO se
; mueven en el mismo cuadro: en los pares se mueve el del jugador 1 y en
; los impares el del 2, que es como el cartucho se ahorra la mitad del
; trabajo por cuadro.
; ----------------------------------------------------------------------
MOTOR_DE_LA_CARRERA:
	ld hl,0e02eh		;6558
	bit 2,(hl)		;655b   ; bit 2: se acabo el tiempo
	jr nz,MUEVE_A_UNO_DE_LOS_DOS		;655d
	bit 6,(hl)		;655f   ; bit 6: hay carrera en marcha
	jr z,APUNTA_LAS_PULSACIONES		;6561
	call REPARTE_EL_ESFUERZO		;6563   ; reparte el esfuerzo de las pulsaciones
	call SUMA_LA_VELOCIDAD_A_LA_MARCA		;6566   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | lo convierte en avance
	call REPARTE_EL_AVANCE		;6569   ; y reparte el avance entre los dos
APUNTA_LAS_PULSACIONES:
	ld a,(0e00bh)		;656c   ; el boton del jugador 1
	rrca			;656f
	jr nc,APUNTA_LA_DEL_JUGADOR_2		;6570
	ld a,001h		;6572
	ld (0e0cch),a		;6574   ; queda apuntado en 0xE0CC
APUNTA_LA_DEL_JUGADOR_2:
	ld a,(0e00fh)		;6577   ; el boton del jugador 2
	rrca			;657a
	jr nc,CUENTA_EL_RELOJ		;657b
	ld a,001h		;657d
	ld (0e0cdh),a		;657f   ; y en 0xE0CD
CUENTA_EL_RELOJ:
	call EL_RELOJ_DE_LA_PRUEBA		;6582   ; el reloj de la prueba
MUEVE_A_UNO_DE_LOS_DOS:
	ld a,(0e000h)		;6585   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | el contador de cuadros
	rrca			;6588
	jr c,MUEVE_AL_JUGADOR_2		;6589   ; en los impares le toca al jugador 2
	call MUEVE_AL_ATLETA_1		;658b   ; mueve al atleta del jugador 1
	xor a			;658e
	ld (0e0cch),a		;658f
	ld a,(0e028h)		;6592   ; bit 2 de 0xE028: ya ha llegado
	bit 2,a		;6595
	jr nz,PINTA_AL_JUGADOR_1		;6597
	ld hl,0e150h		;6599   ; la ficha del segundo objeto
	call MUEVE_Y_PINTA_UN_ACTOR		;659c
	ld a,001h		;659f   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call MUEVE_EL_DECORADO		;65a1   ; y su sprite
PINTA_AL_JUGADOR_1:
	ld hl,0e130h		;65a4   ; y la ficha del atleta del jugador 1
	jp MUEVE_Y_PINTA_UN_ACTOR		;65a7
MUEVE_AL_JUGADOR_2:
	call MUEVE_AL_ATLETA_2		;65aa   ; mueve al atleta del jugador 2
	xor a			;65ad
	ld (0e0cdh),a		;65ae
	ld a,(0e029h)		;65b1   ; bit 2 de 0xE029: ya ha llegado
	bit 2,a		;65b4
	jr nz,PINTA_AL_JUGADOR_2		;65b6
	ld hl,0e140h		;65b8   ; la ficha del primer objeto
	call MUEVE_Y_PINTA_UN_ACTOR		;65bb
	xor a			;65be   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call MUEVE_EL_DECORADO		;65bf
PINTA_AL_JUGADOR_2:
	ld hl,0e120h		;65c2
	jp MUEVE_Y_PINTA_UN_ACTOR		;65c5
REPARTE_EL_ESFUERZO:
	ld hl,0e021h		;65c8
	bit 1,(hl)		;65cb   ; el jugador 2 sigue en juego
	jr nz,GASTA_LA_DEL_JUGADOR_1		;65cd
	bit 0,(hl)		;65cf   ; o el 1
	jr nz,REPARTE_EL_ESFUERZO_DEL_2		;65d1
GASTA_LA_DEL_JUGADOR_1:
	push hl			;65d3
	ld a,(0e028h)		;65d4   ; bit 2 de 0xE028: el jugador 1 ya ha llegado
	bit 2,a		;65d7
	jr nz,LE_TOCA_AL_JUGADOR_2		;65d9
	ld hl,0e0adh		;65db   ; su velocidad
	ld a,(0e00bh)		;65de   ; la pulsacion apuntada
	ld (0e0c5h),a		;65e1
	call GASTA_Y_APUNTA		;65e4   ; gasta un poco de velocidad
LE_TOCA_AL_JUGADOR_2:
	pop hl			;65e7
	bit 1,(hl)		;65e8
	jr z,REPARTE_EL_ESFUERZO_DEL_2		;65ea
	ld hl,0e0e4h		;65ec   ; y le toca al 2
	ld de,0e0ebh		;65ef
	ld a,(0e029h)		;65f2
	jp GASTA_LA_VELOCIDAD		;65f5
REPARTE_EL_ESFUERZO_DEL_2:
	push hl			;65f8
	ld a,(0e029h)		;65f9
	bit 2,a		;65fc   ; bit 2 de 0xE029
	jr nz,LE_TOCA_AL_JUGADOR_1		;65fe
	ld hl,0e0e3h		;6600   ; la velocidad del jugador 2
	ld a,(0e00fh)		;6603   ; su pulsacion
	ld (0e0c5h),a		;6606
	call GASTA_Y_APUNTA		;6609
LE_TOCA_AL_JUGADOR_1:
	pop hl			;660c
	bit 0,(hl)		;660d
	ret z			;660f
	ld hl,0e0aeh		;6610   ; y luego el 1
	ld de,0e0b5h		;6613
	ld a,(0e028h)		;6616
	jp GASTA_LA_VELOCIDAD		;6619
GASTA_LA_VELOCIDAD:
	bit 2,a		;661c   ; si ese atleta ya ha llegado no se le toca
	ret nz			;661e
	ld a,(hl)			;661f   ; su velocidad
	cp 005h		;6620
	jr nc,GASTA_A_TODA_VELOCIDAD		;6622   ; por debajo de 5 el rozamiento es otro
	dec hl			;6624
	ld a,001h		;6625
	ld (0e0c5h),a		;6627   ; hay marca nueva que pintar
	ld a,(0e02eh)		;662a
	set 5,a		;662d   ; bit 5 de 0xE02E: no se apunte un tramo
	ld (0e02eh),a		;662f
	call GASTA_Y_APUNTA		;6632   ; gasta lo que toque
	ld a,(hl)			;6635   ; y baja la velocidad 0x20 en BCD
	sub 020h		;6636
	daa			;6638
	ld (hl),a			;6639
	inc hl			;663a
	ld b,000h		;663b
	ld a,(hl)			;663d
	sbc a,b			;663e   ; con acarreo al byte de arriba
	daa			;663f
	ld (hl),a			;6640
	inc hl			;6641
	ld a,(hl)			;6642
	sub 014h		;6643   ; y la distancia recorrida baja 0x14
	ld (hl),a			;6645
	inc hl			;6646
	jr nc,SIN_VELOCIDAD_QUE_GASTAR		;6647
	dec (hl)			;6649
SIN_VELOCIDAD_QUE_GASTAR:
	ret			;664a
GASTA_A_TODA_VELOCIDAD:
	dec hl			;664b
	ex de,hl			;664c
	ld a,(0e021h)		;664d   ; mira a quien le toca
	rrca			;6650
	ld a,(0e0ebh)		;6651   ; la posicion del otro atleta
	jr c,COMPARA_LAS_DOS_POSICIONES		;6654
	ld a,(0e0b5h)		;6656
COMPARA_LAS_DOS_POSICIONES:
	ld c,a			;6659
	cp (hl)			;665a   ; comparada con la de este
	ex de,hl			;665b
	ld b,002h		;665c   ; se gastan dos por cuadro
	jr c,FRENA_UN_POCO		;665e   ; si va por detras, no se le frena mas
	ld a,(0e02eh)		;6660
	bit 7,a		;6663   ; bit 7 de 0xE02E: el que va delante ya frena poco
	jr nz,APUNTA_EL_REFRESCO		;6665
	ld a,(de)			;6667   ; su velocidad
	ld b,001h		;6668
	cp 018h		;666a   ; por debajo de 0x18 solo se gasta uno
	jr nc,FRENA_UN_POCO		;666c
	push hl			;666e
	ld hl,0e02eh		;666f
	set 7,(hl)		;6672
	pop hl			;6674
	jr APUNTA_EL_REFRESCO		;6675
FRENA_UN_POCO:
	push hl			;6677
	ld hl,0e02eh		;6678   ; baja el bit de "va suelto"
	res 7,(hl)		;667b
	pop hl			;667d
	ld a,(hl)			;667e   ; baja la velocidad en BCD
	sub b			;667f
	daa			;6680
	ld (hl),a			;6681
	inc hl			;6682
	push bc			;6683   ; el byte de arriba
	ld c,000h		;6684
	ld a,(hl)			;6686
	sbc a,c			;6687
	daa			;6688
	ld (hl),a			;6689
	pop bc			;668a
	inc hl			;668b
	ld a,(hl)			;668c   ; y la distancia
	sub b			;668d
	ld (hl),a			;668e
	inc hl			;668f   ; con acarreo
	jr nc,MIRA_EL_SUELO_DE_VELOCIDAD		;6690
	dec (hl)			;6692
MIRA_EL_SUELO_DE_VELOCIDAD:
	dec hl			;6693
	dec hl			;6694
	ld a,(hl)			;6695   ; por debajo de 5 la velocidad se planta
	cp 005h		;6696
	jr nc,MIRA_SI_HAY_QUE_REFRESCAR		;6698
	dec hl			;669a
	ld (hl),000h		;669b   ; en 0x05F4 de velocidad y 0x01 de distancia
	inc hl			;669d
	ld (hl),005h		;669e
	inc hl			;66a0
	ld (hl),0f4h		;66a1
	inc hl			;66a3
	ld (hl),001h		;66a4
	dec hl			;66a6
	dec hl			;66a7
MIRA_SI_HAY_QUE_REFRESCAR:
	dec hl			;66a8
	ld a,c			;66a9
	cp 011h		;66aa   ; con el otro por debajo de 0x11
	jr c,LIMPIA_EL_TRAMO		;66ac
	ex de,hl			;66ae
	ld hl,0e02eh		;66af
	bit 3,(hl)		;66b2   ; bit 3 de 0xE02E
	jr z,LIMPIA_EL_TRAMO		;66b4
	ex de,hl			;66b6
APUNTA_EL_REFRESCO:
	ld a,001h		;66b7
	ld (0e0c5h),a		;66b9   ; hay marca nueva
	push hl			;66bc
	ld hl,0e02eh		;66bd
	set 5,(hl)		;66c0
	pop hl			;66c2
	call GASTA_Y_APUNTA		;66c3
LIMPIA_EL_TRAMO:
	ld hl,0e02eh		;66c6
	res 3,(hl)		;66c9
	ret			;66cb
GASTA_Y_APUNTA:
	push de			;66cc
	push hl			;66cd
	ld b,002h		;66ce   ; dos por cuadro
	call ES_PRUEBA_IMPAR		;66d0   ; en las pruebas pares el gasto depende de lo que quede
	jr nz,GASTA_LA_VELOCIDAD_BCD		;66d3
	ld hl,(0e0b2h)		;66d5   ; la marca del jugador 2
	ld a,(0e000h)		;66d8   ; en los cuadros pares
	rrca			;66db
	jr nc,RESTA_LO_QUE_FALTA		;66dc
	ld hl,(0e0e8h)		;66de   ; la del jugador 1
RESTA_LO_QUE_FALTA:
	ld de,0fe2ch		;66e1   ; lo que falta para 0x1D4
	add hl,de			;66e4
	jr c,GASTA_DOS_POR_CUADRO		;66e5
	ld b,001h		;66e7   ; cerca de la meta solo se gasta uno
GASTA_DOS_POR_CUADRO:
	pop hl			;66e9
	push hl			;66ea
GASTA_LA_VELOCIDAD_BCD:
	ld a,(hl)			;66eb
	or a			;66ec
	jr nz,RESTA_LA_VELOCIDAD		;66ed   ; con la velocidad ya a cero no hay nada que gastar
	inc hl			;66ef
	ld a,(hl)			;66f0
	or a			;66f1
	dec hl			;66f2
	jr z,GASTA_LA_DISTANCIA		;66f3
RESTA_LA_VELOCIDAD:
	ld a,(hl)			;66f5
	sub b			;66f6   ; en BCD
	daa			;66f7
	ld (hl),a			;66f8
	jr nc,GASTA_LA_DISTANCIA		;66f9
	inc hl			;66fb
	ld a,(hl)			;66fc
	sub 001h		;66fd   ; con acarreo al byte de arriba
	daa			;66ff
	ld (hl),a			;6700
	jr nc,GASTA_LA_DISTANCIA		;6701
	xor a			;6703   ; y sin bajar de cero
	ld (hl),a			;6704
	dec hl			;6705
	ld (hl),a			;6706
GASTA_LA_DISTANCIA:
	pop hl			;6707
	push hl			;6708
	inc hl			;6709
	inc hl			;670a
	ld a,(hl)			;670b   ; la distancia, dos bytes en binario
	or a			;670c
	jr nz,RESTA_LA_DISTANCIA		;670d
	inc hl			;670f
	ld a,(hl)			;6710   ; el byte de arriba
	or a			;6711
	dec hl			;6712
	jr z,MIRA_EL_TRAMO		;6713
RESTA_LA_DISTANCIA:
	ld a,(hl)			;6715   ; le resta la velocidad
	sub b			;6716
	ld (hl),a			;6717
	jr nc,MIRA_EL_TRAMO		;6718
	inc hl			;671a   ; con acarreo al byte de arriba
	ld a,(hl)			;671b
	sub 001h		;671c
	ld (hl),a			;671e
	jr nc,MIRA_EL_TRAMO		;671f
	xor a			;6721   ; y sin bajar de cero
	ld (hl),a			;6722
	dec hl			;6723
	ld (hl),a			;6724
MIRA_EL_TRAMO:
	pop hl			;6725
	ld a,(0e0c5h)		;6726   ; la marca de refresco
	rrca			;6729
	jr nc,SIN_TRAMO		;672a   ; sin ella no hay tramo que apuntar
	xor a			;672c
	ld (0e0c5h),a		;672d
	push hl			;6730
	ld hl,0e02eh		;6731
	bit 5,(hl)		;6734   ; bit 5: el tramo no cuenta
	jr nz,APUNTA_UN_TRAMO		;6736
	set 3,(hl)		;6738   ; y si no, se apunta
APUNTA_UN_TRAMO:
	res 5,(hl)		;673a
	pop hl			;673c
	push hl			;673d
	ld a,(0e016h)		;673e   ; la prueba
	ld de,06777h		;6741   ; la tabla de avance de las de tiempo
	bit 1,a		;6744   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jr z,SUMA_EL_TRAMO		;6746
	ld de,06797h		;6748   ; o la de las de distancia
SUMA_EL_TRAMO:
	inc hl			;674b
	ld b,000h		;674c   ; el nivel de esfuerzo
	ld a,(hl)			;674e
	cp 010h		;674f
	jr c,BUSCA_EN_LA_TABLA_DE_AVANCE		;6751   ; por encima de 0x10 se recorta seis
	sub 006h		;6753
BUSCA_EN_LA_TABLA_DE_AVANCE:
	ld c,a			;6755
	ex de,hl			;6756
	add hl,bc			;6757   ; la casilla del nivel
	ld a,(hl)			;6758
	ex de,hl			;6759
	dec hl			;675a
	add a,(hl)			;675b   ; se suma a la marca en BCD
	daa			;675c
	ld (hl),a			;675d
	inc hl			;675e
	ld a,000h		;675f
	adc a,(hl)			;6761
	daa			;6762
	ld (hl),a			;6763
	push hl			;6764
	ex de,hl			;6765
	ld de,00010h		;6766   ; la segunda tira de la misma tabla
	add hl,de			;6769
	ld a,(hl)			;676a
	pop hl			;676b
	inc hl			;676c
	add a,(hl)			;676d   ; y se suma al reloj, este en binario
	ld (hl),a			;676e
	inc hl			;676f
	ld a,000h		;6770
	adc a,(hl)			;6772
	ld (hl),a			;6773
	pop hl			;6774
SIN_TRAMO:
	pop de			;6775
	ret			;6776

; ----------------------------------------------------------------------
; DATOS avance_de_las_pruebas_de_tiempo: Dos tiras de dieciseis: cuanto suma
;   la marca y cuanto el reloj en cada nivel de esfuerzo. Las usa 0x673D en
;   los 100 y los 400 metros.
;   0x6777..0x6797  (32 bytes)
DATA_avance_de_las_pruebas_de_tiempo:
	defb 094h,081h,078h,065h,047h,040h,032h,024h,018h,012h,010h,008h,007h,006h,005h,000h	; 6777  ..xeG@2$........
	defb 05eh,051h,04eh,041h,02fh,028h,020h,018h,012h,00ch,00ah,008h,007h,006h,005h,000h	; 6787  ^QNA/( .........

; ----------------------------------------------------------------------
; DATOS avance_de_las_pruebas_de_distancia: Las mismas dos tiras para longitud
;   y martillo (0x5371 del cartucho).
;   0x6797..0x67b7  (32 bytes)
DATA_avance_de_las_pruebas_de_distancia:
	defb 099h,095h,090h,085h,080h,075h,070h,060h,050h,040h,030h,020h,015h,012h,006h,000h	; 6797  .....up`P@0 ....
	defb 063h,05fh,05ah,055h,050h,04bh,046h,03ch,032h,028h,01eh,014h,00fh,00ch,006h,000h	; 67a7  c_ZUPKF<2(......

; ======================================================================
; CODIGO 0x67b7..0x6b37  (896 bytes)
; ======================================================================


SUMA_LA_VELOCIDAD_A_LA_MARCA:
	ld a,(0e0edh)		;67b7
	rrca			;67ba   ; bit 0 de 0xE0ED: el jugador 2 ya no corre
	ld hl,0e0e5h		;67bb   ; su velocidad
	ld de,0e0eeh		;67be   ; y su marca
	call nc,MULTIPLICA_LA_VELOCIDAD		;67c1
	ld a,(0e0b7h)		;67c4   ; bit 0 de 0xE0B7: el jugador 1 ya no corre
	rrca			;67c7
	ret c			;67c8
	ld hl,0e0afh		;67c9   ; su velocidad
	ld de,0e0b8h		;67cc
MULTIPLICA_LA_VELOCIDAD:
	push de			;67cf
	call ES_PRUEBA_DE_DISTANCIA		;67d0   ; en las pruebas de distancia
	ld b,019h		;67d3   ; se suma 0x19 veces
	jr nz,SUMA_REPETIDA		;67d5
	ld b,03ah		;67d7   ; y en las de tiempo 0x3A
SUMA_REPETIDA:
	ld c,000h		;67d9
	ld e,(hl)			;67db   ; la velocidad, dos bytes en BCD
	ld d,(hl)			;67dc
	inc hl			;67dd
	ld a,(hl)			;67de
	ld h,(hl)			;67df
	ld l,a			;67e0
UNA_SUMA:
	ld a,e			;67e1   ; byte de abajo
	add a,d			;67e2
	daa			;67e3
	ld e,a			;67e4
	ld a,l			;67e5   ; byte de arriba
	adc a,h			;67e6
	daa			;67e7
	ld h,a			;67e8
	ld a,c			;67e9   ; y el acarreo se guarda aparte
	adc a,000h		;67ea
	ld c,a			;67ec
	djnz UNA_SUMA		;67ed
	ld a,h			;67ef
	pop hl			;67f0   ; la casilla de destino
	add a,(hl)			;67f1   ; se le suma lo acumulado
	daa			;67f2
	ld (hl),a			;67f3
	inc hl			;67f4
	ld a,c			;67f5
	adc a,(hl)			;67f6
	daa			;67f7
	ld (hl),a			;67f8
	ret			;67f9
REPARTE_EL_AVANCE:
	ld hl,0e028h		;67fa
	bit 2,(hl)		;67fd   ; bit 2 de 0xE028: el jugador 1 ya ha llegado
	jr z,MIRA_AL_JUGADOR_2		;67ff
	ld hl,0e0b5h		;6801   ; entonces solo avanza el 2
	call AVANZA_EL_ATLETA		;6804
	ld hl,0e029h		;6807
	bit 2,(hl)		;680a   ; bit 2 de 0xE029: y el 2 tambien
	jr nz,SOLO_AVANZA_UNO		;680c
	ld hl,0e141h		;680e   ; la columna del objeto del jugador 2
	ld a,(0e0efh)		;6811   ; se le suma su avance
	add a,(hl)			;6814
	ld (hl),a			;6815
	jr FIN_DEL_REPARTO		;6816
MIRA_AL_JUGADOR_2:
	inc hl			;6818
	bit 2,(hl)		;6819   ; bit 2 de 0xE029: el 2 ha llegado
	jr z,AVANZAN_LOS_DOS		;681b
	ld hl,0e151h		;681d   ; la columna del objeto del jugador 1
	ld a,(0e0b9h)		;6820
	add a,(hl)			;6823
	ld (hl),a			;6824
SOLO_AVANZA_UNO:
	ld hl,0e0ebh		;6825
	call AVANZA_EL_ATLETA		;6828
FIN_DEL_REPARTO:
	jp LIMPIA_LOS_AVANCES		;682b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
AVANZAN_LOS_DOS:
	ld hl,(0e0b2h)		;682e   ; la posicion del jugador 1
	ld a,(0e0b9h)		;6831   ; mas su avance
	call SUMA_A_A_HL		;6834
	ex de,hl			;6837
	ld hl,(0e0e8h)		;6838   ; la del jugador 2
	ld a,(0e0efh)		;683b   ; mas el suyo
	call SUMA_A_A_HL		;683e
	push hl			;6841
	ld hl,0e0ebh		;6842
	ld a,(0e0b5h)		;6845   ; quien va delante
	cp (hl)			;6848
	pop hl			;6849
	jr nc,COMPARA_LAS_POSICIONES		;684a
	ex de,hl			;684c
COMPARA_LAS_POSICIONES:
	or a			;684d
	sbc hl,de		;684e   ; si van igualados
	jr nz,UNO_SE_QUEDA_ATRAS		;6850
	ld hl,0e0b9h		;6852   ; los dos avanzan lo suyo y no hay arrastre
	ld a,(hl)			;6855
	ld (hl),000h		;6856
	ld hl,0e151h		;6858
	add a,(hl)			;685b
	ld (hl),a			;685c
	ld hl,0e0efh		;685d
	ld a,(hl)			;6860
	ld (hl),000h		;6861
	ld hl,0e141h		;6863
	add a,(hl)			;6866
	ld (hl),a			;6867
	ret			;6868
UNO_SE_QUEDA_ATRAS:
	jp c,EL_JUGADOR_2_VA_DELANTE		;6869   ; si el de detras es el que manda, por el otro lado
	exx			;686c
	ld hl,(0e0e8h)		;686d   ; las dos posiciones en el juego alterno
	ld de,(0e0b2h)		;6870
	exx			;6874
	ld de,0e0efh		;6875   ; el avance del jugador 2
	ld a,(de)			;6878
	ld (0e0c7h),a		;6879
	ld bc,0e0b9h		;687c   ; y el del 1
	ld a,(bc)			;687f
	ld (0e0c8h),a		;6880
	ld hl,0e0ebh		;6883
	ld a,(0e0b5h)		;6886
	cp (hl)			;6889   ; el que va delante manda la camara
	jr c,MIRA_SI_CABEN_LOS_DOS		;688a
	ld de,0e0b9h		;688c
	ld a,(de)			;688f
	ld (0e0c7h),a		;6890
	ld bc,0e0efh		;6893
	ld a,(bc)			;6896
	ld (0e0c8h),a		;6897
	ld a,(0e0ebh)		;689a
	exx			;689d
	ex de,hl			;689e
	exx			;689f
MIRA_SI_CABEN_LOS_DOS:
	ld h,a			;68a0   ; la distancia entre los dos
	ld a,(bc)			;68a1
	add a,h			;68a2
	ld h,a			;68a3
	ld a,(de)			;68a4
	add a,050h		;68a5   ; con 0x50 de margen
	cp h			;68a7
	jr z,SE_SALE_DE_LA_PANTALLA		;68a8   ; si caben en pantalla, se mueven los dos
	jr c,SE_SALE_DE_LA_PANTALLA		;68aa
ARRASTRA_AL_DE_ATRAS:
	ld a,(de)			;68ac
	push af			;68ad
	exx			;68ae
	xor a			;68af
	sbc hl,de		;68b0   ; la diferencia
	ld a,l			;68b2
	exx			;68b3
	bit 7,a		;68b4
	jr z,CALCULA_EL_ARRASTRE		;68b6   ; en valor absoluto
	cpl			;68b8
CALCULA_EL_ARRASTRE:
	ld l,a			;68b9
	ld a,(bc)			;68ba
	sub l			;68bb   ; lo que se puede mover el de detras
	ld h,a			;68bc
	ld a,(de)			;68bd
	ld l,a			;68be
	ld a,h			;68bf
	sub l			;68c0
	ld b,a			;68c1
	exx			;68c2
	ld hl,0e141h		;68c3   ; las columnas de los dos objetos
	ld de,0e151h		;68c6
	exx			;68c9
	ld hl,0e0ebh		;68ca
	ld de,0e0b5h		;68cd
	ld a,(de)			;68d0   ; y quien va delante
	cp (hl)			;68d1
	jr c,REPARTE_LO_QUE_CABE		;68d2
	exx			;68d4
	ld hl,0e151h		;68d5
	ld de,0e141h		;68d8
	exx			;68db
	ex de,hl			;68dc
REPARTE_LO_QUE_CABE:
	ld a,(de)			;68dd
	add a,b			;68de   ; al de detras se le da lo que cabe
	ld (de),a			;68df
	ld a,(0e0c8h)		;68e0   ; y el resto se lo lleva el decorado
	sub b			;68e3
	ld b,a			;68e4
	exx			;68e5
	ld a,(hl)			;68e6
	exx			;68e7
	add a,b			;68e8
	exx			;68e9
	ld (hl),a			;68ea
	exx			;68eb
	pop af			;68ec
	exx			;68ed
	ex de,hl			;68ee
	add a,(hl)			;68ef
	ld (hl),a			;68f0
	jp LIMPIA_LOS_AVANCES		;68f1
SE_SALE_DE_LA_PANTALLA:
	ld hl,0e0ebh		;68f4
	ld de,0e0b5h		;68f7
	ld a,(de)			;68fa   ; quien va delante
	cp (hl)			;68fb
	jr z,EMPATE_A_POSICION		;68fc   ; empatados: desempata la velocidad
	jr c,CLAVA_LA_SEPARACION		;68fe
DESEMPATA:
	ex de,hl			;6900
CLAVA_LA_SEPARACION:
	ld a,(de)			;6901
	ld h,a			;6902
	ld a,050h		;6903   ; 0x50 es lo que caben los dos en pantalla
	sub h			;6905
	ld h,a			;6906
	ld a,(0e0c8h)		;6907   ; lo que sobra se lo come el decorado
	sub h			;690a
	ld b,a			;690b
	ld hl,0e141h		;690c   ; la columna del primer objeto
	add a,(hl)			;690f
	ld (hl),a			;6910
	ld hl,0e151h		;6911   ; y la del segundo
	ld a,b			;6914
	add a,(hl)			;6915
	ld (hl),a			;6916
	ld a,(0e0c7h)		;6917
	ld c,a			;691a
	ld a,b			;691b
	sub c			;691c
	ld b,a			;691d
	ld hl,0e0ebh		;691e
	ld de,0e0b5h		;6921
	ld a,(de)			;6924
	cp (hl)			;6925
	jr c,QUITA_LO_ARRASTRADO		;6926
	ex de,hl			;6928
QUITA_LO_ARRASTRADO:
	ld a,(hl)			;6929
	sub b			;692a
	ld (hl),a			;692b
	ld a,050h		;692c   ; el de delante se clava en 0x50
	ld (de),a			;692e
	jr LIMPIA_LOS_AVANCES		;692f
EMPATE_A_POSICION:
	ld a,(0e0efh)		;6931   ; el avance del jugador 2
	ld b,a			;6934
	ld a,(0e0b9h)		;6935   ; contra el del 1
	cp b			;6938
	jr nc,DESEMPATA		;6939
	jr CLAVA_LA_SEPARACION		;693b
EL_JUGADOR_2_VA_DELANTE:
	ld hl,0e0ebh		;693d
	ld a,(0e0b5h)		;6940   ; quien va delante de verdad
	cp (hl)			;6943
	jr c,EL_JUGADOR_1_VA_DELANTE		;6944
	ld a,(0e0b9h)		;6946   ; el avance del jugador 2
	ld hl,0e151h		;6949   ; al decorado
	add a,(hl)			;694c
	ld (hl),a			;694d
	ld a,(0e0ebh)		;694e
	cp 009h		;6951   ; con el otro por debajo de 9
	jr nc,AJUSTA_LA_SEPARACION		;6953
	ld a,(0e0efh)		;6955   ; su avance tambien al decorado
	ld l,041h		;6958
	add a,(hl)			;695a
	ld (hl),a			;695b
	jr LIMPIA_LOS_AVANCES		;695c
AJUSTA_LA_SEPARACION:
	ld hl,0e0b9h		;695e
	ld a,(0e0ebh)		;6961   ; la separacion actual
	sub (hl)			;6964
	ld b,a			;6965
	ld a,(0e0efh)		;6966   ; mas el avance del otro
	add a,b			;6969
	cp 008h		;696a   ; por debajo de 8 se recorta
	jr nc,SEPARACION_QUE_CABE		;696c
	ld b,a			;696e
	ld a,008h		;696f
	sub b			;6971
	ld b,a			;6972
	ld a,(0e0b9h)		;6973
	sub b			;6976
	ld hl,0e141h		;6977
	add a,(hl)			;697a
	ld (hl),a			;697b
	ld a,008h		;697c
	ld (0e0ebh),a		;697e   ; y la separacion se clava en 8
LIMPIA_LOS_AVANCES:
	xor a			;6981   ; los dos avances gastados
	ld (0e0b9h),a		;6982
	ld (0e0efh),a		;6985
	ret			;6988
SEPARACION_QUE_CABE:
	ld hl,0e141h		;6989
	ld a,(0e0b9h)		;698c   ; el avance del jugador 1
	ld b,a			;698f
	add a,(hl)			;6990   ; al decorado
	ld (hl),a			;6991
	ld a,(0e0ebh)		;6992   ; la separacion
	sub b			;6995
	ld b,a			;6996
	ld a,(0e0efh)		;6997   ; mas el avance del jugador 2
	add a,b			;699a
	ld (0e0ebh),a		;699b
	jr LIMPIA_LOS_AVANCES		;699e
EL_JUGADOR_1_VA_DELANTE:
	ld a,(0e0efh)		;69a0   ; el avance del jugador 2
	ld hl,0e141h		;69a3   ; al decorado
	add a,(hl)			;69a6
	ld (hl),a			;69a7
	ld a,(0e0b5h)		;69a8   ; con la separacion por debajo de 9
	cp 009h		;69ab
	jr nc,AJUSTA_LA_SEPARACION_2		;69ad
	ld a,(0e0b9h)		;69af   ; el avance del jugador 1
	ld l,051h		;69b2
	add a,(hl)			;69b4
	ld (hl),a			;69b5
	jr LIMPIA_LOS_AVANCES		;69b6
AJUSTA_LA_SEPARACION_2:
	ld hl,0e0efh		;69b8
	ld a,(0e0b5h)		;69bb   ; la separacion menos el avance del 2
	sub (hl)			;69be
	ld b,a			;69bf
	ld a,(0e0b9h)		;69c0   ; mas el avance del 1
	add a,b			;69c3
	cp 008h		;69c4   ; por encima de 8 cabe entera
	jr nc,SEPARACION_QUE_CABE_2		;69c6
	ld b,a			;69c8
	ld a,008h		;69c9   ; lo que le falta para 8
	sub b			;69cb
	ld b,a			;69cc
	ld a,(0e0efh)		;69cd   ; se le quita al avance del 2
	sub b			;69d0
	ld hl,0e151h		;69d1
	add a,(hl)			;69d4
	ld (hl),a			;69d5
	ld a,008h		;69d6   ; y la separacion se clava en 8
	ld (0e0b5h),a		;69d8
	jr LIMPIA_LOS_AVANCES		;69db
SEPARACION_QUE_CABE_2:
	ld hl,0e151h		;69dd
	ld a,(0e0efh)		;69e0   ; el avance del jugador 2
	ld b,a			;69e3
	add a,(hl)			;69e4   ; al segundo decorado
	ld (hl),a			;69e5
	ld a,(0e0b5h)		;69e6   ; la separacion
	sub b			;69e9
	ld b,a			;69ea
	ld a,(0e0b9h)		;69eb   ; mas el avance del 1
	add a,b			;69ee
	ld (0e0b5h),a		;69ef
	jr LIMPIA_LOS_AVANCES		;69f2
AVANZA_EL_ATLETA:
	push hl			;69f4
	push bc			;69f5
	push hl			;69f6
	ld bc,00004h		;69f7   ; cuatro bytes mas alla esta su avance
	add hl,bc			;69fa
	ld a,(hl)			;69fb   ; se le suma a la columna
	pop hl			;69fc
	add a,(hl)			;69fd
	ld (hl),a			;69fe
	cp 051h		;69ff   ; hasta 0x51 se mueve libre
	jr c,SIN_LLEGADA		;6a01
	inc hl			;6a03
	inc hl			;6a04
	set 6,(hl)		;6a05   ; bit 6: ya esta en el tramo final
	dec hl			;6a07
	dec hl			;6a08
	cp 0d8h		;6a09   ; y a partir de 0xD8 se planta
	jr c,SIN_LLEGADA		;6a0b
	ld (hl),0d8h		;6a0d
	inc hl			;6a0f
	inc hl			;6a10
	bit 0,(hl)		;6a11   ; bit 0: ya ha llegado
	jr nz,SIN_LLEGADA		;6a13
	set 0,(hl)		;6a15
	dec hl			;6a17
	ld (hl),00fh		;6a18   ; la postura de llegada
	ld a,0b6h		;6a1a   ; 0xE0B6 es el jugador 1
	cp l			;6a1c
	ld a,001h		;6a1d
	jr z,PINTA_LA_LLEGADA		;6a1f
	xor a			;6a21
PINTA_LA_LLEGADA:
	call PINTA_AL_ATLETA		;6a22   ; y a pintarlo
SIN_LLEGADA:
	pop bc			;6a25
	pop hl			;6a26
	ret			;6a27
EL_RELOJ_DE_LA_PRUEBA:
	ld hl,0e0b7h		;6a28
	bit 6,(hl)		;6a2b   ; bit 6 de 0xE0B7: el jugador 1 ya ha llegado
	jr nz,EL_RELOJ_DEL_JUGADOR_2		;6a2d
	ld hl,0e0abh		;6a2f   ; su reloj
	call SUMA_AL_RELOJ		;6a32
EL_RELOJ_DEL_JUGADOR_2:
	ld hl,0e0edh		;6a35
	bit 6,(hl)		;6a38   ; bit 6 de 0xE0ED
	jr nz,MIRA_EL_RELOJ_DEL_JUGADOR_1		;6a3a
	ld l,0a7h		;6a3c
	call SUMA_AL_RELOJ		;6a3e
	ld hl,0e0b7h		;6a41
	bit 6,(hl)		;6a44   ; si el 1 ya paro
	jr z,SUMA_AL_RELOJ_COMUN		;6a46
	ld a,(0e021h)		;6a48   ; y sigue en juego
	rrca			;6a4b
	jr nc,PASA_EL_CUADRO		;6a4c
SUMA_AL_RELOJ_COMUN:
	ld hl,0e0a3h		;6a4e   ; el reloj comun
	call SUMA_AL_RELOJ		;6a51
	jr PASA_EL_CUADRO		;6a54
MIRA_EL_RELOJ_DEL_JUGADOR_1:
	ld a,(0e021h)		;6a56
	bit 1,a		;6a59   ; el jugador 2 sigue en juego
	jr z,PASA_EL_CUADRO		;6a5b
	ld a,(0e0b7h)		;6a5d   ; bit 6 de 0xE0B7
	bit 6,a		;6a60
	jr z,SUMA_AL_RELOJ_COMUN		;6a62
PASA_EL_CUADRO:
	ld hl,0e0ach		;6a64
	inc (hl)			;6a67   ; el contador del reloj
	ret			;6a68
SUMA_AL_RELOJ:
	ld a,(0e0ach)		;6a69   ; el contador de cuadros del reloj
	rrca			;6a6c
	ld a,067h		;6a6d   ; un cuadro suma 0x0167 y el siguiente 0x0166
	jr c,SUMA_LAS_CENTESIMAS		;6a6f
	dec a			;6a71
SUMA_LAS_CENTESIMAS:
	add a,(hl)			;6a72   ; SEGUNDO. El reloj esta calculado para una maquina de 60 Hz
	daa			;6a73
	ld (hl),a			;6a74   ; suma en BCD, centesimas
	dec hl			;6a75
	ld a,001h		;6a76
	adc a,(hl)			;6a78
	daa			;6a79
	ld (hl),a			;6a7a
	dec hl			;6a7b
	ld a,000h		;6a7c
	adc a,(hl)			;6a7e
	daa			;6a7f
	ld (hl),a			;6a80
	ld a,(0e016h)		;6a81
	dec a			;6a84
	jr nz,LIMITE_DE_SESENTA_SEGUNDOS		;6a85
	ld a,(hl)			;6a87
	cp 040h		;6a88   ; el limite son 40 segundos
	ret nz			;6a8a
	jr SE_ACABO_EL_TIEMPO		;6a8b
LIMITE_DE_SESENTA_SEGUNDOS:
	ld a,(hl)			;6a8d
	cp 060h		;6a8e   ; y en las demas, 60
	ret nz			;6a90
SE_ACABO_EL_TIEMPO:
	inc hl			;6a91
	ld (hl),000h		;6a92   ; el reloj se planta
	ld hl,0e02eh		;6a94
	set 2,(hl)		;6a97   ; bit 2 de 0xE02E: se acabo el tiempo
	ret			;6a99

; ----------------------------------------------------------------------
; ==========  EL ATLETA DEL JUGADOR 1  ==========
; ----------------------------------------------------------------------
MUEVE_AL_ATLETA_1:
	ld hl,0e0cah		;6a9a
	bit 0,(hl)		;6a9d   ; bit 0 de 0xE0CA: ya esta puesto en su sitio
	jr nz,MIRA_EL_ESTADO_DEL_ATLETA_1		;6a9f
	set 0,(hl)		;6aa1   ; se marca para no repetirlo
	ld hl,05096h		;6aa3   ; la ficha de sprite del jugador 1
	ld (0e0b4h),hl		;6aa6
	ld a,010h		;6aa9   ; postura 0x10, la de espera
	ld (0e0b6h),a		;6aab
	call PINTA_AL_ATLETA_1		;6aae   ; y se pinta
	ld hl,06b37h		;6ab1   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | el estado inicial del atleta
	ld de,0e0bch		;6ab4   ; a su hueco de trabajo
	ld bc,00007h		;6ab7
	ldir		;6aba
	ld a,096h		;6abc   ; caracter 0x96 en la casilla del suelo
	ld (0e0c4h),a		;6abe
	ld (0e0fah),a		;6ac1
	ld hl,06b37h		;6ac4   ; el mismo estado inicial
	ld de,0e0f2h		;6ac7   ; al del segundo atleta
	ld bc,00007h		;6aca
	ldir		;6acd
BORRA_LOS_HUECOS_DE_CIFRA:
	ld de,05a50h		;6acf   ; los cuatro sitios de la VRAM donde van las cifras
	ld hl,073cfh		;6ad2   ; el glifo del cero
	ld b,008h		;6ad5   ; sus ocho bytes
	call SUBE_BYTES_CON_DIRECCION		;6ad7
	ld de,05a90h		;6ada   ; segundo hueco
	ld hl,073cfh		;6add
	ld b,008h		;6ae0
	call SUBE_BYTES_CON_DIRECCION		;6ae2
	ld de,05ad0h		;6ae5   ; tercero
	ld hl,073cfh		;6ae8
	ld b,008h		;6aeb
	call SUBE_BYTES_CON_DIRECCION		;6aed
	ld de,05b10h		;6af0   ; y cuarto
	ld hl,073cfh		;6af3
	ld b,008h		;6af6
	jp SUBE_BYTES_CON_DIRECCION		;6af8
MIRA_EL_ESTADO_DEL_ATLETA_1:
	ld hl,0e02dh		;6afb
	bit 4,(hl)		;6afe   ; bit 4 de 0xE02D: el jugador 2 ya no cuenta
	ret nz			;6b00
	inc l			;6b01
	bit 2,(hl)		;6b02   ; bit 2 de 0xE02E: se acabo el tiempo
	jp nz,ATLETA_1_FUERA_DE_TIEMPO		;6b04   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ld a,(0e028h)		;6b07   ; bit 3 de 0xE028: el atleta esta parando
	bit 3,a		;6b0a
	jp nz,ATLETA_1_PARANDO		;6b0c
	bit 1,a		;6b0f   ; bit 1: aun no ha arrancado
	jp z,SALIDA_DEL_ATLETA_1		;6b11
	ld a,(0e0b7h)		;6b14   ; bit 0 de 0xE0B7: ya ha llegado
	rrca			;6b17
	ld a,(0e02ah)		;6b18   ; el resultado del intento
	ld hl,0e0bbh		;6b1b
	jp c,MIRA_SI_HAN_LLEGADO_LOS_DOS		;6b1e   ; entonces toca la animacion de llegada
	ld hl,0e0aeh		;6b21   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y si no, la de correr
	ld de,0e0b1h		;6b24
	jp CORRE_EL_ATLETA		;6b27
ATLETA_1_FUERA_DE_TIEMPO:
	ld a,(0e02ah)		;6b2a
	or a			;6b2d   ; sin resultado no hay nada que ensenar
	jp z,SE_ACABO_LA_CARRERA		;6b2e
	ld hl,0e0bbh		;6b31
	jp ANIMA_LA_LLEGADA		;6b34

; ----------------------------------------------------------------------
; DATOS estado_inicial_del_atleta: Siete bytes que 0x6A9A copia a 0xE0BC y a
;   0xE0F2 para dejar al atleta en su sitio al empezar.
;   0x6b37..0x6b3e  (7 bytes)
DATA_estado_inicial_del_atleta:
	defb 0cfh,000h,010h,000h,0cfh,000h,020h	; 6b37

; ======================================================================
; CODIGO 0x6b3e..0x7063  (1317 bytes)
; ======================================================================


MUEVE_AL_ATLETA_2:
	ld hl,0e0cbh		;6b3e
	bit 0,(hl)		;6b41   ; bit 0 de 0xE0CB: ya esta puesto
	jr nz,MIRA_EL_ESTADO_DEL_ATLETA_2		;6b43
	set 0,(hl)		;6b45
	ld hl,05066h		;6b47   ; la ficha de sprite del jugador 2
	ld (0e0eah),hl		;6b4a
	ld a,010h		;6b4d   ; postura 0x10
	ld (0e0ech),a		;6b4f
	jp PINTA_AL_ATLETA_2		;6b52
MIRA_EL_ESTADO_DEL_ATLETA_2:
	ld hl,0e02ch		;6b55
	bit 4,(hl)		;6b58   ; bit 4 de 0xE02C
	ret nz			;6b5a
	ld l,02eh		;6b5b
	bit 2,(hl)		;6b5d   ; bit 2 de 0xE02E
	jr nz,ATLETA_2_FUERA_DE_TIEMPO		;6b5f
	ld a,(0e029h)		;6b61   ; bit 3 de 0xE029
	bit 3,a		;6b64
	jp nz,ATLETA_2_PARANDO		;6b66
	bit 1,a		;6b69   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | bit 1
	jp z,SALIDA_DEL_ATLETA_2		;6b6b
	ld a,(0e0edh)		;6b6e   ; bit 0 de 0xE0ED
	rrca			;6b71
	ld a,(0e02bh)		;6b72
	ld hl,0e0f1h		;6b75
	jp c,MIRA_SI_HAN_LLEGADO_LOS_DOS		;6b78
	ld hl,0e0e4h		;6b7b   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld de,0e0e7h		;6b7e
	jp CORRE_EL_ATLETA		;6b81
ATLETA_2_FUERA_DE_TIEMPO:
	ld a,(0e02bh)		;6b84
	or a			;6b87
	jp z,SE_ACABO_LA_CARRERA		;6b88
	ld hl,0e0f1h		;6b8b
	jp ANIMA_LA_LLEGADA		;6b8e
SALIDA_DEL_ATLETA_1:
	ld a,(0e0a1h)		;6b91   ; el contador de la salida
	cp 005h		;6b94   ; hasta 5 no pasa nada
	jr nc,ATLETA_1_EN_LA_SALIDA		;6b96
	cp 003h		;6b98   ; y por debajo de 3, tampoco
	ret c			;6b9a
	ld de,07981h		;6b9b   ; la casilla del juez de salida
	ld bc,001efh		;6b9e   ; caracter 0xEF: el pistoletazo
	call REPITE_BYTE_CON_CANDADO		;6ba1
	ld a,006h		;6ba4   ; postura 6
	ld (0e0b6h),a		;6ba6
	jp PINTA_AL_ATLETA_1		;6ba9
ATLETA_1_EN_LA_SALIDA:
	ld hl,0e02ch		;6bac
	bit 4,(hl)		;6baf   ; bit 4 de 0xE02C: ya salio
	jr nz,ATLETA_1_YA_SALIO		;6bb1
	cp 008h		;6bb3   ; con 8 arranca la carrera
	jr nc,SALIDA_NULA		;6bb5
	ld a,007h		;6bb7   ; postura 7
	ld (0e0b6h),a		;6bb9
	ld de,07982h		;6bbc   ; la casilla del juez
	ld bc,001efh		;6bbf   ; caracter 0xEF
	call REPITE_BYTE_CON_CANDADO		;6bc2
	call PINTA_AL_ATLETA_1		;6bc5
	ld a,(0e021h)		;6bc8   ; el jugador 1 no juega esta prueba
	rrca			;6bcb
	ret c			;6bcc
	ld a,(0e00bh)		;6bcd   ; y hasta que no pulse, nada
	rrca			;6bd0
	ret nc			;6bd1
	ld a,020h		;6bd2   ; 0x20 cuadros de aguante
	ld (0e0bbh),a		;6bd4
	ld a,008h		;6bd7   ; postura 8: la de arrancar
	ld (0e0b6h),a		;6bd9
	call PINTA_AL_ATLETA_1		;6bdc
	ld hl,0e02eh		;6bdf
	res 6,(hl)		;6be2   ; bit 6 de 0xE02E
	ld hl,0e02ch		;6be4   ; bit 4 de 0xE02C: ya ha salido
	set 4,(hl)		;6be7
	inc hl			;6be9
	bit 4,(hl)		;6bea   ; si el otro tambien ha salido
	ret nz			;6bec
	ld a,04ch		;6bed   ; sonido 0x4C: el disparo
	jp PIDE_UN_SONIDO		;6bef
ATLETA_1_YA_SALIO:
	ld a,(0e0bbh)		;6bf2   ; el aguante que le queda
	or a			;6bf5
	jr z,SIN_AGUANTE		;6bf6
	dec a			;6bf8
	ld (0e0bbh),a		;6bf9   ; se le va gastando
	cp 00ah		;6bfc   ; al llegar a 10
	ret nz			;6bfe
	ld a,010h		;6bff   ; postura 0x10, la de espera
	ld (0e0b6h),a		;6c01
	jp PINTA_AL_ATLETA_1		;6c04
SIN_AGUANTE:
	set 0,(hl)		;6c07   ; bit 0 de 0xE02D
	ret			;6c09
SALIDA_NULA:
	ld hl,0e028h		;6c0a
	bit 3,(hl)		;6c0d   ; bit 3 de 0xE028
	jr nz,ATLETA_1_PARANDO		;6c0f
	set 3,(hl)		;6c11   ; se marca
	inc hl			;6c13
	set 3,(hl)		;6c14   ; y en 0xE029 tambien
	set 7,(hl)		;6c16   ; bit 7: A PARTIR DE AQUI EL BOTON LO PULSA LA MAQUINA, al azar, desde
	ld hl,0e0a0h		;6c18   ; la interrupcion (0x4030). Es lo que mueve al rival CPU
	xor a			;6c1b   ; limpia el estado del atleta
	ld b,00ch		;6c1c
LIMPIA_UN_BYTE:
	ld (hl),a			;6c1e
	inc hl			;6c1f
	djnz LIMPIA_UN_BYTE		;6c20
	ld de,07983h		;6c22   ; la casilla del juez
	ld bc,001efh		;6c25   ; caracter 0xEF
	call REPITE_BYTE_CON_CANDADO		;6c28
	ld a,04ah		;6c2b   ; sonido 0x4A
	call PIDE_UN_SONIDO		;6c2d
	ld a,043h		;6c30   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y 0x43 detras
	jp PIDE_UN_SONIDO		;6c32
ATLETA_1_PARANDO:
	ld a,(0e0b6h)		;6c35   ; su postura
	cp 008h		;6c38
	jr z,ATLETA_1_SE_PARA		;6c3a   ; con la 8 ya esta parado
	ld a,(0e021h)		;6c3c
	rrca			;6c3f   ; en las pruebas impares
	jr c,PONE_LA_POSTURA_DE_ARRANQUE		;6c40
	ld a,(0e0cch)		;6c42   ; la pulsacion apuntada
	rrca			;6c45
	jr nc,PINTA_AL_ATLETA_1		;6c46
PONE_LA_POSTURA_DE_ARRANQUE:
	ld a,008h		;6c48   ; postura 8
	ld (0e0b6h),a		;6c4a
	call PINTA_AL_ATLETA_1		;6c4d
	ld a,002h		;6c50   ; dos cuadros
	ld (0e0bbh),a		;6c52
	ret			;6c55
ATLETA_1_SE_PARA:
	ld hl,0e0bbh		;6c56
	dec (hl)			;6c59   ; la cuenta
	jr nz,PINTA_AL_ATLETA_1		;6c5a
	ld hl,0e028h		;6c5c
	set 1,(hl)		;6c5f   ; bit 1 de 0xE028: ya corre
	res 3,(hl)		;6c61   ; y se quita la de parando
	ld hl,0e02eh		;6c63
	set 6,(hl)		;6c66   ; bit 6 de 0xE02E: la carrera esta en marcha
	ld a,004h		;6c68   ; velocidad inicial 4
	ld (0e0b9h),a		;6c6a
	ld a,009h		;6c6d   ; postura 9, la primera de correr
	ld (0e0b6h),a		;6c6f
PINTA_AL_ATLETA_1:
	ld a,001h		;6c72   ; el 1 es el jugador 1
	jp PINTA_AL_ATLETA		;6c74
SALIDA_DEL_ATLETA_2:
	ld a,(0e0a1h)		;6c77   ; el contador de la salida
	cp 005h		;6c7a
	jr nc,ATLETA_2_EN_LA_SALIDA		;6c7c
	cp 003h		;6c7e
	ret c			;6c80
	ld a,006h		;6c81   ; postura 6
	ld (0e0ech),a		;6c83
	jp PINTA_AL_ATLETA_2		;6c86
ATLETA_2_EN_LA_SALIDA:
	ld hl,0e02dh		;6c89
	bit 4,(hl)		;6c8c   ; bit 4 de 0xE02D
	jr nz,ATLETA_2_YA_SALIO		;6c8e
	cp 008h		;6c90
	jr nc,SALIDA_NULA_2		;6c92
	ld a,007h		;6c94   ; postura 7
	ld (0e0ech),a		;6c96
	call PINTA_AL_ATLETA_2		;6c99
	ld a,(0e021h)		;6c9c   ; el jugador 2 no juega esta prueba
	bit 1,a		;6c9f
	ret nz			;6ca1
	ld a,(0e0cdh)		;6ca2   ; su pulsacion
	rrca			;6ca5
	ret nc			;6ca6
	ld a,020h		;6ca7   ; 0x20 cuadros de aguante
	ld (0e0f1h),a		;6ca9
	ld a,008h		;6cac
	ld (0e0ech),a		;6cae   ; postura 8
	call PINTA_AL_ATLETA_2		;6cb1
	ld hl,0e02eh		;6cb4
	res 6,(hl)		;6cb7   ; bit 6 de 0xE02E
	ld hl,0e02dh		;6cb9
	set 4,(hl)		;6cbc   ; bit 4 de 0xE02D
	dec hl			;6cbe
	bit 4,(hl)		;6cbf
	ret nz			;6cc1
	ld a,04ch		;6cc2   ; sonido 0x4C
	jp PIDE_UN_SONIDO		;6cc4
ATLETA_2_YA_SALIO:
	ld a,(0e0f1h)		;6cc7
	or a			;6cca
	jr z,SIN_AGUANTE_2		;6ccb
	dec a			;6ccd   ; gasta el aguante
	ld (0e0f1h),a		;6cce
	cp 00ah		;6cd1
	ret nz			;6cd3
	ld a,010h		;6cd4   ; postura 0x10
	ld (0e0ech),a		;6cd6
	jp PINTA_AL_ATLETA_2		;6cd9
SIN_AGUANTE_2:
	set 0,(hl)		;6cdc
	ret			;6cde
SALIDA_NULA_2:
	ld hl,0e029h		;6cdf
	bit 3,(hl)		;6ce2   ; bit 3 de 0xE029
	jr nz,ATLETA_2_PARANDO		;6ce4
	set 3,(hl)		;6ce6
	ret			;6ce8
ATLETA_2_PARANDO:
	ld a,(0e0ech)		;6ce9
	cp 008h		;6cec   ; su postura
	jr z,ATLETA_2_SE_PARA		;6cee
	ld a,(0e021h)		;6cf0   ; el jugador 2 sigue en juego
	bit 1,a		;6cf3
	jr nz,ATLETA_2_ARRANCA		;6cf5
	ld a,(0e0cdh)		;6cf7   ; su pulsacion
	rrca			;6cfa
	jr nc,PINTA_AL_ATLETA_2		;6cfb
ATLETA_2_ARRANCA:
	ld a,008h		;6cfd
	ld (0e0ech),a		;6cff   ; postura 8
	call PINTA_AL_ATLETA_2		;6d02
	ld a,002h		;6d05   ; dos cuadros
	ld (0e0f1h),a		;6d07
	ret			;6d0a
ATLETA_2_SE_PARA:
	ld hl,0e0f1h		;6d0b
	dec (hl)			;6d0e
	jr nz,PINTA_AL_ATLETA_2		;6d0f
	ld hl,0e029h		;6d11   ; bit 1 de 0xE029
	set 1,(hl)		;6d14
	res 3,(hl)		;6d16
	ld hl,0e02eh		;6d18
	set 6,(hl)		;6d1b   ; bit 6 de 0xE02E
	ld a,004h		;6d1d   ; velocidad inicial 4
	ld (0e0efh),a		;6d1f
	ld a,009h		;6d22   ; postura 9
	ld (0e0ech),a		;6d24
PINTA_AL_ATLETA_2:
	xor a			;6d27   ; el 0 es el jugador 2
	jp PINTA_AL_ATLETA		;6d28
PONE_LA_POSTURA_Y_PINTA:
	dec hl			;6d2b
	dec hl			;6d2c
	dec hl			;6d2d
	dec hl			;6d2e
	ld (hl),b			;6d2f   ; la postura queda cuatro bytes antes
	ld a,0b6h		;6d30   ; 0xE0B6 es el atleta del jugador 1
	cp l			;6d32
	ld a,001h		;6d33
	jr z,PINTA_LA_POSTURA		;6d35
	xor a			;6d37
PINTA_LA_POSTURA:
	jp PINTA_AL_ATLETA		;6d38
MIRA_SI_HAN_LLEGADO_LOS_DOS:
	or a			;6d3b
	jr nz,ANIMA_LA_LLEGADA		;6d3c   ; con resultado, va por otro lado
	ld a,(0e0b7h)		;6d3e   ; bit 0 de 0xE0B7
	rrca			;6d41
	ret nc			;6d42
	ld a,(0e0edh)		;6d43   ; y bit 0 de 0xE0ED
	rrca			;6d46
	ret nc			;6d47
SE_ACABO_LA_CARRERA:
	ld a,080h		;6d48
	ld (0e0bbh),a		;6d4a   ; cuenta de 0x80 cuadros para los dos
	ld (0e0f1h),a		;6d4d
	ld hl,0e02eh		;6d50
	set 0,(hl)		;6d53   ; bit 0 de 0xE02E: intento acabado
	ld a,0a5h		;6d55   ; sonido 0xA5
	call PIDE_UN_SONIDO		;6d57
	jp L_7DE9		;6d5a   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | y para la musica
ANIMA_LA_LLEGADA:
	ld c,a			;6d5d
	dec (hl)			;6d5e   ; la cuenta de la animacion
	jr z,SE_ACABO_LA_ANIMACION		;6d5f   ; al llegar a cero se acaba
	bit 4,(hl)		;6d61   ; bit 4: va hacia atras
	jr nz,UNA_POSTURA_ATRAS		;6d63
	ld a,002h		;6d65   ; dos posturas mas
	jr CAMBIA_DE_POSTURA		;6d67
UNA_POSTURA_ATRAS:
	ld a,0ffh		;6d69   ; o una menos
CAMBIA_DE_POSTURA:
	add a,c			;6d6b
	ld b,a			;6d6c
	dec hl			;6d6d
	ld a,(0e016h)		;6d6e   ; en las pruebas de distancia la postura va cuatro bytes antes
	bit 1,a		;6d71
	jr z,PONE_LA_POSTURA_Y_PINTA		;6d73
	dec hl			;6d75
	dec hl			;6d76
	dec hl			;6d77
	dec hl			;6d78
	ld (hl),b			;6d79
	call FICHA_DEL_QUE_JUEGA		;6d7a   ; la ficha del atleta al que le toca
	ld a,b			;6d7d   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	jp PINTA_AL_ATLETA		;6d7e
SE_ACABO_LA_ANIMACION:
	ld hl,0e02eh		;6d81
	set 1,(hl)		;6d84   ; bit 1 de 0xE02E: se acabo la prueba
	ld hl,0e020h		;6d86
	res 2,(hl)		;6d89   ; y baja el bit de prueba terminada
	ret			;6d8b
CORRE_EL_ATLETA:
	push hl			;6d8c
	call FICHA_DEL_QUE_JUEGA		;6d8d   ; la ficha del que juega
	pop hl			;6d90
	ld a,(0e020h)		;6d91   ; bit 2 de 0xE020: la prueba ya termino
	bit 2,a		;6d94
	ld a,b			;6d96
	jp nz,PINTA_AL_ATLETA		;6d97
	push hl			;6d9a
	push de			;6d9b
	ld a,l			;6d9c
	ld de,0e15ch		;6d9d   ; la columna del objeto del jugador 1
	ld hl,0e028h		;6da0
	cp 0aeh		;6da3
	jr z,MIRA_SI_LLEGA_A_LA_META		;6da5
	ld de,0e14ch		;6da7   ; o la del 2
	ld hl,0e029h		;6daa
MIRA_SI_LLEGA_A_LA_META:
	ld a,(de)			;6dad
	cp 05ah		;6dae   ; la columna del objeto
	jr nc,MUEVE_LAS_PIERNAS		;6db0   ; la meta esta en 0x5A
	dec de			;6db2
	ld a,(de)			;6db3
	cp 001h		;6db4   ; y con el tramo final puesto
	jr nz,MUEVE_LAS_PIERNAS		;6db6
	set 2,(hl)		;6db8   ; bit 2: llegada
MUEVE_LAS_PIERNAS:
	pop de			;6dba
	pop hl			;6dbb
	push hl			;6dbc
	xor a			;6dbd
	cp (hl)			;6dbe   ; sin velocidad no se mueve
	jr z,PINTA_LA_ZANCADA		;6dbf
	ld a,(de)			;6dc1   ; mientras quede cuenta de paso, se gasta
	or a			;6dc2
	jr nz,GASTA_LA_CUENTA_DE_PASO		;6dc3
	ld a,016h		;6dc5   ; 0x16 menos la velocidad da los cuadros por paso
	sub (hl)			;6dc7
	daa			;6dc8
	cp 010h		;6dc9   ; en BCD
	jr c,CUADROS_POR_PASO		;6dcb
AJUSTA_EL_PASO:
	sub 006h		;6dcd
CUADROS_POR_PASO:
	srl a		;6dcf   ; dividido por ocho
	srl a		;6dd1
	srl a		;6dd3
	ld (de),a			;6dd5   ; y se guarda como cuenta
	ld a,(0e016h)		;6dd6   ; en las de distancia la postura va en otro sitio
	bit 1,a		;6dd9
	jr z,SALTA_A_LA_POSTURA_DE_TIEMPO		;6ddb
	call L_6336		;6ddd   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	jr SUBE_LA_POSTURA		;6de0
SALTA_A_LA_POSTURA_DE_TIEMPO:
	ld bc,00008h		;6de2   ; y en las de tiempo, ocho bytes mas alla
	add hl,bc			;6de5
SUBE_LA_POSTURA:
	inc (hl)			;6de6   ; postura siguiente
	ld a,00eh		;6de7   ; las posturas de correr van de 9 a 0x0E
	ld b,009h		;6de9
	cp (hl)			;6deb
	jr nc,PINTA_LA_ZANCADA		;6dec
	ld (hl),b			;6dee   ; al pasar de la 0x0E se vuelve a la 9
	ld a,048h		;6def   ; sonido 0x48: la zancada
	call PIDE_UN_SONIDO		;6df1
PINTA_LA_ZANCADA:
	pop hl			;6df4
	push hl			;6df5
	ld a,(0e016h)		;6df6   ; la prueba
	bit 1,a		;6df9
	jr z,PINTA_LA_ZANCADA_DE_TIEMPO		;6dfb
	push hl			;6dfd
	call FICHA_DEL_QUE_JUEGA		;6dfe
	pop hl			;6e01
	jr PINTA_Y_MIRA_EL_FINAL		;6e02
PINTA_LA_ZANCADA_DE_TIEMPO:
	ld a,l			;6e04
	ld b,001h		;6e05   ; el 1 es el jugador 1
	cp 0aeh		;6e07
	jr z,PINTA_Y_MIRA_EL_FINAL		;6e09
	ld b,000h		;6e0b
PINTA_Y_MIRA_EL_FINAL:
	ld a,b			;6e0d
	call PINTA_AL_ATLETA		;6e0e
	pop hl			;6e11
	jr MIRA_EL_FINAL_DE_LA_PRUEBA		;6e12
GASTA_LA_CUENTA_DE_PASO:
	ld a,(de)			;6e14
	dec a			;6e15
	ld (de),a			;6e16
	jr PINTA_LA_ZANCADA		;6e17
MIRA_EL_FINAL_DE_LA_PRUEBA:
	ld a,(0e016h)		;6e19
	bit 1,a		;6e1c   ; solo en las de distancia
	ret z			;6e1e
	ld bc,0fe2bh		;6e1f   ; lo que falta para 0x1D5
	ld hl,(0e0e8h)		;6e22
	add hl,bc			;6e25
	ret nc			;6e26   ; aun no ha llegado a la tabla
	ld a,(0e016h)		;6e27
	cp 003h		;6e2a   ; en el martillo
	jr nz,MIRA_EL_ANGULO_DEL_TIRO		;6e2c
	dec de			;6e2e
	dec de			;6e2f
	dec de			;6e30
	ld a,(de)			;6e31   ; hace falta angulo
	cp 005h		;6e32
	ret c			;6e34
MIRA_EL_ANGULO_DEL_TIRO:
	ld a,(0e0c5h)		;6e35   ; bit 1 de 0xE0C5
	bit 1,a		;6e38
	ret z			;6e3a
	xor a			;6e3b
	ld (0e0c5h),a		;6e3c
	ld hl,0e020h		;6e3f   ; bit 2 de 0xE020: la prueba se acaba
	set 2,(hl)		;6e42
	ret			;6e44
SUBE_UN_PATRON_DE_SPRITE:
	ld c,020h		;6e45   ; 32 bytes por patron
	call FIJA_ESCRITURA_CON_CANDADO		;6e47   ; fija la direccion de VRAM
	exx			;6e4a
	push bc			;6e4b
	ld a,(00006h)		;6e4c   ; el puerto de datos
	ld c,a			;6e4f
	exx			;6e50
UN_BYTE_DEL_PATRON:
	ld a,(hl)			;6e51
	or a			;6e52   ; el cero abre una racha
	jr nz,SUELTA_UN_BYTE		;6e53
	inc c			;6e55   ; la cuenta no gasta el byte de la racha
	inc hl			;6e56
	ld b,(hl)			;6e57   ; cuantos ceros
SUELTA_CEROS:
	exx			;6e58
	out (c),a		;6e59   ; el puerto de datos del VDP
	exx			;6e5b
	dec c			;6e5c   ; la cuenta baja con cada cero
	djnz SUELTA_CEROS		;6e5d
	jr SIGUIENTE_BYTE_DEL_PATRON		;6e5f
SUELTA_UN_BYTE:
	exx			;6e61
	out (c),a		;6e62   ; el byte va tal cual
	exx			;6e64
SIGUIENTE_BYTE_DEL_PATRON:
	inc hl			;6e65
	dec c			;6e66   ; hasta completar los 32
	jr nz,UN_BYTE_DEL_PATRON		;6e67
	exx			;6e69
	pop bc			;6e6a
	exx			;6e6b
	ret			;6e6c
MUEVE_EL_DECORADO:
	ld (0e0fdh),a		;6e6d   ; el 1 es el jugador 1, el 0 el jugador 2
	ld de,0e153h		;6e70   ; la columna del segundo objeto
	push de			;6e73
	ld hl,0e0c4h		;6e74   ; y la marca del jugador 1
	exx			;6e77
	ld hl,0e0b2h		;6e78   ; su posicion
	pop de			;6e7b
	exx			;6e7c
	or a			;6e7d
	jr nz,SUMA_EL_AVANCE_AL_DECORADO		;6e7e   ; con cero se pasa al jugador 2
	exx			;6e80
	ld hl,0e0e8h		;6e81   ; la posicion del jugador 2
	ld de,0e143h		;6e84   ; la columna del primer objeto
	push de			;6e87
	exx			;6e88
	pop de			;6e89
	ld hl,0e0fah		;6e8a   ; y su marca
SUMA_EL_AVANCE_AL_DECORADO:
	exx			;6e8d
	ld a,(de)			;6e8e   ; el avance del cuadro
	add a,(hl)			;6e8f   ; se acumula en la posicion
	ld (hl),a			;6e90
	inc hl			;6e91
	ld a,000h		;6e92
	adc a,(hl)			;6e94
	ld (hl),a			;6e95
	exx			;6e96
	ld a,(0e016h)		;6e97   ; en el salto de longitud aqui se acaba
	cp 002h		;6e9a
	ret z			;6e9c
	ld a,(de)			;6e9d
	add a,(hl)			;6e9e
	ld c,a			;6e9f
	ld (hl),a			;6ea0
	sub 09ch		;6ea1   ; cada 0x9C de avance toca cambiar de tramo
	jr c,CORRE_LAS_MARCAS		;6ea3
	ld (hl),a			;6ea5
	push hl			;6ea6
	push de			;6ea7
	push bc			;6ea8
	call CORRE_LAS_MARCAS		;6ea9   ; y se corre el decorado
	pop bc			;6eac
	pop de			;6ead
	pop hl			;6eae
	ld a,(0e0fdh)		;6eaf
	push de			;6eb2
	ld de,05a00h		;6eb3   ; la fila de sprites del decorado
	ld hl,0e0b8h		;6eb6
	push bc			;6eb9
	ld b,003h		;6eba
	ld c,0b7h		;6ebc   ; tres marcas por fila
	or a			;6ebe
	jr nz,BUSCA_UNA_MARCA_LIBRE		;6ebf
	ld c,087h		;6ec1   ; el jugador 2 usa la 0x87
	ld a,(0e016h)		;6ec3
	bit 1,a		;6ec6
	jr z,MARCAS_DEL_JUGADOR_1		;6ec8
	ld c,0a0h		;6eca   ; o la 0xA0 en las de distancia
MARCAS_DEL_JUGADOR_1:
	ld de,05a80h		;6ecc
	ld hl,0e0eeh		;6ecf
BUSCA_UNA_MARCA_LIBRE:
	push hl			;6ed2
	ex de,hl			;6ed3
	ld de,00040h		;6ed4   ; cuatro bytes por sprite
	add hl,de			;6ed7
	ex de,hl			;6ed8
	pop hl			;6ed9
	inc hl			;6eda   ; y cuatro por marca
	inc hl			;6edb
	inc hl			;6edc
	inc hl			;6edd
	dec b			;6ede
	jr z,PONE_LA_MARCA_EN_SU_SITIO		;6edf
	ld a,0cfh		;6ee1   ; 0xCF es fila libre
	cp (hl)			;6ee3
	jr nz,BUSCA_UNA_MARCA_LIBRE		;6ee4
PONE_LA_MARCA_EN_SU_SITIO:
	ld (hl),c			;6ee6   ; el patron de la marca
	inc hl			;6ee7
	pop bc			;6ee8
	ld a,c			;6ee9
	sub 09ch		;6eea   ; lo que sobra del tramo
	ld b,a			;6eec
	ld a,0e0h		;6eed   ; da la columna
	sub b			;6eef
	ld (hl),a			;6ef0
	xor a			;6ef1
	pop bc			;6ef2
	ld (bc),a			;6ef3   ; y el avance se da por gastado
	inc hl			;6ef4
	push hl			;6ef5
	push de			;6ef6
	push bc			;6ef7
	call PINTA_LA_CIFRA_DE_LA_MARCA		;6ef8   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio) | pinta la cifra de la marca
	pop bc			;6efb
	pop de			;6efc
	pop hl			;6efd
	ld a,020h		;6efe   ; la marca sube 0x20 en BCD
	add a,(hl)			;6f00
	daa			;6f01
	ld (hl),a			;6f02
	inc hl			;6f03
	ld a,000h		;6f04
	adc a,(hl)			;6f06
	daa			;6f07
	ld (hl),a			;6f08
	ret			;6f09
CORRE_LAS_MARCAS:
	ld b,002h		;6f0a   ; dos marcas
	ld a,(de)			;6f0c   ; lo que hay que correr
	ld c,a			;6f0d
	xor a			;6f0e
	ld (de),a			;6f0f   ; y se da por gastado
	ld a,(0e0fdh)		;6f10
	ld hl,0e0bdh		;6f13   ; las marcas del jugador 1
	or a			;6f16
	jr nz,CORRE_UNA_MARCA		;6f17
	ld hl,0e0f3h		;6f19   ; o las del 2
CORRE_UNA_MARCA:
	ld a,(hl)			;6f1c
	sub c			;6f1d   ; se le resta el avance
	ld (hl),a			;6f1e
	push hl			;6f1f
	sub 010h		;6f20   ; y si se sale por la izquierda
	jr nc,SIGUIENTE_MARCA		;6f22
	dec hl			;6f24
	ld (hl),0cfh		;6f25   ; se esconde en la fila 0xCF
SIGUIENTE_MARCA:
	pop hl			;6f27
	inc hl			;6f28   ; cuatro bytes por sprite
	inc hl			;6f29
	inc hl			;6f2a
	inc hl			;6f2b
	djnz CORRE_UNA_MARCA		;6f2c
	ld bc,0fff7h		;6f2e   ; nueve atras
	add hl,bc			;6f31
	jp CORRE_LAS_CIFRAS		;6f32
PINTA_LA_CIFRA_DE_LA_MARCA:
	push hl			;6f35   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld a,(hl)			;6f36   ; la cifra de arriba
	and 0f0h		;6f37
	rrca			;6f39   ; en la fuente
	ld hl,073cfh		;6f3a
	call SUMA_A_A_HL		;6f3d
	ld b,008h		;6f40   ; sus ocho bytes al patron del sprite
	call SUBE_BYTES_CON_DIRECCION		;6f42
	pop hl			;6f45
	inc hl			;6f46
	ld a,(hl)			;6f47   ; con la cifra de abajo a cero se acaba
	cp 000h		;6f48
	ret z			;6f4a
	and 00fh		;6f4b   ; la cifra de abajo
	rlca			;6f4d
	rlca			;6f4e
	rlca			;6f4f
	push hl			;6f50
	ld hl,00030h		;6f51   ; tres filas mas abajo
	add hl,de			;6f54
	ex de,hl			;6f55
	ld hl,073cfh		;6f56   ; en la fuente
	call SUMA_A_A_HL		;6f59
	ld b,008h		;6f5c
	call SUBE_BYTES_CON_DIRECCION		;6f5e
	pop hl			;6f61
	bit 4,(hl)		;6f62   ; bit 4: hace falta un cero delante
	ret z			;6f64
	ld hl,0fff0h		;6f65   ; dieciseis atras
	add hl,de			;6f68
	ex de,hl			;6f69
	ld hl,073d7h		;6f6a   ; el glifo del uno
	ld b,008h		;6f6d
	call SUBE_BYTES_CON_DIRECCION		;6f6f
	ret			;6f72
CORRE_LAS_CIFRAS:
	push hl			;6f73
	push de			;6f74
	ld de,07b48h		;6f75   ; la fila de las cifras del jugador 1
	ld a,0bch		;6f78
	cp l			;6f7a   ; segun de quien sean
	jr z,DOS_CIFRAS		;6f7b
	ld de,07b58h		;6f7d   ; o la del 2
DOS_CIFRAS:
	ld c,002h		;6f80
UNA_CIFRA:
	ld b,002h		;6f82
	call SUBE_BYTES_CON_DIRECCION		;6f84   ; fila y columna
	dec hl			;6f87
	dec hl			;6f88
	inc de			;6f89
	inc de			;6f8a
	inc de			;6f8b
	inc de			;6f8c
	ld a,(hl)			;6f8d   ; la fila
	ld (0e0fbh),a		;6f8e
	inc hl			;6f91
	ld a,(hl)			;6f92
	sub 010h		;6f93   ; y la columna menos 0x10
	ld (0e0fch),a		;6f95
	push hl			;6f98
	ld hl,0e0fbh		;6f99
	ld b,002h		;6f9c
	call SUBE_BYTES_CON_DIRECCION		;6f9e   ; al sprite de al lado
	pop hl			;6fa1
	inc hl			;6fa2
	inc hl			;6fa3
	inc hl			;6fa4
	inc de			;6fa5
	inc de			;6fa6
	inc de			;6fa7
	inc de			;6fa8
	dec c			;6fa9
	jr nz,UNA_CIFRA		;6faa
	pop de			;6fac
	pop hl			;6fad
	ret			;6fae
PINTA_A_LOS_DOS_ATLETAS:
	ld a,(0e000h)		;6faf
	bit 0,a		;6fb2   ; en los cuadros pares
	jr nz,PINTA_LOS_OBJETOS		;6fb4
	call AVANZA_EL_QUE_JUEGA		;6fb6   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | mueve el decorado
	ld hl,0e130h		;6fb9   ; y las dos fichas
	call MUEVE_Y_PINTA_UN_ACTOR		;6fbc
	ld hl,0e120h		;6fbf
	jp MUEVE_Y_PINTA_UN_ACTOR		;6fc2
PINTA_LOS_OBJETOS:
	ld a,(0e016h)		;6fc5
	cp 003h		;6fc8   ; en el martillo no hay tope
	jr z,PINTA_LAS_MARCAS		;6fca
	ld hl,(0e0e8h)		;6fcc   ; la posicion del jugador 2
	ld bc,0fd6dh		;6fcf   ; hasta 0x293 no se pintan
	add hl,bc			;6fd2
	ret c			;6fd3
PINTA_LAS_MARCAS:
	ld hl,0e140h		;6fd4   ; la ficha del primer objeto
	call MUEVE_Y_PINTA_UN_ACTOR		;6fd7   ; y la del segundo
	ld hl,0e150h		;6fda   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	call MUEVE_Y_PINTA_UN_ACTOR		;6fdd
	xor a			;6fe0
	call MUEVE_EL_DECORADO		;6fe1   ; corre el decorado del jugador 2
	xor a			;6fe4   ; y le borra el avance
	ld (0e143h),a		;6fe5
	ret			;6fe8
AVANZA_EL_QUE_JUEGA:
	call L_6331		;6fe9   ; la ficha del que juega
	ex de,hl			;6fec
	ld hl,0e02ch		;6fed
	ld a,(0e020h)		;6ff0   ; bit 2 de 0xE020: la prueba ya acabo
	bit 2,a		;6ff3
	jr nz,QUITA_CUATRO_SPRITES		;6ff5
	bit 1,(hl)		;6ff7   ; bit 1 de 0xE02C: ya esta en el tramo final
	jr nz,TRAMO_FINAL		;6ff9
	ld a,(de)			;6ffb   ; la columna del atleta
	cp 070h		;6ffc   ; hasta 0x70 avanza el atleta
	jr c,AVANZA_EL_ATLETA_SOLO		;6ffe
	set 1,(hl)		;7000   ; y a partir de ahi, el decorado
AVANZA_EL_DECORADO:
	ld a,(0e0b9h)		;7002
	ld hl,0e141h		;7005   ; el avance del cuadro
	add a,(hl)			;7008   ; al decorado
	ld (hl),a			;7009
GASTA_EL_AVANCE:
	ld hl,0e0b9h		;700a
	ld (hl),000h		;700d   ; el avance se da por gastado
	ld a,(0e020h)		;700f
	bit 2,a		;7012   ; bit 2 de 0xE020
	jr nz,QUITA_CUATRO_SPRITES		;7014
	ld hl,(0e0e8h)		;7016   ; la posicion del jugador 2
	ld bc,0fd6fh		;7019   ; lo que falta para 0x291
	add hl,bc			;701c
	jr nc,QUITA_CUATRO_SPRITES		;701d
	ld hl,0e02ch		;701f
	set 0,(hl)		;7022   ; bit 0 de 0xE02C: ha llegado
QUITA_CUATRO_SPRITES:
	dec de			;7024
	dec de			;7025
	dec de			;7026
	dec de			;7027
	ld hl,0e0aeh		;7028   ; la ficha del atleta del jugador 1
	jp CORRE_EL_ATLETA		;702b
AVANZA_EL_ATLETA_SOLO:
	ld hl,0e0b9h		;702e
	add a,(hl)			;7031   ; el avance del cuadro
	ld (de),a			;7032   ; a la columna
	jr GASTA_EL_AVANCE		;7033
TRAMO_FINAL:
	ld hl,(0e0e8h)		;7035
	ld bc,0fed4h		;7038   ; lo que falta para 0x12C
	add hl,bc			;703b
	jr nc,AVANZA_EL_DECORADO		;703c   ; antes de eso, avanza el decorado
	ld hl,(0e0e8h)		;703e
	ld bc,0fd88h		;7041   ; lo que falta para 0x278
	add hl,bc			;7044
	jr nc,TIRA_DEL_ATLETA_ATRAS		;7045
	ld a,(de)			;7047   ; la columna del atleta
	ld hl,0e0b9h		;7048
	add a,(hl)			;704b
	ld (de),a			;704c   ; mas el avance
	cp 060h		;704d   ; hasta 0x60
	jr c,GASTA_EL_AVANCE		;704f
	ld hl,0e02ch		;7051
	set 0,(hl)		;7054   ; y a partir de ahi, llegada
	jr GASTA_EL_AVANCE		;7056
TIRA_DEL_ATLETA_ATRAS:
	ld a,(de)			;7058
	cp 008h		;7059   ; por debajo de 8 no se le tira mas
	jr c,AVANZA_EL_DECORADO		;705b
	dec a			;705d   ; se le quitan dos columnas
	dec a			;705e
	ld (de),a			;705f
	jp AVANZA_EL_DECORADO		;7060

; ----------------------------------------------------------------------
; DATOS pantalla_del_titulo: El guion largo entero de la presentacion:
;   logotipo, el copyright de Konami y el menu. Nueve ordenes.
;   0x7063..0x73bf  (860 bytes)
DATA_pantalla_del_titulo:
	defb 009h,000h,00eh,065h,0a0h,038h,000h,000h	; 7063  ...e.8..
	defb 002h,000h,08ah,0aah,0aah,0dah,000h,000h	; 706b  ........
	defb 008h,048h,0eeh,04ah,04ah,06ah,000h,00fh	; 7073  .H.JJj..
	defb 0bfh,0ffh,0ffh,0ffh,0bfh,00fh,000h,000h	; 707b  ........
	defb 0fch,0c0h,0c0h,080h,080h,000h,011h,008h	; 7083  ........
	defb 000h,081h,042h,024h,018h,018h,024h,042h	; 708b  ..B$..$B
	defb 081h,03ch,042h,099h,0bdh,0bdh,099h,042h	; 7093  .<B....B
	defb 03ch,067h,050h,030h,03ch,042h,099h,0a1h	; 709b  <gP0<B..
	defb 0a1h,099h,042h,03ch,003h,067h,06eh,07ch	; 70a3  ..B<.gn|
	defb 079h,079h,07fh,06fh,080h,000h,000h,03dh	; 70ab  yy.o...=
	defb 0adh,0adh,0adh,03dh,000h,000h,000h,0ceh	; 70b3  ...=....
	defb 063h,06fh,06bh,06fh,000h,000h,000h,07ch	; 70bb  coko...|
	defb 056h,056h,056h,056h,000h,000h,0c0h,000h	; 70c3  VVVV....
	defb 011h,004h,0c0h,063h,0d8h,0e8h,011h,00ah	; 70cb  ...c....
	defb 0f0h,0f8h,0fch,07fh,03fh,00fh,003h,011h	; 70d3  ....?...
	defb 00ah,00fh,01fh,03fh,0feh,0fch,0f0h,0c0h	; 70db  ...?....
	defb 000h,080h,011h,006h,0ffh,000h,001h,011h	; 70e3  ........
	defb 006h,0ffh,000h,000h,011h,006h,0ffh,000h	; 70eb  ........
	defb 000h,000h,0ffh,000h,0ffh,000h,0ffh,000h	; 70f3  ........
	defb 000h,000h,003h,007h,00fh,01eh,011h,00bh	; 70fb  ........
	defb 01ch,01eh,00fh,007h,003h,011h,005h,000h	; 7103  ........
	defb 0ffh,0ffh,0ffh,011h,005h,000h,0e0h,0f0h	; 710b  ........
	defb 0f8h,03ch,011h,00bh,01ch,03ch,0f8h,0f0h	; 7113  .<...<..
	defb 0e0h,011h,007h,000h,001h,011h,00ch,003h	; 711b  ........
	defb 001h,011h,008h,000h,07fh,0ffh,0ffh,0c0h	; 7123  ........
	defb 011h,00ah,080h,0c0h,0ffh,0ffh,07fh,011h	; 712b  ........
	defb 006h,000h,0ffh,0ffh,0ffh,011h,004h,000h	; 7133  ........
	defb 0ffh,0ffh,0ffh,011h,006h,000h,0feh,0ffh	; 713b  ........
	defb 0ffh,003h,011h,00ah,001h,003h,0ffh,0ffh	; 7143  ........
	defb 0feh,011h,008h,000h,080h,011h,00ch,0c0h	; 714b  ........
	defb 080h,011h,005h,000h,060h,00eh,002h,007h	; 7153  ....`...
	defb 00fh,060h,016h,01ah,0f8h,0f0h,011h,004h	; 715b  .`......
	defb 03eh,011h,004h,03fh,01fh,03fh,07fh,0ffh	; 7163  >..?.?..
	defb 0feh,0fch,0f8h,0f0h,0e0h,0c0h,080h,000h	; 716b  ........
	defb 000h,000h,03eh,03eh,060h,035h,003h,01fh	; 7173  ..>>`5..
	defb 07fh,0fbh,060h,03dh,003h,00fh,0cfh,0efh	; 717b  ..`=....
	defb 060h,045h,003h,078h,0fch,0bch,060h,04dh	; 7183  `E.x..`M
	defb 003h,03fh,07fh,0f3h,060h,055h,003h,087h	; 718b  .?..`U..
	defb 0c7h,0c7h,060h,05dh,003h,0bch,0feh,0dfh	; 7193  ..`]....
	defb 060h,065h,06bh,078h,0fch,0bch,060h,0f0h	; 719b  `ekx..`.
	defb 0f0h,060h,000h,0f0h,0f0h,0f0h,03fh,03fh	; 71a3  .`....??
	defb 011h,006h,03eh,0f8h,0fch,0feh,07fh,03fh	; 71ab  ..>....?
	defb 01fh,00fh,007h,03eh,03eh,03eh,07eh,0fch	; 71b3  ...>>>~.
	defb 0fch,0f8h,0e0h,011h,005h,0f1h,0fbh,07fh	; 71bb  ........
	defb 01fh,011h,006h,0efh,0cfh,00fh,011h,008h	; 71c3  ........
	defb 01eh,0e1h,003h,03fh,0f1h,0e1h,0f3h,07fh	; 71cb  ...?....
	defb 01eh,011h,008h,0e7h,011h,008h,08fh,011h	; 71d3  ........
	defb 008h,01eh,0f1h,0f2h,011h,004h,0f5h,0f2h	; 71db  ........
	defb 0f1h,0e0h,010h,0c8h,068h,0c8h,028h,010h	; 71e3  ....h.(.
	defb 0e0h,061h,000h,000h,011h,004h,00fh,01eh	; 71eb  .a......	DISCO: datos distintos del cartucho (desde 0x71EF, 47 bytes)
	defb 01eh,01eh,03fh,09eh,03eh,03eh,03ch,07ch	; 71f3  ..?.>><|
	defb 078h,0f8h,0f0h,000h,0e7h,0e7h,0eeh,0eeh	; 71fb  x.......
	defb 0fch,0dch,0f8h,000h,0bfh,03fh,03fh,073h	; 7203  .....??s
	defb 077h,077h,0ffh,000h,00fh,08fh,09fh,09ch	; 720b  ww......
	defb 09ch,038h,03fh,000h,0e7h,0c7h,0c7h,00eh	; 7213  .8?.....
	defb 00eh,00eh,09fh,000h,0e0h,0f0h,0f0h,070h	; 721b  .......p
	defb 0f0h,0f0h,0e0h,000h,007h,00fh,00fh,01eh	; 7223  ........	DISCO: datos distintos del cartucho (desde 0x7227, 186 bytes)
	defb 01eh,01ch,03dh,000h,0f0h,0f8h,0f8h,071h	; 722b  ..=....q
	defb 0f1h,0f1h,0e3h,000h,0f8h,0f0h,0f0h,0e0h	; 7233  ........
	defb 0e0h,0e0h,0c0h,000h,0bch,03ch,03ch,07ch	; 723b  .....<<|
	defb 07dh,07dh,0ffh,000h,07eh,07ch,0fch,0f8h	; 7243  }}..~|..
	defb 0f8h,0f8h,0f0h,000h,03fh,03fh,03fh,073h	; 724b  ....???s
	defb 077h,077h,0ffh,000h,00fh,08eh,09eh,09ch	; 7253  ww......
	defb 09ch,03ch,038h,000h,00fh,03fh,03fh,073h	; 725b  .<8..??s
	defb 073h,0e0h,0e0h,000h,000h,080h,080h,080h	; 7263  s.......
	defb 080h,000h,000h,03fh,03ch,079h,079h,079h	; 726b  ...?<yyy
	defb 0f3h,0f3h,0f3h,0f0h,0f0h,0f0h,0e0h,0e1h	; 7273  ........
	defb 0e1h,0c3h,0c3h,0f8h,0f0h,0f1h,0e1h,0e1h	; 727b  ........
	defb 0c3h,0c3h,0c7h,0feh,0feh,0fch,0c0h,0c0h	; 7283  ........
	defb 080h,080h,081h,03fh,07fh,070h,070h,0e0h	; 728b  ...?.pp.
	defb 0feh,0fch,0fch,01fh,01fh,03bh,03bh,03bh	; 7293  ........
	defb 073h,073h,0f3h,011h,008h,080h,03dh,039h	; 729b  ss....=9
	defb 07bh,07bh,0e3h,0ffh,0ffh,07fh,0e3h,0e3h	; 72a3  {{......
	defb 0c7h,0c7h,0c7h,08fh,08fh,01fh,0c0h,0c0h	; 72ab  ........
	defb 080h,080h,001h,0f9h,0f3h,0f3h,0ffh,0deh	; 72b3  ........
	defb 0deh,0dch,09dh,099h,099h,013h,0f0h,0f0h	; 72bb  ........
	defb 0f1h,0e1h,0e1h,0e3h,0c3h,0c7h,0feh,0feh	; 72c3  ........
	defb 0fch,0c0h,0c0h,080h,080h,081h,039h,079h	; 72cb  ......9y
	defb 071h,073h,0f3h,0e3h,0e3h,0e1h,0c0h,0c0h	; 72d3  qs......
	defb 0c0h,08eh,08eh,0dch,0fch,0f8h,000h,000h	; 72db  ........
	defb 000h,001h,007h,001h,001h,003h,062h,000h	; 72e3  ......b.	DISCO: datos distintos del cartucho (datos pantalla_del_titulo) (desde 0x72E9, 3 bytes)
	defb 018h,07ch,0f8h,0f8h,0f8h,0f0h,0f0h,0f0h	; 72eb  .|......
	defb 0e0h,003h,003h,007h,007h,007h,00fh,03fh	; 72f3  .......?
	defb 03fh,0e0h,0e0h,0c0h,0c0h,0c0h,080h,0f0h	; 72fb  ?.......
	defb 0f0h,001h,006h,065h,008h,001h,002h,003h	; 7303  ...e....
	defb 004h,00ch,00eh,014h,019h,01dh,013h,00dh	; 730b  ........
	defb 015h,01ah,016h,00bh,021h,00fh,01bh,01ch	; 7313  ....!...
	defb 0ffh,065h,0d8h,028h,029h,029h,02ah,02ah	; 731b  .e.())**
	defb 00bh,00ch,00dh,00eh,00fh,010h,011h,012h	; 7323  ........
	defb 013h,014h,015h,016h,017h,018h,019h,01ah	; 732b  ........
	defb 01bh,01ch,01dh,01eh,01fh,020h,021h,0ffh	; 7333  ..... !.
	defb 066h,0e0h,026h,027h,024h,025h,022h,023h	; 733b  f.&'$%"#
	defb 0ffh,067h,080h,000h,001h,002h,003h,004h	; 7343  .g......
	defb 005h,006h,007h,008h,009h,0ffh,067h,010h	; 734b  ......g.
	defb 02bh,02ch,01eh,00bh,016h,013h,010h,021h	; 7353  +,.....!
	defb 0ffh,064h,0c0h,00eh,016h,020h,01ch,00dh	; 735b  .d... ..
	defb 019h,01bh,00fh,0ffh,003h,009h,045h,008h	; 7363  ......E.
	defb 0a8h,070h,018h,0f0h,010h,060h,010h,0f0h	; 736b  .p...`..
	defb 010h,060h,0c0h,0f0h,060h,070h,038h,060h	; 7373  .`..`p8`
	defb 088h,0f0h,003h,001h,040h,008h,000h,0f0h	; 737b  ....@...
	defb 003h,001h,041h,000h,0a8h,050h,003h,010h	; 7383  ..A..P..
	defb 043h,0d8h,00ch,06ah,004h,067h,00ch,06ah	; 738b  C..j.g.j
	defb 004h,067h,004h,0a0h,004h,066h,004h,0a0h	; 7393  .g...f..
	defb 004h,066h,004h,0a0h,004h,060h,002h,011h	; 739b  .f...`..
	defb 006h,0feh,038h,0a0h,070h,050h,040h,070h	; 73a3  ..8.pP@p
	defb 008h,077h,004h,041h,000h,010h,0bfh,073h	; 73ab  .w.A...s	DISCO: datos distintos del cartucho (desde 0x73B0, 13 bytes)
	defb 004h,041h,080h,00fh,0c7h,073h,003h,001h	; 73b3  .A...s..
	defb 041h,0f8h,020h,0a0h	; 73bb

; ----------------------------------------------------------------------
; DATOS patrones_de_relleno: Dos patrones de ocho bytes que la orden 4 del
;   guion del titulo repite para rellenar tramos de la tabla de patrones.
;   0x73bf..0x73cf  (16 bytes)
DATA_patrones_de_relleno:
	defb 060h,060h,060h,090h,060h,0f0h,060h,0f0h	; 73bf  ```.`.`.
	defb 080h,0f0h,080h,0f0h,090h,0f0h,090h,0f0h	; 73c7  ........

; ----------------------------------------------------------------------
; DATOS fuente: Los 51 glifos de 8x8 con los que se escribe TODO el cartucho.
;   El alfabeto va ordenado de la A (indice 0x0B) a la Y SALTANDOSE la Q, la X
;   y la Z, pero la Q SI existe: esta al final, en el indice 0x2C, fuera del
;   alfabeto, porque la necesita QUALIFY (la tira de 0x7354). X y Z no salen
;   en ningun rotulo. Detras van "min", "SEC", "m", el punto, las flechas y
;   los dos puntos. Los leen 0x4C8C, 0x4D5F del cartucho y 0x5B68 del
;   cartucho.
;   0x73cf..0x7567  (408 bytes)
DATA_fuente:
	defb 000h,01ch,022h,063h,063h,063h,022h,01ch	; 73cf  .."ccc".
	defb 000h,018h,038h,018h,018h,018h,018h,07eh	; 73d7  ..8....~
	defb 000h,03eh,063h,003h,00eh,03ch,070h,07fh	; 73df  .>c..<p.
	defb 000h,03eh,063h,003h,00eh,003h,063h,03eh	; 73e7  .>c...c>
	defb 000h,00eh,01eh,036h,066h,066h,07fh,006h	; 73ef  ...6ff..
	defb 000h,07fh,060h,07eh,063h,003h,063h,03eh	; 73f7  ..`~c.c>
	defb 000h,03eh,063h,060h,07eh,063h,063h,03eh	; 73ff  .>c`~cc>
	defb 000h,07fh,063h,006h,00ch,018h,018h,018h	; 7407  ..c.....
	defb 000h,03eh,063h,063h,03eh,063h,063h,03eh	; 740f  .>cc>cc>
	defb 000h,03eh,063h,063h,03fh,003h,063h,03eh	; 7417  .>cc?.c>
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 741f  ........
	defb 000h,01ch,036h,063h,063h,07fh,063h,063h	; 7427  ..6cc.cc
	defb 000h,07eh,063h,063h,07eh,063h,063h,07eh	; 742f  .~cc~cc~
	defb 000h,03eh,063h,060h,060h,060h,063h,03eh	; 7437  .>c```c>
	defb 000h,07ch,066h,063h,063h,063h,066h,07ch	; 743f  .|fcccf|
	defb 000h,07fh,060h,060h,07eh,060h,060h,07fh	; 7447  ..``~``.
	defb 000h,07fh,060h,060h,07eh,060h,060h,060h	; 744f  ..``~```
	defb 000h,03eh,063h,060h,067h,063h,063h,03fh	; 7457  .>c`gcc?
	defb 000h,063h,063h,063h,07fh,063h,063h,063h	; 745f  .ccc.ccc
	defb 000h,03ch,018h,018h,018h,018h,018h,03ch	; 7467  .<.....<
	defb 000h,01fh,006h,006h,006h,006h,066h,03ch	; 746f  ......f<
	defb 000h,063h,066h,06ch,078h,07ch,06eh,067h	; 7477  .cflx|ng
	defb 000h,060h,060h,060h,060h,060h,060h,07fh	; 747f  .``````.
	defb 000h,063h,077h,07fh,07fh,06bh,063h,063h	; 7487  .cw..kcc
	defb 000h,063h,073h,07bh,07fh,06fh,067h,063h	; 748f  .cs{.ogc
	defb 000h,03eh,063h,063h,063h,063h,063h,03eh	; 7497  .>ccccc>
	defb 000h,07eh,063h,063h,063h,07eh,060h,060h	; 749f  .~ccc~``
	defb 000h,07eh,063h,063h,062h,07ch,066h,063h	; 74a7  .~ccb|fc
	defb 000h,03eh,063h,060h,03eh,003h,063h,03eh	; 74af  .>c`>.c>
	defb 000h,07eh,018h,018h,018h,018h,018h,018h	; 74b7  .~......
	defb 000h,063h,063h,063h,063h,063h,063h,03eh	; 74bf  .cccccc>
	defb 000h,063h,063h,063h,063h,036h,01ch,008h	; 74c7  .cccc6..
	defb 000h,063h,063h,06bh,06bh,07fh,077h,022h	; 74cf  .cckk.w"
	defb 000h,066h,066h,07eh,03ch,018h,018h,018h	; 74d7  .ff~<...
	defb 000h,000h,000h,0d4h,07ch,054h,054h,056h	; 74df  ....|TTV
	defb 000h,000h,000h,0dch,00eh,0cah,0cah,0cbh	; 74e7  ........
	defb 000h,07bh,04ah,062h,033h,00ah,04ah,07bh	; 74ef  .{Jb3.J{
	defb 000h,0deh,012h,010h,0d0h,010h,012h,0deh	; 74f7  ........
	defb 000h,06dh,036h,024h,024h,024h,024h,024h	; 74ff  .m6$$$$$
	defb 000h,080h,080h,080h,080h,080h,0a0h,0c0h	; 7507  ........
	defb 010h,030h,07eh,0feh,0feh,07eh,030h,010h	; 750f  .0~..~0.
	defb 008h,00ch,07eh,07fh,07fh,07eh,00ch,008h	; 7517  ..~..~..
	defb 000h,038h,07ch,0feh,0feh,0feh,07ch,038h	; 751f  .8|...|8
	defb 000h,018h,018h,000h,000h,018h,018h,000h	; 7527  ........
	defb 000h,03eh,063h,063h,063h,06fh,066h,03dh	; 752f  .>cccof=
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7537  ........
	defb 000h,066h,0ebh,06bh,06bh,06bh,06bh,066h	; 753f  .f.kkkkf
	defb 000h,07bh,049h,041h,041h,041h,049h,079h	; 7547  .{IAAAIy
	defb 000h,06ch,0b4h,024h,024h,024h,025h,026h	; 754f  .l.$$$%&
	defb 001h,002h,004h,008h,010h,020h,040h,080h	; 7557  ..... @.
	defb 000h,000h,07eh,000h,000h,07eh,000h,000h	; 755f  ..~..~..

; ----------------------------------------------------------------------
; DATOS rotulo_619A: Rotulo de letra grande, formato de 0x4C67.
;   0x7567..0x7582  (27 bytes)
DATA_rotulo_619A:
	defb 000h,020h,000h,000h,0ffh,0ffh,011h,006h,000h,0ffh,0ffh,078h,03ch,01eh,00fh,000h	; 7567  . .........x<...
	defb 000h,0ffh,0ffh,011h,006h,000h,0ffh,0ffh,011h,004h,000h	; 7577  ...........

; ----------------------------------------------------------------------
; DATOS rotulo_61B5: Rotulo de letra grande.
;   0x7582..0x7598  (22 bytes)
DATA_rotulo_61B5:
	defb 000h,020h,011h,008h,000h,007h,003h,001h,011h,005h,000h,080h,0c0h,0e0h,0f0h,078h	; 7582  . .............x
	defb 03ch,01eh,00fh,011h,008h,000h	; 7592

; ----------------------------------------------------------------------
; DATOS rotulo_61CB: Rotulo de letra grande.
;   0x7598..0x75b7  (31 bytes)
DATA_rotulo_61CB:
	defb 000h,020h,000h,000h,000h,0ffh,0ffh,000h,000h,000h,007h,003h,001h,0ffh,0ffh,000h	; 7598  . ..............
	defb 000h,000h,080h,0c0h,0e0h,0ffh,0ffh,011h,006h,000h,0ffh,0ffh,000h,000h,000h	; 75a8  ...............

; ----------------------------------------------------------------------
; DATOS rotulo_61EA: Rotulo de letra grande.
;   0x75b7..0x75c8  (17 bytes)
DATA_rotulo_61EA:
	defb 000h,018h,011h,008h,000h,011h,005h,000h,0ffh,07fh,03fh,011h,005h,000h,0ffh,0ffh	; 75b7  ..........?.....
	defb 0ffh	; 75c7

; ----------------------------------------------------------------------
; DATOS rotulo_61FB: Rotulo de letra grande.
;   0x75c8..0x75dd  (21 bytes)
DATA_rotulo_61FB:
	defb 000h,020h,011h,008h,000h,01fh,00fh,007h,003h,001h,000h,000h,000h,011h,006h,0ffh	; 75c8  . ..............
	defb 07fh,03fh,011h,008h,0ffh	; 75d8

; ----------------------------------------------------------------------
; DATOS rotulo_6210: Rotulo de letra grande.
;   0x75dd..0x75ef  (18 bytes)
DATA_rotulo_6210:
	defb 000h,018h,011h,008h,000h,01fh,00fh,007h,003h,011h,004h,000h,011h,004h,0ffh,011h	; 75dd  ................
	defb 004h,000h	; 75ed

; ----------------------------------------------------------------------
; DATOS patrones_6222: Dos patrones de ocho bytes que SE PISAN EN UN BYTE: el
;   segundo empieza en el ultimo del primero.
;   0x75ef..0x75fe  (15 bytes)
DATA_patrones_6222:
	defb 0e9h,0e9h,0efh,0efh,0e9h,0e9h,0e9h,0e9h	; 75ef  ........
	defb 0e9h,0e9h,0efh,0efh,0e9h,0e9h,0e9h	; 75f7

; ----------------------------------------------------------------------
; DATOS rotulo_6231: Rotulo de letra grande.
;   0x75fe..0x760c  (14 bytes)
DATA_rotulo_6231:
	defb 000h,010h,002h,011h,007h,000h,002h,000h,000h,080h,000h,004h,000h,000h	; 75fe  ..............

; ----------------------------------------------------------------------
; DATOS patrones_623F: Dos patrones de ocho bytes.
;   0x760c..0x761c  (16 bytes)
DATA_patrones_623F:
	defb 089h,089h,0ffh,0ffh,089h,089h,089h,089h	; 760c  ........
	defb 089h,089h,089h,0ffh,0ffh,089h,089h,089h	; 7614  ........

; ----------------------------------------------------------------------
; DATOS rotulo_624F: Rotulo de letra grande.
;   0x761c..0x762d  (17 bytes)
DATA_rotulo_624F:
	defb 000h,010h,000h,001h,000h,001h,011h,004h,000h,008h,001h,000h,009h,000h,000h,004h	; 761c  ................
	defb 000h	; 762c

; ----------------------------------------------------------------------
; DATOS patron_6260: Un patron de ocho bytes.
;   0x762d..0x7635  (8 bytes)
DATA_patron_6260:
	defb 032h,0a2h,022h,032h,022h,022h,0a2h,022h	; 762d  2."2""."

; ----------------------------------------------------------------------
; DATOS rotulo_6268: Rotulo de letra grande.
;   0x7635..0x7643  (14 bytes)
DATA_rotulo_6268:
	defb 000h,010h,000h,001h,011h,007h,000h,001h,000h,080h,000h,000h,004h,000h	; 7635  ..............

; ----------------------------------------------------------------------
; DATOS rotulo_6276: Rotulo de letra grande.
;   0x7643..0x766b  (40 bytes)
DATA_rotulo_6276:
	defb 000h,030h,000h,011h,007h,003h,01ch,038h,070h,0e1h,0cdh,0cdh,0fdh,079h,000h,000h	; 7643  .0.....8p....y..
	defb 000h,0eeh,06bh,06bh,06bh,0ebh,000h,000h,000h,073h,01ah,07ah,05ah,07ah,000h,003h	; 7653  ..kkk....s.zZz..
	defb 000h,0f3h,011h,004h,05bh,011h,008h,000h	; 7663  ....[...

; ----------------------------------------------------------------------
; DATOS rotulo_629E: Rotulo de tipo 0: DECLARA 24 bytes y solo lleva 16 suyos;
;   los ocho que faltan los toma del bloque de detras, que es de donde 0x4CAF
;   saca los bits al estirar las letras.
;   0x766b..0x767d  (18 bytes)
DATA_rotulo_629E:
	defb 000h,018h,0ffh,033h,033h,033h,0f0h,09ch,09ch,09ch,0ffh,033h,033h,033h,0f0h,09ch	; 766b  ...333.....333..
	defb 09ch,09ch	; 767b

; ----------------------------------------------------------------------
; DATOS rotulo_62B0: Rotulo de tipo 0, con el mismo prestamo de ocho bytes.
;   0x767d..0x768b  (14 bytes)
DATA_rotulo_62B0:
	defb 000h,018h,073h,073h,011h,005h,07ch,038h,073h,073h,011h,005h,07ch,038h	; 767d  ..ss..|8ss..|8

; ----------------------------------------------------------------------
; DATOS rotulo_62BE: Rotulo de tipo 0, con el mismo prestamo de ocho bytes.
;   0x768b..0x7699  (14 bytes)
DATA_rotulo_62BE:
	defb 000h,018h,0e3h,011h,005h,0c3h,081h,0ffh,0e3h,011h,005h,0c3h,081h,0ffh	; 768b  ..............

; ----------------------------------------------------------------------
; DATOS patrones_62CC: Tres patrones de ocho bytes que la orden 4 del guion
;   del marcador repite.
;   0x7699..0x76b1  (24 bytes)
DATA_patrones_62CC:
	defb 0e0h,041h,04fh,04fh,097h,051h,05fh,05fh	; 7699  .AOO.Q__
	defb 095h,095h,0f1h,07fh,07fh,07fh,074h,074h	; 76a1  ......tt
	defb 0f1h,071h,07bh,07bh,07bh,0edh,0edh,0b0h	; 76a9  .q{{{...

; ----------------------------------------------------------------------
; DATOS rotulo_62E4: Rotulo de letra grande.
;   0x76b1..0x76c5  (20 bytes)
DATA_rotulo_62E4:
	defb 011h,02dh,00ah,004h,00ah,005h,00ah,006h,00ah,007h,00ah,008h,00ah,009h,00ah,02eh	; 76b1  .-..............
	defb 00ah,02dh,02dh,0ffh	; 76c1

; ----------------------------------------------------------------------
; DATOS rotulo_62F8: Rotulo de tipo 0 que si cabe entero: ocho ceros y
;   dieciseis 0xFF, justo los 24 bytes que declara.
;   0x76c5..0x76cd  (8 bytes)
DATA_rotulo_62F8:
	defb 000h,018h,011h,008h,000h,011h,010h,0ffh	; 76c5  ........

; ----------------------------------------------------------------------
; DATOS patrones_6300: Cuatro patrones de ocho bytes.
;   0x76cd..0x76ed  (32 bytes)
DATA_patrones_6300:
	defb 0c6h,039h,039h,039h,039h,028h,039h,028h	; 76cd  .9999(9(
	defb 039h,028h,028h,039h,028h,028h,039h,028h	; 76d5  9((9((9(
	defb 0c6h,028h,028h,028h,0c6h,0c6h,028h,0c6h	; 76dd  .(((..(.
	defb 028h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h	; 76e5  (.......

; ----------------------------------------------------------------------
; DATOS rotulo_100_metros: "100 METER DASH" en letra grande, glifo a glifo.
;   0x76ed..0x76ff  (18 bytes)
DATA_rotulo_100_metros:
	defb 011h,00ah,001h,000h,000h,00ah,017h,00fh,01dh,00fh,01bh,00ah,00eh,00bh,01ch,012h	; 76ed  ................
	defb 00ah,0ffh	; 76fd

; ----------------------------------------------------------------------
; DATOS rotulo_400_metros: "400 METER DASH". Es el rotulo de arriba con el
;   primer glifo cambiado de 1 a 4: por eso la prueba 4 comparte decorado y
;   marcador con la 1.
;   0x76ff..0x7711  (18 bytes)
DATA_rotulo_400_metros:
	defb 011h,00ah,004h,000h,000h,00ah,017h,00fh,01dh,00fh,01bh,00ah,00eh,00bh,01ch,012h	; 76ff  ................
	defb 00ah,0ffh	; 770f

; ----------------------------------------------------------------------
; DATOS rotulo_salto_de_longitud: "LONG JUMP" en letra grande.
;   0x7711..0x771e  (13 bytes)
DATA_rotulo_salto_de_longitud:
	defb 011h,00ah,016h,019h,018h,011h,00ah,014h,01eh,017h,01ah,00ah,0ffh	; 7711  .............

; ----------------------------------------------------------------------
; DATOS rotulo_lanzamiento_de_martillo: "HAMMER THROW" en letra grande.
;   0x771e..0x772f  (17 bytes)
DATA_rotulo_lanzamiento_de_martillo:
	defb 011h,00ah,00ah,012h,00bh,017h,017h,00fh,01bh,00ah,01dh,012h,01bh,019h,020h,00ah	; 771e  .............. .
	defb 0ffh	; 772e

; ----------------------------------------------------------------------
; DATOS marco_del_marcador_grande: Guion largo de nueve ordenes que dibuja el
;   marco del marcador y sube los rotulos grandes de arriba.
;   0x772f..0x7796  (103 bytes)
DATA_marco_del_marcador_grande:
	defb 009h,003h,008h,077h,000h,008h,001h,008h	; 772f  ...w....
	defb 080h,008h,0c0h,008h,0e0h,008h,0f0h,008h	; 7737  ........
	defb 0f8h,008h,0fch,008h,0feh,001h,002h,077h	; 773f  .......w
	defb 040h,01ch,01ah,00fh,00eh,02fh,030h,031h	; 7747  @..../01
	defb 032h,0ffh,077h,0d0h,024h,025h,01eh,0ffh	; 774f  2.w.$%..
	defb 002h,003h,068h,020h,06bh,076h,07dh,076h	; 7757  ..h kv}v
	defb 08bh,076h,001h,001h,06fh,020h,01ah,016h	; 775f  .v..o ..
	defb 00bh,021h,00fh,01bh,011h,017h,019h,01fh	; 7767  .!......
	defb 02ah,02ah,0ffh,003h,002h,057h,000h,040h	; 776f  **...W.@
	defb 0a4h,0c0h,0f0h,004h,048h,020h,008h,099h	; 7777  ....H ..
	defb 076h,004h,048h,060h,008h,0a1h,076h,004h	; 777f  v.H`..v.	DISCO: datos distintos del cartucho (desde 0x7780, 10 bytes)
	defb 048h,0a0h,008h,0a9h,076h,003h,003h,04fh	; 7787  H...v..O
	defb 000h,070h,0f0h,008h,0f4h,008h,064h	; 778f

; ----------------------------------------------------------------------
; DATOS pantallas_de_los_100_metros: Lista de nueve guiones largos: la pista,
;   las calles y el fondo de los 100 y los 400 metros (en el cartucho, 0x63C9)
;   0x7796..0x7810  (122 bytes)
DATA_pantallas_de_los_100_metros:
	defb 009h,002h,002h,001h,068h,0e0h,067h,075h	; 7796  ....h.gu
	defb 002h,002h,06ah,0a0h,01ch,076h,0feh,075h	; 779e  ..j..v.u	DISCO: datos distintos del cartucho (desde 0x779E, 4 bytes)
	defb 001h,002h,001h,06ch,0a0h,043h,076h,001h	; 77a6  ...l.Cv.	DISCO: datos distintos del cartucho (desde 0x77A6, 5 bytes)
	defb 003h,001h,048h,0e0h,060h,0f9h,003h,004h	; 77ae  ..H.`...
	defb 04ah,0a0h,004h,02dh,076h,004h,04ah,0c0h	; 77b6  J..-v.J.	DISCO: datos distintos del cartucho (desde 0x77BB, 4 bytes)
	defb 004h,00ch,076h,003h,003h,04ah,0e0h,060h	; 77be  ..v..J.`
	defb 0f4h,060h,0f2h,000h,0f9h,001h,003h,003h	; 77c6  .`......
	defb 04ch,0a0h,000h,0f4h,000h,0f4h,080h,0f4h	; 77ce  L.......
	defb 001h,002h,003h,070h,020h,067h,075h,082h	; 77d6  ...p gu.
	defb 075h,098h,075h,001h,002h,004h,076h,070h	; 77de  u.u...vp	DISCO: datos distintos del cartucho (desde 0x77E1, 5 bytes)
	defb 0feh,075h,0feh,075h,0feh,075h,01ch,076h	; 77e6  .u.u.u.v
	defb 001h,003h,002h,050h,020h,000h,0f9h,020h	; 77ee  ...P ..
	defb 0f9h,004h,004h,056h,070h,004h,00ch,076h	; 77f6  ...Vp..v
	defb 003h,001h,056h,090h,020h,089h,004h,056h	; 77fe  ..V. ..V
	defb 0b0h,004h,014h,076h,004h,056h,0d0h,004h	; 7806  ...v.V..	DISCO: datos distintos del cartucho (desde 0x780A, 4 bytes)
	defb 02dh,076h	; 780e

; ----------------------------------------------------------------------
; DATOS marcador_de_los_100_metros: Guion corto del marcador de las pruebas de
;   tiempo.
;   0x7810..0x785a  (74 bytes)
DATA_marcador_de_los_100_metros:
	defb 079h,060h,0feh,021h,0a8h,0eeh,0eeh,0eeh	; 7810  y`.!....
	defb 0feh,03ch,0a8h,0feh,020h,057h,0feh,020h	; 7818  .<.. W.
	defb 05bh,0d5h,0d5h,0f2h,0fch,0e9h,0feh,01bh	; 7820  [.......
	defb 0d5h,0feh,020h,0d9h,000h,0f2h,0fch,0e9h	; 7828  .. .....
	defb 0feh,005h,000h,0ech,0edh,0eeh,0fah,0fbh	; 7830  ........
	defb 0feh,004h,000h,0f1h,0fch,0e9h,0feh,005h	; 7838  ........
	defb 000h,0ech,0edh,0eeh,0fah,0fbh,000h,0feh	; 7840  ........
	defb 040h,0ddh,0feh,020h,0d1h,0d5h,0d5h,0f1h	; 7848  @.. ....
	defb 0fch,0e9h,0feh,01bh,0d5h,0feh,020h,0d9h	; 7850  ...... .
	defb 0ffh,0ffh	; 7858

; ----------------------------------------------------------------------
; DATOS pantallas_de_longitud_y_martillo: Lista de trece guiones largos: el
;   foso, el circulo y el fondo de las dos pruebas de distancia.
;   0x785a..0x7987  (301 bytes)
DATA_pantallas_de_longitud_y_martillo:
	defb 00dh,002h,002h,002h,068h,0e0h,01ch,076h	; 785a  ....h..v
	defb 043h,076h,001h,001h,06eh,0e0h,010h,019h	; 7862  Cv..n...
	defb 01eh,016h,0ffh,003h,004h,048h,0e0h,004h	; 786a  .....H..
	defb 02dh,076h,003h,009h,049h,000h,000h,0f4h	; 7872  -v..I...
	defb 000h,0f4h,001h,099h,001h,0ffh,001h,099h	; 787a  ........
	defb 001h,0ffh,001h,099h,001h,0ffh,002h,099h	; 7882  ........
	defb 003h,001h,04eh,0e0h,020h,091h,001h,002h	; 788a  ..N. ...
	defb 008h,070h,020h,067h,075h,082h,075h,098h	; 7892  .p gu.u.
	defb 075h,0b7h,075h,0c8h,075h,0c8h,075h,0c8h	; 789a  u.u.u.u.
	defb 075h,0ddh,075h,001h,002h,001h,072h,0e0h	; 78a2  u.u...r.	DISCO: datos distintos del cartucho (desde 0x78A5, 12 bytes)
	defb 0b1h,076h,001h,002h,005h,075h,008h,0feh	; 78aa  .v...u..
	defb 075h,0feh,075h,0feh,075h,01ch,076h,035h	; 78b2  u.u.u.v5
	defb 076h,002h,002h,001h,075h,068h,01ch,076h	; 78ba  v...uh.v	DISCO: datos distintos del cartucho (desde 0x78BB, 11 bytes)
	defb 002h,004h,076h,000h,0c5h,076h,0c5h,076h	; 78c2  ..v..v.v
	defb 0c5h,076h,0c5h,076h,001h,000h,001h,075h	; 78ca  .v.v...u
	defb 0b0h,040h,011h,004h,000h,07fh,0ffh,011h	; 78d2  .@......
	defb 00ch,0c0h,0ffh,07fh,011h,008h,000h,0ffh	; 78da  ........
	defb 0ffh,011h,004h,000h,0ffh,0ffh,011h,008h	; 78e2  ........
	defb 000h,0feh,0ffh,003h,003h,063h,093h,093h	; 78ea  .....c..
	defb 063h,011h,006h,003h,0ffh,0feh,011h,004h	; 78f2  c.......
	defb 000h,001h,003h,003h,050h,020h,000h,0f9h	; 78fa  ....P ..
	defb 020h,0f9h,040h,0f2h,004h,004h,051h,080h	; 7902   .@...Q.
	defb 00ch,0efh,075h,003h,001h,051h,0e0h,060h	; 790a  ..u..Q.`
	defb 0e9h,004h,052h,040h,00ch,0f6h,075h,003h	; 7912  ..R@..u.
	defb 001h,052h,0a0h,040h,0f2h,001h,003h,009h	; 791a  .R.@....
	defb 052h,0e0h,008h,02fh,070h,07fh,018h,02fh	; 7922  R../p../
	defb 070h,07fh,018h,02fh,070h,07fh,018h,02fh	; 792a  p../p../
	defb 070h,07fh,010h,02fh,005h,004h,055h,008h	; 7932  p../..U.
	defb 004h,00ch,076h,003h,001h,055h,028h,020h	; 793a  ..v..U(
	defb 089h,004h,055h,048h,004h,014h,076h,004h	; 7942  ..UH..v.	DISCO: datos distintos del cartucho (desde 0x7949, 4 bytes)
	defb 055h,068h,004h,02dh,076h,003h,001h,055h	; 794a  Uh.-v..U
	defb 088h,020h,05eh,004h,004h,056h,000h,008h	; 7952  . ^..V..
	defb 0cdh,076h,004h,056h,040h,008h,0d5h,076h	; 795a  .v.V@..v	DISCO: datos distintos del cartucho (desde 0x795C, 16 bytes)
	defb 004h,056h,080h,008h,0ddh,076h,004h,056h	; 7962  .V...v.V
	defb 0c0h,008h,0e5h,076h,001h,003h,00ah,055h	; 796a  ...v...U
	defb 0a8h,008h,055h,006h,079h,00ch,070h,006h	; 7972  ..U.y.p.
	defb 072h,006h,079h,004h,000h,006h,072h,006h	; 797a  r.y...r.
	defb 079h,00ch,070h,006h,072h	; 7982

; ----------------------------------------------------------------------
; DATOS marcador_del_salto_de_longitud: Guion corto con la columna de intentos
;   y el rotulo de metros.
;   0x7987..0x79d0  (73 bytes)
DATA_marcador_del_salto_de_longitud:
	defb 079h,060h,0feh,060h,038h,0feh,020h,01fh	; 7987  y`.`8. .
	defb 0feh,020h,060h,0feh,020h,0b0h,0feh,020h	; 798f  . `. ..	DISCO: datos distintos del cartucho (desde 0x7993, 4 bytes)
	defb 0b0h,0feh,020h,0a4h,0feh,020h,0a8h,0feh	; 7997  .. .. ..
	defb 004h,0ach,0b6h,0b9h,0b9h,0bbh,0feh,018h	; 799f  ........
	defb 0ach,0feh,004h,0b0h,0b7h,0f2h,0f0h,0bch	; 79a7  ........
	defb 0feh,018h,0b0h,0feh,004h,0b0h,0b8h,0bah	; 79af  ........	DISCO: datos distintos del cartucho (desde 0x79B0, 4 bytes)
	defb 0bah,0bdh,0feh,018h,0b0h,0ffh,07ah,0e0h	; 79b7  ......z.	DISCO: datos distintos del cartucho (datos marcador_del_salto_de_longitud) (desde 0x79BC, 3 bytes)
	defb 000h,0e8h,0e9h,0eah,0eah,0ebh,0efh,0feh	; 79bf  ........
	defb 014h,000h,0ech,0edh,0eeh,0fah,0fbh,0ffh	; 79c7  ........
	defb 0ffh	; 79cf

; ----------------------------------------------------------------------
; DATOS marcador_del_martillo: Guion corto del marcador del lanzamiento.
;   0x79d0..0x7a24  (84 bytes)
DATA_marcador_del_martillo:
	defb 079h,060h,0feh,0a0h,038h,0feh,014h,0b5h	; 79d0  y`..8...
	defb 0b6h,0b9h,0b9h,0bbh,0feh,008h,0b5h,0feh	; 79d8  ........	DISCO: datos distintos del cartucho (desde 0x79DD, 14 bytes)
	defb 014h,0b5h,0b7h,0f2h,0f0h,0bch,0feh,008h	; 79e0  ........
	defb 0b5h,0feh,014h,0b5h,0b8h,0bah,0bah,0bdh	; 79e8  ........
	defb 0feh,008h,0b5h,0feh,00ah,0c0h,0c0h,0c1h	; 79f0  ........	DISCO: datos distintos del cartucho (desde 0x79F4, 30 bytes)
	defb 0feh,014h,0c1h,0feh,00ah,0c8h,0c8h,0c9h	; 79f8  ........
	defb 0feh,014h,0c9h,0feh,00ah,0d0h,0d0h,0d1h	; 7a00  ........
	defb 0feh,014h,0d1h,0feh,00ah,0d8h,0d8h,0d9h	; 7a08  ........
	defb 0feh,014h,0d9h,000h,0e8h,0e9h,0eah,0eah	; 7a10  ........
	defb 0ebh,0efh,0feh,014h,000h,0ech,0edh,0eeh	; 7a18  ........
	defb 0fah,0fbh,0ffh,0ffh	; 7a20

; ----------------------------------------------------------------------
; DATOS rotulos_de_la_pizarra: Los cuatro rotulos de la pizarra, uno por
;   prueba (0x7A24, 0x7A2B, 0x7A32, 0x7A55), que 0x4269 saca de la tabla de
;   0x4F39
;   0x7a24..0x7a5c  (56 bytes)
DATA_rotulos_de_la_pizarra:
	defb 001h,002h,001h,06dh,040h,0edh,076h,001h,002h,001h,069h,0c0h,011h,077h,003h,002h	; 7a24  ...m@.v...i..w..	DISCO: datos distintos del cartucho (desde 0x7A2B, 12 bytes)
	defb 001h,069h,0c0h,01eh,077h,003h,003h,049h,000h,000h,0f5h,000h,0f5h,000h,0f5h,003h	; 7a34  .i..w..I........
	defb 007h,055h,0b0h,006h,075h,00ch,070h,00ch,075h,004h,000h,00ch,075h,00ch,070h,006h	; 7a44  .U..u.p.u...u.p.
	defb 075h,001h,002h,001h,06dh,040h,0ffh,076h	; 7a54  u...m@.v

; ----------------------------------------------------------------------
; DATOS punteros_de_melodia: Treinta y nueve punteros a las tiras de melodia
;   de 0x7AAA; 0x7DC6 los indexa desde uno (por eso apunta a 0x7A5A, dos bytes
;   antes). En el cartucho, 0x6D28
;   0x7a5c..0x7aaa  (78 bytes)
DATA_punteros_de_melodia:
	defb 0aah,07ah,03ch,07dh,0d0h,07ah,0e2h,07ch,0abh,07ah,02bh,07dh,02bh,07dh,012h,07dh	; 7a5c  .z<}.z.|.z+}+}.}	DISCO: datos distintos del cartucho (MOTOR_DEL_SALTO) (desde 0x7A5C, 78 bytes)
	defb 037h,07dh,0d9h,07ah,008h,07bh,0aah,07ah,01ah,07bh,061h,07bh,0aah,07ah,016h,07dh	; 7a6c  7}.z.{.z.{a{.z.}
	defb 023h,07dh,008h,07dh,00dh,07dh,012h,07dh,012h,07dh,077h,07bh,0adh,07bh,0d6h,07bh	; 7a7c  #}.}.}.}.}w{.{.{
	defb 0fch,07bh,017h,07ch,032h,07ch,04dh,07ch,060h,07ch,073h,07ch,086h,07ch,0a7h,07ch	; 7a8c  .{.|2|M|`|s|.|.|
	defb 0c8h,07ch,008h,07dh,008h,07dh,008h,07dh,0aah,07ah,0aah,07ah,0aah,07ah	; 7a9c  .|.}.}.}.z.z.z

; ----------------------------------------------------------------------
; DATOS melodias: Las tiras de notas (en el cartucho, 0x6D76-0x702E)
;   0x7aaa..0x7d5f  (693 bytes)
DATA_melodias:
	defb 0ffh,021h,011h,051h,0a0h,061h,0a0h,071h	; 7aaa  .!.Q.a.q
	defb 0a0h,081h,0a0h,091h,0a0h,0a1h,0a0h,0b1h	; 7ab2  ........
	defb 0a0h,0c1h,0a0h,0d1h,0a0h,0e1h,0a0h,0d1h	; 7aba  ........
	defb 0a0h,0b1h,0a0h,091h,0a0h,081h,0a0h,071h	; 7ac2  .......q
	defb 0a0h,061h,0a0h,051h,0a0h,0ffh,021h,01ch	; 7aca  .a.Q..!.
	defb 0b0h,00ch,023h,000h,000h,0feh,0ffh,021h	; 7ad2  ..#....!
	defb 0f1h,050h,0f2h,040h,0f1h,000h,0e2h,010h	; 7ada  .P.@....
	defb 0e1h,0a0h,0d2h,040h,0d1h,050h,0c1h,0d0h	; 7ae2  ...@.P..
	defb 0b1h,080h,0b1h,0c0h,0a2h,020h,0a1h,010h	; 7aea  ..... ..
	defb 091h,0d0h,091h,020h,081h,0a0h,023h,082h	; 7af2  ... ..#.
	defb 030h,071h,050h,071h,0a0h,061h,0f0h,061h	; 7afa  0qPq.a.a
	defb 0c0h,051h,0a0h,051h,0f0h,0ffh,023h,01fh	; 7b02  .Q.Q..#.
	defb 00ch,00bh,00ah,009h,008h,01dh,008h,01ch	; 7b0a  ........
	defb 007h,01bh,007h,01ah,006h,019h,006h,0ffh	; 7b12  ........
	defb 021h,0f1h,050h,0f2h,040h,0f1h,000h,0e2h	; 7b1a  !.P.@...
	defb 010h,0e1h,0a0h,0d2h,040h,0d1h,050h,0c1h	; 7b22  ....@.P.
	defb 0d0h,0b1h,080h,0b1h,0c0h,0a2h,020h,0a1h	; 7b2a  ...... .
	defb 010h,0f1h,050h,0f2h,040h,0f1h,000h,0e2h	; 7b32  ..P.@...
	defb 010h,0e1h,0a0h,0d2h,040h,0d1h,050h,0c1h	; 7b3a  ....@.P.
	defb 0d0h,0b1h,080h,0b1h,0c0h,0a2h,020h,0a1h	; 7b42  ...... .
	defb 010h,091h,0d0h,091h,020h,081h,0a0h,023h	; 7b4a  .... ..#
	defb 082h,030h,071h,050h,071h,0a0h,061h,0f0h	; 7b52  .0qPq.a.
	defb 061h,0c0h,051h,0a0h,051h,0f0h,0ffh,023h	; 7b5a  a.Q.Q..#
	defb 01fh,00ch,00bh,00ah,009h,00ch,00bh,00ah	; 7b62  ........
	defb 009h,008h,01dh,008h,01ch,007h,01bh,007h	; 7b6a  ........
	defb 01ah,006h,019h,006h,0ffh,0d7h,0fch,0e2h	; 7b72  ........	DISCO: datos distintos del cartucho (datos melodias) (desde 0x7B77, 133 bytes)
	defb 081h,080h,0e1h,088h,060h,050h,030h,052h	; 7b7a  ....`P0R
	defb 012h,0e2h,082h,080h,0e1h,010h,050h,032h	; 7b82  ......P2
	defb 002h,062h,060h,050h,030h,052h,012h,082h	; 7b8a  .b`P0R..
	defb 0e2h,081h,080h,0e1h,088h,060h,050h,030h	; 7b92  .....`P0
	defb 052h,012h,0e2h,082h,080h,0e1h,010h,050h	; 7b9a  R......P
	defb 032h,002h,062h,060h,050h,030h,013h,0d3h	; 7ba2  2.b`P0..
	defb 0fch,0c0h,0ffh,0d7h,0fbh,0e2h,031h,030h	; 7baa  ......10
	defb 0e1h,038h,010h,010h,010h,0e2h,082h,082h	; 7bb2  .8......
	defb 055h,082h,082h,085h,082h,082h,0e1h,012h	; 7bba  U.......
	defb 0e2h,031h,030h,0e1h,038h,010h,010h,010h	; 7bc2  .10.8...
	defb 0e2h,082h,082h,055h,082h,082h,085h,083h	; 7bca  ...U....
	defb 0d3h,0fch,0c0h,0ffh,0d7h,0fch,0e3h,0c2h	; 7bd2  ........
	defb 002h,002h,002h,002h,012h,012h,012h,012h	; 7bda  ........
	defb 002h,002h,002h,000h,000h,000h,012h,012h	; 7be2  ........
	defb 012h,012h,002h,002h,002h,002h,012h,012h	; 7bea  ........
	defb 012h,012h,002h,002h,002h,002h,013h,0d3h	; 7bf2  ........
	defb 0c0h,0ffh,0d4h,0fch,0e2h,021h,021h,021h	; 7bfa  .....!!!
	defb 075h,0e1h,001h,0e2h,0b1h,091h,0d3h,0b5h	; 7c02  u.......
	defb 071h,0d4h,0a1h,0a1h,0a1h,0e1h,035h,071h	; 7c0a  q.....5q
	defb 051h,031h,0d6h,02bh,0ffh,0d4h,0fch,0e3h	; 7c12  Q1.+....
	defb 0b1h,0b1h,0b1h,0b5h,0e2h,041h,041h,041h	; 7c1a  .....AAA
	defb 0d3h,025h,0e3h,0b1h,0d4h,0e2h,031h,031h	; 7c22  .%....11	DISCO: datos distintos del cartucho (datos melodias) (desde 0x7C23, 1 bytes)
	defb 031h,035h,031h,031h,051h,0d6h,07bh,0ffh	; 7c2a  1511Q.{.
	defb 0d4h,0fch,0e3h,071h,071h,071h,075h,0e2h	; 7c32  ...qqqu.
	defb 001h,001h,001h,0d3h,0e3h,075h,071h,0d4h	; 7c3a  .....uq.
	defb 0e2h,071h,071h,071h,075h,0a1h,0a1h,091h	; 7c42  .qqqu...
	defb 0d6h,0bbh,0ffh,0d2h,0fch,0e2h,053h,093h	; 7c4a  ......S.
	defb 0e1h,003h,057h,001h,001h,023h,0e2h,0a1h	; 7c52  ..W..#..
	defb 0e1h,021h,053h,0d6h,097h,0ffh,0d2h,0fch	; 7c5a  .!S.....
	defb 0e2h,053h,093h,0e1h,003h,0e2h,097h,051h	; 7c62  .S.....Q
	defb 051h,053h,021h,051h,0a3h,0d6h,0e1h,007h	; 7c6a  QS!Q....	DISCO: datos distintos del cartucho (datos melodias) (desde 0x7C6E, 1 bytes)
	defb 0ffh,0d2h,0fch,0e3h,053h,093h,0e2h,003h	; 7c72  ....S...
	defb 057h,0e3h,091h,091h,0a3h,0a1h,0a1h,0e2h	; 7c7a  W.......
	defb 023h,0d6h,057h,0ffh,0d4h,0fch,0e1h,041h	; 7c82  #.W....A
	defb 091h,0e0h,011h,0e1h,0b1h,041h,091h,0e0h	; 7c8a  .....A..
	defb 011h,0e1h,0b1h,041h,091h,0b1h,091h,081h	; 7c92  ...A....
	defb 0b1h,0e0h,041h,0e1h,0b1h,0e0h,011h,001h	; 7c9a  ..A.....
	defb 0e1h,0b1h,0a1h,093h,0ffh,0d4h,0fch,0e2h	; 7ca2  ........
	defb 041h,091h,0e1h,011h,0e2h,0b1h,041h,091h	; 7caa  A.....A.
	defb 0e1h,011h,0e2h,0b1h,041h,091h,0b1h,091h	; 7cb2  ....A...
	defb 081h,0b1h,0e1h,041h,0e2h,0b1h,0e1h,011h	; 7cba  ...A....
	defb 001h,0e2h,0b1h,0a1h,093h,0ffh,0d4h,0fch	; 7cc2  ........
	defb 0e4h,0c3h,091h,0e3h,041h,091h,091h,0e4h	; 7cca  ....A...
	defb 091h,0e3h,041h,091h,041h,041h,081h,0b1h	; 7cd2  ..A.AA..
	defb 081h,041h,031h,021h,011h,0e4h,093h,0ffh	; 7cda  .A1!....
	defb 023h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h	; 7ce2  #.......
	defb 0a0h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h	; 7cea  ........
	defb 0a0h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h	; 7cf2  ........
	defb 0a0h,0d0h,08fh,0d0h,0a0h,0d0h,08fh,0d0h	; 7cfa  ........
	defb 0a0h,02fh,000h,000h,0feh,002h,0dah,0fdh	; 7d02  ./......
	defb 0e1h,075h,0ffh,0dah,0fdh,0e0h,005h,0ffh	; 7d0a  .u......
	defb 01fh,0c1h,0f0h,0ffh,0a1h,0b0h,0b2h,0f0h	; 7d12  ........	DISCO: datos distintos del cartucho (datos melodias) (desde 0x7D12, 4 bytes)
	defb 0b1h,0a0h,083h,0c0h,082h,070h,072h,0b0h	; 7d1a  .....pr.
	defb 0ffh,01ah,00eh,00dh,00eh,00ah,009h,00dh	; 7d22  ........
	defb 0ffh,023h,014h,081h,070h,000h,000h,081h	; 7d2a  .#..p...
	defb 098h,000h,000h,0feh,013h,02fh,014h,00bh	; 7d32  ...../..
	defb 0feh,00fh,024h,000h,000h,026h,080h,021h	; 7d3a  ..$..&.!
	defb 080h,020h,080h,021h,080h,020h,02fh,000h	; 7d42  . .!. /.
	defb 000h,000h,000h,026h,080h,021h,080h,020h	; 7d4a  ...&.!.
	defb 080h,021h,080h,020h,02fh,000h,000h,000h	; 7d52  .!. /...
	defb 000h,000h,000h,0feh,002h	; 7d5a

; ======================================================================
; CODIGO 0x7d5f..0x7ea8  (329 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ==========  EL REPRODUCTOR DE SONIDO  ==========
; Tres canales de once bytes en 0xE160, 0xE16B y 0xE176. La ficha de un
; canal es: +0 cuenta de la nota, +1 duracion base, +2 numero de sonido,
; +3/+4 puntero a la tira, +5 octava, +6 caida, +7 volumen, +8 cuenta de
; la caida, +9 repeticiones que quedan, +0x0A duracion.
; El numero de sonido lleva la informacion en sus bits altos: el bit 7
; dice que la nota va en UN byte, y el bit 6 que el canal 3 se usa como
; ruido. Los seis de abajo son la PRIORIDAD: un sonido no interrumpe a
; otro de prioridad mas alta.
; ----------------------------------------------------------------------
PIDE_UN_SONIDO:
	push af			;7d5f
	ld a,(0e002h)		;7d60   ; en la demo no suena nada
	or a			;7d63
	jr z,PIDE_UN_SONIDO_DE_VERDAD		;7d64
	pop af			;7d66
	ret			;7d67
PIDE_UN_SONIDO_DE_VERDAD:
	pop af			;7d68
	di			;7d69   ; DISCO: 1 bytes distintos del cartucho, con bytes de mas o de menos (tras PIDE_UN_SONIDO_DE_VERDAD)
	push hl			;7d6a
	push de			;7d6b
	push bc			;7d6c
	push af			;7d6d
	ld d,000h		;7d6e   ; D a cero: hay que mirar la prioridad
	cp 002h		;7d70   ; el sonido 2 son tres a la vez
	jr nz,PIDE_EL_ULTIMO		;7d72
	call ENCHUFA_UN_SONIDO		;7d74   ; el suyo
	ld a,047h		;7d77   ; DISCO: 15 bytes distintos del cartucho, con bytes de mas o de menos | mas el 0x47
	call ENCHUFA_UN_SONIDO		;7d79
	ld a,049h		;7d7c   ; y el 0x49
PIDE_EL_ULTIMO:
	call ENCHUFA_UN_SONIDO		;7d7e
	pop af			;7d81   ; se devuelven los registros
	pop bc			;7d82
	pop de			;7d83
	pop hl			;7d84
	ei			;7d85
	ret			;7d86
ENCHUFA_UN_SONIDO:
	ld c,a			;7d87   ; el numero de sonido
	ld b,002h		;7d88   ; dos voces de entrada
	ld hl,0e162h		;7d8a   ; empezando por el canal 1
	cp 001h		;7d8d   ; el sonido 1 es un caso aparte
	jr z,MIRA_LA_PRIORIDAD		;7d8f
	cp 081h		;7d91   ; por debajo de 0x81 son efectos
	jr c,REPARTE_EL_EFECTO		;7d93
	cp 096h		;7d95   ; de 0x81 a 0x95, dos voces
	jr c,MIRA_LA_PRIORIDAD		;7d97
TRES_VOCES:
	inc b			;7d99   ; de 0x96 en adelante, tres
	jr MIRA_LA_PRIORIDAD		;7d9a
REPARTE_EL_EFECTO:
	and 03fh		;7d9c   ; los seis bits de la prioridad
	cp 00ah		;7d9e   ; por debajo de 10, una voz
	jr c,UNA_VOZ		;7da0
	cp 00ch		;7da2   ; de 10 a 11, dos
	jr c,AL_CANAL_2		;7da4
	jr TRES_VOCES		;7da6   ; y de 12 en adelante, tres
UNA_VOZ:
	dec b			;7da8   ; una sola voz
	cp 006h		;7da9   ; los cinco primeros van al canal 1
	jr c,MIRA_LA_PRIORIDAD		;7dab
	ld hl,0e178h		;7dad   ; del 6 al 9, al canal 3
	cp 009h		;7db0   ; el 9 tambien
	jr nc,MIRA_LA_PRIORIDAD		;7db2
AL_CANAL_2:
	ld hl,0e16dh		;7db4
MIRA_LA_PRIORIDAD:
	dec d			;7db7   ; con D a uno se enchufa sin mirar
	jr z,ENCHUFA_LA_TIRA		;7db8
	ld e,(hl)			;7dba   ; el sonido que hay puesto
	ld a,e			;7dbb
	and 03fh		;7dbc   ; su prioridad
	ld (hl),a			;7dbe
	ld a,c			;7dbf   ; contra la del nuevo
	and 03fh		;7dc0
	cp (hl)			;7dc2
	ld (hl),e			;7dc3   ; si el nuevo pierde, se queda como estaba
	ret c			;7dc4
ENCHUFA_LA_TIRA:
	add a,a			;7dc5   ; dos bytes por casilla; el acarreo se PIERDE, y por eso los sonidos de
	ld de,07a5ah		;7dc6   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	ex de,hl			;7dc9
	call SUMA_A_A_HL		;7dca   ; la casilla de la tabla
	ex de,hl			;7dcd
	dec hl			;7dce   ; la ficha del canal empieza dos bytes antes
	dec hl			;7dcf
MONTA_UN_CANAL:
	ld (hl),001h		;7dd0   ; cuenta y duracion a uno
	inc hl			;7dd2
	ld (hl),001h		;7dd3
	inc hl			;7dd5
	ld (hl),c			;7dd6   ; el numero de sonido
	inc hl			;7dd7
	ld a,(de)			;7dd8   ; y el puntero a su tira
	ld (hl),a			;7dd9
	inc hl			;7dda
	inc de			;7ddb
	ld a,(de)			;7ddc
	ld (hl),a			;7ddd
	ld a,006h		;7dde   ; seis bytes mas alla
	add a,l			;7de0
	ld l,a			;7de1
	ld (hl),000h		;7de2   ; va la cuenta de repeticiones, a cero
	inc hl			;7de4
	inc de			;7de5   ; y la voz siguiente se lleva la casilla siguiente
	djnz MONTA_UN_CANAL		;7de6
	ret			;7de8
L_7DE9:
	ld a,(0e09fh)		;7de9
	call L_7E4B		;7dec   ; DISCO: 3 bytes distintos del cartucho, con bytes de mas o de menos (tras MUEVE_EL_SONIDO)
MUEVE_EL_SONIDO:
	ld c,001h		;7def   ; el canal 1 escribe en los registros 0 y 1
	ld ix,0e160h		;7df1   ; la ficha del canal 1
	exx			;7df5
	ld b,003h		;7df6   ; tres canales
	ld de,0000bh		;7df8   ; once bytes por ficha
MUEVE_UN_CANAL:
	exx			;7dfb
	ld a,(ix+002h)		;7dfc   ; el numero de sonido
	push af			;7dff
	cp 001h		;7e00
	call z,DOBLA_LA_MELODIA		;7e02   ; el sonido 1 es la mezcla de tono y ruido
	pop af			;7e05   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio)
	or a			;7e06
	call nz,MUEVE_UNA_VOZ		;7e07   ; con sonido puesto, se mueve
	inc c			;7e0a   ; dos registros por canal
	inc c			;7e0b
	exx			;7e0c
	add ix,de		;7e0d
	djnz MUEVE_UN_CANAL		;7e0f
	exx			;7e11
	ret			;7e12
MIRA_LAS_REPETICIONES:
	inc hl			;7e13
	ld a,(ix+009h)		;7e14   ; las que lleva
	inc a			;7e17
	cp (hl)			;7e18   ; contra las que pide la tira
	jp z,APAGA_LA_VOZ		;7e19   ; al llegar, se apaga
	jp m,REPITE_LA_TIRA		;7e1c   ; DISCO: la misma instruccion que en la ROM, con otra direccion (lo apuntado se movio o cambio) | la primera vez viene con el bit alto puesto
	dec a			;7e1f
REPITE_LA_TIRA:
	ex af,af'			;7e20
	ld a,(ix+002h)		;7e21   ; el mismo sonido otra vez
	push bc			;7e24
	call ENCHUFA_UN_SONIDO		;7e25   ; se vuelve a enchufar
	pop bc			;7e28
	ex af,af'			;7e29
	ld (ix+009h),a		;7e2a   ; y se apunta una repeticion mas
	ret			;7e2d
L_7E2E:
	ld a,(0e09fh)		;7e2e
	ld e,a			;7e31
	ld a,c			;7e32   ; el canal
	cp 001h		;7e33   ; el 1 no se ajusta
	jr z,COLOCA_EL_BIT_DEL_CANAL		;7e35
	dec a			;7e37
COLOCA_EL_BIT_DEL_CANAL:
	rlca			;7e38   ; tres desplazamientos: los bits de ruido
	rlca			;7e39
	rlca			;7e3a
	dec d			;7e3b   ; con D a uno se apaga
	jr z,ENCIENDE_LA_VOZ		;7e3c
	cpl			;7e3e   ; y si no, se enciende
	and e			;7e3f
	jr AJUSTA_EL_RUIDO		;7e40
ENCIENDE_LA_VOZ:
	or e			;7e42
AJUSTA_EL_RUIDO:
	set 2,a		;7e43   ; el canal 3 lleva el ruido
	bit 5,a		;7e45   ; salvo si ya estaba activo
	jr z,L_7E4B		;7e47
	res 2,a		;7e49
L_7E4B:
	ld (0e09fh),a		;7e4b
ESCRIBE_EL_MEZCLADOR:
	ld e,a			;7e4e
	ld a,007h		;7e4f
	jp 00093h		;7e51   ; BIOS WRTPSG - Writes data to PSG-register
DOBLA_LA_MELODIA:
	ld hl,0e193h		;7e54   ; el trozo del canal 3
	ld de,07eabh		;7e57   ; DISCO: 33 bytes distintos del cartucho, con bytes de mas o de menos | y su tira de recambio
	ld a,c			;7e5a
	cp 003h		;7e5b   ; el canal 3
	ret nz			;7e5d
MIRA_EL_MODO_DE_DOBLADO:
	ld a,(0e190h)		;7e5e   ; el modo de doblado
	cp 001h		;7e61
	jr z,BAJA_EL_DOBLADO		;7e63   ; modo 1: baja
	jr c,ENCHUFA_LA_TIRA_DE_RECAMBIO		;7e65   ; modo 0: se recupera
	dec hl			;7e67
	ld a,(hl)			;7e68   ; lo que lleva doblado
	or a			;7e69
	jr nz,L_7E72		;7e6a   ; si es cero, se enchufa la tira de recambio
	inc hl			;7e6c
	ld de,07eafh		;7e6d   ; la del canal 3
	jr ENCHUFA_LA_TIRA_DE_RECAMBIO		;7e70
L_7E72:
	inc hl			;7e72
	ld a,(hl)			;7e73
	add a,002h		;7e74
	ld (hl),a			;7e76
	dec hl			;7e77
	jr nc,GUARDA_EL_PUNTERO		;7e78
	inc (hl)			;7e7a
GUARDA_EL_PUNTERO:
	dec hl			;7e7b
	ld (ix+003h),l		;7e7c   ; el puntero de la tira, en la ficha
	ld (ix+004h),h		;7e7f
	ret			;7e82
BAJA_EL_DOBLADO:
	dec hl			;7e83
	ld a,(hl)			;7e84   ; DISCO: 22 bytes distintos del cartucho, con bytes de mas o de menos (tras BAJA_EL_DOBLADO)
	cp 090h		;7e85
	inc hl			;7e87
	ld a,(hl)			;7e88
	jr nz,L_7E91		;7e89
	cp 003h		;7e8b
	jr nc,L_7E91		;7e8d
	ld a,003h		;7e8f
L_7E91:
	sub 002h		;7e91
	ld (hl),a			;7e93
	dec hl			;7e94
	jr nc,GUARDA_EL_PUNTERO		;7e95
	dec (hl)			;7e97
	jr GUARDA_EL_PUNTERO		;7e98
ENCHUFA_LA_TIRA_DE_RECAMBIO:
	push bc			;7e9a
	ex de,hl			;7e9b
	ld bc,00004h		;7e9c   ; cuatro bytes hacia atras
	lddr		;7e9f
	ex de,hl			;7ea1
	pop bc			;7ea2
	inc hl			;7ea3
	inc hl			;7ea4
	inc hl			;7ea5   ; DISCO: 25 bytes distintos del cartucho, con bytes de mas o de menos (tras ENCHUFA_LA_TIRA_DE_RECAMBIO)
	jr GUARDA_EL_PUNTERO		;7ea6

; ----------------------------------------------------------------------
; DATOS tira_de_recambio: Tiras cortas de melodia: la de 0x7EAB es la que
;   DOBLA_LA_MELODIA (0x7E57) pone al canal 3
;   0x7ea8..0x7eb0  (8 bytes)
DATA_tira_de_recambio:
	defb 001h,021h,092h,0c0h,002h,021h,090h,002h	; 7ea8  .!...!..

; ======================================================================
; CODIGO 0x7eb0..0x7fe5  (309 bytes)
; ======================================================================


MUEVE_UNA_VOZ:
	bit 6,a		;7eb0   ; bit 6: el canal se usa para ruido
	ld d,001h		;7eb2
	call z,L_7E2E		;7eb4   ; entonces se enciende el tono
	ld a,(ix+002h)		;7eb7   ; el numero de sonido
	or a			;7eba
	jp m,GASTA_LA_NOTA		;7ebb   ; con el bit 7 puesto la nota va en un byte
	dec (ix+000h)		;7ebe   ; la cuenta de la nota
	ret nz			;7ec1   ; mientras quede, se deja sonando
LEE_LA_TIRA:
	ld l,(ix+003h)		;7ec2   ; el puntero de la tira
	ld h,(ix+004h)		;7ec5
	ld a,(hl)			;7ec8   ; el byte que toca
	cp 0feh		;7ec9   ; 0xFE pide repetir
	jp z,MIRA_LAS_REPETICIONES		;7ecb
	jp nc,APAGA_LA_VOZ		;7ece   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	bit 7,(ix+002h)		;7ed1   ; los sonidos con el bit 7 usan el formato de un byte
	jp nz,NOTA_DE_UN_BYTE		;7ed5
	and 0f0h		;7ed8
	cp 020h		;7eda   ; 0x2n cambia la duracion base
	jr nz,MIRA_EL_RUIDO		;7edc
	ld a,(hl)			;7ede
	and 00fh		;7edf
	ld (ix+001h),a		;7ee1   ; y se guarda
	inc hl			;7ee4
MIRA_EL_RUIDO:
	ld a,(hl)			;7ee5
	and 0f0h		;7ee6
	cp 010h		;7ee8   ; 0x1n pide ruido
	jr nz,MIRA_EL_SILENCIO		;7eea
	ld a,(hl)			;7eec
	and 01fh		;7eed   ; los cinco bits del periodo
	ld e,a			;7eef
	ld a,006h		;7ef0   ; al registro 6 del PSG
	call 00093h		;7ef2   ; BIOS WRTPSG - Writes data to PSG-register
	ld d,000h		;7ef5
	call L_7E2E		;7ef7   ; y se enciende el canal de ruido
	inc hl			;7efa
	ld a,(hl)			;7efb
MIRA_EL_SILENCIO:
	ld b,(ix+002h)		;7efc   ; el numero de sonido
	bit 6,b		;7eff   ; bit 6: canal de ruido
	jr z,TOCA_LA_NOTA		;7f01
	ld a,c			;7f03
	cp 005h		;7f04   ; el canal 3
	ld a,(hl)			;7f06
	jr nz,TOCA_LA_NOTA		;7f07
	inc hl			;7f09
	ld (ix+003h),l		;7f0a   ; se guarda el puntero
	ld (ix+004h),h		;7f0d
	call ARRANCA_LA_NOTA		;7f10   ; y solo se toca el volumen
	ret			;7f13
TOCA_LA_NOTA:
	and 0f0h		;7f14   ; el nibble alto es la duracion
	ld b,a			;7f16
	xor (hl)			;7f17   ; y el bajo, la parte alta del periodo
	ld d,a			;7f18
	inc hl			;7f19
	ld e,(hl)			;7f1a   ; el byte siguiente es la parte baja
	inc hl			;7f1b
	ld (ix+003h),l		;7f1c   ; se guarda el puntero
	ld (ix+004h),h		;7f1f
	ex de,hl			;7f22
	call ESCRIBE_EL_PERIODO		;7f23   ; y se escribe el periodo en el PSG
	ld a,b			;7f26   ; la duracion vuelve a la parte baja
	rrca			;7f27
	rrca			;7f28
	rrca			;7f29
	rrca			;7f2a
ARRANCA_LA_NOTA:
	ld h,a			;7f2b
	ld a,(ix+001h)		;7f2c   ; la duracion base
	ld (ix+000h),a		;7f2f   ; se copia a la cuenta
	add a,002h		;7f32   ; y la cuenta de caida sale dos por encima
	ld (ix+008h),a		;7f34
	jr ESCRIBE_EL_VOLUMEN		;7f37
APAGA_LA_VOZ:
	xor a			;7f39
	ld (ix+009h),a		;7f3a   ; sin repeticiones pendientes
	ld d,001h		;7f3d   ; apaga la voz
	call L_7E2E		;7f3f
	xor a			;7f42
	ld (ix+002h),a		;7f43   ; y borra el numero de sonido
	ld h,a			;7f46
	jr ESCRIBE_EL_VOLUMEN		;7f47
GASTA_LA_NOTA:
	dec (ix+000h)		;7f49   ; la cuenta de la nota
	jp z,LEE_LA_TIRA		;7f4c   ; al llegar a cero se lee la siguiente
	dec (ix+008h)		;7f4f   ; la cuenta de la caida
	ld a,(ix+008h)		;7f52
	cp (ix+000h)		;7f55   ; mientras las dos vayan iguales, no se baja el volumen
	jr nz,ADELANTA_LA_CAIDA		;7f58
	cp 002h		;7f5a   ; salvo en los dos ultimos cuadros
	jr c,BAJA_EL_VOLUMEN		;7f5c
	ret			;7f5e
ADELANTA_LA_CAIDA:
	dec (ix+008h)		;7f5f
BAJA_EL_VOLUMEN:
	ld a,(ix+007h)		;7f62   ; el volumen del canal
	dec a			;7f65
	ret m			;7f66   ; por debajo de cero no se baja
	ld (ix+007h),a		;7f67
	ld h,a			;7f6a
ESCRIBE_EL_VOLUMEN:
	ld a,c			;7f6b   ; los registros 8, 9 y 10 del PSG
	rrca			;7f6c
	add a,088h		;7f6d
	ld e,h			;7f6f
	jp 00093h		;7f70   ; BIOS WRTPSG - Writes data to PSG-register
NOTA_DE_UN_BYTE:
	and 0f0h		;7f73
	cp 0d0h		;7f75   ; 0xDn cambia la duracion
	ld a,(hl)			;7f77
	jr nz,MIRA_LA_CAIDA		;7f78
	and 00fh		;7f7a
	ld (ix+00ah),a		;7f7c   ; y se guarda
	inc hl			;7f7f
	ld a,(hl)			;7f80
MIRA_LA_CAIDA:
	cp 0f0h		;7f81   ; 0xFn cambia la caida
	jr c,MIRA_LA_OCTAVA		;7f83
	and 00fh		;7f85
	ld (ix+006h),a		;7f87   ; y se guarda
	inc hl			;7f8a
	ld a,(hl)			;7f8b
MIRA_LA_OCTAVA:
	cp 0e0h		;7f8c   ; 0xEn cambia la octava
	jr c,CALCULA_LA_DURACION		;7f8e
	and 00fh		;7f90
	ld (ix+005h),a		;7f92   ; y se guarda
	inc hl			;7f95
	ld a,(hl)			;7f96
CALCULA_LA_DURACION:
	and 00fh		;7f97   ; el nibble bajo dice cuantas duraciones
	ld b,a			;7f99
	ld a,(ix+00ah)		;7f9a   ; la duracion de base
	jr z,ARRANCA_LA_NOTA_DE_UN_BYTE		;7f9d
SUMA_UNA_DURACION:
	add a,(ix+00ah)		;7f9f
	djnz SUMA_UNA_DURACION		;7fa2
ARRANCA_LA_NOTA_DE_UN_BYTE:
	ld (ix+001h),a		;7fa4   ; la duracion que sale
	ld a,(hl)			;7fa7   ; el mismo byte otra vez
	inc hl			;7fa8
	ld (ix+003h),l		;7fa9   ; se guarda el puntero
	ld (ix+004h),h		;7fac
	and 0f0h		;7faf   ; el nibble alto es la nota
	rrca			;7fb1
	rrca			;7fb2
	rrca			;7fb3
	rrca			;7fb4
	ld b,a			;7fb5
	sub 00ch		;7fb6   ; la nota 12 es el silencio
	ld (ix+007h),a		;7fb8   ; y las demas, volumen
	jr z,TOCA_LA_NOTA_DE_UN_BYTE		;7fbb
	ld a,(ix+006h)		;7fbd   ; y si no, la caida de la ficha
	ld (ix+007h),a		;7fc0
TOCA_LA_NOTA_DE_UN_BYTE:
	call ARRANCA_LA_NOTA		;7fc3   ; arranca la nota
	ld a,b			;7fc6   ; DISCO: como en el cartucho; cambia la direccion (lo apuntado se movio)
	ld hl,07fe5h		;7fc7   ; la tabla de los doce periodos
	call SUMA_A_A_HL		;7fca
	ld l,(hl)			;7fcd   ; el periodo de la nota
	ld h,000h		;7fce
	ld a,(ix+005h)		;7fd0   ; la octava
	or a			;7fd3
	jr z,ESCRIBE_EL_PERIODO		;7fd4   ; la primera no desplaza
	ld b,a			;7fd6
BAJA_UNA_OCTAVA:
	add hl,hl			;7fd7   ; cada octava abajo dobla el periodo
	djnz BAJA_UNA_OCTAVA		;7fd8
ESCRIBE_EL_PERIODO:
	ld a,c			;7fda   ; el registro alto del canal
	ld e,h			;7fdb
	call 00093h		;7fdc   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,c			;7fdf   ; y el bajo
	dec a			;7fe0
	ld e,l			;7fe1
	jp 00093h		;7fe2   ; BIOS WRTPSG - Writes data to PSG-register

; ----------------------------------------------------------------------
; DATOS periodos_de_las_notas: Los doce periodos de una octava, de 0x6A a
;   0x38. El reproductor los desplaza a la izquierda para bajar de octava
;   (0x7FD7).
;   0x7fe5..0x7ff1  (12 bytes)
DATA_periodos_de_las_notas:
	defb 06ah,064h,05fh,059h,054h,050h,04bh,047h,043h,03fh,03ch,038h	; 7fe5  jd_YTPKGC?<8

; ----------------------------------------------------------------------
; DATOS relleno: El unico byte que sobra del cartucho, a 0xFF.
;   0x7ff1..0x7ff2  (1 bytes)
DATA_relleno:
	defb 0ffh	; 7ff1

; ----------------------------------------------------------------------
; DATOS relleno_final: 0xFF hasta el final de la imagen
;   0x7ff2..0x8000  (14 bytes)
DATA_relleno_final:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ff2  ..............
