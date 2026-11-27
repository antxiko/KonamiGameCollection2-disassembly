; ==========================================================================
; Konami Game Collection - vol2 - gancho_j0 (se ejecuta en 0xC800)
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x0c800


; ======================================================================
; CODIGO 0xc800..0xc834  (52 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; =====  El gancho de Konami's Boxing (sector 0x300 en 0xC800)  =====
; ----------------------------------------------------------------------
interrupcion:		; la interrupcion del juego (su vector de 0x40B8 apunta aqui, en la ROM a 0x403D): la misma que la de la ROM, con el motor de musica cambiado por motor_scc y sin la segunda llamada del final
	call 0013eh		;c800   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP
	ld hl,0d506h		;c803   ; 0xD506: 1 mientras se atiende
	ld a,(hl)			;c806
	and a			;c807
	ret nz			;c808   ; ya habia una a medias
	inc (hl)			;c809   ; marca: dentro
	call motor_scc		;c80a   ; el motor de musica (en la ROM, call 0x6A13)
	xor a			;c80d   ; fuera
	ld (0d506h),a		;c80e
	ld hl,0e005h		;c811   ; 0xE005: la marca del propio juego
	bit 0,(hl)		;c814
	jr nz,L_C82F		;c816   ; el juego aun no acabo su paso
	inc (hl)			;c818   ; marca del juego
	ei			;c819   ; interrupciones abiertas, como en la ROM
	ld hl,0e300h		;c81a   ; lo mismo que la ROM en 0x404D-0x405E
	exx			;c81d
	call 0445bh		;c81e   ; rutina del juego (0x445B) con HL de recambio = 0xE300
	ld hl,0e009h		;c821   ; y otra vez con 0xE009
	exx			;c824
	call 0445bh		;c825   ; rutina del juego (0x445B)
	call 040dbh		;c828   ; rutina del juego (0x40DB)
	xor a			;c82b
	ld (0e005h),a		;c82c   ; 0xE005 a cero
L_C82F:
	call 0013eh		;c82f   ; BIOS RDVDP - Reads VDP status register | lee el estado del VDP (la ROM, si tenia el bit 7, volvia a llamar a 0x6A13)
	ei			;c832
	ret			;c833

; ----------------------------------------------------------------------
; DATOS ceros_1: a cero
;   0xc834..0xc880  (76 bytes)
DATA_ceros_1:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c834  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c844  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c854  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c864  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c874  ............

; ======================================================================
; CODIGO 0xc880..0xc8c8  (72 bytes)
; ======================================================================


suena:		; la orden de sonido del juego (en 0x6967 la ROM hacia `push hl/de/bc`; ahora `jp 0xC880`): con el cartucho de sonido, a la imagen SCC; sin el, sigue en la ROM
	push af			;c880   ; A = el sonido, guardado
	ld a,(0d514h)		;c881   ; el cartucho de sonido
	cp 0ffh		;c884
	jr z,suena_rom		;c886   ; no esta: a la ROM
	pop af			;c888
	push af			;c889   ; guarda todos los registros
	push bc			;c88a   ; ...y los de recambio
	push hl			;c88b
	push de			;c88c
	exx			;c88d
	push bc			;c88e
	push hl			;c88f
	push de			;c890
	call suena_scc		;c891   ; la orden en la imagen SCC
	pop de			;c894   ; los saca en orden inverso
	pop hl			;c895
	pop bc			;c896
	exx			;c897
	pop de			;c898
	pop hl			;c899
	pop bc			;c89a
	pop af			;c89b
	ei			;c89c   ; interrupciones abiertas
	ret			;c89d
suena_rom:		; sin cartucho: lo que pisaba el `jp` (push hl, de, bc) y sigue en 0x696A
	pop af			;c89e
	push hl			;c89f
	push de			;c8a0
	push bc			;c8a1
	jp 0696ah		;c8a2
suena_scc:		; el cartucho en las paginas 1 y 2 y la orden de sonido de la imagen SCC (0x4003, A = el sonido); luego la RAM otra vez
	push af			;c8a5   ; A = el sonido
	ld h,080h		;c8a6   ; pagina 2 con A = el sonido, no con la ranura de 0xD514 (los ganchos de Billiards y Hyper Sports 2 si la cargan antes)
	call 00024h		;c8a8   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0d514h)		;c8ab   ; la ranura del cartucho...
	ld h,040h		;c8ae   ; ...en la pagina 1
	call 00024h		;c8b0   ; BIOS ENASLT - Switches to specified slot and page definitively
	pop af			;c8b3   ; A = el sonido
	call 04003h		;c8b4   ; imagen SCC: la orden de sonido
	ld a,(0f342h)		;c8b7   ; la RAM en la pagina 1
	ld h,040h		;c8ba
	call 00024h		;c8bc   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c8bf   ; y en la pagina 2
	ld h,080h		;c8c2
	call 00024h		;c8c4   ; BIOS ENASLT - Switches to specified slot and page definitively
	ret			;c8c7

; ----------------------------------------------------------------------
; DATOS ceros_2: a cero
;   0xc8c8..0xc900  (56 bytes)
DATA_ceros_2:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c8c8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c8d8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c8e8  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; c8f8  ........

; ======================================================================
; CODIGO 0xc900..0xc929  (41 bytes)
; ======================================================================


motor_scc:		; una vez por cuadro: el motor de la imagen SCC (0x4006) con el cartucho en las paginas 1 y 2; sin cartucho, el de la ROM (0x6A13)
	di			;c900
	ld a,(0d514h)		;c901   ; el cartucho de sonido
	cp 0ffh		;c904
	jp z,06a13h		;c906   ; no esta: el motor de la ROM
	ld h,080h		;c909   ; el cartucho en la pagina 2...
	call 00024h		;c90b   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0d514h)		;c90e   ; ...y en la pagina 1
	ld h,040h		;c911
	call 00024h		;c913   ; BIOS ENASLT - Switches to specified slot and page definitively
	call 04006h		;c916   ; imagen SCC: el motor, un cuadro
	ld a,(0f342h)		;c919   ; la RAM en la pagina 1
	ld h,040h		;c91c
	call 00024h		;c91e   ; BIOS ENASLT - Switches to specified slot and page definitively
	ld a,(0f343h)		;c921   ; y en la pagina 2
	ld h,080h		;c924
	jp 00024h		;c926   ; BIOS ENASLT - Switches to specified slot and page definitively

; ----------------------------------------------------------------------
; DATOS ceros_3: a cero hasta el final del sector
;   0xc929..0xca00  (215 bytes)
DATA_ceros_3:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c929  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c939  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c949  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c959  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c969  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c979  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c989  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c999  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9a9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9b9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9c9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9d9  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; c9e9  ................
	defb 000h,000h,000h,000h,000h,000h,000h	; c9f9
