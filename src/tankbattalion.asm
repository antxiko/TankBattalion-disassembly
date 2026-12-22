; ==========================================================================
; Tank Battalion - ROM de 8 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: AB, INIT 0x4020, y el nombre
;   0x4000..0x4020  (32 bytes)
DATA_cabecera:
	defb 041h,042h,020h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB @............
	defb 006h,020h,054h,061h,06eh,06bh,020h,042h,061h,074h,061h,06ch,069h,06fh,06eh,020h	; 4010  . Tank Batalion 

; ======================================================================
; CODIGO 0x4020..0x40fc  (220 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE, INTERRUPCION Y CORRUTINAS =====
; ----------------------------------------------------------------------
arranque:		; INIT: RAM a cero, VDP, los sprites, las corrutinas de la partida y del sonido, y la interrupcion en H.KEYI
	ld sp,0ff00h		;4020   ; la pila de la interrupcion
	ld hl,0e000h		;4023   ; 0xE000-0xEDFF a cero
L_4026:
	ld (hl),000h		;4026   ; un byte
	inc hl			;4028   ; el siguiente
	ld a,h			;4029   ; hasta 0xEE00
	cp 0eeh		;402a
	jr nz,L_4026		;402c   ; hasta el final
	ld hl,040fch		;402e   ; los ocho registros de 0x40FC
	ld bc,00800h		;4031   ; B = 8 registros, C = 0 el primero
L_4034:
	push bc			;4034
	ld b,(hl)			;4035   ; el valor de este registro
	call 00047h		;4036   ; BIOS WRTVDP - Writes data in the VDP-register
	pop bc			;4039
	inc hl			;403a
	inc c			;403b   ; el siguiente
	djnz L_4034		;403c
	call borra_sprites		;403e   ; ningun sprite a la vista
	call sprites		;4041   ; los sprites a la VRAM 0x1800
	ld de,0e840h		;4044   ; pila en 0xE840-0xE87F
	ld bc,04110h		;4047   ; la partida empieza en 0x4110
	call crea_corrutina		;404a   ; corre hasta que cede por primera vez
	ld de,0e880h		;404d   ; pila en 0xE880-0xE8BF
	ld bc,058a6h		;4050   ; el sonido empieza en 0x58A6
	call crea_corrutina		;4053   ; y el sonido, la suya
	ld a,007h		;4056   ; R7 = 0xB8: los tres tonos, sin ruido
	ld e,0b8h		;4058   ; los tonos abiertos y el ruido cerrado
	call 00093h		;405a   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,0c3h		;405d   ; el codigo de `jp`
	ld (0fd9ah),a		;405f   ; H.KEYI = jp 0x4070
	ld hl,interrupcion		;4062   ; a donde salta
	ld (0fd9bh),hl		;4065   ; la direccion, detras del `jp`
espera_interrupcion:		; Enciende la interrupcion (R1 = 0xE2) y se queda parado hasta que llega
	ld bc,0e201h		;4068   ; R1 = 0xE2: pantalla y interrupcion
	call 00047h		;406b   ; BIOS WRTVDP - Writes data in the VDP-register
parado:		; Aqui se espera; la interrupcion no vuelve, tira la pila
	jr parado		;406e
interrupcion:		; Cada cuadro: sonido, mandos y, si no hay pausa, los sprites a la VRAM y un paso de la partida
	ld sp,0ff00h		;4070   ; la pila otra vez desde arriba: no se vuelve a 0x406E
	call 0013eh		;4073   ; BIOS RDVDP - Reads VDP status register | leer el estado apaga la peticion
	ld bc,0c201h		;4076   ; R1 = 0xC2: sin interrupcion mientras trabaja
	call 00047h		;4079   ; BIOS WRTVDP - Writes data in the VDP-register
	ld de,0e880h		;407c   ; el sonido suena tambien en pausa
	call sigue_corrutina		;407f   ; un paso del sonido
	call lee_mandos		;4082   ; mandos, disparo y STOP
	ld a,(0e010h)		;4085   ; 0xE010 cuenta las pulsaciones de STOP: impar es pausa
	rrca			;4088   ; el bit 0 al acarreo
	jr nc,cuadro_partida		;4089   ; sin pausa
	ld a,(0e097h)		;408b   ; en el titulo no hay pausa
	and a			;408e
	jr z,espera_interrupcion		;408f   ; en el titulo, a esperar otro cuadro
	call parpadeos		;4091   ; en pausa solo siguen los parpadeos
	jr espera_interrupcion		;4094   ; y a esperar
cuadro_partida:		; Los sprites que pinto el cuadro anterior a la VRAM, la lista vacia otra vez y un paso de la partida
	ld hl,0ef00h		;4096   ; la tabla de RAM 0xEF00 a la VRAM 0x2F00: sprites y colores
	ld de,02f00h		;4099   ; a la VRAM 0x2F00
	ld bc,000a0h		;409c   ; 0x80 bytes de sprites y 0x20 de colores
	call 0005ch		;409f   ; BIOS LDIRVM - Block transfers to VRAM from memory
	call borra_sprites		;40a2   ; los 32 sprites, fuera
	ld hl,0e048h		;40a5   ; 0xE048: los sprites que quedan libres, 32
	ld (hl),020h		;40a8
	ld a,(0e016h)		;40aa   ; el cuadro par llena la lista al derecho y el impar al reves
	rrca			;40ad
	jr c,lista_derecha		;40ae   ; cuadro impar
	ld hl,0ef7ch		;40b0   ; desde el sprite 31 hacia atras
	jr lista_sitio		;40b3
lista_derecha:		; Desde el sprite 0 hacia delante
	ld hl,0ef00h		;40b5
lista_sitio:		; 0xE049: donde va el proximo sprite
	ld (0e049h),hl		;40b8
	ld de,0e840h		;40bb   ; la partida sigue donde cedio
	call sigue_corrutina		;40be   ; un paso de la partida
	jp espera_interrupcion		;40c1   ; y a esperar el cuadro siguiente
borra_sprites:		; Los 32 sprites a la fila 0xE0, fuera de la pantalla
	ld bc,080e0h		;40c4   ; B = 128 bytes, C = 0xE0
	ld hl,0ef00h		;40c7   ; la lista de sprites en RAM
L_40CA:
	ld (hl),c			;40ca   ; fila 0xE0
	inc hl			;40cb
	djnz L_40CA		;40cc
	ret			;40ce
crea_corrutina:		; Empieza en BC una corrutina con la pila en DE-DE+0x3F; en el fondo (DE) queda la pila del que llama
	ld hl,00000h		;40cf   ; HL = la pila del que llama
	add hl,sp			;40d2
	ex de,hl			;40d3
	ld (hl),e			;40d4   ; se guarda en el fondo de la nueva
	inc l			;40d5
	ld (hl),d			;40d6   ; en dos bytes
	ld de,0003fh		;40d7   ; la pila nueva empieza por arriba
	add hl,de			;40da
	ld sp,hl			;40db   ; desde aqui, pila nueva
	push bc			;40dc   ; `ret` salta a BC
	ret			;40dd
sigue_corrutina:		; Cambia a la corrutina de la pila DE: saca del fondo por donde iba y deja en su lugar la pila de aqui
	ld hl,00000h		;40de   ; HL = la pila de aqui
	add hl,sp			;40e1
	ex de,hl			;40e2
	ld sp,hl			;40e3   ; la pila de la corrutina
	pop hl			;40e4   ; la pila que tenia la corrutina
	push de			;40e5   ; en su sitio, la del que llama
	ld sp,hl			;40e6   ; y ya es la suya
	ret			;40e7   ; y sigue donde cedio
cede:		; La corrutina cede: deja su pila en el fondo y vuelve al que la llamo
	ld hl,00000h		;40e8
	add hl,sp			;40eb   ; HL = la pila de aqui
	ld e,l			;40ec   ; DE = la pila de la corrutina
	ld d,h			;40ed
	ld a,l			;40ee   ; las pilas empiezan en multiplos de 64: el fondo es la direccion redondeada
	and 0c0h		;40ef
	ld l,a			;40f1   ; HL = el fondo
	ld a,(hl)			;40f2   ; se cambian la una por la otra
	ld (hl),e			;40f3   ; deja la suya
	ld e,a			;40f4
	inc l			;40f5
	ld a,(hl)			;40f6   ; y se lleva la otra
	ld (hl),d			;40f7
	ld d,a			;40f8
	ex de,hl			;40f9   ; HL = la pila del que llamo
	ld sp,hl			;40fa   ; la pila del que llamo
	ret			;40fb   ; y vuelve a el

; ----------------------------------------------------------------------
; DATOS registros_vdp: Los registros 0-7 del VDP (0x402E): SCREEN 1, nombres
;   0x2C00, colores 0x2F80, patrones 0x2000, atributos de los sprites 0x2F00,
;   sprites en 0x1800 de 16x16; R1 = 0xC2, sin interrupcion todavia
;   0x40fc..0x4104  (8 bytes)
DATA_registros_vdp:
	defb 000h,0c2h,00bh,0beh,004h,05eh,003h,000h	; 40fc  .....^..

; ----------------------------------------------------------------------
; DATOS score_sin_uso: "@@@@@", 0, "SCORE", 0 en ASCII: nadie lo lee (el juego
;   no tiene letras ASCII: su SCORE son los caracteres 0x23-0x27)
;   0x4104..0x4110  (12 bytes)
DATA_score_sin_uso:
	defb 040h,040h,040h,040h,040h,000h,053h,043h,04fh,052h,045h,000h	; 4104  @@@@@.SCORE.

; ======================================================================
; CODIGO 0x4110..0x469b  (1419 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA PARTIDA =====
; ----------------------------------------------------------------------
partida:		; La corrutina de la partida: record 30.000 y, por primera vez, cede
	ld hl,0e002h		;4110   ; 0xE002 = 3: el record empieza en 30.000 (BCD desde 0xE001)
	inc (hl)			;4113
	inc (hl)			;4114
	inc (hl)			;4115
	xor a			;4116
	ld (0e097h),a		;4117   ; sin pausa
	call cede		;411a   ; vuelve al arranque; lo siguiente, ya con interrupciones
titulo:		; La pantalla del titulo: letras, colores, marcadores y logotipo, y espera el disparo
	call letras_del_titulo		;411d   ; las letras del titulo
	xor a			;4120
	ld (0e000h),a		;4121   ; fuera de partida
	ld (0e097h),a		;4124   ; en el titulo no hay pausa
	ld hl,0469bh		;4127   ; los 15 colores del titulo
	ld de,0ef80h		;412a   ; a la tabla de colores
	ld bc,0000fh		;412d   ; 15 bytes
	ldir		;4130
	ld hl,0ff00h		;4132   ; 0xE00B = 0 vidas extra dadas, 0xE00C = 255 como mucho
	ld (0e00bh),hl		;4135
	ld hl,00703h		;4138   ; 0xE00D = 3 y 0xE00E = 7: la primera a los 30.000; luego, cada 70.000
	ld (0e00dh),hl		;413b
	ld hl,02c00h		;413e   ; la pantalla en blanco
	xor a			;4141
	ld bc,00300h		;4142   ; 768 casillas
	call 00056h		;4145   ; BIOS FILVRM - Fills VRAM with value
	call pinta_titulo		;4148   ; textos, logotipo y marcadores
titulo_espera:		; Un cuadro tras otro hasta que se dispara
	call cede		;414b
	ld a,(0e013h)		;414e   ; 0xE013: disparo
	and a			;4151
	jr z,titulo_espera		;4152   ; no se ha disparado
	call letras_de_partida		;4154   ; las letras y los tanques de la partida
	ld hl,0ec00h		;4157   ; el mapa de RAM 0xEC00-0xEEFF
partida_nueva:		; El mapa en blanco y la partida desde cero: 3 tanques, ronda 1, colores y rotulos
	ld (hl),000h		;415a
	inc hl			;415c
	ld a,h			;415d
	cp 0efh		;415e   ; hasta 0xEF00
	jr nz,partida_nueva		;4160   ; otro byte
	ld hl,04980h		;4162   ; los colores de la partida
	ld de,0ef85h		;4165   ; desde el caracter 0x28
	ld bc,0000ch		;4168   ; 12 bytes
	ldir		;416b
	ld a,0a0h		;416d   ; el jugador, amarillo (0xA0)
	ld de,0ef9ch		;416f   ; los caracteres 0xD8-0xFF
	call pinta_color		;4172
	ld hl,0ec00h		;4175   ; el mapa vacio a la VRAM 0x2C00
	ld de,02c00h		;4178
	ld bc,00300h		;417b   ; 768 casillas
	call 0005ch		;417e   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld a,001h		;4181   ; en partida
	ld (0e000h),a		;4183
	ld hl,00000h		;4186   ; los ocho digitos de los puntos, a cero
	ld (0e005h),hl		;4189   ; los dos bytes altos
	ld (0e007h),hl		;418c   ; y los dos bajos
	ld (0e030h),hl		;418f   ; 0xE030: ronda 0 (0x4442 le suma 1)
	ld (0e032h),hl		;4192   ; ni fin de partida ni base destruida
	inc l			;4195
	ld a,l			;4196
	ld (0e00ah),a		;4197   ; 0xE00A = 1: hay que pintar los puntos
	inc a			;419a
	ld (0e061h),a		;419b   ; 0xE061 = 2: los tanques de reserva, en BCD
	inc a			;419e
	ld (0e04dh),a		;419f   ; 0xE04D = 3 tanques contando el que juega
	ld a,0b4h		;41a2   ; 180 cuadros entre enemigos hasta que mande la tabla
	ld (0e103h),a		;41a4   ; 0xE103
	ld a,008h		;41a7   ; el ultimo rumbo pedido: ninguno
	ld (0e062h),a		;41a9   ; 0xE062
	xor a			;41ac
	ld (0e096h),a		;41ad   ; 0xE096: GAME OVER a la vista
	ld (0e099h),a		;41b0   ; sin mejora
	call ronda		;41b3   ; la ronda 1
	call pinta_borde		;41b6   ; el borde
	ld hl,046c7h		;41b9   ; los rotulos del panel
	call pinta_textos		;41bc
	ld de,0e800h		;41bf   ; la tercera corrutina, pila 0xE800: muertes, rondas y GAME OVER
	ld bc,arbitro		;41c2   ; empieza en 0x4248
	call crea_corrutina		;41c5   ; corre hasta que cede
cuadro:		; Un cuadro de la partida
	call cede		;41c8
	ld a,001h		;41cb
	ld (0e097h),a		;41cd   ; desde aqui STOP hace pausa
	ld a,(0e020h)		;41d0   ; 0xE020: hay una mejora ganada
	and a			;41d3
	jr z,L_41D9		;41d4   ; ninguna
	call mejora		;41d6   ; el tanque se transforma con todo parado
L_41D9:
	call dificultad_ahora		;41d9   ; la dificultad de este momento
	ld de,0e800h		;41dc   ; muertes, fin de ronda, GAME OVER
	call sigue_corrutina		;41df   ; un paso del arbitro
	ld a,(0ea00h)		;41e2   ; suena la musica de la salida: nadie se mueve
	and a			;41e5
	jr nz,cuadro_pinta		;41e6   ; solo se pinta
	ld a,(0e01ah)		;41e8   ; 0xE01A: parado por una muerte o un cambio de ronda
	and a			;41eb
	jr nz,cuadro_pinta		;41ec   ; solo se pinta
	call salen		;41ee   ; salen enemigos y disparan todos
	call choques		;41f1   ; los disparos contra todo
	call mueve_tanque		;41f4   ; se mueve el tanque al que le toca
cuadro_pinta:		; Se pinta y se mueven los disparos, las explosiones y los puntos; colores que cambian
	call pinta_todo		;41f7   ; tanques y disparos
	call explosiones		;41fa   ; explosiones
	call pinta_puntos		;41fd   ; marcadores y vida extra
	ld a,(0e09fh)		;4200   ; 0xE09F: los disparos que aguanta el de clase 3
	add a,007h		;4203   ; su color va con lo que le queda: 8 con uno, 9 con dos...
	cp 00dh		;4205   ; con seis seria el 13
	jr nz,color_clase_3		;4207   ; no llega a seis
	ld a,005h		;4209   ; y se cambia por el 5
color_clase_3:		; El color de la clase 3 a los caracteres 0xB0-0xD7
	add a,a			;420b   ; el color de la tinta va en los cuatro bits altos
	add a,a			;420c
	add a,a			;420d
	add a,a			;420e
	ld de,0ef97h		;420f   ; los caracteres 0xB0-0xD7
	call pinta_color		;4212   ; los cinco colores
	ld hl,0e016h		;4215   ; el reloj de la ronda: 0xE016 cuadros
	ld a,(hl)			;4218
	cp 03ch		;4219   ; 60 cuadros
	jr nz,cuadro_fin		;421b   ; aun no es un segundo
	ld (hl),000h		;421d   ; los cuadros, a cero
	ld a,(0e017h)		;421f   ; 0xE017 segundos
	cp 03dh		;4222   ; se para en 61
	jr nc,cuadro_fin		;4224   ; ya no cuenta mas
	inc a			;4226
	ld (0e017h),a		;4227
cuadro_fin:		; Los parpadeos y, si la partida acabo, al titulo
	call parpadeos		;422a
	ld a,(0e016h)		;422d   ; los bits 3 y 4 de los cuadros: cambia cada 8
	and 018h		;4230   ; de 0 a 24
	rrca			;4232   ; entre ocho
	rrca			;4233
	rrca			;4234
	ld hl,049fah		;4235   ; el color de la clase 2, que siempre parpadea
	ld de,0ef92h		;4238   ; los caracteres 0x88-0xAF
	call color_de_tabla		;423b
	ld a,(0e032h)		;423e   ; 0xE032: la partida ha acabado
	and a			;4241
	jp nz,titulo		;4242   ; otra vez el titulo
	jp cuadro		;4245   ; otro cuadro

; ----------------------------------------------------------------------
; ===== MUERTES, RONDAS Y GAME OVER =====
; ----------------------------------------------------------------------
arbitro:		; La tercera corrutina: mira cada cuadro si han destruido la base, si han dado al jugador o si no quedan enemigos
	ld hl,0e04dh		;4248
	call pinta_reserva		;424b   ; los tanques de reserva a pantalla
arbitro_espera:		; Un cuadro
	call cede		;424e
	ld a,(0e033h)		;4251   ; 0xE033: la base destruida
	and a			;4254
	jr z,arbitro_jugador		;4255   ; la base sigue en pie
	ld a,(0e019h)		;4257   ; 0xE019: le han dado al jugador
	and a			;425a
	jp z,game_over		;425b   ; solo la base: fin
	ld hl,0e04dh		;425e   ; las dos cosas a la vez: el tanque tambien se descuenta
	dec (hl)			;4261   ; un tanque menos
	ld a,(0e061h)		;4262   ; la reserva que se ve, en BCD
	sub 001h		;4265   ; resta decimal
	daa			;4267
	ld (0e061h),a		;4268
	call pinta_reserva		;426b   ; la reserva a pantalla
arbitro_fin:		; Y fin de la partida
	jp game_over		;426e
arbitro_jugador:		; La base sigue: que pasa si han dado al jugador
	ld a,(0e019h)		;4271
	and a			;4274
	jp z,mira_ronda		;4275   ; no: puede que se acabara la ronda
	ld a,(0e061h)		;4278   ; un tanque menos en la reserva que se ve...
	sub 001h		;427b   ; resta decimal
	daa			;427d
	ld (0e061h),a		;427e
	ld hl,0e04dh		;4281   ; ...y en los que quedan
	dec (hl)			;4284
	jp z,game_over		;4285   ; no quedan: fin de la partida
	ld a,001h		;4288   ; todo parado
	ld (0e01ah),a		;428a   ; 0xE01A
	call espera_120		;428d   ; dos segundos
	call pinta_reserva		;4290   ; la reserva, con uno menos
	ld a,(0e04ch)		;4293   ; 0xE04C: enemigos por destruir
	and a			;4296
	jr nz,otra_vez		;4297   ; quedan enemigos
	call borra_campo		;4299   ; tampoco quedaban enemigos: la ronda siguiente
	call ronda		;429c
	jp arbitro_espera		;429f   ; y a mirar otra vez
otra_vez:		; Se repite la ronda donde estaba: fuera los tanques, sin mejora, y los enemigos que habia en pantalla vuelven a la cola
	call borra_tanques		;42a2   ; los tanques fuera; las paredes se quedan rotas
	ld a,(0e099h)		;42a5   ; llevaba mejora
	and a			;42a8
	jr z,otra_vez_ceros		;42a9
	ld hl,05624h		;42ab   ; el tanque normal otra vez
	call cambia_tanque		;42ae   ; a los caracteres 0xD8-0xFF
	ld b,005h		;42b1   ; cinco grupos de caracteres...
L_42B3:
	ld hl,0ef9bh		;42b3   ; el color de 0xD8-0xDF y siguientes
	ld (hl),0a0h		;42b6   ; ...en amarillo
	inc hl			;42b8
	djnz L_42B3		;42b9
otra_vez_ceros:		; 0xE01D-0xE01F a cero, sin mejora
	ld b,003h		;42bb
	ld hl,0e01dh		;42bd
L_42C0:
	ld (hl),000h		;42c0   ; a cero
	inc hl			;42c2
	djnz L_42C0		;42c3
	xor a			;42c5
	ld (0e099h),a		;42c6   ; 0xE099
	ld (0e023h),a		;42c9   ; el disparo, como si no estuviera apretado
	ld b,014h		;42cc   ; los 20 de la ronda
	ld hl,0e064h		;42ce   ; el estado de cada enemigo
devuelve_enemigos:		; Los que estaban en pantalla (bit 2 sin bit 3) vuelven a estar por salir
	ld a,(hl)			;42d1
	and 00ch		;42d2   ; 4: en pantalla; 8: destruido
	cp 004h		;42d4
	jr nz,devuelve_siguiente		;42d6   ; destruido o sin salir: como esta
	ld a,(hl)			;42d8
	and 0f3h		;42d9   ; por salir
	ld (hl),a			;42db
devuelve_siguiente:		; El siguiente de los 20
	inc hl			;42dc
	djnz devuelve_enemigos		;42dd
	call coloca		;42df   ; jugador y base en su sitio, y nada mas
	ld a,(0e01ch)		;42e2   ; los que han salido...
	ld hl,0e018h		;42e5   ; los que hay en pantalla
	sub (hl)			;42e8   ; ...menos los que habia en pantalla
	ld (0e01ch),a		;42e9
	ld hl,00000h		;42ec
	ld (0e018h),hl		;42ef   ; 0xE018 enemigos en pantalla y 0xE019, a cero
	ld (0e01ah),hl		;42f2   ; 0xE01A: se acaba la parada
	jp arbitro_espera		;42f5   ; a jugar
mira_ronda:		; Sin enemigos por destruir: dos segundos y la ronda siguiente
	ld a,(0e04ch)		;42f8
	and a			;42fb
	jp nz,arbitro_espera		;42fc   ; quedan: nada
	ld a,001h		;42ff   ; todo parado
	ld (0e01ah),a		;4301   ; 0xE01A
	call espera_120		;4304   ; dos segundos
	call borra_campo		;4307   ; fuera paredes y tanques
	call ronda		;430a   ; la ronda siguiente
	jp arbitro_espera		;430d
game_over:		; Dos segundos, el rotulo GAME OVER con su musica, otros dos segundos y al titulo
	ld a,001h		;4310
	ld (0e01ah),a		;4312   ; 0xE01A
	call espera_120		;4315   ; dos segundos
	ld a,001h		;4318   ; los tanques dejan de moverse y pintarse
	ld (0e096h),a		;431a   ; 0xE096
	ld hl,046edh		;431d   ; " GAME OVER "
	call pinta_textos		;4320   ; el rotulo
	ld hl,00000h		;4323   ; sin ruido
	ld (0e910h),hl		;4326   ; 0xE910 y 0xE911
	inc l			;4329
	inc h			;432a
	ld (0ea03h),hl		;432b   ; los sonidos 3, 4 y 5: la musica del final
	ld a,l			;432e
	ld (0ea05h),a		;432f   ; 0xEA05
	call espera_120		;4332   ; dos segundos
	xor a			;4335   ; fuera de partida
	ld (0e000h),a		;4336   ; 0xE000
	inc a			;4339
	ld (0e032h),a		;433a   ; 0x423E lo ve y vuelve al titulo
	jp arbitro_espera		;433d
cambia_tanque:		; El tanque de HL (32 bytes) en los caracteres 0xD8-0xFF, los del jugador
	ld de,0f6c0h		;4340   ; 0xF6C0, la copia en RAM de esos caracteres
	call monta_tanque		;4343   ; los cuatro rumbos y las medias casillas
	ld hl,0f6c0h		;4346   ; a la VRAM
	ld de,026c0h		;4349   ; a la VRAM 0x26C0
	ld bc,00140h		;434c   ; 40 caracteres
	jp 0005ch		;434f   ; BIOS LDIRVM - Block transfers to VRAM from memory
parpadeos:		; Un cuadro mas en 0xE016; cada 16, la base y el rotulo SCORE cambian
	ld hl,0e016h		;4352
	inc (hl)			;4355   ; los cuadros
	ld a,(hl)			;4356
	and 010h		;4357   ; el bit 4: 16 cuadros si y 16 no
	rrca			;4359   ; 0 o 4: la mitad de 0x49E9
	rrca			;435a
	ld hl,049e9h		;435b
	call suma_hl		;435e   ; la mitad que toca
	ld c,(hl)			;4361   ; C = el primer caracter, B = el paso
	ld a,(0e021h)		;4362   ; 0xE021: la base ha recibido un disparo
	and a			;4365
	jr z,parpadea_base		;4366   ; entera: el dibujo de siempre
	ld a,c			;4368
	cp 050h		;4369   ; cuando toca verla...
	jr nz,parpadea_base		;436b   ; le toca estar en blanco
	sub 004h		;436d   ; ...los caracteres 0x4C, de otro color
	ld c,a			;436f
parpadea_base:		; La base, si no esta destruida
	inc hl			;4370
	ld b,(hl)			;4371   ; lo que cambia entre casillas
	push hl			;4372
	ld a,(0e033h)		;4373   ; destruida: no se pinta mas
	and a			;4376
	jr nz,parpadea_rotulo		;4377   ; no se pinta
	ld hl,0eeabh		;4379   ; la casilla de la base
	ld de,0498ch		;437c   ; 2x2
	call pinta_forma		;437f
parpadea_rotulo:		; El rotulo SCORE del panel
	pop hl			;4382
	inc hl			;4383
	ld c,(hl)			;4384   ; el primer caracter y el paso
	inc hl			;4385
	ld b,(hl)			;4386
	ld hl,0ecbah		;4387   ; fila 5, columna 26
	ld de,049f1h		;438a   ; cinco casillas
	jp pinta_forma		;438d   ; el rotulo
espera_120:		; 120 cuadros (dos segundos) cediendo
	ld b,078h		;4390
espera_cuadro:		; Un cuadro de los 120
	push bc			;4392
	call cede		;4393   ; un cuadro
	pop bc			;4396
	djnz espera_cuadro		;4397
	ret			;4399
mejora:		; La mejora: con todo parado el tanque parpadea 72 cuadros, cambia de dibujo y parpadea otros 48; los disparos de los enemigos desaparecen
	ld b,048h		;439a   ; 72 cuadros
mejora_parpadeo_1:		; Con el tanque de antes
	push bc			;439c
	ld a,001h		;439d   ; el sonido de la mejora, una y otra vez
	ld (0ea0ah),a		;439f   ; 0xEA0A
	call color_jugador		;43a2   ; el color del jugador
	call parpadeos		;43a5   ; los parpadeos siguen
	call cede		;43a8   ; un cuadro
	pop bc			;43ab
	djnz mejora_parpadeo_1		;43ac
	ld a,(0e020h)		;43ae   ; cual de las dos
	cp 001h		;43b1
	jr z,mejora_dibujo_1		;43b3   ; la primera
	ld hl,05604h		;43b5   ; el dibujo de la segunda
	jr mejora_cambia		;43b8
mejora_dibujo_1:		; El dibujo de la primera
	ld hl,055c4h		;43ba
mejora_cambia:		; El dibujo nuevo a la VRAM y otros 48 cuadros
	call cambia_tanque		;43bd
	ld b,030h		;43c0   ; 48 cuadros
mejora_parpadeo_2:		; Con el tanque nuevo
	push bc			;43c2
	ld a,001h		;43c3   ; el sonido otra vez
	ld (0ea0ah),a		;43c5   ; 0xEA0A
	call color_jugador		;43c8   ; el color
	call parpadeos		;43cb   ; los parpadeos siguen
	call cede		;43ce   ; un cuadro
	pop bc			;43d1
	djnz mejora_parpadeo_2		;43d2
	ld a,(0e020h)		;43d4   ; la mejora que lleva
	ld (0e099h),a		;43d7   ; 0xE099
	ld (0e022h),a		;43da   ; la mejor de esta ronda
	xor a			;43dd
	ld (0e020h),a		;43de   ; ya esta hecha
	ld b,008h		;43e1   ; los ocho disparos de los enemigos
	ld a,020h		;43e3   ; 32 bytes por ficha
	ld hl,0e440h		;43e5   ; el primero
mejora_disparos:		; Un disparo fuera
	ld (hl),000h		;43e8
	call suma_hl		;43ea   ; la ficha siguiente
	djnz mejora_disparos		;43ed
	ret			;43ef
musica_salida:		; Sin ruidos y la musica de la salida (sonidos 0, 1 y 2)
	ld hl,00000h		;43f0
	ld (0e910h),hl		;43f3   ; 0xE910 y 0xE911: ni disparo ni explosion
	inc l			;43f6
	inc h			;43f7
	ld (0ea00h),hl		;43f8   ; 0xEA00 y 0xEA01
	ld a,l			;43fb
	ld (0ea02h),a		;43fc   ; 0xEA02
	ret			;43ff
coloca:		; Jugador y base en su sitio; enemigos, disparos y explosiones a cero
	ld hl,046f2h		;4400   ; el jugador
	ld de,0e300h		;4403
	ld bc,00009h		;4406   ; nueve bytes
	ldir		;4409
	ld hl,046fbh		;440b   ; la base
	ld de,0e320h		;440e
	ld bc,00009h		;4411   ; otros nueve
	ldir		;4414
	ld hl,0e340h		;4416   ; 0xE340-0xE63F a cero
	ld de,0e341h		;4419
	ld bc,002ffh		;441c
	ld (hl),000h		;441f   ; el primero, y de ahi los demas
	ldir		;4421
	ret			;4423
borra_campo:		; Fuera del mapa todo lo que no sea borde, letras ni iconos (caracteres 0x38 en adelante)
	ld bc,00300h		;4424   ; las 768 casillas
	ld hl,0ec00h		;4427   ; el mapa de RAM
borra_campo_casilla:		; Una casilla
	ld a,l			;442a
	and 01fh		;442b   ; la columna
	cp 019h		;442d   ; de la 25 en adelante es el panel
	jr nc,borra_campo_siguiente		;442f   ; el panel no se toca
	ld a,(hl)			;4431
	cp 038h		;4432   ; menos de 0x38: se queda
	jr c,borra_campo_siguiente		;4434   ; se queda
	xor a			;4436
	ld (hl),a			;4437   ; fuera
	call 0004dh		;4438   ; BIOS WRTVRM - Writes data in VRAM | en RAM y en la VRAM a la vez
borra_campo_siguiente:		; La siguiente
	dec bc			;443b   ; una casilla menos
	inc hl			;443c
	ld a,b			;443d
	or c			;443e
	jr nz,borra_campo_casilla		;443f   ; quedan
	ret			;4441
ronda:		; Ronda nueva: iconos, numero, mapa, enemigos, dificultad, colores y musica
	ld hl,046d8h		;4442   ; los 20 iconos
	call pinta_textos		;4445   ; los rotulos de la cola
	ld hl,0e030h		;4448   ; 0xE030: la ronda
	inc (hl)			;444b
	ld a,(hl)			;444c
	srl a		;444d   ; los disparos que aguanta la clase 3: ronda / 2 + 1
	inc a			;444f   ; los que aguanta, uno mas
	cp 006h		;4450   ; seis como mucho
	jr c,ronda_numero		;4452   ; menos de seis
	ld a,006h		;4454
ronda_numero:		; El numero de la ronda, en BCD, al panel
	ld (0e09fh),a		;4456
	ld de,0e031h		;4459   ; el numero que se ve
	ld a,(de)			;445c
	add a,001h		;445d   ; uno mas
	daa			;445f   ; en BCD
	ld (de),a			;4460
	ld bc,00101h		;4461   ; un byte, sin un cero delante
	ld hl,0eebbh		;4464   ; fila 21, columna 27
	call pinta_bcd		;4467   ; dos cifras
	call pinta_mapa		;446a   ; las paredes
	call prepara_enemigos		;446d   ; enemigos y dificultad
	call color_ladrillo		;4470   ; el color de los ladrillos
	call coloca		;4473   ; jugador y base
	ld bc,00d00h		;4476   ; 13 bytes desde 0xE016
	ld hl,0e016h		;4479   ; desde 0xE016
ronda_ceros:		; 0xE016-0xE022 a cero: reloj, enemigos, golpes a la base y mejoras
	ld (hl),c			;447c
	inc hl			;447d
	djnz ronda_ceros		;447e
	ld a,(0e103h)		;4480   ; el primer enemigo sale a los 5 cuadros
	sub 005h		;4483   ; la espera menos cinco
	ld (0e102h),a		;4485
	ld a,0b4h		;4488   ; 180 cuadros para el primer disparo sin apuntar
	ld (0e10bh),a		;448a
	ld a,014h		;448d   ; 20 enemigos
	ld (0e04ch),a		;448f   ; 0xE04C
	xor a			;4492
	ld (0e023h),a		;4493   ; el disparo, suelto
	jp musica_salida		;4496
borra_tanques:		; Fuera del campo los tanques; se quedan borde, paredes y base
	ld bc,00300h		;4499   ; las 768 casillas
	ld hl,0ec00h		;449c   ; el mapa de RAM
borra_tanques_casilla:		; Una casilla
	ld a,l			;449f
	and 01fh		;44a0   ; la columna
	cp 019h		;44a2   ; el panel no se toca
	jr nc,borra_tanques_siguiente		;44a4   ; columna 25 o mas
	ld a,(hl)			;44a6
	cp 047h		;44a7   ; hasta 0x46, paredes y letras: se quedan
	jr c,borra_tanques_siguiente		;44a9
	cp 055h		;44ab   ; 0x47-0x54, fuera
	jr c,borra_tanques_una		;44ad
	cp 059h		;44af   ; 0x55-0x58, se quedan
	jr c,borra_tanques_siguiente		;44b1
borra_tanques_una:		; Fuera, en RAM y en la VRAM
	xor a			;44b3   ; a cero
	ld (hl),a			;44b4
	call 0004dh		;44b5   ; BIOS WRTVRM - Writes data in VRAM
borra_tanques_siguiente:		; La siguiente
	inc hl			;44b8   ; la siguiente
	dec bc			;44b9
	ld a,b			;44ba
	or c			;44bb
	jr nz,borra_tanques_casilla		;44bc   ; quedan
	ret			;44be

; ----------------------------------------------------------------------
; ===== TITULO, MAPA Y PANEL =====
; ----------------------------------------------------------------------
pinta_titulo:		; Textos, logotipo de ladrillo, record y puntos
	ld hl,046aah		;44bf   ; la lista de textos
	call pinta_textos		;44c2
	ld hl,049a4h		;44c5   ; las tiras del logotipo
	ld b,006h		;44c8   ; seis tiras
logotipo_tira:		; Una tira: cuantos, casilla y los caracteres en nibbles
	push bc			;44ca
	ld b,(hl)			;44cb   ; cuantos caracteres
	inc hl			;44cc
	ld e,(hl)			;44cd   ; DE = la casilla
	inc hl			;44ce
	ld d,(hl)			;44cf
logotipo_nibble:		; El nibble alto con B impar y el bajo con B par
	ld a,b			;44d0
	rrca			;44d1   ; el bit 0 de lo que queda
	jr c,logotipo_alto		;44d2   ; el alto
	inc hl			;44d4   ; el byte siguiente
	ld a,(hl)			;44d5   ; el nibble bajo
logotipo_caracter:		; 0 en blanco; n, el ladrillo 0x67 + n
	and 00fh		;44d6
	jr z,logotipo_pinta		;44d8   ; 0: nada
	add a,067h		;44da   ; 0x68-0x70: los nueve ladrillos
logotipo_pinta:		; A la VRAM (esta parte no pasa por el mapa de RAM)
	ex de,hl			;44dc
	call 0004dh		;44dd   ; BIOS WRTVRM - Writes data in VRAM | a la VRAM
	ex de,hl			;44e0
	inc de			;44e1   ; la casilla siguiente
	djnz logotipo_nibble		;44e2
	pop bc			;44e4
	inc hl			;44e5
	djnz logotipo_tira		;44e6
	jr titulo_marcadores		;44e8
logotipo_alto:		; El nibble alto
	ld a,(hl)			;44ea   ; el byte
	rrca			;44eb   ; los cuatro bits altos...
	rrca			;44ec   ; ...pasan...
	rrca			;44ed   ; ...a...
	rrca			;44ee   ; ...los bajos
	jr logotipo_caracter		;44ef   ; y a pintarlo
titulo_marcadores:		; El record y los puntos de la ultima partida
	ld hl,0ec51h		;44f1   ; fila 2, columna 17
	ld de,0e001h		;44f4   ; 0xE001, el record
	call pinta_bcd_4		;44f7
	ld hl,0ec44h		;44fa   ; fila 2, columna 4
	ld de,0e005h		;44fd   ; 0xE005, los puntos
	jp pinta_bcd_4		;4500
pinta_textos:		; Textos de HL: cuantos, el primer caracter y la casilla, hasta un 0; los caracteres van seguidos
	ld a,(hl)			;4503
	and a			;4504   ; un 0 acaba
	ret z			;4505
	ld b,a			;4506   ; B = cuantos
	inc hl			;4507
	ld a,(hl)			;4508   ; A = el primer caracter
	inc hl			;4509
	ld e,(hl)			;450a
	inc hl			;450b
	ld d,(hl)			;450c
	ex de,hl			;450d   ; HL = la casilla
pinta_texto_caracter:		; En el mapa de RAM y, con la misma direccion, en la VRAM: 0xEC00 y 0x2C00 coinciden en los 14 bits que mira el VDP
	ld (hl),a			;450e   ; en RAM
	call 0004dh		;450f   ; BIOS WRTVRM - Writes data in VRAM
	inc hl			;4512
	inc a			;4513   ; el caracter siguiente
	djnz pinta_texto_caracter		;4514
	ex de,hl			;4516   ; al texto siguiente
	inc hl			;4517
	jr pinta_textos		;4518   ; otro texto
pinta_mapa:		; Las paredes de la ronda y el muro de la base
	ld a,(0e030h)		;451a   ; la ronda, de 0 a 15
	dec a			;451d   ; la primera es la 0
	and 00fh		;451e   ; el mapa 17 es otra vez el 1
	add a,a			;4520   ; dos bytes por puntero
	ld hl,04709h		;4521
	call suma_hl		;4524   ; su puntero
	ld e,(hl)			;4527   ; DE = el mapa
	inc hl			;4528
	ld d,(hl)			;4529
	ld a,e			;452a   ; 0: ronda sin paredes
	or d			;452b
	jr z,muro_base		;452c   ; sin mapa
	ld hl,0ec21h		;452e   ; fila 1, columna 1
	ld b,016h		;4531   ; 22 filas
mapa_fila:		; Una fila
	push bc			;4533
	ld c,003h		;4534   ; tres bytes
mapa_byte:		; Ocho casillas
	ld b,008h		;4536   ; ocho bits
	ld a,(de)			;4538
mapa_bit:		; Un bit: 1, ladrillo entero
	rla			;4539   ; del bit 7 al 0
	push af			;453a
	jr nc,mapa_hueco		;453b   ; un 0: nada
	ld a,038h		;453d   ; el ladrillo entero, 0x38
	ld (hl),a			;453f   ; en RAM y en la VRAM
	call 0004dh		;4540   ; BIOS WRTVRM - Writes data in VRAM
mapa_hueco:		; La casilla siguiente
	inc hl			;4543
	pop af			;4544
	djnz mapa_bit		;4545
	inc de			;4547
	dec c			;4548
	jr nz,mapa_byte		;4549   ; quedan bytes de la fila
	ld bc,00008h		;454b   ; de la columna 25 a la 1 de la fila siguiente
	add hl,bc			;454e
	pop bc			;454f
	djnz mapa_fila		;4550
muro_base:		; El muro de la base, tambien en las rondas sin paredes
	ld hl,0ee8ah		;4552   ; fila 20, columna 10
	ld de,0499ch		;4555   ; los pasos del muro
	ld bc,00038h		;4558   ; ladrillo entero, siempre el mismo
pinta_forma:		; Pinta desde HL una forma: C el primer caracter, B lo que cambia de uno a otro y en DE los pasos hasta un 0
	ld (hl),c			;455b   ; en RAM y en la VRAM
	ld a,c			;455c   ; el caracter
	call 0004dh		;455d   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(de)			;4560   ; el paso a la casilla siguiente
	and a			;4561   ; 0: acabado
	ret z			;4562
	call suma_hl		;4563   ; la casilla
	ld a,b			;4566   ; el caracter siguiente
	add a,c			;4567
	ld c,a			;4568
	inc de			;4569
	jr pinta_forma		;456a   ; otra
color_ladrillo:		; El color de los ladrillos de la ronda: cambia cada cuatro y se repite a las 16
	ld a,(0e030h)		;456c
	dec a			;456f   ; la ronda, de 0 a 15
	and 00fh		;4570
	srl a		;4572   ; entre cuatro
	srl a		;4574
	ld hl,049f6h		;4576   ; cuatro colores
	call suma_hl		;4579
	ld a,(hl)			;457c
	ld hl,0ef87h		;457d   ; los colores de 0x38-0x3F y 0x40-0x47
	ld (hl),a			;4580   ; el de 0x38-0x3F
	call 0004dh		;4581   ; BIOS WRTVRM - Writes data in VRAM | en RAM y en la VRAM
	inc hl			;4584
	ld (hl),a			;4585   ; el de 0x40-0x47
	jp 0004dh		;4586   ; BIOS WRTVRM - Writes data in VRAM

; ----------------------------------------------------------------------
; ===== ENEMIGOS Y DIFICULTAD DE LA RONDA =====
; ----------------------------------------------------------------------
prepara_enemigos:		; La clase de los 20 enemigos (0xE064) y las seis tablas de dificultad de la ronda (0xE110)
	ld bc,02000h		;4589   ; 32 bytes a cero
	ld hl,0e064h		;458c   ; desde 0xE064
enemigos_ceros:		; Un byte a cero
	ld (hl),c			;458f
	inc hl			;4590
	djnz enemigos_ceros		;4591
	ld de,04704h		;4593   ; cinco bytes, cuatro enemigos en cada uno
	ld b,005h		;4596
	ld hl,0e064h		;4598   ; los veinte, desde 0xE064
clase_byte:		; Un byte
	push bc			;459b
	ld b,004h		;459c
	ld a,(de)			;459e   ; el byte de las clases
clase_enemigo:		; Dos bits: la clase
	and a			;459f
	rla			;45a0   ; el alto
	rl (hl)		;45a1   ; a la clase
	and a			;45a3
	rla			;45a4   ; el bajo
	rl (hl)		;45a5   ; y a la clase
	inc hl			;45a7
	djnz clase_enemigo		;45a8
	pop bc			;45aa
	inc de			;45ab
	djnz clase_byte		;45ac
	ld bc,04900h		;45ae   ; la dificultad, dos bytes por ronda
	ld a,(0e030h)		;45b1   ; la ronda
	dec a			;45b4   ; la ronda desde 0
	cp 010h		;45b5   ; las 16 primeras, en orden
	jr c,dificultad_primeras		;45b7   ; de la 1 a la 16
	and 00fh		;45b9   ; desde la 17 se repiten las rondas 9 a 16
	set 3,a		;45bb   ; de 8 a 15
	jr dificultad_copia		;45bd
dificultad_primeras:		; De la 1 a la 16
	and 00fh		;45bf
dificultad_copia:		; Los dos bytes de la ronda
	add a,a			;45c1
	call suma_bc		;45c2   ; su sitio en la tabla
	ld hl,04920h		;45c5   ; las seis tablas
	ld de,0e110h		;45c8   ; a 0xE110
	ld a,(bc)			;45cb   ; el primer byte: cuatro tablas
	push bc			;45cc
	ld b,004h		;45cd
	call dificultad_tabla		;45cf   ; cuatro tablas
	pop bc			;45d2
	inc bc			;45d3
	ld a,(bc)			;45d4   ; el segundo: dos mas
	ld b,002h		;45d5   ; dos tablas
dificultad_tabla:		; De cada tabla, los cuatro bytes del juego que dicen los dos bits bajos
	push af			;45d7
	push hl			;45d8
	and 003h		;45d9   ; el juego, de 0 a 3
	add a,a			;45db   ; cuatro bytes cada uno
	add a,a			;45dc
	call suma_hl		;45dd   ; los cuatro bytes
	push bc			;45e0
	ld bc,00004h		;45e1   ; a 0xE110 y siguientes
	ldir		;45e4
	pop bc			;45e6
	pop hl			;45e7
	ld a,010h		;45e8   ; la tabla siguiente, 16 bytes mas alla
	call suma_hl		;45ea
	pop af			;45ed
	rrca			;45ee   ; los dos bits siguientes
	rrca			;45ef
	djnz dificultad_tabla		;45f0
	ret			;45f2
dificultad_ahora:		; Lo que vale cada cosa ahora, segun los segundos de la ronda y los enemigos que quedan
	ld hl,0e110h		;45f3
	push hl			;45f6
	ld c,000h		;45f7   ; C = tramo de tiempo
	ld a,(0e017h)		;45f9   ; los segundos
	cp 014h		;45fc   ; menos de 20
	jr c,dificultad_tramo		;45fe   ; tramo 0
	inc c			;4600
	cp 028h		;4601   ; menos de 40
	jr c,dificultad_tramo		;4603   ; tramo 1
	inc c			;4605
	cp 03ch		;4606   ; menos de 60
	jr c,dificultad_tramo		;4608   ; tramo 2
	inc c			;460a
dificultad_tramo:		; Un valor de cada una de las cinco primeras tablas
	ld a,c			;460b
	call suma_hl		;460c   ; el valor de ese tramo
	ld de,0e100h		;460f   ; 0xE100: enemigos a la vez
	ld a,(hl)			;4612   ; a su sitio
	ld (de),a			;4613
	ld b,004h		;4614   ; las otras cuatro
dificultad_valor:		; 0xE103 espera, 0xE106 seguir recto, 0xE109 punteria y 0xE10C disparo sin apuntar
	ld a,004h		;4616   ; el juego siguiente
	call suma_hl		;4618   ; la tabla que sigue
	inc de			;461b   ; los valores van de tres en tres bytes
	inc de			;461c
	inc de			;461d
	ld a,(hl)			;461e   ; su valor
	ld (de),a			;461f
	djnz dificultad_valor		;4620
	pop hl			;4622
	ld de,00014h		;4623   ; la sexta tabla
	add hl,de			;4626
	ld a,(0e04ch)		;4627   ; esta va por los enemigos que quedan
	ld c,000h		;462a
	cp 005h		;462c   ; menos de 5
	jr c,dificultad_persigue		;462e   ; tramo 0
	inc c			;4630
	cp 00ah		;4631   ; menos de 10
	jr c,dificultad_persigue		;4633   ; tramo 1
	inc c			;4635
	cp 00fh		;4636   ; menos de 15
	jr c,dificultad_persigue		;4638   ; tramo 2
	inc c			;463a
dificultad_persigue:		; 0xE10E: las ganas de perseguir
	ld a,c			;463b
	call suma_hl		;463c   ; el valor
	ld a,(hl)			;463f
	ld (0e10eh),a		;4640   ; 0xE10E
	ld a,(0e017h)		;4643   ; al cambiar de tramo (20, 40 y 60 segundos)...
	cp 014h		;4646
	jr z,dificultad_adelanta		;4648   ; a los 20
	cp 028h		;464a
	jr z,dificultad_adelanta		;464c   ; a los 40
	cp 03ch		;464e   ; a los 60
	ret nz			;4650
dificultad_adelanta:		; ...durante ese segundo la espera se queda a tres cuadros del final: no sale nadie, y al acabar, uno enseguida
	ld a,(0e103h)		;4651
	sub 003h		;4654   ; tres menos que la espera
	ld (0e102h),a		;4656   ; 0xE102: los cuadros que lleva esperando
	ret			;4659
color_jugador:		; El color del jugador mientras se transforma: cambia cada 8 cuadros (B, la cuenta)
	ld a,b			;465a
	and 018h		;465b   ; los bits 3 y 4
	rrca			;465d
	rrca			;465e
	rrca			;465f
	ld hl,049fah		;4660   ; cuatro colores
	ld de,0ef9ch		;4663   ; los caracteres 0xD8-0xFF: 0xEF9B-0xEF9F
color_de_tabla:		; El color A de la tabla HL
	call suma_hl		;4666
	ld a,(hl)			;4669
pinta_color:		; A en cinco colores seguidos (40 caracteres) desde DE - 1
	push de			;466a
	pop hl			;466b
	dec hl			;466c   ; el primero
	ld bc,00004h		;466d   ; cuatro mas
	ld (hl),a			;4670
	ldir		;4671   ; y los otros cuatro
	ret			;4673
pinta_borde:		; El borde del campo: filas 0 y 23, columnas 1 y 23
	ld de,002e0h		;4674   ; de la fila 0 a la 23
	ld c,001h		;4677   ; de columna en columna
	call borde_par		;4679
	ld de,00016h		;467c   ; de la columna 1 a la 23
	ld c,020h		;467f   ; de fila en fila
borde_par:		; Dos lineas de 23 casillas a la vez, separadas DE
	ld b,017h		;4681   ; 23 casillas por linea
	ld hl,0ec01h		;4683   ; fila 0, columna 1
L_4686:
	ld a,030h		;4686   ; el caracter 0x30
borde_casilla:		; Una casilla de cada linea
	ld (hl),a			;4688
	call 0004dh		;4689   ; BIOS WRTVRM - Writes data in VRAM
	push hl			;468c
	add hl,de			;468d   ; la de enfrente
	ld (hl),a			;468e   ; el mismo caracter
	call 0004dh		;468f   ; BIOS WRTVRM - Writes data in VRAM
	pop hl			;4692
	ld a,b			;4693
	ld b,000h		;4694   ; C, el paso
	add hl,bc			;4696   ; la casilla siguiente
	ld b,a			;4697
	djnz L_4686		;4698
	ret			;469a

; ----------------------------------------------------------------------
; DATOS colores_titulo: 15 bytes de la tabla de colores del titulo, a 0xEF80
;   (0x4127); cada uno pinta ocho caracteres
;   0x469b..0x46aa  (15 bytes)
DATA_colores_titulo:
	defb 0f0h,0f0h,0f0h,0f0h,060h,0f0h,0f0h,0f0h,0f0h,0f0h,060h,070h,070h,060h,060h	; 469b  ....`.....`pp``

; ----------------------------------------------------------------------
; DATOS textos_titulo: Los textos del titulo para 0x4503: cuantos caracteres,
;   el primero (van seguidos) y la casilla; acaba en 0
;   0x46aa..0x46c7  (29 bytes)
DATA_textos_titulo:
	defb 005h,023h,026h,0ech	; 46aa
	defb 008h,020h,031h,0ech	; 46ae
	defb 00eh,058h,0a8h,0edh	; 46b2
	defb 008h,050h,00bh,0eeh	; 46b6
	defb 011h,028h,064h,0eeh	; 46ba
	defb 004h,039h,076h,0eeh	; 46be
	defb 013h,03dh,0a6h,0eeh	; 46c2
	defb 000h	; 46c6

; ----------------------------------------------------------------------
; DATOS textos_panel: Los rotulos fijos del panel de la derecha: "HI-",
;   "SCORE", "SCORE" y "ROUND" (0x4503)
;   0x46c7..0x46d8  (17 bytes)
DATA_textos_panel:
	defb 003h,020h,039h,0ech	; 46c7
	defb 005h,023h,05ah,0ech	; 46cb
	defb 005h,023h,0bah,0ech	; 46cf
	defb 005h,00bh,099h,0eeh	; 46d3
	defb 000h	; 46d7

; ----------------------------------------------------------------------
; DATOS iconos_enemigos: Los 20 tanques que quedan, en cinco filas de cuatro
;   caracteres 0x28-0x2B (0x4503)
;   0x46d8..0x46ed  (21 bytes)
DATA_iconos_enemigos:
	defb 004h,028h,03ah,0edh	; 46d8
	defb 004h,028h,05ah,0edh	; 46dc
	defb 004h,028h,07ah,0edh	; 46e0
	defb 004h,028h,09ah,0edh	; 46e4
	defb 004h,028h,0bah,0edh	; 46e8
	defb 000h	; 46ec

; ----------------------------------------------------------------------
; DATOS texto_game_over: " GAME OVER ": 11 caracteres desde el 0x14, en la
;   fila 11 (0x4503)
;   0x46ed..0x46f2  (5 bytes)
DATA_texto_game_over:
	defb 00bh,014h,067h,0edh,000h	; 46ed

; ----------------------------------------------------------------------
; DATOS plantilla_jugador: El tanque del jugador al empezar: activo, clase 0,
;   rumbo 2 (arriba), fila 0x24, columna 0x10 (en medias casillas), su casilla
;   0xEE48 y nada que borrar
;   0x46f2..0x46fb  (9 bytes)
DATA_plantilla_jugador:
	defb 001h,000h,002h,024h,010h,048h,0eeh,000h,000h	; 46f2  ...$.H...

; ----------------------------------------------------------------------
; DATOS plantilla_base: La base: activa, clase 4, fila 0x2A, columna 0x16 (en
;   medias casillas), casilla 0xEEAB
;   0x46fb..0x4704  (9 bytes)
DATA_plantilla_base:
	defb 001h,004h,001h,02ah,016h,0abh,0eeh,000h,000h	; 46fb  ...*.....

; ----------------------------------------------------------------------
; DATOS clases_enemigos: La clase de los 20 enemigos de cada ronda, dos bits
;   cada uno: 17 de la 1, el 7 y el 13 de la 2 y el 20 de la 3 (0x4593)
;   0x4704..0x4709  (5 bytes)
DATA_clases_enemigos:
	defb 055h,059h,055h,095h,057h	; 4704

; ----------------------------------------------------------------------
; DATOS tabla_mapas: Los mapas de las rondas 1 a 16, 16 punteros; 0 es una
;   ronda sin paredes (la 3, la 7, la 11 y la 15)
;   0x4709..0x4729  (32 bytes)
DATA_tabla_mapas:
	defw 04729h,0476bh,00000h,047b6h,047f8h,0487ch,00000h,048beh	; 4709
	defw 047b6h,047f8h,00000h,0476bh,047f8h,0476bh,00000h,048beh	; 4719

; ----------------------------------------------------------------------
; DATOS mapa_1: Mapa de la ronda 1: 22 filas de 24 casillas, un bit cada una;
;   a 1, ladrillo
;   0x4729..0x476b  (66 bytes)
DATA_mapa_1:
	defb 000h,0c0h,000h	; 4729
	defb 000h,0c0h,000h	; 472c
	defb 01ch,0cch,0f0h	; 472f
	defb 010h,00ch,080h	; 4732
	defb 010h,00ch,080h	; 4735
	defb 013h,0cch,090h	; 4738
	defb 013h,0c0h,090h	; 473b
	defb 000h,000h,000h	; 473e
	defb 000h,00ch,000h	; 4741
	defb 073h,0fch,0fch	; 4744
	defb 000h,00ch,000h	; 4747
	defb 000h,00ch,000h	; 474a
	defb 013h,0cch,0c0h	; 474d
	defb 073h,0cch,0cch	; 4750
	defb 012h,000h,000h	; 4753
	defb 002h,000h,000h	; 4756
	defb 002h,079h,090h	; 4759
	defb 012h,001h,090h	; 475c
	defb 012h,001h,090h	; 475f
	defb 012h,079h,090h	; 4762
	defb 000h,048h,000h	; 4765
	defb 000h,048h,000h	; 4768

; ----------------------------------------------------------------------
; DATOS mapa_2: Mapa de las rondas 2, 12 y 14
;   0x476b..0x47ad  (66 bytes)
DATA_mapa_2:
	defb 000h,000h,000h	; 476b
	defb 000h,000h,000h	; 476e
	defb 013h,0c9h,030h	; 4771
	defb 000h,049h,030h	; 4774
	defb 000h,049h,030h	; 4777
	defb 012h,041h,030h	; 477a
	defb 012h,041h,000h	; 477d
	defb 012h,049h,000h	; 4780
	defb 010h,008h,030h	; 4783
	defb 000h,008h,030h	; 4786
	defb 003h,0ffh,000h	; 4789
	defb 070h,008h,000h	; 478c
	defb 000h,008h,03ch	; 478f
	defb 003h,0c8h,000h	; 4792
	defb 010h,000h,080h	; 4795
	defb 010h,000h,090h	; 4798
	defb 012h,07ch,090h	; 479b
	defb 012h,000h,090h	; 479e
	defb 012h,000h,090h	; 47a1
	defb 012h,078h,090h	; 47a4
	defb 000h,048h,000h	; 47a7
	defb 000h,048h,000h	; 47aa

; ----------------------------------------------------------------------
; DATOS mapa_2_sobra: Tres filas de mas tras las 22 del mapa 0x476B (la pared
;   de la base otra vez): no las lee nadie
;   0x47ad..0x47b6  (9 bytes)
DATA_mapa_2_sobra:
	defb 000h,078h,000h	; 47ad
	defb 000h,048h,000h	; 47b0
	defb 000h,048h,000h	; 47b3

; ----------------------------------------------------------------------
; DATOS mapa_3: Mapa de las rondas 4 y 9
;   0x47b6..0x47f8  (66 bytes)
DATA_mapa_3:
	defb 000h,000h,000h	; 47b6
	defb 000h,000h,000h	; 47b9
	defb 012h,04ch,0f0h	; 47bc
	defb 012h,04ch,0f0h	; 47bf
	defb 012h,04ch,000h	; 47c2
	defb 002h,04ch,000h	; 47c5
	defb 002h,04ch,0f0h	; 47c8
	defb 012h,04ch,0f0h	; 47cb
	defb 010h,000h,000h	; 47ce
	defb 010h,000h,000h	; 47d1
	defb 01fh,0cfh,0f0h	; 47d4
	defb 010h,001h,000h	; 47d7
	defb 010h,001h,000h	; 47da
	defb 003h,039h,030h	; 47dd
	defb 000h,001h,000h	; 47e0
	defb 010h,001h,000h	; 47e3
	defb 012h,079h,030h	; 47e6
	defb 012h,001h,030h	; 47e9
	defb 012h,001h,030h	; 47ec
	defb 012h,079h,030h	; 47ef
	defb 000h,048h,000h	; 47f2
	defb 000h,048h,000h	; 47f5

; ----------------------------------------------------------------------
; DATOS mapa_4: Mapa de las rondas 5, 10 y 13
;   0x47f8..0x483a  (66 bytes)
DATA_mapa_4:
	defb 000h,000h,000h	; 47f8
	defb 000h,000h,000h	; 47fb
	defb 012h,04ch,090h	; 47fe
	defb 012h,04ch,090h	; 4801
	defb 012h,04ch,090h	; 4804
	defb 012h,04ch,090h	; 4807
	defb 012h,000h,090h	; 480a
	defb 000h,000h,000h	; 480d
	defb 000h,07ch,000h	; 4810
	defb 066h,000h,0e4h	; 4813
	defb 066h,000h,0e4h	; 4816
	defb 000h,048h,000h	; 4819
	defb 000h,048h,000h	; 481c
	defb 012h,049h,030h	; 481f
	defb 012h,049h,030h	; 4822
	defb 012h,049h,030h	; 4825
	defb 012h,049h,030h	; 4828
	defb 012h,001h,030h	; 482b
	defb 012h,001h,030h	; 482e
	defb 012h,079h,030h	; 4831
	defb 000h,048h,000h	; 4834
	defb 000h,048h,000h	; 4837

; ----------------------------------------------------------------------
; DATOS mapa_sin_uso: Un mapa entero de 22 filas al que no apunta la tabla
;   0x4709: no sale en ninguna ronda
;   0x483a..0x487c  (66 bytes)
DATA_mapa_sin_uso:
	defb 000h,000h,000h	; 483a
	defb 000h,000h,000h	; 483d
	defb 000h,0cch,000h	; 4840
	defb 001h,04ah,000h	; 4843
	defb 001h,0ceh,000h	; 4846
	defb 000h,048h,000h	; 4849
	defb 000h,000h,000h	; 484c
	defb 002h,001h,000h	; 484f
	defb 012h,049h,020h	; 4852
	defb 012h,049h,020h	; 4855
	defb 012h,079h,020h	; 4858
	defb 012h,049h,020h	; 485b
	defb 012h,049h,020h	; 485e
	defb 012h,049h,020h	; 4861
	defb 010h,048h,020h	; 4864
	defb 010h,048h,020h	; 4867
	defb 013h,0cfh,020h	; 486a
	defb 012h,001h,020h	; 486d
	defb 010h,000h,020h	; 4870
	defb 010h,078h,020h	; 4873
	defb 002h,049h,000h	; 4876
	defb 002h,049h,000h	; 4879

; ----------------------------------------------------------------------
; DATOS mapa_6: Mapa de la ronda 6
;   0x487c..0x48be  (66 bytes)
DATA_mapa_6:
	defb 000h,000h,000h	; 487c
	defb 000h,000h,000h	; 487f
	defb 012h,04ch,090h	; 4882
	defb 012h,04ch,090h	; 4885
	defb 000h,000h,000h	; 4888
	defb 000h,000h,000h	; 488b
	defb 012h,04ch,090h	; 488e
	defb 012h,04ch,090h	; 4891
	defb 012h,04ch,090h	; 4894
	defb 000h,000h,000h	; 4897
	defb 000h,000h,000h	; 489a
	defb 012h,04ch,090h	; 489d
	defb 012h,04ch,090h	; 48a0
	defb 012h,04ch,090h	; 48a3
	defb 000h,000h,000h	; 48a6
	defb 000h,000h,000h	; 48a9
	defb 012h,07ch,090h	; 48ac
	defb 012h,000h,090h	; 48af
	defb 012h,000h,090h	; 48b2
	defb 012h,078h,090h	; 48b5
	defb 000h,048h,000h	; 48b8
	defb 000h,048h,000h	; 48bb

; ----------------------------------------------------------------------
; DATOS mapa_7: Mapa de las rondas 8 y 16
;   0x48be..0x4900  (66 bytes)
DATA_mapa_7:
	defb 000h,000h,000h	; 48be
	defb 000h,000h,000h	; 48c1
	defb 01ch,0c9h,090h	; 48c4
	defb 000h,0c9h,090h	; 48c7
	defb 000h,0c9h,090h	; 48ca
	defb 01ch,0c9h,090h	; 48cd
	defb 004h,0c9h,080h	; 48d0
	defb 004h,0c0h,000h	; 48d3
	defb 000h,000h,010h	; 48d6
	defb 000h,00fh,090h	; 48d9
	defb 01fh,0c8h,000h	; 48dc
	defb 000h,0c8h,000h	; 48df
	defb 000h,0c9h,0f0h	; 48e2
	defb 01ch,0c9h,000h	; 48e5
	defb 004h,0c9h,000h	; 48e8
	defb 004h,0c9h,030h	; 48eb
	defb 004h,0c9h,030h	; 48ee
	defb 004h,001h,000h	; 48f1
	defb 004h,001h,000h	; 48f4
	defb 004h,079h,030h	; 48f7
	defb 000h,048h,000h	; 48fa
	defb 000h,048h,000h	; 48fd

; ----------------------------------------------------------------------
; DATOS dificultad_rondas: La dificultad de las rondas 1 a 16, dos bytes cada
;   una: seis numeros de 2 bits, el juego que toca de cada una de las seis
;   tablas de 0x4920 (0x45AE)
;   0x4900..0x4920  (32 bytes)
DATA_dificultad_rondas:
	defb 000h,000h	; 4900
	defb 004h,004h	; 4902
	defb 000h,000h	; 4904
	defb 07bh,00eh	; 4906
	defb 04dh,006h	; 4908
	defb 06dh,00eh	; 490a
	defb 005h,000h	; 490c
	defb 0bbh,00fh	; 490e
	defb 06ah,00eh	; 4910
	defb 0ebh,00eh	; 4912
	defb 00ah,000h	; 4914
	defb 0bbh,00fh	; 4916
	defb 0bbh,00eh	; 4918
	defb 0fbh,00fh	; 491a
	defb 00fh,000h	; 491c
	defb 0fbh,00fh	; 491e

; ----------------------------------------------------------------------
; DATOS enemigos_a_la_vez: Cuantos enemigos puede haber a la vez: cuatro
;   juegos de cuatro, segun el tiempo de la ronda (menos de 20 segundos, de
;   40, de 60 y mas)
;   0x4920..0x4930  (16 bytes)
DATA_enemigos_a_la_vez:
	defb 003h,004h,005h,005h	; 4920
	defb 004h,005h,006h,006h	; 4924
	defb 005h,006h,007h,007h	; 4928
	defb 007h,007h,007h,007h	; 492c

; ----------------------------------------------------------------------
; DATOS espera_enemigo: Cuadros entre un enemigo y el siguiente, por tiempo de
;   la ronda
;   0x4930..0x4940  (16 bytes)
DATA_espera_enemigo:
	defb 0b4h,078h,078h,03ch	; 4930
	defb 078h,078h,03ch,03ch	; 4934
	defb 03ch,03ch,03ch,03ch	; 4938
	defb 078h,03ch,078h,03ch	; 493c

; ----------------------------------------------------------------------
; DATOS seguir_recto: De 256 veces, cuantas sigue recto un enemigo que va al
;   azar, por tiempo de la ronda
;   0x4940..0x4950  (16 bytes)
DATA_seguir_recto:
	defb 0f0h,0f0h,0f0h,0f0h	; 4940
	defb 0f4h,0f0h,0e8h,0e0h	; 4944
	defb 0f0h,0c8h,0f0h,0c8h	; 4948
	defb 010h,010h,010h,010h	; 494c

; ----------------------------------------------------------------------
; DATOS punteria: De 256 veces, cuantas dispara un enemigo alineado con la
;   base (con el jugador, 64 mas), por tiempo de la ronda
;   0x4950..0x4960  (16 bytes)
DATA_punteria:
	defb 018h,020h,030h,040h	; 4950
	defb 038h,040h,040h,060h	; 4954
	defb 090h,0a0h,0b0h,0c0h	; 4958
	defb 0ffh,0ffh,0ffh,0ffh	; 495c

; ----------------------------------------------------------------------
; DATOS espera_disparo: Cuadros entre dos disparos sin apuntar, por tiempo de
;   la ronda
;   0x4960..0x4970  (16 bytes)
DATA_espera_disparo:
	defb 0b4h,078h,078h,03ch	; 4960
	defb 03ch,0b4h,03ch,0b4h	; 4964
	defb 03ch,078h,0b4h,0edh	; 4968
	defb 00fh,00fh,00fh,00fh	; 496c

; ----------------------------------------------------------------------
; DATOS ganas_de_perseguir: De 256 veces, cuantas va un enemigo a por el
;   jugador o la base en vez de al azar; aqui no manda el tiempo sino los
;   enemigos que quedan (menos de 5, de 10, de 15 y mas)
;   0x4970..0x4980  (16 bytes)
DATA_ganas_de_perseguir:
	defb 060h,060h,030h,020h	; 4970
	defb 080h,060h,040h,030h	; 4974
	defb 0a0h,080h,060h,040h	; 4978
	defb 0f0h,0f0h,0f0h,0f0h	; 497c

; ----------------------------------------------------------------------
; DATOS colores_partida: Los colores de los caracteres 0x28-0x87 en la
;   partida, a 0xEF85 (0x4162)
;   0x4980..0x498c  (12 bytes)
DATA_colores_partida:
	defb 070h,002h,080h,080h,090h,0a0h,0a0h,070h,070h,070h,070h,070h	; 4980  p......ppppp

; ----------------------------------------------------------------------
; DATOS forma_2x2: Pasos para pintar un bloque de 2x2 casillas con 0x455B;
;   acaba en 0
;   0x498c..0x4990  (4 bytes)
DATA_forma_2x2:
	defb 001h,01fh,001h,000h	; 498c

; ----------------------------------------------------------------------
; DATOS forma_3x2: Pasos para un bloque de 3 de ancho y 2 de alto (tanque
;   entre dos columnas)
;   0x4990..0x4996  (6 bytes)
DATA_forma_3x2:
	defb 001h,001h,01eh,001h,001h,000h	; 4990

; ----------------------------------------------------------------------
; DATOS forma_2x3: Pasos para un bloque de 2 de ancho y 3 de alto (tanque
;   entre dos filas)
;   0x4996..0x499c  (6 bytes)
DATA_forma_2x3:
	defb 001h,01fh,001h,01fh,001h,000h	; 4996

; ----------------------------------------------------------------------
; DATOS forma_muro_base: Pasos para el muro de ladrillo que rodea la base
;   0x499c..0x49a4  (8 bytes)
DATA_forma_muro_base:
	defb 001h,001h,001h,01dh,003h,01dh,003h,000h	; 499c  ........

; ----------------------------------------------------------------------
; DATOS logotipo: El logotipo "TANK BATTALION" en ladrillos: seis tiras
;   (cuantos caracteres, la casilla y un caracter en cada nibble, el bajo
;   primero: 0 nada, n el 0x67 + n)
;   0x49a4..0x49e9  (69 bytes)
DATA_logotipo:
	defb 00ch,083h,0ech,039h,093h,083h,093h,099h,008h,00ch,0a3h,0ech,010h,045h,052h,041h	; 49a4  ...9.........ERA
	defb 014h,006h,00ch,0c3h,0ech,010h,045h,052h,015h,044h,005h,016h,006h,0edh,024h,095h	; 49b4  ......ER.D....$.
	defb 083h,033h,039h,098h,083h,008h,093h,083h,093h,016h,026h,0edh,024h,041h,052h,054h	; 49c4  .39.......&.$ART
	defb 010h,040h,052h,005h,041h,051h,041h,016h,046h,0edh,014h,041h,052h,054h,010h,040h	; 49d4  .@R.AQA.F..ART.@
	defb 052h,051h,041h,053h,015h	; 49e4

; ----------------------------------------------------------------------
; DATOS parpadeos: Lo que parpadea cada 16 cuadros (0x4352): el dibujo de la
;   base (0x50 o el 0x14, en blanco) y el rotulo SCORE (0x23 o nada), cada uno
;   con su paso
;   0x49e9..0x49f1  (8 bytes)
DATA_parpadeos:
	defb 050h,001h,023h,001h	; 49e9
	defb 014h,000h,000h,000h	; 49ed

; ----------------------------------------------------------------------
; DATOS forma_5: Pasos para cinco casillas seguidas (el rotulo SCORE que
;   parpadea)
;   0x49f1..0x49f6  (5 bytes)
DATA_forma_5:
	defb 001h,001h,001h,001h,000h	; 49f1

; ----------------------------------------------------------------------
; DATOS colores_ladrillo: El color de los ladrillos: uno cada cuatro rondas
;   (0x456C)
;   0x49f6..0x49fa  (4 bytes)
DATA_colores_ladrillo:
	defb 080h,050h,030h,0d0h	; 49f6

; ----------------------------------------------------------------------
; DATOS colores_parpadeo: Los cuatro colores del enemigo de clase 2 y del
;   jugador cuando se transforma
;   0x49fa..0x49fe  (4 bytes)
DATA_colores_parpadeo:
	defb 0a0h,050h,080h,020h	; 49fa

; ======================================================================
; CODIGO 0x49fe..0x4b6e  (368 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SALEN ENEMIGOS Y DISPAROS =====
; ----------------------------------------------------------------------
salen:		; Sale un enemigo si toca y disparan el jugador y los enemigos
	call sale_enemigo		;49fe
	ld a,(0e099h)		;4a01   ; con mejora...
	and a			;4a04   ; la hay
	ld a,005h		;4a05   ; ...el disparo del jugador es azul (5)
	jr nz,salen_disparos		;4a07
	ld a,00fh		;4a09   ; sin ella, blanco (15)
salen_disparos:		; El jugador; luego los enemigos, siempre en blanco
	ld (0e09ah),a		;4a0b   ; 0xE09A
	call dispara_jugador		;4a0e   ; el jugador
	ld a,00fh		;4a11   ; blanco
	ld (0e09ah),a		;4a13   ; 0xE09A
	call disparan_enemigos		;4a16   ; los que apuntan
	jp dispara_por_turno		;4a19   ; el que dispara porque le toca
sale_enemigo:		; Un enemigo nuevo si ha pasado la espera, quedan por salir, caben en pantalla y hay una entrada libre
	ld hl,0e102h		;4a1c   ; 0xE102 cuenta hasta 0xE103
	call cuenta_hasta		;4a1f   ; un cuadro mas de espera
	ld a,(0e104h)		;4a22   ; 0xE104: ha llegado
	and a			;4a25
	ret z			;4a26
	ld a,(0e01ch)		;4a27   ; los que han salido
	cp 014h		;4a2a   ; los 20: no quedan
	ret z			;4a2c
	ld a,(0e018h)		;4a2d   ; los que hay en pantalla
	ld hl,0e100h		;4a30   ; el maximo de ahora
	cp (hl)			;4a33   ; contra 0xE100, los que puede haber
	ret nc			;4a34   ; no caben mas
	call azar		;4a35   ; azar
	and 001h		;4a38   ; por que entrada se prueba primero, al azar
	ld c,a			;4a3a
	add a,a			;4a3b   ; dos bytes por orden
	ld de,04c2eh		;4a3c   ; los dos ordenes
	call suma_de		;4a3f
	ld b,002h		;4a42   ; dos entradas
sale_prueba:		; Una entrada: tiene que tener sus cuatro casillas a cero
	ld a,(de)			;4a44   ; su entrada
	push de			;4a45
	ld hl,0ec00h		;4a46   ; fila 0; la entrada ya lleva la fila 1
	call suma_hl		;4a49   ; su casilla
	ld de,04c42h		;4a4c   ; las cuatro casillas
	push bc			;4a4f
	call lee_casillas		;4a50   ; a 0xE04E
	call cuatro_libres		;4a53   ; acarreo: libres
	pop bc			;4a56
	pop de			;4a57
	jr c,sale_hueco		;4a58   ; cabe
	inc de			;4a5a   ; la otra entrada
	inc c			;4a5b   ; C = que entrada es
	djnz sale_prueba		;4a5c
	ret			;4a5e   ; las dos ocupadas: se repite en el cuadro que viene (0xE104 sigue)
sale_hueco:		; Una ficha libre entre las seis de 0xE340
	ld b,006h		;4a5f
	ld hl,0e340h		;4a61   ; la primera ficha
sale_ficha:		; Una ficha
	ld a,(hl)			;4a64
	and a			;4a65
	jr z,sale_crea		;4a66   ; libre
	ld de,00020h		;4a68   ; 32 bytes cada una
	add hl,de			;4a6b
	djnz sale_ficha		;4a6c
	ret			;4a6e   ; las seis en uso
sale_crea:		; La plantilla de su entrada, su clase, su numero de orden y a pantalla
	ex de,hl			;4a6f
	push de			;4a70
	ld a,c			;4a71
	and 001h		;4a72   ; 0 izquierda, 1 derecha
	add a,a			;4a74   ; ocho bytes por plantilla
	add a,a			;4a75
	add a,a			;4a76
	ld hl,04c32h		;4a77   ; las dos plantillas
	call suma_hl		;4a7a
	push hl			;4a7d
	ld bc,00008h		;4a7e   ; la ficha: activo, rumbo abajo, fila, columna y casilla
	ldir		;4a81   ; ocho bytes
	pop hl			;4a83
	pop de			;4a84
	exx			;4a85   ; con los otros registros
	ld b,014h		;4a86   ; busca al primero de los 20 que no ha salido
	ld hl,0e064h		;4a88   ; los estados
sale_busca:		; Bits 2 y 3 a cero: por salir
	ld a,(hl)			;4a8b
	and 00ch		;4a8c   ; 4 en pantalla, 8 destruido
	jr z,sale_numero		;4a8e   ; este
	inc hl			;4a90   ; el siguiente
	djnz sale_busca		;4a91
sale_numero:		; El numero de orden, de 1 a 20
	ld a,015h		;4a93
	sub b			;4a95   ; 0x15 - B
	ex af,af'			;4a96
	ld a,004h		;4a97   ; en pantalla
	add a,(hl)			;4a99
	ld (hl),a			;4a9a   ; 4 mas: en pantalla
	and 003h		;4a9b   ; la clase
	exx			;4a9d
	inc de			;4a9e
	ld (de),a			;4a9f   ; a la ficha, +1
	ld c,005h		;4aa0   ; la casilla de la plantilla, +5
	ld b,000h		;4aa2
	add hl,bc			;4aa4
	ex af,af'			;4aa5
	push af			;4aa6
	ld a,008h		;4aa7   ; el numero de orden, a la ficha, +9
	call suma_de		;4aa9
	pop af			;4aac
	ld (de),a			;4aad   ; a la ficha
	ld e,(hl)			;4aae   ; DE = la casilla
	inc hl			;4aaf
	ld d,(hl)			;4ab0
	ex de,hl			;4ab1
	ld de,0498ch		;4ab2   ; un bloque de 2x2
	ld bc,04c55h		;4ab5   ; los cuatro dibujos
	ex af,af'			;4ab8   ; la clase
	call suma_bc		;4ab9
	ld a,(bc)			;4abc   ; el tanque de esa clase mirando abajo
	ld c,a			;4abd
	ld b,001h		;4abe   ; los caracteres van seguidos
	call pinta_forma		;4ac0   ; a pantalla
	ld hl,0e018h		;4ac3   ; 0xE018: uno mas en pantalla
	inc (hl)			;4ac6
	ld hl,0e01ch		;4ac7   ; 0xE01C: uno mas ha salido
	inc (hl)			;4aca
	xor a			;4acb
	ld (0e104h),a		;4acc   ; a esperar otra vez
	ret			;4acf
cuenta_hasta:		; Suma 1 a (HL); si llega a (HL+1), lo pone a 0 y deja un 1 en (HL+2)
	inc (hl)			;4ad0   ; uno mas
	ld a,(hl)			;4ad1
	inc l			;4ad2   ; contra el tope
	cp (hl)			;4ad3   ; aun no
	ret nz			;4ad4
	inc l			;4ad5
	ld (hl),001h		;4ad6   ; el aviso
	dec l			;4ad8
	dec l			;4ad9
	ld (hl),000h		;4ada   ; la cuenta, a cero
	ret			;4adc
cuatro_libres:		; Acarreo si las cuatro casillas de 0xE04E estan a cero
	ld b,004h		;4add
	ld hl,0e04eh		;4adf   ; las vecinas leidas
cuatro_libres_una:		; Una casilla
	ld a,(hl)			;4ae2
	and a			;4ae3
	ret nz			;4ae4   ; ocupada: sin acarreo
	inc l			;4ae5
	djnz cuatro_libres_una		;4ae6
	scf			;4ae8   ; las cuatro libres
	ret			;4ae9
dispara_jugador:		; El disparo del jugador: uno por pulsacion y, si se mantiene, otro cada 12 cuadros; uno a la vez en pantalla, dos con mejora
	ld a,(0e023h)		;4aea   ; 0xE023: el disparo, en el cuadro anterior
	and a			;4aed
	ld a,(0e013h)		;4aee   ; ahora
	ld (0e023h),a		;4af1   ; para el cuadro que viene
	jr z,dispara_mira		;4af4   ; estaba suelto: dispara
	ld a,(0e01dh)		;4af6   ; 0xE01D: ha disparado y sigue apretado
	and a			;4af9
	jr z,dispara_mira		;4afa   ; ya puede repetir
	ld hl,0e090h		;4afc
	dec (hl)			;4aff   ; 0xE090: cuadros hasta repetir
	ret nz			;4b00
	xor a			;4b01
	ld (0e01dh),a		;4b02   ; 0xE01D: listo para otro
dispara_mira:		; Apretado, jugador en juego y ficha libre
	ld a,(0e013h)		;4b05
	and a			;4b08
	ret z			;4b09   ; suelto: nada
	ld hl,0e300h		;4b0a   ; el jugador
	ld a,(hl)			;4b0d
	and a			;4b0e   ; el jugador no esta
	ret z			;4b0f
	ld de,0e400h		;4b10   ; su primer disparo
	ld a,(de)			;4b13   ; su estado
	and a			;4b14
	jr z,dispara_ya		;4b15   ; libre
	ld a,(0e099h)		;4b17   ; con mejora, puede llevar un segundo
	and a			;4b1a
	ret z			;4b1b   ; solo hay uno sin mejora
	ld de,0e420h		;4b1c   ; la segunda ficha
	ld a,(de)			;4b1f
	and a			;4b20   ; los dos en el aire
	ret nz			;4b21
dispara_ya:		; 12 cuadros hasta repetir, y fuego
	ld a,00ch		;4b22
	ld (0e090h),a		;4b24
	ld a,001h		;4b27   ; 0xE01D: acaba de disparar
	ld (0e01dh),a		;4b29
	jp nace_disparo		;4b2c   ; fuego
disparan_enemigos:		; Cada enemigo mira cada 32 cuadros si esta en la fila o la columna del jugador o de la base; si lo esta, dispara o no al azar
	ld a,(0e016h)		;4b2f
	and 01fh		;4b32   ; los cuadros, de 0 a 31
	cp 006h		;4b34   ; solo los seis primeros: uno por enemigo
	ret nc			;4b36   ; los otros 26 cuadros, nada
	ld hl,04c4fh		;4b37   ; a quien le toca
	ld b,000h		;4b3a
	ld c,a			;4b3c
	add hl,bc			;4b3d   ; su desplazamiento
	ld c,(hl)			;4b3e
	ld hl,0e340h		;4b3f   ; las fichas de los enemigos
	add hl,bc			;4b42
	ld a,(hl)			;4b43   ; su estado
	and a			;4b44   ; no esta
	ret z			;4b45
	call alineado		;4b46   ; cero: alineado con uno de los dos
	ret nz			;4b49   ; con ninguno
	call azar		;4b4a   ; azar
	ld b,a			;4b4d
	ld a,c			;4b4e   ; C = 0: con el jugador
	and a			;4b4f
	ld a,(0e109h)		;4b50   ; 0xE109: la punteria
	jr nz,disparan_clase		;4b53   ; con la base: la punteria tal cual
	add a,040h		;4b55   ; con el jugador, 64 mas
	jr nc,disparan_clase		;4b57   ; no se pasa
	ld a,0ffh		;4b59   ; 255 como mucho
disparan_clase:		; La clase 3 tiene su punteria: 224 de 256
	ld c,a			;4b5b
	inc hl			;4b5c
	ld a,(hl)			;4b5d
	cp 003h		;4b5e   ; el ultimo de la ronda
	jr nz,disparan_azar		;4b60   ; no es de la clase 3
	ld c,0e0h		;4b62   ; 0xE0
disparan_azar:		; Al azar
	dec hl			;4b64
	ld a,c			;4b65
	cp b			;4b66   ; no
	ret c			;4b67   ; esta vez no
	call ficha_disparo		;4b68   ; una ficha de disparo libre
	ret c			;4b6b   ; las ocho en uso
	jr $+118		;4b6c   ; sale hacia donde mira, este donde este el blanco

; ----------------------------------------------------------------------
; DATOS codigo_muerto_1: `and a` / `ret nz` tras un salto sin condicion: no
;   llega nadie
;   0x4b6e..0x4b70  (2 bytes)
DATA_codigo_muerto_1:
	defb 0a7h,0c0h	; 4b6e

; ======================================================================
; CODIGO 0x4b70..0x4c2e  (190 bytes)
; ======================================================================


dispara_por_turno:		; Cada 0xE10C cuadros dispara un enemigo, por turno, aunque no apunte a nadie
	ld hl,0e10bh		;4b70   ; 0xE10B cuenta hasta 0xE10C
	call cuenta_hasta		;4b73   ; un cuadro mas
	ld a,(0e10dh)		;4b76   ; 0xE10D: ha llegado
	and a			;4b79
	ret z			;4b7a   ; aun no
	ld hl,0e01eh		;4b7b   ; 0xE01E: el turno
	ld a,(hl)			;4b7e
	and 007h		;4b7f
	cp 006h		;4b81   ; solo hay seis enemigos: el 6 y el 7 no son nadie
	jr c,turno_ficha		;4b83   ; un turno bueno
	inc (hl)			;4b85   ; en el cuadro que viene, el siguiente
	ret			;4b86
turno_ficha:		; La ficha del turno: 0xE340 + 0x20 * turno
	ld hl,0e320h		;4b87
	inc a			;4b8a
	ld b,a			;4b8b
	ld de,00020h		;4b8c
turno_avanza:		; 32 bytes por ficha
	add hl,de			;4b8f
	djnz turno_avanza		;4b90
	ld a,(0e01eh)		;4b92   ; el turno siguiente
	inc a			;4b95
	ld (0e01eh),a		;4b96   ; 0xE01E
	ld a,(hl)			;4b99
	and a			;4b9a   ; no esta: en el cuadro que viene, el siguiente
	ret z			;4b9b   ; no esta
	inc l			;4b9c
	ld a,(hl)			;4b9d
	dec l			;4b9e
	cp 003h		;4b9f   ; la clase 3 dispara siempre
	jr z,turno_dispara		;4ba1   ; clase 3
	call alineado		;4ba3   ; los demas, solo si no estan alineados con nadie: de eso se ocupa 0x4B2F
	ret z			;4ba6   ; ya se encarga 0x4B2F
turno_dispara:		; Si queda ficha de disparo, fuego y a contar otra vez
	call ficha_disparo		;4ba7
	ret c			;4baa   ; no queda ficha
	call nace_disparo		;4bab   ; fuego
	xor a			;4bae
	ld (0e10dh),a		;4baf   ; la cuenta, desde cero
	ret			;4bb2
alineado:		; Cero si el tanque HL esta en la fila o la columna del jugador (C = 0) o de la base (C = 1)
	ld de,0e303h		;4bb3   ; la fila del jugador
	call alineado_con		;4bb6   ; contra el jugador
	ld c,000h		;4bb9
	ret z			;4bbb   ; alineado con el
	inc c			;4bbc
	ld de,0e323h		;4bbd   ; la de la base
alineado_con:		; Cero si la fila o la columna de DE es la de HL
	push hl			;4bc0
	inc l			;4bc1
	inc l			;4bc2
	inc l			;4bc3
	ld a,(de)			;4bc4
	sub (hl)			;4bc5   ; la fila
	jr z,alineado_fin		;4bc6   ; la misma fila
	inc l			;4bc8
	inc e			;4bc9
	ld a,(de)			;4bca
	sub (hl)			;4bcb   ; la columna
alineado_fin:		; Con las banderas de la ultima resta
	pop hl			;4bcc
	ret			;4bcd
ficha_disparo:		; Una ficha libre entre las ocho de 0xE440, en DE; acarreo si no hay
	push hl			;4bce
	ld b,008h		;4bcf   ; ocho disparos de enemigos a la vez
	ld de,00020h		;4bd1
	ld hl,0e440h		;4bd4   ; los de los enemigos
ficha_disparo_una:		; Una ficha
	ld a,(hl)			;4bd7
	and a			;4bd8
	jr z,ficha_disparo_hay		;4bd9   ; libre
	add hl,de			;4bdb
	djnz ficha_disparo_una		;4bdc
	scf			;4bde   ; ninguna
ficha_disparo_hay:		; DE = la ficha
	ex de,hl			;4bdf
	pop hl			;4be0
	ret			;4be1
nace_disparo:		; El disparo DE sale del tanque HL: su clase, rumbo y sitio, en la boca del canon
	ld a,(hl)			;4be2
	and a			;4be3
	ret z			;4be4
	inc hl			;4be5
	ld a,(hl)			;4be6
	dec hl			;4be7
	and a			;4be8   ; 0: es el jugador
	jr nz,nace_copia		;4be9   ; un enemigo: sin sonido
	ld a,001h		;4beb   ; el ruido del disparo...
	ld (0e910h),a		;4bed
	ld (0ea06h),a		;4bf0   ; ...y su sonido (0xEA06)
nace_copia:		; Activo, clase, rumbo, fila y columna
	ld bc,00005h		;4bf3   ; cinco bytes
	ldir		;4bf6
	ex de,hl			;4bf8
	dec l			;4bf9
	ld b,002h		;4bfa   ; fila y columna, de medias casillas a puntos
nace_puntos:		; Por 4
	ld a,(hl)			;4bfc
	add a,a			;4bfd   ; por 4
	add a,a			;4bfe
	ld (hl),a			;4bff
	dec l			;4c00
	djnz nace_puntos		;4c01
	ld a,(hl)			;4c03   ; el rumbo
	ld bc,04c47h		;4c04   ; la boca del canon
	call suma_bc		;4c07   ; dos bytes por rumbo
	ld a,(bc)			;4c0a
	inc l			;4c0b
	add a,(hl)			;4c0c   ; la Y
	ld (hl),a			;4c0d   ; en puntos
	ld d,a			;4c0e
	inc l			;4c0f
	inc bc			;4c10
	ld a,(bc)			;4c11
	add a,(hl)			;4c12   ; la X
	ld (hl),a			;4c13   ; en puntos
	ld e,a			;4c14
	push de			;4c15
	call casilla_de_puntos		;4c16   ; su casilla en el mapa
	inc l			;4c19
	ld (hl),e			;4c1a   ; a la ficha, +5
	inc l			;4c1b
	ld (hl),d			;4c1c   ; y +6
	pop de			;4c1d
	inc l			;4c1e
	ld c,02ch		;4c1f   ; el sprite 0x2C
	ld a,(0e09ah)		;4c21   ; el color
	ld b,a			;4c24
	ld (hl),c			;4c25
	inc l			;4c26
	ld (hl),b			;4c27
	inc l			;4c28
	ld (hl),000h		;4c29   ; la edad del disparo, a cero: con ella se cuentan los puntos
	jp pon_sprite		;4c2b   ; a la lista de sprites

; ----------------------------------------------------------------------
; DATOS entradas_orden: Las dos entradas de los enemigos (0x21 izquierda, 0x34
;   derecha) en los dos ordenes en que se prueban
;   0x4c2e..0x4c32  (4 bytes)
DATA_entradas_orden:
	defb 021h,034h,034h,021h	; 4c2e

; ----------------------------------------------------------------------
; DATOS plantillas_enemigo: Un enemigo recien salido por la izquierda y por la
;   derecha: activo, clase, rumbo 6 (abajo), fila, columna, casilla y nada que
;   borrar
;   0x4c32..0x4c42  (16 bytes)
DATA_plantillas_enemigo:
	defb 001h,001h,006h,002h,004h,022h,0ech,000h	; 4c32  ....."..
	defb 001h,001h,006h,002h,02ah,035h,0ech,000h	; 4c3a  ....*5..

; ----------------------------------------------------------------------
; DATOS casillas_entrada: Las cuatro casillas que tienen que estar libres para
;   que salga; acaba en 0
;   0x4c42..0x4c47  (5 bytes)
DATA_casillas_entrada:
	defb 001h,002h,021h,022h,000h	; 4c42

; ----------------------------------------------------------------------
; DATOS salida_disparo: Donde nace el disparo respecto al tanque, (y, x) en
;   puntos, por rumbo
;   0x4c47..0x4c4f  (8 bytes)
DATA_salida_disparo:
	defb 000h,008h	; 4c47
	defb 0f8h,0ffh	; 4c49
	defb 001h,0f8h	; 4c4b
	defb 008h,000h	; 4c4d

; ----------------------------------------------------------------------
; DATOS turno_disparo: El enemigo que mira si dispara en cada cuadro
;   (desplazamiento desde 0xE340)
;   0x4c4f..0x4c55  (6 bytes)
DATA_turno_disparo:
	defb 0a0h,080h,060h,040h,020h,000h	; 4c4f

; ----------------------------------------------------------------------
; DATOS dibujo_abajo: El primer caracter del tanque que mira abajo, por clase
;   0x4c55..0x4c59  (4 bytes)
DATA_dibujo_abajo:
	defb 0e4h,06ch,094h,0bch	; 4c55

; ======================================================================
; CODIGO 0x4c59..0x4ed2  (633 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SE MUEVEN LOS TANQUES =====
; ----------------------------------------------------------------------
mueve_tanque:		; Mueve un paso, media casilla, el tanque al que le toca en este cuadro
	ld a,(0e012h)		;4c59
	bit 0,a		;4c5c   ; las diagonales no cuentan
	jr nz,mueve_turno		;4c5e   ; una diagonal: el de antes sigue valiendo
	ld (0e062h),a		;4c60   ; 0xE062: el ultimo rumbo recto pedido
mueve_turno:		; A quien le toca
	call turno		;4c63
	ld a,(hl)			;4c66
	cp 001h		;4c67   ; no esta
	ret nz			;4c69   ; nadie
	ld a,002h		;4c6a   ; 0xE092: las medias vueltas que se le dejan dar al doblar una esquina
	ld (0e092h),a		;4c6c   ; dos
mueve_decide:		; Por donde se puede ir; el jugador obedece al mando y los enemigos piensan
	call mira_alrededor		;4c6f
	ld (0e040h),a		;4c72   ; 0xE040: un 1 por cada rumbo cerrado
	inc l			;4c75
	ld a,(hl)			;4c76   ; 0: el jugador
	and a			;4c77
	jp nz,piensa_enemigo		;4c78   ; un enemigo
	ld a,(0e012h)		;4c7b
	cp 008h		;4c7e   ; sin direccion: quieto
	ret z			;4c80   ; quieto
	bit 0,a		;4c81   ; una diagonal...
	jr z,mueve_motor		;4c83   ; no es diagonal
	ld a,(0e062h)		;4c85
	ld (0e012h),a		;4c88   ; ...vale por el ultimo rumbo recto
	cp 008h		;4c8b   ; no hubo ninguno
	ret z			;4c8d   ; quieto
mueve_motor:		; Suena el motor
	ld c,a			;4c8e
	ld a,001h		;4c8f
	ld (0ea08h),a		;4c91   ; 0xEA08
	ld a,c			;4c94
mueve_jugador:		; Abierto por ahi: anda
	call mira_rumbo		;4c95   ; su bit
	jp nc,anda		;4c98   ; sin acarreo, abierto
	ld c,a			;4c9b   ; cerrado: puede que este doblando una esquina
	ld a,(0e302h)		;4c9c
	cp c			;4c9f   ; ya iba hacia ahi: es una pared
	jr z,mueve_gira		;4ca0   ; pared
	xor 004h		;4ca2   ; o media vuelta
	cp c			;4ca4
	jr z,mueve_gira		;4ca5   ; pared
	ld a,(0e302h)		;4ca7
	add a,a			;4caa   ; a que casillas mirar: el rumbo que lleva por 2...
	bit 2,c		;4cab   ; ...y dos mas si pide izquierda o abajo
	jr z,esquina_casillas		;4cad   ; arriba o abajo
	inc a			;4caf
	inc a			;4cb0
esquina_casillas:		; Las dos casillas del lado al que quiere ir
	ld bc,04eebh		;4cb1
	ld de,0e04eh		;4cb4   ; las ocho vecinas que leyo 0x4E1F
	push de			;4cb7
	call suma_bc		;4cb8   ; su sitio en la tabla
	ld a,(bc)			;4cbb
	call suma_de		;4cbc   ; la primera
	ld a,(de)			;4cbf   ; lo que hay
	and a			;4cc0
	pop de			;4cc1
	jr z,esquina_atras		;4cc2   ; libre
	inc bc			;4cc4
	ld a,(bc)			;4cc5
	call suma_de		;4cc6   ; la segunda
	ld a,(de)			;4cc9   ; lo que hay
	and a			;4cca
	jr nz,mueve_gira		;4ccb   ; las dos cerradas: es una pared
	ld a,(0e302h)		;4ccd   ; solo la segunda esta libre: el hueco queda delante, sigue recto
	jr mueve_jugador		;4cd0   ; sigue como iba
esquina_atras:		; La primera libre: si la segunda esta cerrada, se ha pasado el hueco por medio paso
	inc bc			;4cd2
	ld a,(bc)			;4cd3
	call suma_de		;4cd4   ; la otra
	ld a,(de)			;4cd7
	and a			;4cd8
	jr z,mueve_gira		;4cd9   ; las dos libres
	ld a,(0e303h)		;4cdb   ; a medio camino en vertical
	rrca			;4cde
	jr c,esquina_vuelve		;4cdf   ; si: atras
	ld a,(0e304h)		;4ce1   ; o en horizontal
	rrca			;4ce4
	jr nc,mueve_gira		;4ce5   ; no esta a medias: nada
esquina_vuelve:		; Media vuelta y a decidir otra vez, sin repetirlo mas de una vez por turno
	ld hl,0e092h		;4ce7
	dec (hl)			;4cea   ; una menos
	jr z,mueve_gira		;4ceb   ; ya no puede
	ld a,(0e302h)		;4ced
	xor 004h		;4cf0   ; el rumbo contrario
	ld (0e302h),a		;4cf2   ; a la ficha
	ld hl,0e300h		;4cf5
	jp mueve_decide		;4cf8   ; otra vez
mueve_gira:		; No puede andar: gira hacia donde pide
	ld a,(0e012h)		;4cfb   ; lo que pide el mando
	ld hl,0e303h		;4cfe   ; la fila
	bit 0,(hl)		;4d01   ; entre dos filas: acaba el paso
	jp nz,anda_atras		;4d03   ; a medias
	inc l			;4d06
	bit 0,(hl)		;4d07   ; entre dos columnas: lo mismo
	jp nz,anda_atras_2		;4d09   ; a medias
	dec l			;4d0c
	dec l			;4d0d
	ld (hl),a			;4d0e   ; solo cambia el rumbo
	ret			;4d0f
piensa_enemigo:		; El enemigo elige rumbo: perseguir o ir al azar
	ld de,0e300h		;4d10
	ld a,(de)			;4d13   ; el jugador esta...
	cp 001h		;4d14
	jr nz,piensa_ganas		;4d16   ; no esta
	ld a,(0e303h)		;4d18
	cp 002h		;4d1b   ; ...y en la fila de arriba, donde salen los enemigos
	jr nz,piensa_ganas		;4d1d   ; no esta arriba
	call azar		;4d1f   ; azar
	cp 020h		;4d22   ; una de cada ocho veces...
	jr nc,piensa_ganas		;4d24   ; las otras siete
	ld a,063h		;4d26   ; ...abajo, derecha, izquierda, arriba, en ese orden
	ld (0e042h),a		;4d28   ; el orden, a 0xE042
	ld c,001h		;4d2b   ; el rumbo 1 (arriba), para lo ultimo
	jp piensa_prueba		;4d2d
piensa_ganas:		; 0xE10E de 256: persigue; si no, al azar
	call azar		;4d30   ; azar
	ld b,a			;4d33
	ld a,(0e10eh)		;4d34
	cp b			;4d37
	jp c,piensa_azar		;4d38   ; al azar
	ld a,(0e01ch)		;4d3b   ; los que han salido
	cp 010h		;4d3e   ; desde el 16, todos a por la base
	jr nc,piensa_base		;4d40   ; a por la base
	bit 5,l		;4d42   ; las fichas pares (0xE340, 0xE380 y 0xE3C0), a por el jugador
	jr nz,piensa_base		;4d44   ; las impares, a por la base
	ld a,(0e303h)		;4d46   ; el jugador arriba del todo...
	cp 002h		;4d49
	jr z,piensa_base		;4d4b   ; ...no se le persigue
	ld de,0e304h		;4d4d   ; el jugador, la columna
	jr piensa_sector		;4d50
piensa_base:		; La base
	ld de,0e324h		;4d52   ; la columna de la base
piensa_sector:		; Hacia donde cae: la diferencia de filas y de columnas
	ld a,(de)			;4d55
	dec e			;4d56
	ld c,a			;4d57   ; su columna
	ld a,(de)			;4d58   ; su fila
	inc l			;4d59
	inc l			;4d5a
	sub (hl)			;4d5b   ; B = cuanto mas abajo esta
	ld b,a			;4d5c
	ld a,c			;4d5d
	inc l			;4d5e
	sub (hl)			;4d5f   ; A = cuanto mas a la derecha
	call sector		;4d60   ; el orden de rumbos de ese sector, a 0xE042
	dec l			;4d63
	dec l			;4d64
	ld a,(hl)			;4d65   ; el rumbo que lleva
	rrca			;4d66
	xor 002h		;4d67   ; el contrario: para lo ultimo
	ld c,a			;4d69
	dec l			;4d6a
piensa_prueba:		; Los rumbos de 0xE042, por orden
	ex de,hl			;4d6b
	ld hl,0e042h		;4d6c   ; 0xE042
L_4D6F:
	ld b,004h		;4d6f   ; cuatro
piensa_uno:		; Los dos bits bajos
	ld a,(hl)			;4d71
	and 003h		;4d72   ; dos bits
	cp c			;4d74   ; el apartado se deja para el final
	jr z,piensa_siguiente		;4d75   ; este, no
	add a,a			;4d77   ; de 0-3 a 0-6
	push bc			;4d78
	call mira_rumbo		;4d79
	pop bc			;4d7c
	jp nc,anda_ficha		;4d7d   ; abierto: por ahi
piensa_siguiente:		; Los dos bits siguientes
	ld hl,0e042h		;4d80
	rrc (hl)		;4d83   ; dos bits fuera
	rrc (hl)		;4d85
	djnz piensa_uno		;4d87   ; cuatro veces
	ld a,c			;4d89   ; ninguno
	cp 008h		;4d8a   ; al azar no habia nada apartado: encerrado
	ret z			;4d8c   ; sin apartado
	add a,a			;4d8d
	call mira_rumbo		;4d8e   ; el apartado
	jp nc,anda_ficha		;4d91   ; por ahi
	ret			;4d94   ; tampoco: quieto
piensa_azar:		; 0xE106 de 256: sigue recto si puede; si no, un orden al azar
	call azar		;4d95   ; azar
	ld b,a			;4d98
	ld a,(0e106h)		;4d99   ; seguir recto
	cp b			;4d9c
	jr c,piensa_orden		;4d9d   ; no sigue
	inc l			;4d9f
	ld a,(hl)			;4da0   ; el rumbo que lleva
	dec l			;4da1
	call mira_rumbo		;4da2   ; su bit
	jp nc,anda		;4da5   ; abierto: recto
piensa_orden:		; Uno de los ocho ordenes, al azar
	call azar		;4da8
	and 007h		;4dab
	ex de,hl			;4dad
	ld hl,04efbh		;4dae   ; la tabla de ordenes
	call suma_hl		;4db1
	ld c,008h		;4db4   ; 8: ningun rumbo se deja para el final
	jr L_4D6F		;4db6
mira_rumbo:		; Acarreo si el rumbo A (0, 2, 4, 6) esta cerrado en 0xE040
	ld c,a			;4db8
	rrca			;4db9
	inc a			;4dba   ; de 1 a 4 giros
	ld b,a			;4dbb
	ld a,(0e040h)		;4dbc   ; 0xE040
mira_rumbo_bit:		; El bit de ese rumbo, al acarreo
	rrca			;4dbf   ; uno mas
	djnz mira_rumbo_bit		;4dc0
	ld a,c			;4dc2
	ret			;4dc3
anda_ficha:		; HL = la ficha
	ex de,hl			;4dc4
	jr anda		;4dc5
anda_atras_2:		; HL venia de la columna
	dec l			;4dc7
anda_atras:		; HL, a la ficha otra vez
	dec l			;4dc8
	dec l			;4dc9
anda:		; Un paso hacia A: 0xE041 es el rumbo con que se mueve; si esta entre dos casillas, acaba el paso que tenia
	inc l			;4dca
	ld c,a			;4dcb
	cp (hl)			;4dcc   ; el mismo
	jr z,anda_giro		;4dcd   ; el mismo rumbo
	add a,(hl)			;4dcf   ; la suma de dos contrarios es multiplo de 4
	and 003h		;4dd0
	ld a,c			;4dd2
	jr nz,anda_giro		;4dd3   ; de lado
	ld (0e041h),a		;4dd5   ; media vuelta: vale el nuevo
	jr anda_rumbo		;4dd8
anda_giro:		; Un giro de lado: primero, el que llevaba
	ld a,(hl)			;4dda
	ld (0e041h),a		;4ddb   ; 0xE041
anda_rumbo:		; El rumbo nuevo, a la ficha
	ld (hl),c			;4dde
	inc l			;4ddf
	bit 0,(hl)		;4de0   ; entre dos filas
	jr nz,anda_medio_fila		;4de2   ; a medias
	inc l			;4de4
	bit 0,(hl)		;4de5   ; entre dos columnas
	jr nz,anda_medio		;4de7   ; a medias
	ld a,c			;4de9   ; en su casilla: vale el nuevo
anda_paso:		; Media casilla en el rumbo A
	ld bc,04ed2h		;4dea
	call suma_bc		;4ded   ; dos bytes por rumbo
	ld a,(bc)			;4df0   ; la columna
	add a,(hl)			;4df1   ; media casilla
	ld e,a			;4df2
	ld (hl),a			;4df3
	inc bc			;4df4
	dec l			;4df5
	ld a,(bc)			;4df6   ; la fila
	add a,(hl)			;4df7   ; media casilla
	ld d,a			;4df8
	ld (hl),a			;4df9
	push hl			;4dfa
	call casilla_de_medias		;4dfb   ; la casilla
	pop hl			;4dfe
	inc l			;4dff
	inc l			;4e00
	ld (hl),e			;4e01   ; a la ficha, +5 y +6
	inc l			;4e02   ; el byte alto
	ld (hl),d			;4e03
	ret			;4e04
anda_medio_fila:		; Entre dos filas
	inc l			;4e05
anda_medio:		; A medias: este paso lo acaba, y al pintar habra que borrar las dos casillas que deja
	push hl			;4e06
	ld de,04edah		;4e07   ; que casillas quedan atras
	ld a,(0e041h)		;4e0a   ; el rumbo del paso
	call suma_de		;4e0d
	inc l			;4e10
	inc l			;4e11
	inc l			;4e12
	ld a,(de)			;4e13
	ld (hl),a			;4e14   ; a la ficha, +7 y +8
	inc l			;4e15
	inc de			;4e16
	ld a,(de)			;4e17   ; el segundo paso
	ld (hl),a			;4e18
	ld a,(0e041h)		;4e19   ; en el rumbo que llevaba
	pop hl			;4e1c
	jr anda_paso		;4e1d   ; a andar
mira_alrededor:		; Que rumbos estan cerrados: bit 0 derecha, 1 arriba, 2 izquierda, 3 abajo; las ocho vecinas, a 0xE04E
	push hl			;4e1f
	ld c,000h		;4e20
	inc l			;4e22
	inc l			;4e23
	ld a,(hl)			;4e24   ; el rumbo
	inc l			;4e25
	bit 0,(hl)		;4e26   ; entre dos filas
	jr z,alrededor_columna		;4e28   ; en su fila
	cp 006h		;4e2a   ; bajando...
	jr nz,alrededor_columna		;4e2c   ; no baja
	ld c,020h		;4e2e   ; ...se mira una fila mas abajo
alrededor_columna:		; Y lo mismo con las columnas
	inc l			;4e30
	bit 0,(hl)		;4e31
	jr z,alrededor_lee		;4e33   ; en su columna
	and a			;4e35   ; 0 es la derecha
	jr nz,alrededor_lee		;4e36   ; hacia la derecha...
	ld c,001h		;4e38   ; ...una columna mas
alrededor_lee:		; Las ocho casillas
	inc l			;4e3a
	ld e,(hl)			;4e3b
	inc l			;4e3c
	ld d,(hl)			;4e3d
	ld a,c			;4e3e   ; lo que se corre
	call suma_de		;4e3f   ; la casilla del tanque
	ex de,hl			;4e42
	ld de,0ffc0h		;4e43   ; dos filas mas arriba
	add hl,de			;4e46
	ld de,04ee2h		;4e47   ; la lista de vecinas
	call lee_casillas		;4e4a   ; a 0xE04E
	ld bc,00400h		;4e4d   ; cuatro parejas
	ld hl,0e04eh		;4e50
alrededor_pareja:		; Con que una no sea 0, cerrado
	ld a,(hl)			;4e53
	inc l			;4e54   ; la pareja
	ld e,(hl)			;4e55
	or e			;4e56
	jr z,alrededor_bit		;4e57   ; las dos libres
	scf			;4e59   ; cerrado
alrededor_bit:		; Un bit por pareja: el primero acaba en el 3
	rl c		;4e5a
	inc l			;4e5c
	djnz alrededor_pareja		;4e5d
	ld a,c			;4e5f
	pop hl			;4e60
	push hl			;4e61
	inc l			;4e62
	inc l			;4e63
	inc l			;4e64
	bit 0,(hl)		;4e65   ; entre dos filas
	jr nz,alrededor_vertical		;4e67   ; a medias
	inc l			;4e69
	bit 0,(hl)		;4e6a   ; entre dos columnas
	jr nz,alrededor_horizontal		;4e6c   ; a medias
	pop hl			;4e6e
	ret			;4e6f
alrededor_vertical:		; Entre dos filas: ni a izquierda ni a derecha
	ld a,005h		;4e70   ; bits 0 y 2
	pop hl			;4e72
	ret			;4e73
alrededor_horizontal:		; Entre dos columnas: ni arriba ni abajo
	ld a,00ah		;4e74   ; bits 1 y 3
	pop hl			;4e76
	ret			;4e77
sector:		; El sector del objetivo (A columnas, B filas de diferencia) y su orden de rumbos, a 0xE042
	ld e,000h		;4e78
	add a,a			;4e7a   ; el signo, al acarreo
	jr nc,sector_columnas		;4e7b   ; positivo
	neg		;4e7d   ; el valor absoluto
sector_columnas:		; C = lo que falta en columnas
	ld c,a			;4e7f
	rl e		;4e80   ; bit 2: a la izquierda
	ld a,b			;4e82   ; lo mismo con las filas
	add a,a			;4e83
	jr nc,sector_filas		;4e84   ; positivo
	neg		;4e86   ; el valor absoluto
sector_filas:		; A = lo que falta en filas
	rl e		;4e88   ; bit 1: arriba
	cp c			;4e8a   ; cual es mayor
	rl e		;4e8b   ; bit 0: faltan mas columnas que filas
	ld a,e			;4e8d
	and 007h		;4e8e
	ld de,04efbh		;4e90
	call suma_de		;4e93   ; ocho sectores, ocho ordenes
	ld a,(de)			;4e96
	ld (0e042h),a		;4e97   ; 0xE042
	ret			;4e9a
lee_casillas:		; Copia a 0xE04E las casillas de HL + cada desplazamiento de DE, hasta un 0
	ld bc,0e04eh		;4e9b   ; la lista de 0xE04E
lee_casilla:		; Una
	ld a,(de)			;4e9e
	and a			;4e9f
	ret z			;4ea0   ; se acabo
	push hl			;4ea1
	call suma_hl		;4ea2   ; la casilla
	ld a,(hl)			;4ea5   ; lo que hay
	ld (bc),a			;4ea6
	inc bc			;4ea7
	inc de			;4ea8
	pop hl			;4ea9
	jr lee_casilla		;4eaa
casilla_de_puntos:		; DE = la casilla de 0xEC00 del punto (D, E) de la pantalla
	srl d		;4eac   ; de puntos a medias casillas
	srl d		;4eae
	srl e		;4eb0   ; lo mismo con la X
	srl e		;4eb2
casilla_de_medias:		; DE = la casilla de 0xEC00 de la fila D y la columna E, en medias casillas
	srl d		;4eb4   ; la fila
	srl e		;4eb6   ; la columna
	srl d		;4eb8   ; la fila por 32: sus tres bits bajos a los tres altos de E
	jr nc,casilla_bit_1		;4eba
	set 5,e		;4ebc   ; bit 0
casilla_bit_1:		; El bit 1 de la fila
	srl d		;4ebe
	jr nc,casilla_bit_2		;4ec0
	set 6,e		;4ec2   ; a E
casilla_bit_2:		; El bit 2; lo que queda en D ya es la fila / 8
	srl d		;4ec4
	jr nc,casilla_mapa		;4ec6
	set 7,e		;4ec8   ; a E
casilla_mapa:		; Mas el principio del mapa
	push hl			;4eca
	ld hl,0ec00h		;4ecb   ; 0xEC00
	add hl,de			;4ece
	ex de,hl			;4ecf
	pop hl			;4ed0
	ret			;4ed1

; ----------------------------------------------------------------------
; DATOS pasos: Un paso de tanque por rumbo: (columna, fila)
;   0x4ed2..0x4eda  (8 bytes)
DATA_pasos:
	defb 001h,000h	; 4ed2
	defb 000h,0ffh	; 4ed4
	defb 0ffh,000h	; 4ed6
	defb 000h,001h	; 4ed8

; ----------------------------------------------------------------------
; DATOS rastro: Las dos casillas que hay que borrar al acabar un paso, por
;   rumbo
;   0x4eda..0x4ee2  (8 bytes)
DATA_rastro:
	defb 03fh,020h	; 4eda
	defb 080h,001h	; 4edc
	defb 042h,020h	; 4ede
	defb 020h,001h	; 4ee0

; ----------------------------------------------------------------------
; DATOS vecinas: Las ocho casillas de alrededor de un tanque, de dos en dos:
;   abajo, izquierda, arriba, derecha; acaba en 0
;   0x4ee2..0x4eeb  (9 bytes)
DATA_vecinas:
	defb 080h,081h,03fh,05fh,020h,021h,042h,062h,000h	; 4ee2  ..?_ !Bb.

; ----------------------------------------------------------------------
; DATOS esquinas: Para el jugador que dobla una esquina: que dos vecinas
;   mirar, por rumbo que lleva y rumbo que pide (0x4CA7)
;   0x4eeb..0x4efb  (16 bytes)
DATA_esquinas:
	defb 004h,005h,000h,001h	; 4eeb
	defb 007h,006h,003h,002h	; 4eef
	defb 005h,004h,001h,000h	; 4ef3
	defb 006h,007h,002h,003h	; 4ef7

; ----------------------------------------------------------------------
; DATOS ordenes_rumbo: Ocho ordenes en que probar los cuatro rumbos, dos bits
;   cada uno, empezando por los bajos; por el sector en que cae el objetivo
;   (0x4E78)
;   0x4efb..0x4f03  (8 bytes)
DATA_ordenes_rumbo:
	defb 063h,09ch,0b1h,0e4h,01bh,04eh,039h,0c6h	; 4efb  c....N9.

; ======================================================================
; CODIGO 0x4f03..0x5013  (272 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== SE PINTAN TANQUES Y DISPAROS =====
; ----------------------------------------------------------------------
pinta_todo:		; Pinta el tanque que se acaba de mover y mueve los disparos; nada con el GAME OVER a la vista
	ld a,(0e096h)		;4f03   ; 0xE096: el GAME OVER
	and a			;4f06
	ret nz			;4f07   ; nada
	call pinta_tanque		;4f08   ; el tanque
	ld a,(0e01ah)		;4f0b   ; parado
	and a			;4f0e
	ret nz			;4f0f   ; solo el tanque
	ld a,(0ea00h)		;4f10   ; la musica de la salida
	and a			;4f13
	ret nz			;4f14   ; solo el tanque
	jp mueve_disparos		;4f15   ; los disparos
pinta_tanque:		; El tanque del turno: 2x2 en su casilla, 2x3 entre dos filas o 3x2 entre dos columnas
	call turno		;4f18
	ld a,(hl)			;4f1b   ; no esta
	cp 001h		;4f1c
	ret nz			;4f1e   ; nadie
	inc l			;4f1f
	ld a,(hl)			;4f20   ; A = la clase
	inc l			;4f21
	ld c,(hl)			;4f22   ; C = el rumbo
	inc l			;4f23
	bit 0,(hl)		;4f24   ; entre dos filas
	jr nz,pinta_medio_fila		;4f26   ; media casilla
	inc l			;4f28
	bit 0,(hl)		;4f29   ; entre dos columnas
	jr nz,pinta_medio_columna		;4f2b   ; media casilla
	ld de,05013h		;4f2d   ; el primer caracter de la clase
	call suma_de		;4f30   ; su clase
	ld a,(de)			;4f33
	sla c		;4f34   ; cuatro caracteres por rumbo
	add a,c			;4f36   ; el dibujo del rumbo
	ld de,0498ch		;4f37   ; 2x2
	call pinta_en_ficha		;4f3a   ; a pantalla
	inc l			;4f3d
	ld e,(hl)			;4f3e   ; la casilla
	inc l			;4f3f
	ld d,(hl)			;4f40
	inc l			;4f41
	ld a,(hl)			;4f42   ; +7: queda rastro del paso anterior
	and a			;4f43
	ret z			;4f44   ; no hay rastro
	ex de,hl			;4f45
	ld bc,00040h		;4f46   ; dos filas mas arriba
	sbc hl,bc		;4f49
	ld c,a			;4f4b
	add hl,bc			;4f4c   ; la casilla
	ld a,b			;4f4d   ; B = 0
	ld (hl),a			;4f4e
	call 0004dh		;4f4f   ; BIOS WRTVRM - Writes data in VRAM | borra la primera
	inc e			;4f52
	ld a,(de)			;4f53
	ld c,a			;4f54   ; +8: de la primera a la segunda
	add hl,bc			;4f55
	ld a,b			;4f56
	ld (hl),a			;4f57
	jp 0004dh		;4f58   ; BIOS WRTVRM - Writes data in VRAM | y la segunda
pinta_medio_fila:		; Entre dos filas: 2 de ancho y 3 de alto
	inc l			;4f5b
	ld de,04996h		;4f5c   ; los pasos
	jr pinta_medio		;4f5f
pinta_medio_columna:		; Entre dos columnas: 3 de ancho y 2 de alto
	ld de,04990h		;4f61   ; los pasos
pinta_medio:		; Los dibujos de las medias casillas
	push de			;4f64
	ld de,05017h		;4f65
	call suma_de		;4f68   ; su clase
	ld a,c			;4f6b   ; seis caracteres por rumbo
	sla c		;4f6c
	add a,c			;4f6e
	ld c,a			;4f6f
	ld a,(de)			;4f70
	add a,c			;4f71   ; el dibujo del rumbo
	pop de			;4f72
pinta_en_ficha:		; El caracter A y los siguientes con la forma DE, en la casilla de la ficha (HL en +4)
	push hl			;4f73
	ld c,a			;4f74
	ld b,001h		;4f75   ; de uno en uno
	inc l			;4f77
	push de			;4f78
	ld e,(hl)			;4f79   ; la casilla
	inc l			;4f7a
	ld d,(hl)			;4f7b
	ex de,hl			;4f7c
	pop de			;4f7d
	call pinta_forma		;4f7e   ; a pantalla
	pop hl			;4f81
	ret			;4f82
borra_ficha:		; Quita de la partida el tanque HL; entre dos casillas, borra las dos que no tapara la explosion
	xor a			;4f83
	ld (hl),a			;4f84   ; ya no esta
	inc l			;4f85
	inc l			;4f86
	inc l			;4f87
	bit 0,(hl)		;4f88   ; entre dos filas
	jr nz,borra_ficha_medio		;4f8a   ; a medias
	inc l			;4f8c
	inc a			;4f8d   ; A = 1: columnas
	bit 0,(hl)		;4f8e   ; entre dos columnas
	ret z			;4f90   ; en su casilla: la explosion lo tapa entero
	dec l			;4f91
borra_ficha_medio:		; DE = su casilla
	inc l			;4f92
	inc l			;4f93
	ld e,(hl)			;4f94
	inc l			;4f95
	ld d,(hl)			;4f96
	ld hl,0504bh		;4f97   ; los pasos a las dos que sobran
	add a,a			;4f9a   ; cuatro pasos por caso
	add a,a			;4f9b
	call suma_hl		;4f9c
	ex de,hl			;4f9f
	ld bc,00000h		;4fa0   ; con ceros
	jp pinta_forma		;4fa3
turno:		; HL = la ficha del tanque de este cuadro; parado, siempre la del jugador
	ld hl,0e300h		;4fa6
	ld a,(0e01ah)		;4fa9   ; parado
	and a			;4fac
	ret nz			;4fad   ; el jugador
	ld a,(0ea00h)		;4fae   ; la musica de la salida
	and a			;4fb1
	ret nz			;4fb2   ; el jugador
	ld a,(0e016h)		;4fb3   ; ocho turnos
	and 007h		;4fb6
	ld de,0501bh		;4fb8   ; el jugador en el 0 y el 4: va el doble de rapido que un enemigo
	call suma_de		;4fbb   ; el turno
	ld a,(de)			;4fbe
	jp suma_hl		;4fbf   ; su ficha
mueve_disparos:		; Los diez disparos: dos del jugador y ocho de los enemigos
	ld b,00ah		;4fc2
	ld hl,0e400h		;4fc4   ; el primero
mueve_disparos_uno:		; Un disparo
	push bc			;4fc7
	push hl			;4fc8
	call mueve_disparo		;4fc9
	pop hl			;4fcc
	pop bc			;4fcd
	ld de,00020h		;4fce   ; 32 bytes por ficha
	add hl,de			;4fd1
	djnz mueve_disparos_uno		;4fd2
	ret			;4fd4
mueve_disparo:		; Avanza el disparo HL
	ld a,(hl)			;4fd5
	and a			;4fd6
	ret z			;4fd7   ; no hay
	inc l			;4fd8
	ld a,(hl)			;4fd9   ; la clase del que lo hizo
	and a			;4fda
	jr nz,disparo_juego		;4fdb   ; de un enemigo
	ld a,(0e099h)		;4fdd   ; del jugador: 0xE099, la mejora
	cp 001h		;4fe0   ; sin mejora, 0: 2 puntos por cuadro
	jr c,disparo_juego		;4fe2   ; ninguna
	ld a,000h		;4fe4   ; con la primera, lo mismo
	jr z,disparo_avanza		;4fe6
	ld a,004h		;4fe8   ; con la segunda, el juego 4: 5 puntos por cuadro
disparo_juego:		; Ocho bytes por juego
	add a,a			;4fea
	add a,a			;4feb
	add a,a			;4fec
disparo_avanza:		; Su velocidad en ese rumbo
	inc l			;4fed
	ld c,(hl)			;4fee
	add a,c			;4fef
	ld bc,05023h		;4ff0   ; dos bytes por rumbo
	call suma_bc		;4ff3
	ld a,(bc)			;4ff6   ; la Y
	inc l			;4ff7
	add a,(hl)			;4ff8
	ld (hl),a			;4ff9   ; a la ficha
	ld d,a			;4ffa
	inc bc			;4ffb
	inc l			;4ffc
	ld a,(bc)			;4ffd   ; la X
	add a,(hl)			;4ffe
	ld (hl),a			;4fff   ; a la ficha
	ld e,a			;5000
	push de			;5001
	call casilla_de_puntos		;5002   ; la casilla
	inc l			;5005
	ld (hl),e			;5006   ; +5
	inc l			;5007
	ld (hl),d			;5008   ; +6
	inc l			;5009
	ld c,(hl)			;500a   ; el sprite y su color
	inc l			;500b
	ld b,(hl)			;500c
	inc l			;500d
	inc (hl)			;500e   ; un cuadro mas en el aire
	pop de			;500f
	jp pon_sprite		;5010   ; a la lista de sprites

; ----------------------------------------------------------------------
; DATOS dibujo_tanque: El primer caracter de cada clase de tanque cuando cae
;   justo en las casillas (jugador 0xD8; enemigos 0x60, 0x88 y 0xB0)
;   0x5013..0x5017  (4 bytes)
DATA_dibujo_tanque:
	defb 0d8h,060h,088h,0b0h	; 5013

; ----------------------------------------------------------------------
; DATOS dibujo_tanque_medio: Lo mismo cuando esta entre dos casillas
;   0x5017..0x501b  (4 bytes)
DATA_dibujo_tanque_medio:
	defb 0e8h,070h,098h,0c0h	; 5017

; ----------------------------------------------------------------------
; DATOS turno_mover: Que tanque se mueve en cada cuadro de ocho: el jugador en
;   dos y cada enemigo en uno
;   0x501b..0x5023  (8 bytes)
DATA_turno_mover:
	defb 000h,040h,060h,080h,000h,0a0h,0c0h,0e0h	; 501b  .@`.....

; ----------------------------------------------------------------------
; DATOS velocidad_disparo: Lo que avanza un disparo por cuadro, (y, x) en
;   puntos, por rumbo: cinco juegos (jugador 2, enemigos 1, 2 y 4, jugador con
;   la segunda mejora 5)
;   0x5023..0x504b  (40 bytes)
DATA_velocidad_disparo:
	defb 000h,002h,0feh,000h,000h,0feh,002h,000h	; 5023  ........
	defb 000h,001h,0ffh,000h,000h,0ffh,001h,000h	; 502b  ........
	defb 000h,002h,0feh,000h,000h,0feh,002h,000h	; 5033  ........
	defb 000h,004h,0fch,000h,000h,0fch,004h,000h	; 503b  ........
	defb 000h,005h,0fbh,000h,000h,0fbh,005h,000h	; 5043  ........

; ----------------------------------------------------------------------
; DATOS borra_medio: Para borrar un tanque que estalla entre dos casillas: las
;   dos que sobran del 2x2 (0x4F97)
;   0x504b..0x5052  (7 bytes)
DATA_borra_medio:
	defb 040h,001h,000h,000h,002h,020h,000h	; 504b

; ======================================================================
; CODIGO 0x5052..0x51a9  (343 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LETRAS, LADRILLOS Y TANQUES A LA VRAM =====
; ----------------------------------------------------------------------
letras_del_titulo:		; Los caracteres del titulo: blanco, cifras y base rota (0-0x13), textos (0x14-0x65) y los ladrillos del logotipo (0x68-0x70)
	ld hl,0534ch		;5052   ; los 20 primeros, tal cual
	ld de,0f000h		;5055   ; a 0xF000
	ld bc,000a0h		;5058
	ldir		;505b   ; copiados
	ld b,052h		;505d   ; 82 letras
	ld hl,051a9h		;505f   ; las letras
	ld de,0f0a0h		;5062   ; desde el caracter 0x14
	call pone_letras		;5065
	ld hl,054ech		;5068   ; los nueve ladrillos
	ld de,0f340h		;506b   ; desde el 0x68
	ld bc,00048h		;506e   ; 72 bytes
	ldir		;5071
	jp letras_a_vram		;5073   ; a la VRAM
letras_de_partida:		; Los caracteres de la partida: iconos, borde, ladrillos y base, el tanque alcanzado y los cuatro tanques en todos sus rumbos
	ld b,02ch		;5076   ; 44 letras
	ld hl,051fbh		;5078   ; las letras
	ld de,0f140h		;507b   ; desde el caracter 0x28
	call pone_letras		;507e
	ld hl,054bch		;5081   ; un cuarto de 8x8 y sus tres giros: caracteres 0x54-0x57
	ld de,0f2a0h		;5084   ; a 0xF2A0
	call cuatro_giros_8		;5087
	ld hl,055a4h		;508a   ; la clase 1: caracteres 0x60-0x87
	ld de,0f300h		;508d   ; a 0xF300
	call monta_tanque		;5090
	ld hl,055a4h		;5093   ; la clase 2, con el mismo dibujo: 0x88-0xAF
	ld de,0f440h		;5096   ; a 0xF440
	call monta_tanque		;5099
	ld hl,055e4h		;509c   ; la clase 3: 0xB0-0xD7
	ld de,0f580h		;509f   ; a 0xF580
	call monta_tanque		;50a2
	ld hl,05624h		;50a5   ; el jugador: 0xD8-0xFF
	ld de,0f6c0h		;50a8   ; a 0xF6C0
	call monta_tanque		;50ab
	ld hl,0f6e0h		;50ae   ; el jugador mirando arriba, aparte: es el icono de la reserva, y no cambia con la mejora
	ld de,0f800h		;50b1   ; a 0xF800
	ld bc,000c0h		;50b4   ; 24 caracteres
	ldir		;50b7
letras_a_vram:		; Los 256 caracteres a la VRAM 0x2000
	ld hl,0f000h		;50b9
	ld de,02000h		;50bc
	ld bc,00800h		;50bf   ; 2048 bytes
	jp 0005ch		;50c2   ; BIOS LDIRVM - Block transfers to VRAM from memory
monta_tanque:		; Del tanque HL, que mira a la derecha (32 bytes), los 40 caracteres DE: 4 por rumbo en su casilla y 6 por rumbo entre dos
	push de			;50c5
	call gira_tanque		;50c6   ; los cuatro rumbos, a 0xE710
	ld hl,0e710h		;50c9   ; de 0xE710
	pop de			;50cc
	ld bc,00080h		;50cd   ; 16 caracteres
	ldir		;50d0
	push de			;50d2   ; ahora, entre dos casillas
	ld a,002h		;50d3   ; las dos mitades, la de arriba y la de abajo
	ld de,0e710h		;50d5   ; la mitad de arriba
	ld bc,0f8c0h		;50d8   ; el resultado, en 0xF8C0
monta_fila:		; Una mitad corrida cuatro puntos: tres caracteres
	ld hl,0534ch		;50db   ; un caracter en blanco
	push af			;50de
	push de			;50df
	call corre_4		;50e0   ; blanco y el izquierdo
	pop hl			;50e3
	call corre_4		;50e4   ; el izquierdo y el derecho
	ld de,0534ch		;50e7
	call corre_4		;50ea   ; el derecho y blanco
	ld de,0e720h		;50ed   ; la mitad de abajo
	pop af			;50f0
	dec a			;50f1   ; dos veces
	jr nz,monta_fila		;50f2
	pop de			;50f4
	push de			;50f5
	ld hl,0f8c0h		;50f6   ; los seis caracteres mirando a la derecha
	call gira_medio		;50f9   ; y sus otros tres rumbos
	ld hl,0e710h		;50fc   ; el resultado
	ld bc,000c0h		;50ff   ; 24 caracteres
	pop de			;5102
	ldir		;5103
	ret			;5105
corre_4:		; Un caracter con la mitad derecha de HL y la izquierda de DE: lo que se ve al correr cuatro puntos
	ld a,008h		;5106   ; ocho filas
corre_4_fila:		; Una fila
	ex af,af'			;5108
	push bc			;5109
	ld a,(de)			;510a   ; el que entra
	ld c,(hl)			;510b   ; el que sale
	ld b,004h		;510c   ; cuatro bits
corre_4_bit:		; Un bit de DE entra en C por la derecha
	rla			;510e
	rl c		;510f   ; por la derecha
	djnz corre_4_bit		;5111
	ld a,c			;5113
	pop bc			;5114
	ld (bc),a			;5115   ; el resultado
	inc de			;5116
	inc bc			;5117   ; la fila siguiente
	inc hl			;5118
	ex af,af'			;5119
	dec a			;511a
	jr nz,corre_4_fila		;511b
	ret			;511d
pone_letras:		; B letras de la lista HL, una detras de otra, en DE
	push bc			;511e   ; la cuenta y la lista, a salvo
	push hl			;511f
	call pone_letra		;5120   ; una letra
	pop hl			;5123
	pop bc			;5124
	inc hl			;5125   ; la siguiente
	djnz pone_letras		;5126   ; hasta acabar
	ret			;5128
pone_letra:		; La letra (HL), ocho bytes; con 0 deja ocho bytes como estan
	ld a,(hl)			;5129
	and a			;512a
	jr z,salta_letra		;512b   ; un hueco
	ld l,a			;512d   ; por 8
	ld h,000h		;512e
	add hl,hl			;5130
	add hl,hl			;5131
	add hl,hl			;5132
	ld bc,05344h		;5133   ; la letra 0 estaria en 0x5344
	add hl,bc			;5136   ; su dibujo
	ld bc,00008h		;5137   ; ocho bytes
	ldir		;513a
	ret			;513c
salta_letra:		; Ocho bytes mas alla
	ld bc,00008h		;513d   ; ocho bytes
	ex de,hl			;5140
	add hl,bc			;5141
	ex de,hl			;5142
	ret			;5143
gira_tanque:		; Un dibujo de 16x16 a 0xE710 y sus tres giros detras
	ld bc,05227h		;5144   ; los giros de 16x16
gira_con:		; Lo mismo con los giros de BC
	push bc			;5147
	ld bc,00020h		;5148   ; 32 bytes
	jr gira_copia		;514b
gira_medio:		; Lo mismo con el dibujo de 24x16
	ld bc,05237h		;514d   ; los giros de 24x16
	push bc			;5150
	ld bc,00030h		;5151   ; 48 bytes
gira_copia:		; El dibujo a 0xE710, y a girar
	ld de,0e710h		;5154
	push de			;5157
	ldir		;5158   ; el primer rumbo, tal cual
	pop de			;515a
	pop bc			;515b
gira_cuarto:		; Un caracter del dibujo: DE el que se gira y HL donde va
	push de			;515c
L_515D:
	ld l,e			;515d   ; HL = el original
	ld h,d			;515e
gira_destino:		; El siguiente destino de la lista
	ld a,(bc)			;515f
	cp 0ffh		;5160   ; 0xFF: este caracter ya tiene sus tres giros
	jr z,gira_siguiente		;5162   ; otro caracter
	cp 0feh		;5164   ; 0xFE: acabado
	jr z,gira_fin		;5166   ; acabado
	cp 0f8h		;5168   ; 0xF8 es -8
	jr nz,gira_suma		;516a   ; hacia delante
	push bc			;516c
	ld b,000h		;516d
	ld c,008h		;516f
	and a			;5171   ; un caracter antes
	sbc hl,bc		;5172   ; HL - 8
	pop bc			;5174
	jr gira_hace		;5175
gira_suma:		; Lo que hay que avanzar
	add a,l			;5177
	jr nc,L_517B		;5178
	inc h			;517a
L_517B:
	ld l,a			;517b
gira_hace:		; Gira el caracter y lo da por original para el giro siguiente
	call gira_90		;517c   ; a girar
	inc bc			;517f
	ld e,l			;5180
	ld d,h			;5181
	jr L_515D		;5182
gira_siguiente:		; El caracter siguiente del dibujo
	pop de			;5184
	ld a,008h		;5185   ; ocho bytes mas alla
	add a,e			;5187
	jr nc,L_518B		;5188
	inc d			;518a
L_518B:
	ld e,a			;518b
	inc bc			;518c
	jr gira_cuarto		;518d   ; otra vez los tres giros
gira_fin:		; Fin
	pop de			;518f
	ret			;5190
gira_90:		; El caracter DE girado 90 grados en HL: la fila n pasa a ser la columna n
	push hl			;5191
	push de			;5192
	push bc			;5193
	ld c,008h		;5194   ; ocho filas
gira_90_fila:		; Una fila
	ld b,008h		;5196
	ld a,(de)			;5198
	push hl			;5199   ; el principio del girado
gira_90_bit:		; Cada bit, del 0 al 7, entra por la derecha de una fila
	rra			;519a   ; un bit
	rl (hl)		;519b   ; a la fila
	inc hl			;519d   ; la fila siguiente
	djnz gira_90_bit		;519e   ; ocho bits
	pop hl			;51a0
	inc de			;51a1   ; otra fila del original
	dec c			;51a2
	jr nz,gira_90_fila		;51a3   ; ocho filas
	pop bc			;51a5
	pop de			;51a6
	pop hl			;51a7
	ret			;51a8

; ----------------------------------------------------------------------
; DATOS letras_titulo: Los 82 caracteres 0x14-0x65 del titulo: cada byte es
;   una letra de la lista de 0x5344 (0 deja el hueco)
;   0x51a9..0x51fb  (82 bytes)
DATA_letras_titulo:
	defb 001h,015h,016h,017h,018h,001h,00dh,019h,018h,00ch,001h,03eh,01ah,01bh,01ch,01dh	; 51a9  ...........>....
	defb 01eh,00dh,00ch,018h,01fh,001h,003h,00bh,00ah,002h,001h,003h,00bh,00ah,006h,001h	; 51b9  ................
	defb 00fh,016h,017h,01eh,00dh,020h,021h,010h,03fh,016h,020h,020h,001h,00ch,01bh,015h	; 51c9  ..... !.?.  ....
	defb 01ah,021h,01dh,001h,00ch,018h,01dh,018h,00ch,019h,018h,010h,025h,026h,027h,028h	; 51d9  .!..........%&'(
	defb 029h,02ah,02bh,02ch,022h,00eh,01dh,01ah,001h,01dh,022h,016h,01eh,018h,001h,023h	; 51e9  )*+,"....."....#
	defb 018h,024h	; 51f9

; ----------------------------------------------------------------------
; DATOS letras_partida: Los 44 caracteres 0x28-0x53 de la partida, con la
;   misma lista: iconos, borde, ladrillos y base
;   0x51fb..0x5227  (44 bytes)
DATA_letras_partida:
	defb 02dh,02dh,02dh,02dh,000h,000h,000h,000h,001h,000h,000h,000h,000h,000h,000h,000h	; 51fb  ----............
	defb 035h,036h,037h,038h,039h,03ah,03bh,03ch,03dh,000h,000h,000h,000h,000h,000h,000h	; 520b  56789:;<=.......
	defb 000h,000h,000h,000h,031h,032h,033h,034h,031h,032h,033h,034h	; 521b  ....12341234

; ----------------------------------------------------------------------
; DATOS giros_tanque: Como sacar los otros tres rumbos girando el tanque que
;   mira a la derecha: destinos de cada cuarto para 0x515F; 0xFF pasa al
;   cuarto siguiente y 0xFE acaba
;   0x5227..0x5237  (16 bytes)
DATA_giros_tanque:
	defb 030h,028h,010h,0ffh,018h,030h,028h,0ffh,028h,010h,018h,0ffh,010h,018h,030h,0feh	; 5227  0(...0(.(.....0.

; ----------------------------------------------------------------------
; DATOS giros_medio: Lo mismo para el tanque entre dos casillas (seis
;   caracteres)
;   0x5237..0x524f  (24 bytes)
DATA_giros_medio:
	defb 050h,038h,010h,0ffh,038h,040h,028h,0ffh,020h,048h,040h,0ffh,040h,018h,020h,0ffh	; 5237  P8..8@(. H@.@. .
	defb 028h,020h,038h,0ffh,010h,028h,050h,0feh	; 5247  ( 8..(P.

; ======================================================================
; CODIGO 0x524f..0x52bc  (109 bytes)
; ======================================================================


sprites:		; Los sprites a la VRAM 0x1800: chispas de la pared, estallidos, disparo y puntos
	ld hl,054b4h		;524f   ; la chispa 1: sprite 0
	ld de,0f000h		;5252   ; a 0xF000
	call cuatro_giros_8		;5255
	ld hl,054bch		;5258   ; la chispa 2: sprite 4
	ld de,0f020h		;525b   ; a 0xF020
	call cuatro_giros_8		;525e
	ld hl,054c4h		;5261   ; la chispa 3: sprite 8
	ld de,0f040h		;5264   ; a 0xF040
	call cuatro_giros_8		;5267
	ld hl,052bch		;526a   ; el estallido 1: sprites 0x0C-0x18
	ld de,0f060h		;526d   ; a 0xF060
	call cuatro_giros_32		;5270
	ld hl,052dch		;5273   ; el estallido 2: sprites 0x1C-0x28
	ld de,0f0e0h		;5276   ; a 0xF0E0
	call cuatro_giros_32		;5279
	ld hl,052fch		;527c   ; el disparo: sprite 0x2C
	ld de,0f160h		;527f
	ld bc,00020h		;5282
	ldir		;5285   ; tal cual
	ld b,01ch		;5287   ; los siete letreros de puntos: 0x30-0x48
	ld hl,05330h		;5289
	ld de,0f180h		;528c   ; a 0xF180
	call pone_letras		;528f
	ld hl,0f000h		;5292
	ld de,01800h		;5295   ; a la VRAM 0x1800
	ld bc,00260h		;5298   ; 76 cuartos
	jp 0005ch		;529b   ; BIOS LDIRVM - Block transfers to VRAM from memory
cuatro_giros_8:		; El dibujo de 8x8 de HL y sus tres giros, en DE: un sprite de 16x16 con simetria de giro
	ld bc,0532ch		;529e
	xor a			;52a1
cuatro_giros:		; Gira y copia a DE los 32 bytes que hay en 0xE710 + A
	push af			;52a2
	push de			;52a3
	call gira_con		;52a4   ; el dibujo y sus giros en 0xE710
	pop de			;52a7
	pop af			;52a8
	ld hl,0e710h		;52a9   ; lo que toca copiar
	ld bc,00020h		;52ac
	call suma_bc		;52af
	ldir		;52b2   ; a su sitio
	ret			;52b4
cuatro_giros_32:		; Un cuarto del estallido: el dibujo HL de 16x16 y sus tres giros
	ld bc,0531ch		;52b5
	ld a,060h		;52b8   ; A = 0x60: el ultimo bloque de 32 de los cuatro
	jr cuatro_giros		;52ba

; ----------------------------------------------------------------------
; DATOS grafico_estallido_1: El primer estallido del tanque: un cuarto de
;   16x16 (0x526A); los otros tres se sacan girandolo
;   0x52bc..0x52dc  (32 bytes)
DATA_grafico_estallido_1:
	defb 030h,030h,012h,009h,004h,018h,003h,007h,003h,007h,08dh,06dh,02dh,066h,02fh,00dh	; 52bc  00.........m-f/.
	defb 000h,000h,020h,047h,01fh,03eh,05fh,01ch,0ffh,0fbh,09fh,0cah,0ech,0f5h,0f3h,0c7h	; 52cc  .. G.>_.........

; ----------------------------------------------------------------------
; DATOS grafico_estallido_2: El segundo estallido, tambien un cuarto (0x5273)
;   0x52dc..0x52fc  (32 bytes)
DATA_grafico_estallido_2:
	defb 080h,0c4h,062h,030h,019h,013h,003h,00fh,00fh,006h,019h,03fh,03dh,01bh,01bh,05dh	; 52dc  ..b0.......?=..]
	defb 000h,000h,00fh,01eh,044h,0ffh,0ffh,0ffh,07fh,0fdh,0bch,08dh,0a7h,0dah,0c3h,007h	; 52ec  ....D...........

; ----------------------------------------------------------------------
; DATOS grafico_disparo: El sprite del disparo, el 0x2C: un cuadrado de 3x3
;   puntos
;   0x52fc..0x531c  (32 bytes)
DATA_grafico_disparo:
	defb 000h,000h,000h,000h,000h,000h,001h,001h,001h,000h,000h,000h,000h,000h,000h,000h	; 52fc  ................
	defb 000h,000h,000h,000h,000h,000h,0c0h,0c0h,0c0h,000h,000h,000h,000h,000h,000h,000h	; 530c  ................

; ----------------------------------------------------------------------
; DATOS giros_sprite_32: Los giros del cuarto de estallido (0x52B5)
;   0x531c..0x532c  (16 bytes)
DATA_giros_sprite_32:
	defb 028h,030h,018h,0ffh,030h,018h,010h,0ffh,010h,028h,030h,0ffh,018h,010h,028h,0feh	; 531c  (0..0....(0...(.

; ----------------------------------------------------------------------
; DATOS giros_sprite_8: Los giros de los sprites de un cuarto de 8x8 (0x529E)
;   0x532c..0x5330  (4 bytes)
DATA_giros_sprite_8:
	defb 008h,010h,0f8h,0feh	; 532c

; ----------------------------------------------------------------------
; DATOS letras_puntos: Los sprites 0x30-0x48, los puntos de cada tanque (30,
;   60, 150, 300, 800, 1600 y 5000), hechos con las cifras pequenas 0x5544
;   0x5330..0x534c  (28 bytes)
DATA_letras_puntos:
	defb 040h,001h,041h,001h	; 5330
	defb 042h,001h,041h,001h	; 5334
	defb 043h,001h,044h,001h	; 5338
	defb 045h,001h,046h,001h	; 533c
	defb 047h,001h,046h,001h	; 5340
	defb 048h,001h,049h,001h	; 5344
	defb 04ah,001h,04bh,001h	; 5348

; ----------------------------------------------------------------------
; DATOS juego_letras: Los patrones de 8 bytes del juego: el numero n esta en
;   0x5344 + 8 * n. Blanco, cifras, letras, la base rota, el logotipo de
;   namcot, el icono de tanque, tres sprites (0x54B4-0x54CB), los nueve
;   ladrillos (0x54EC) y dos signos
;   0x534c..0x5544  (504 bytes)
DATA_juego_letras:
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 534c  ........
	defb 000h,038h,04ch,0c6h,0c6h,0c6h,064h,038h	; 5354  .8L...d8
	defb 000h,018h,038h,018h,018h,018h,018h,07eh	; 535c  ..8....~
	defb 000h,07ch,0c6h,00eh,03ch,078h,0e0h,0feh	; 5364  .|..<x..
	defb 000h,07eh,00ch,018h,03ch,006h,0c6h,07ch	; 536c  .~..<..|
	defb 000h,01ch,03ch,06ch,0cch,0feh,00ch,00ch	; 5374  ..<l....
	defb 000h,0fch,0c0h,0fch,006h,006h,0c6h,07ch	; 537c  .......|
	defb 000h,038h,060h,0c0h,0fch,0c2h,0c2h,07ch	; 5384  .8`....|
	defb 000h,0feh,0c6h,00ch,018h,030h,030h,030h	; 538c  .....000
	defb 000h,078h,0c4h,0e4h,078h,09eh,086h,07ch	; 5394  .x..x..|
	defb 000h,07ch,0c6h,0c6h,07eh,006h,00ch,078h	; 539c  .|..~..x
	defb 000h,0fch,0c6h,0c6h,0ceh,0f8h,0dch,0ceh	; 53a4  ........
	defb 000h,07ch,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 53ac  .|.....|
	defb 000h,0c6h,0c6h,0c6h,0c6h,0c6h,0c6h,07ch	; 53b4  .......|
	defb 000h,0c6h,0e6h,0f6h,0feh,0deh,0ceh,0c6h	; 53bc  ........
	defb 000h,0f8h,0cch,0c6h,0c6h,0c6h,0cch,0f8h	; 53c4  ........
	defb 000h,000h,004h,00dh,00bh,01fh,03fh,02fh	; 53cc  ......?/
	defb 000h,000h,000h,000h,080h,0c0h,0f8h,0fch	; 53d4  ........
	defb 06fh,04fh,05fh,047h,041h,040h,040h,040h	; 53dc  oO_GA@@@
	defb 0fch,0f6h,096h,004h,004h,000h,000h,000h	; 53e4  ........
	defb 000h,03eh,060h,0c0h,0ceh,0c6h,066h,03eh	; 53ec  .>`...f>
	defb 000h,038h,06ch,0c6h,0c6h,0feh,0c6h,0c6h	; 53f4  .8l.....
	defb 000h,0c6h,0eeh,0feh,0feh,0d6h,0c6h,0c6h	; 53fc  ........
	defb 000h,07eh,060h,060h,07ch,060h,060h,07eh	; 5404  .~``|``~
	defb 000h,0c6h,0c6h,0c6h,0eeh,07ch,038h,010h	; 540c  .....|8.
	defb 000h,0c6h,0c6h,0c6h,0feh,0c6h,0c6h,0c6h	; 5414  ........
	defb 000h,07eh,018h,018h,018h,018h,018h,07eh	; 541c  .~.....~
	defb 000h,000h,000h,000h,07ch,000h,000h,000h	; 5424  ....|...
	defb 000h,078h,0cch,0c0h,07ch,006h,0c6h,07ch	; 542c  .x..|..|
	defb 000h,03ch,066h,0c0h,0c0h,0c0h,066h,03ch	; 5434  .<f...f<
	defb 03ch,042h,099h,0a5h,0a1h,099h,042h,03ch	; 543c  <B....B<
	defb 000h,060h,060h,060h,060h,060h,060h,07eh	; 5444  .``````~
	defb 000h,07eh,018h,018h,018h,018h,018h,018h	; 544c  .~......
	defb 000h,0fch,0c6h,0c6h,0c6h,0fch,0c0h,0c0h	; 5454  ........
	defb 000h,0c6h,0cch,0d8h,0f0h,0f8h,0dch,0ceh	; 545c  ........
	defb 000h,066h,066h,066h,03ch,018h,018h,018h	; 5464  .fff<...
	defb 07fh,07fh,061h,061h,061h,061h,061h,061h	; 546c  ..aaaaaa
	defb 00fh,08fh,080h,08fh,09fh,098h,09fh,08fh	; 5474  ........
	defb 0e3h,0f3h,073h,0f3h,0f3h,073h,0f3h,0f3h	; 547c  ..s..s..
	defb 0feh,0ffh,033h,033h,033h,033h,033h,033h	; 5484  ..333333
	defb 01fh,03fh,030h,030h,030h,030h,03fh,01fh	; 548c  .?0000?.
	defb 0c7h,0cfh,00ch,00ch,00ch,00ch,0cfh,0c7h	; 5494  ........
	defb 0f1h,0f9h,018h,018h,018h,018h,0f8h,0f0h	; 549c  ........
	defb 0ffh,0ffh,038h,038h,038h,038h,038h,038h	; 54a4  ..888888
	defb 000h,038h,010h,010h,0e6h,0feh,0feh,0c6h	; 54ac  .8......
	defb 000h,000h,002h,022h,03bh,01fh,009h,01eh	; 54b4  ...";...
	defb 040h,070h,03bh,01fh,01dh,00bh,00eh,07ch	; 54bc  @p;....|
	defb 08eh,064h,079h,03fh,097h,09dh,038h,075h	; 54c4  .dy?..8u
	defb 000h,0c0h,063h,0f1h,071h,0fdh,02fh,077h	; 54cc  ..c.q./w
	defb 000h,003h,086h,04fh,08eh,0bfh,0f4h,0eeh	; 54d4  ...O....
	defb 03dh,03fh,01dh,001h,003h,00fh,00dh,000h	; 54dc  =?......
	defb 0bch,0fch,0b8h,080h,0c0h,0f0h,0b0h,000h	; 54e4  ........
	defb 000h,0fdh,0fdh,0fdh,000h,0dfh,0dfh,0dfh	; 54ec  ........
	defb 000h,0fdh,0fdh,0fdh,000h,000h,000h,000h	; 54f4  ........
	defb 000h,000h,000h,000h,000h,0dfh,0dfh,0dfh	; 54fc  ........
	defb 000h,00dh,00dh,00dh,000h,00fh,00fh,00fh	; 5504  ........
	defb 000h,0f0h,0f0h,0f0h,000h,0d0h,0d0h,0d0h	; 550c  ........
	defb 000h,0f0h,0f0h,0f0h,000h,000h,000h,000h	; 5514  ........
	defb 000h,00dh,00dh,00dh,000h,000h,000h,000h	; 551c  ........
	defb 000h,000h,000h,000h,000h,0d0h,0d0h,0d0h	; 5524  ........
	defb 000h,000h,000h,000h,000h,00fh,00fh,00fh	; 552c  ........
	defb 000h,000h,0feh,0feh,000h,000h,0feh,0feh	; 5534  ........
	defb 000h,000h,000h,000h,000h,000h,030h,030h	; 553c  ......00

; ----------------------------------------------------------------------
; DATOS cifras_pequenas: Las cifras de los puntos (letras 0x40-0x4B): solo las
;   usa 0x5330
;   0x5544..0x55a4  (96 bytes)
DATA_cifras_pequenas:
	defb 03eh,004h,008h,004h,002h,022h,01ch,000h	; 5544  >...."..
	defb 070h,088h,088h,088h,088h,088h,070h,000h	; 554c  p.....p.
	defb 00ch,010h,020h,03ch,022h,022h,01ch,000h	; 5554  .. <""..
	defb 027h,064h,027h,020h,020h,024h,073h,000h	; 555c  'd'  $s.
	defb 0cch,012h,092h,052h,052h,052h,08ch,000h	; 5564  ...RRR..
	defb 0f9h,012h,032h,012h,00ah,08ah,071h,000h	; 556c  ..2...q.
	defb 08ch,052h,052h,052h,052h,052h,08ch,000h	; 5574  .RRRRR..
	defb 071h,08ah,08ah,072h,08ah,08ah,071h,000h	; 557c  q..r..q.
	defb 09ch,0a1h,0a1h,0bdh,0a5h,0a5h,098h,000h	; 5584  ........
	defb 0c6h,029h,029h,029h,029h,029h,0c6h,000h	; 558c  .)))))..
	defb 0e0h,08eh,08ah,0eah,02ah,02ah,0aah,0eeh	; 5594  ....**..
	defb 000h,0eeh,0aah,0aah,0aah,0aah,0aah,0eeh	; 559c  ........

; ----------------------------------------------------------------------
; DATOS tanque_enemigo: El tanque de las clases 1 y 2, 16x16, mirando a la
;   derecha
;   0x55a4..0x55c4  (32 bytes)
DATA_tanque_enemigo:
	defb 000h,07fh,07fh,07fh,007h,00ch,018h,030h	; 55a4  .......0
	defb 000h,0e0h,0e0h,0e0h,080h,0c0h,04ch,07ch	; 55ac  ......L|
	defb 018h,00ch,007h,07fh,07fh,07fh,000h,000h	; 55b4  ........
	defb 04ch,0c0h,080h,0e0h,0e0h,0e0h,000h,000h	; 55bc  L.......

; ----------------------------------------------------------------------
; DATOS tanque_mejora_1: El tanque del jugador con la primera mejora
;   0x55c4..0x55e4  (32 bytes)
DATA_tanque_mejora_1:
	defb 000h,0ffh,0ffh,0e7h,03fh,023h,060h,041h	; 55c4  ....?#`A
	defb 000h,0c0h,0c0h,0c0h,000h,080h,0c3h,0ffh	; 55cc  ........
	defb 041h,060h,023h,03fh,0e7h,0ffh,0ffh,000h	; 55d4  A`#?....
	defb 0ffh,0c3h,080h,000h,0c0h,0c0h,0c0h,000h	; 55dc  ........

; ----------------------------------------------------------------------
; DATOS tanque_clase_3: El tanque de la clase 3, el ultimo de la ronda
;   0x55e4..0x5604  (32 bytes)
DATA_tanque_clase_3:
	defb 000h,0ffh,0ffh,0ffh,03fh,019h,010h,010h	; 55e4  ....?...
	defb 000h,0e0h,0e0h,0e0h,080h,0c0h,0e6h,07eh	; 55ec  .......~
	defb 010h,019h,03fh,0ffh,0ffh,0ffh,000h,000h	; 55f4  ..?.....
	defb 0e6h,0c0h,080h,0e0h,0e0h,0e0h,000h,000h	; 55fc  ........

; ----------------------------------------------------------------------
; DATOS tanque_mejora_2: El tanque del jugador con la segunda mejora
;   0x5604..0x5624  (32 bytes)
DATA_tanque_mejora_2:
	defb 000h,06dh,07fh,07fh,008h,03fh,060h,04eh	; 5604  .m...?`N
	defb 000h,0b8h,0f8h,0f8h,040h,0e0h,050h,01fh	; 560c  ....@.P.
	defb 04eh,060h,03fh,008h,07fh,07fh,06dh,000h	; 5614  N`?...m.
	defb 01fh,050h,0e0h,040h,0f8h,0f8h,0b8h,000h	; 561c  .P.@....

; ----------------------------------------------------------------------
; DATOS tanque_jugador: El tanque del jugador
;   0x5624..0x5644  (32 bytes)
DATA_tanque_jugador:
	defb 000h,07fh,07fh,07fh,01eh,03fh,03fh,03fh	; 5624  .....???
	defb 000h,080h,080h,080h,000h,000h,08ch,0fch	; 562c  ........
	defb 03fh,03fh,01eh,07fh,07fh,07fh,000h,000h	; 5634  ??......
	defb 08ch,000h,000h,080h,080h,080h,000h,000h	; 563c  ........

; ======================================================================
; CODIGO 0x5644..0x56c5  (129 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== MANDOS, AZAR Y UTILIDADES =====
; ----------------------------------------------------------------------
lee_mandos:		; Los dos mandos y el teclado: 0xE012 el rumbo (8 ninguno), 0xE013 el disparo y 0xE010 las pulsaciones de STOP
	ld a,00fh		;5644   ; R15 = 0x8F: el mando 1
	ld e,08fh		;5646
	call 00093h		;5648   ; BIOS WRTPSG - Writes data to PSG-register | el mando 1
	ld a,00eh		;564b   ; R14, el mando
	call 00096h		;564d   ; BIOS RDPSG - Reads value from PSG-register | R14
	ld hl,0e200h		;5650   ; 0xE200
	ld (hl),a			;5653
	ld a,00fh		;5654   ; R15 = 0xCF: el mando 2
	ld e,0cfh		;5656
	call 00093h		;5658   ; BIOS WRTPSG - Writes data to PSG-register | el mando 2
	ld a,00eh		;565b
	call 00096h		;565d   ; BIOS RDPSG - Reads value from PSG-register | R14
	and (hl)			;5660   ; los dos a la vez: 0 es apretado
	ld (hl),a			;5661   ; los dos juntos
	ld a,005h		;5662   ; la fila 5: Z y X
	call 00141h		;5664   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	ld (0e201h),a		;5667   ; 0xE201
	ld a,008h		;566a   ; la fila 8: cursores y espacio
	call 00141h		;566c   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	ld (0e202h),a		;566f   ; 0xE202
	rlca			;5672   ; los cursores vienen en otro orden que los mandos: el de la derecha, a C...
	rl c		;5673
	rlca			;5675   ; ...se saltan los de en medio...
	rlca			;5676
	rlca			;5677
	rl c		;5678   ; ...y el de la izquierda, a C
	rrca			;567a
	and 003h		;567b   ; arriba y abajo, bits 0 y 1
	sla c		;567d   ; a su sitio
	sla c		;567f   ; a su sitio
	add a,c			;5681   ; y los otros dos, bits 2 y 3
	and (hl)			;5682   ; con los mandos
	and 00fh		;5683   ; cuatro bits
	ld hl,056c5h		;5685   ; a rumbo
	call suma_hl		;5688   ; la tabla
	ld a,(hl)			;568b
	ld (0e012h),a		;568c   ; 0xE012
	ld a,(0e201h)		;568f   ; Z, el bit 7, al 0
	rlca			;5692
	ld hl,0e202h		;5693   ; la fila 8
	and (hl)			;5696   ; y espacio, el bit 0
	or 0feh		;5697   ; solo ese bit
	ld c,a			;5699
	ld a,(0e201h)		;569a   ; la fila 5
	or 0dfh		;569d   ; X, el bit 5
	ld hl,0e200h		;569f   ; los mandos
	and (hl)			;56a2   ; con los botones de los mandos, bits 4 y 5
	rrca			;56a3   ; a los bits 0 y 1
	rrca			;56a4
	rrca			;56a5
	rrca			;56a6
	and c			;56a7   ; todo junto
	cpl			;56a8   ; 1 es apretado
	and 003h		;56a9   ; dos botones
	ld (0e013h),a		;56ab   ; 0xE013
	ld a,007h		;56ae   ; la fila 7
	call 00141h		;56b0   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	add a,a			;56b3   ; STOP, el bit 4, al acarreo
	add a,a			;56b4
	add a,a			;56b5
	add a,a			;56b6
	ld hl,0e00fh		;56b7   ; 0xE00F: su historia, el mas nuevo en el bit 0
	ld a,(hl)			;56ba
	rla			;56bb
	ld (hl),a			;56bc   ; guardada
	and 003h		;56bd
	cp 002h		;56bf   ; suelto y ahora apretado
	ret nz			;56c1   ; no acaba de apretarlo
	inc l			;56c2
	inc (hl)			;56c3   ; 0xE010: una pulsacion mas
	ret			;56c4

; ----------------------------------------------------------------------
; DATOS rumbos_mando: El rumbo de cada combinacion de las cuatro direcciones:
;   0 derecha, 2 arriba, 4 izquierda, 6 abajo, impares las diagonales y 8 nada
;   0x56c5..0x56d5  (16 bytes)
DATA_rumbos_mando:
	defb 008h,006h,002h,008h,000h,007h,001h,000h,004h,005h,003h,004h,008h,006h,002h,008h	; 56c5  ................

; ======================================================================
; CODIGO 0x56d5..0x574e  (121 bytes)
; ======================================================================


azar:		; Un numero al azar en A: L = 5L + 1, H = 2H mas un bit que sale de sus bits altos, y la suma
	push hl			;56d5
	ld hl,(0e014h)		;56d6   ; 0xE014, la semilla
	ld a,l			;56d9   ; L por 5 mas 1
	add a,a			;56da
	add a,a			;56db
	add a,l			;56dc
	inc a			;56dd
	ld l,a			;56de
	ld a,h			;56df   ; H por 2; se mira el bit que salio y el 5
	add a,a			;56e0
	bit 5,a		;56e1
	jr c,azar_salio_1		;56e3   ; salio un 1
	jr z,azar_suma		;56e5   ; bit 5 a 0: suma
	jr azar_guarda		;56e7
azar_salio_1:		; Salio un 1: suma si el bit 5 no es 0
	jr z,azar_guarda		;56e9
azar_suma:		; El bit nuevo
	inc a			;56eb
azar_guarda:		; La semilla nueva
	ld h,a			;56ec
	ld (0e014h),hl		;56ed   ; 0xE014
	add a,l			;56f0   ; el numero
	pop hl			;56f1
	ret			;56f2
pon_sprite:		; Un sprite en la lista: D la Y, E la X, C el dibujo y B el color; si no quedan de los 32, nada
	ld a,(0e048h)		;56f3   ; los que quedan
	and a			;56f6
	ret z			;56f7   ; no caben mas
	push hl			;56f8
	ld hl,(0e049h)		;56f9   ; donde va
	ld a,d			;56fc
	dec a			;56fd   ; el VDP pinta una linea mas abajo
	ld (hl),a			;56fe   ; la Y
	inc l			;56ff
	ld (hl),e			;5700   ; la X
	inc l			;5701
	ld (hl),c			;5702   ; el dibujo
	inc l			;5703
	ld (hl),b			;5704   ; el color
	ld a,(0e016h)		;5705   ; en un cuadro se llena de 0 a 31 y en el otro de 31 a 0: si en una linea sobran, no faltan siempre los mismos
	rrca			;5708   ; par o impar
	inc hl			;5709
	jr c,pon_sprite_fin		;570a   ; al derecho
	push bc			;570c
	ld bc,0fff8h		;570d   ; cuatro atras de donde empezo este
	add hl,bc			;5710
	pop bc			;5711
pon_sprite_fin:		; El sitio del siguiente y uno menos
	ld (0e049h),hl		;5712
	ld hl,0e048h		;5715   ; uno menos
	dec (hl)			;5718
	pop hl			;5719
	ret			;571a
suma_hl:		; HL = HL + A
	add a,l			;571b
	jr nc,suma_hl_l		;571c
	inc h			;571e
suma_hl_l:		; L
	ld l,a			;571f
	ret			;5720
suma_de:		; DE = DE + A
	add a,e			;5721
	jr nc,suma_de_e		;5722
	inc d			;5724
suma_de_e:		; E
	ld e,a			;5725
	ret			;5726
suma_bc:		; BC = BC + A
	add a,c			;5727
	jr nc,suma_bc_c		;5728
	inc b			;572a
suma_bc_c:		; C
	ld c,a			;572b
	ret			;572c

; ----------------------------------------------------------------------
; ===== PUNTOS, RECORD Y VIDAS =====
; ----------------------------------------------------------------------
suma_puntos:		; Suma a los puntos el premio A de 0x574E
	add a,a			;572d   ; dos bytes por premio
	ld hl,0574eh		;572e
	call suma_hl		;5731
	ld a,001h		;5734   ; 0xE00A: hay que pintarlos
	ld (0e00ah),a		;5736   ; 0xE00A
	ld de,0e008h		;5739   ; los puntos en BCD, 0xE005-0xE008, el ultimo el de las unidades
	and a			;573c
	call suma_dos		;573d   ; los dos bytes del premio
	ld hl,0574eh		;5740   ; y dos mas con lo que hay al principio de la tabla, que es 0: el acarreo
suma_dos:		; Dos bytes BCD
	ld b,002h		;5743
suma_byte:		; Un byte
	ld a,(de)			;5745
	adc a,(hl)			;5746   ; con el acarreo de antes
	daa			;5747   ; en decimal
	ld (de),a			;5748   ; al marcador
	dec e			;5749
	inc hl			;574a
	djnz suma_byte		;574b
	ret			;574d

; ----------------------------------------------------------------------
; DATOS puntos: Lo que vale cada premio, dos bytes BCD (primero decenas y
;   unidades): 0, 30, 60, 150, 300, 800, 1600 y 5000
;   0x574e..0x575e  (16 bytes)
DATA_puntos:
	defb 000h,000h	; 574e
	defb 030h,000h	; 5750
	defb 060h,000h	; 5752
	defb 050h,001h	; 5754
	defb 000h,003h	; 5756
	defb 000h,008h	; 5758
	defb 000h,016h	; 575a
	defb 000h,050h	; 575c

; ======================================================================
; CODIGO 0x575e..0x58a0  (322 bytes)
; ======================================================================


pinta_puntos:		; Si han cambiado: record, vida extra y los dos marcadores al panel
	ld a,(0e00ah)		;575e   ; 0xE00A
	dec a			;5761
	ret nz			;5762   ; no han cambiado
	ld (0e00ah),a		;5763   ; ya esta
	call mira_record		;5766   ; el record
	call mira_vida_extra		;5769   ; la vida extra
	ld de,0e001h		;576c
	ld a,(de)			;576f   ; siete digitos: el primero no se ve
	and 00fh		;5770   ; fuera el digito de los diez millones
	ld (de),a			;5772
	ld hl,0ec77h		;5773   ; fila 3, columna 23: el record
	call pinta_bcd_4		;5776
	ld hl,0ecd7h		;5779   ; fila 6, columna 23: los puntos
	ld de,0e005h		;577c   ; los puntos
	ld a,(de)			;577f
	and 00fh		;5780   ; lo mismo
	ld (de),a			;5782
pinta_bcd_4:		; Cuatro bytes, con hasta seis ceros delante en blanco
	ld bc,00406h		;5783
pinta_bcd:		; B bytes BCD de DE en la casilla HL; C, los ceros de delante que se quitan
	ld a,(de)			;5786
	rrca			;5787   ; el digito alto
	rrca			;5788
	rrca			;5789
	rrca			;578a
	and 00fh		;578b
	inc a			;578d   ; el caracter del 0 es el 1
	call pinta_digito		;578e   ; a pantalla
	ld a,(de)			;5791
	inc de			;5792
	and 00fh		;5793   ; el bajo
	inc a			;5795
	call pinta_digito		;5796   ; a pantalla
	djnz pinta_bcd		;5799
	ret			;579b
pinta_digito:		; Un digito; los ceros de delante, en blanco
	cp 001h		;579c   ; es un 0
	jr nz,pinta_cifra		;579e   ; no es un 0
	dec c			;57a0   ; uno menos que quitar
	jp m,pinta_cifra		;57a1   ; ya no se quitan mas
	ld a,l			;57a4
	and 01fh		;57a5   ; en la columna 23 esta el borde: ese no se toca
	cp 017h		;57a7   ; la columna 23
	jr z,pinta_digito_fin		;57a9
	xor a			;57ab
	ld (hl),a			;57ac   ; en blanco
	call 0004dh		;57ad   ; BIOS WRTVRM - Writes data in VRAM | en RAM y en la VRAM
pinta_digito_fin:		; La casilla siguiente
	inc hl			;57b0
	ret			;57b1
pinta_cifra:		; Desde la primera cifra ya no se quitan ceros
	ld c,000h		;57b2
	ld (hl),a			;57b4
	call 0004dh		;57b5   ; BIOS WRTVRM - Writes data in VRAM | en RAM y en la VRAM
	inc hl			;57b8
	ret			;57b9
mira_record:		; Si los puntos pasan del record, el record son los puntos
	ld de,0e005h		;57ba   ; los puntos
	ld hl,0e001h		;57bd   ; el record
	ld b,004h		;57c0   ; cuatro bytes, del mas alto al mas bajo
record_byte:		; Un byte
	ld a,(de)			;57c2
	cp (hl)			;57c3   ; byte contra byte
	ret c			;57c4   ; menos: se queda
	jr nz,record_copia		;57c5   ; mas: record nuevo
	inc e			;57c7
	inc l			;57c8
	djnz record_byte		;57c9
	ret			;57cb
record_copia:		; Lo que queda por copiar (lo anterior es igual)
	ld a,(de)			;57cc
	ld (hl),a			;57cd
	inc e			;57ce
	inc l			;57cf
	djnz record_copia		;57d0
	ld a,001h		;57d2
	ld (0e009h),a		;57d4   ; 0xE009 = 1: nadie lo mira
	ret			;57d7
mira_vida_extra:		; Vida extra si se llega a 0xE00D decenas de millar
	ld a,(0e00bh)		;57d8   ; las que ya se han dado
	ld hl,0e00ch		;57db
	cp (hl)			;57de   ; 0xE00C, el tope: 255
	ret z			;57df   ; ya no hay mas
	ld a,(0e006h)		;57e0   ; 0xE006: centenas y decenas de millar, en BCD
	ld hl,0e00dh		;57e3
	cp (hl)			;57e6   ; contra la proxima
	ret c			;57e7   ; no llega
	ld a,(0e00bh)		;57e8
	and a			;57eb
	jr nz,vida_cuenta		;57ec   ; la primera...
	ld (hl),a			;57ee   ; ...pone el limite a cero: la segunda sera a los 70.000
vida_cuenta:		; Una dada mas, hasta 255
	inc a			;57ef
	cp 0ffh		;57f0
	jr z,vida_limite		;57f2   ; ya son 255
	ld (0e00bh),a		;57f4   ; 0xE00B
vida_limite:		; La proxima, 70.000 puntos mas alla
	ld a,(0e00eh)		;57f7
	add a,(hl)			;57fa   ; 0xE00E = 7
	daa			;57fb   ; en decimal
	ld (hl),a			;57fc
	jr nc,vida_suma		;57fd   ; menos de un millon
	ld (hl),0ffh		;57ff   ; pasado el millon, 0xFF: no hay mas
vida_suma:		; Un tanque mas
	ld a,(0e04dh)		;5801
	inc a			;5804   ; 255 es el maximo
	ret z			;5805
	ld (0e04dh),a		;5806   ; 0xE04D
	ld a,(0e061h)		;5809   ; la reserva que se ve
	add a,001h		;580c   ; suma decimal
	daa			;580e
	ld (0e061h),a		;580f
	ld a,001h		;5812
	ld (0ea09h),a		;5814   ; el sonido de la vida extra (0xEA09)
pinta_reserva:		; La reserva: hasta seis tanques en el panel; con siete o mas, uno y el numero
	ld a,(0e04dh)		;5817   ; 0xE04D
	dec a			;581a   ; sin contar el que juega
	ld de,058a0h		;581b   ; los sitios
	cp 007h		;581e   ; siete o mas
	jr nc,reserva_numero		;5820   ; no caben
	and a			;5822
	ld c,a			;5823
	jr z,reserva_huecos		;5824   ; ninguno
	ld b,a			;5826
	exx			;5827
	ld hl,0f800h		;5828   ; el tanque del jugador mirando arriba...
	ld de,022c0h		;582b   ; ...en los caracteres 0x58-0x5B
	ld bc,00020h		;582e   ; cuatro caracteres
	call 0005ch		;5831   ; BIOS LDIRVM - Block transfers to VRAM from memory
	exx			;5834
reserva_tanque:		; Un tanque de la reserva
	push bc			;5835
	ld a,(de)			;5836   ; su sitio
	push de			;5837
	ld hl,0edf9h		;5838   ; fila 15, columna 25
	call suma_hl		;583b
	ld bc,00158h		;583e   ; desde el caracter 0x58
	ld de,0498ch		;5841   ; 2x2
	call pinta_forma		;5844
	pop de			;5847
	inc de			;5848
	pop bc			;5849
	djnz reserva_tanque		;584a
reserva_huecos:		; Los sitios que sobran, en blanco
	ld a,006h		;584c
	sub c			;584e   ; seis menos los que hay
	ret z			;584f
	ld b,a			;5850
reserva_hueco:		; Un sitio
	push bc			;5851
	ld a,(de)			;5852   ; su sitio
	ld hl,0edf9h		;5853
	call suma_hl		;5856
	push de			;5859
	ld bc,00000h		;585a   ; cuatro ceros
	ld de,0498ch		;585d   ; 2x2
	call pinta_forma		;5860   ; en blanco
	pop de			;5863
	inc de			;5864
	pop bc			;5865
	djnz reserva_hueco		;5866
	ret			;5868
reserva_numero:		; Siete o mas: el tanque, "=" y el numero
	ld b,006h		;5869
	call z,reserva_hueco		;586b   ; al llegar a siete se quitan los seis
	ld hl,0f890h		;586e   ; el tanque mirando arriba entre dos filas: seis caracteres
	ld de,022c0h		;5871   ; a los caracteres 0x58-0x5D
	ld bc,00030h		;5874
	call 0005ch		;5877   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0ee19h		;587a   ; fila 16, columna 25
	ld de,04996h		;587d   ; 2 de ancho y 3 de alto
	ld bc,00158h		;5880   ; desde el caracter 0x58
	call pinta_forma		;5883
	ld hl,0ee3bh		;5886   ; fila 17, columna 27
	ld a,01fh		;5889   ; el caracter 0x1F, "="
	ld (hl),a			;588b
	call 0004dh		;588c   ; BIOS WRTVRM - Writes data in VRAM
	ld de,0e061h		;588f   ; 0xE061, la reserva en BCD
	ld a,(de)			;5892
	add a,000h		;5893
	daa			;5895
	ld (de),a			;5896
	ld hl,0ee3ch		;5897   ; dos cifras, sin el cero de delante
	ld bc,00101h		;589a
	jp pinta_bcd		;589d   ; a pantalla

; ----------------------------------------------------------------------
; DATOS sitio_vidas: Donde va cada tanque de reserva, desde la casilla 0xEDF9
;   0x58a0..0x58a6  (6 bytes)
DATA_sitio_vidas:
	defb 000h,002h,004h,040h,042h,044h	; 58a0

; ======================================================================
; CODIGO 0x58a6..0x5950  (170 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL SONIDO =====
; ----------------------------------------------------------------------
sonido:		; La corrutina del sonido: un paso por cuadro. Manda al PSG lo del cuadro anterior y prepara el siguiente recorriendo los once sonidos
	call cede		;58a6   ; un cuadro
	ld hl,0ea40h		;58a9   ; 0xEA40: periodo y volumen de los tres canales
	xor a			;58ac
	ld b,003h		;58ad   ; tres canales
sonido_tono:		; R0-R5: los periodos
	ld e,(hl)			;58af
	call 00093h		;58b0   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc l			;58b3
	inc a			;58b4   ; el byte alto
	ld e,(hl)			;58b5
	call 00093h		;58b6   ; BIOS WRTPSG - Writes data to PSG-register
	inc l			;58b9
	inc l			;58ba   ; se salta el volumen
	inc a			;58bb
	djnz sonido_tono		;58bc
	ld hl,0ea42h		;58be   ; los volumenes
	ld a,008h		;58c1   ; R8-R10
	ld b,003h		;58c3   ; tres canales
sonido_volumen:		; Un canal
	ld e,(hl)			;58c5
	call 00093h		;58c6   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc l			;58c9
	inc l			;58ca
	inc l			;58cb
	inc a			;58cc
	djnz sonido_volumen		;58cd
	ld hl,0ea40h		;58cf   ; todo a cero: el que no suene en este paso, calla
	ld (hl),000h		;58d2   ; el primer byte, y de ahi los demas
	ld de,0ea41h		;58d4
	ld bc,00008h		;58d7
	ldir		;58da
	ld hl,05950h		;58dc   ; los tres punteros al principio
	ld de,0ea60h		;58df   ; a 0xEA60
	ld bc,00006h		;58e2
	ldir		;58e5
	ld hl,0e910h		;58e7   ; 0xE910 disparo, 0xE911 explosion y 0xE912, que nadie enciende
	ld b,003h		;58ea
	xor a			;58ec
sonido_ruidos:		; Los bits 0 de los tres, a los bits 5, 6 y 7
	ld c,(hl)			;58ed
	rrc c		;58ee   ; al acarreo
	rra			;58f0   ; y a A
	inc hl			;58f1
	djnz sonido_ruidos		;58f2
	and 060h		;58f4   ; disparo o explosion
	jr nz,sonido_ruido		;58f6   ; hay ruido
	ld a,0b8h		;58f8   ; ninguno: R7 = 0xB8, solo tonos
	jp sonido_mezcla		;58fa
sonido_ruido:		; Con ruido
	ld a,(0ea07h)		;58fd   ; falta un `and a`: las banderas son las del `and 60h` y no salta nunca
	jr z,sonido_ruido_14		;5900
	ld e,01eh		;5902   ; siempre el periodo 0x1E
	jp sonido_r6		;5904
sonido_ruido_14:		; El otro periodo, 0x14: no llega nadie
	ld e,014h		;5907   ; 20
sonido_r6:		; R6: el periodo del ruido
	ld a,006h		;5909   ; R6
	call 00093h		;590b   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld a,0a2h		;590e   ; R7 = 0xA2: ruido en A y B, tono en A y C
sonido_mezcla:		; R7: que suena en cada canal
	ld e,a			;5910
	ld a,007h		;5911   ; R7
	call 00093h		;5913   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	ld hl,05a25h		;5916   ; los once sonidos de la tabla
	ld (0ea6ah),hl		;5919   ; 0xEA6A: por donde va la tabla
	ld bc,00b00h		;591c   ; 0x0B = 11
sonido_uno:		; Un sonido
	push bc			;591f
	ld hl,(0ea6ah)		;5920
	ld de,0ea66h		;5923   ; 0xEA66 sus notas y 0xEA68 su canal
	ld bc,00004h		;5926   ; cuatro bytes
	ldir		;5929
	ld (0ea6ah),hl		;592b
	call paso_sonido		;592e   ; un cuadro de este sonido
	ld hl,(0ea60h)		;5931   ; su ficha, 9 bytes
	ld de,00009h		;5934
	add hl,de			;5937
	ld (0ea60h),hl		;5938
	ld hl,(0ea62h)		;593b   ; su encargo
	inc hl			;593e
	ld (0ea62h),hl		;593f
	ld hl,(0ea64h)		;5942   ; su bandera de que suena
	inc hl			;5945   ; la bandera siguiente
	ld (0ea64h),hl		;5946
	pop bc			;5949
	inc c			;594a
	djnz sonido_uno		;594b
	jp sonido		;594d   ; y a esperar otro cuadro

; ----------------------------------------------------------------------
; DATOS punteros_sonido: Los tres punteros con que empieza cada cuadro de
;   sonido: las fichas 0xEA70, los encargos 0xEA00 y los que suenan 0xEA20
;   0x5950..0x5956  (6 bytes)
DATA_punteros_sonido:
	defw 0ea70h,0ea00h,0ea20h	; 5950

; ======================================================================
; CODIGO 0x5956..0x5a0d  (183 bytes)
; ======================================================================


paso_sonido:		; Un cuadro del sonido: si es un encargo nuevo, empieza; saca el periodo y el volumen, y cuenta la nota
	ld hl,(0ea62h)		;5956   ; el encargo
	ld a,(hl)			;5959
	and a			;595a
	ret z			;595b   ; nada
	ld hl,(0ea64h)		;595c
	ld a,(hl)			;595f
	and a			;5960   ; ya sonaba
	jr nz,paso_salida		;5961   ; ya sonaba
	inc (hl)			;5963   ; desde ahora
	ld hl,(0ea60h)		;5964
	ld de,(0ea66h)		;5967   ; el puntero de las notas, a la ficha
	ld (hl),e			;596b   ; a la ficha
	inc hl			;596c
	ld (hl),d			;596d
	call nota_siguiente		;596e   ; la primera nota
paso_salida:		; El periodo de la ficha, a su canal; el que venga despues en el mismo canal lo pisa
	ld hl,(0ea60h)		;5971   ; la ficha
	inc hl			;5974
	inc hl			;5975
	ld a,(hl)			;5976   ; el byte alto
	ld c,a			;5977
	inc hl			;5978
	ld a,(hl)			;5979   ; el bajo
	ld de,(0ea68h)		;597a   ; su canal
	ex de,hl			;597e
	ld (hl),a			;597f
	ld a,c			;5980   ; el byte alto
	and 00fh		;5981   ; cuatro bits
	inc hl			;5983
	ld (hl),a			;5984   ; +1
	inc de			;5985
	inc de			;5986
	ld a,(de)			;5987   ; lo que ha caido el volumen
	cp 00fh		;5988   ; 15: silencio
	jr nc,paso_volumen		;598a   ; ya no baja mas
	inc a			;598c   ; un punto menos por cuadro
paso_volumen:		; El volumen es 15 menos lo que ha caido: el primer cuadro sale a 14
	ld (de),a			;598d
	cpl			;598e
	and 00fh		;598f
	inc hl			;5991
	ld (hl),a			;5992   ; +2, el volumen
	dec de			;5993
	ex de,hl			;5994
	dec (hl)			;5995   ; los cuadros que quedan de la nota
	ret nz			;5996
	call nota_siguiente		;5997   ; la siguiente
	cp 0ffh		;599a   ; no era el final
	ret nz			;599c
	ld hl,(0ea62h)		;599d   ; el encargo, cumplido
	ld (hl),000h		;59a0   ; 0xEA00 + n, a cero
	ld hl,(0ea64h)		;59a2
	ld (hl),000h		;59a5   ; 0xEA20 + n, a cero
	ld a,(0ea07h)		;59a7   ; tampoco hay `and a` aqui: vienen las banderas del `cp 0FFh`, y siempre salta
	jr z,paso_calla_ruido		;59aa
	ret			;59ac   ; no llega nadie
paso_calla_ruido:		; Al acabar cualquier sonido se quita el ruido de la explosion
	ld a,000h		;59ad
	ld (0e911h),a		;59af   ; 0xE911
	ret			;59b2
nota_siguiente:		; Lee la nota siguiente en la ficha; A = 0xFF si se acabo
	ld hl,(0ea60h)		;59b3   ; la ficha
	ld e,(hl)			;59b6
	inc hl			;59b7
	ld d,(hl)			;59b8
	ld hl,05a0dh		;59b9   ; los doce periodos
	ld a,(de)			;59bc
	cp 0ffh		;59bd   ; 0xFF: el final
	ret z			;59bf   ; se acabo
	push af			;59c0
	rrca			;59c1   ; el nibble alto: la nota
	rrca			;59c2
	rrca			;59c3
	rrca			;59c4
	and 00fh		;59c5   ; de 0 a 15
	add a,a			;59c7   ; dos bytes por periodo
	add a,l			;59c8
	ld l,a			;59c9
	jr nc,nota_periodo		;59ca
	inc h			;59cc
nota_periodo:		; C el byte bajo y A el alto
	ld a,(hl)			;59cd
	ld c,a			;59ce
	inc hl			;59cf
	ld a,(hl)			;59d0
	ld hl,(0ea60h)		;59d1   ; la ficha
	inc hl			;59d4   ; a la ficha, +2 y +3
	inc hl			;59d5
	ld (hl),a			;59d6
	inc hl			;59d7
	ld (hl),c			;59d8
	ld a,(de)			;59d9
	and 00fh		;59da   ; el nibble bajo: la octava
	jr z,nota_duracion		;59dc   ; octava 0
	ld b,a			;59de
nota_octava:		; Cada octava, la mitad de periodo
	dec hl			;59df
	srl (hl)		;59e0   ; entre dos
	inc hl			;59e2
	rr (hl)		;59e3   ; los dos bytes
	djnz nota_octava		;59e5
nota_duracion:		; 0xD0 n detras de la nota cambia la duracion desde ahora
	inc de			;59e7
	inc hl			;59e8
	inc hl			;59e9
	inc hl			;59ea
	ld a,(de)			;59eb
	cp 0d0h		;59ec   ; no la cambia
	jr z,nota_duracion_nueva		;59ee   ; la cambia
	ld a,(hl)			;59f0   ; la que habia
	jr nota_cuenta		;59f1
nota_duracion_nueva:		; La nueva, a la ficha, +6
	inc de			;59f3
	ld a,(de)			;59f4
	ld (hl),a			;59f5
	inc de			;59f6
nota_cuenta:		; Los cuadros que quedan, +4
	dec hl			;59f7
	dec hl			;59f8
	ld (hl),a			;59f9   ; los cuadros
	inc hl			;59fa
	pop af			;59fb
	cp 0c0h		;59fc   ; 0xC0 es un silencio
	jr c,nota_suena		;59fe   ; no: suena
	ld (hl),00fh		;5a00   ; el volumen caido del todo
	jr nota_puntero		;5a02
nota_suena:		; El volumen, arriba
	ld (hl),000h		;5a04
nota_puntero:		; Por donde va
	ld hl,(0ea60h)		;5a06
	ld (hl),e			;5a09
	inc hl			;5a0a
	ld (hl),d			;5a0b
	ret			;5a0c

; ----------------------------------------------------------------------
; DATOS periodos: Los periodos del PSG de las doce notas, de la 0 (la, 110 Hz)
;   a la 11 (sol sostenido)
;   0x5a0d..0x5a25  (24 bytes)
DATA_periodos:
	defw 003f8h,003bfh,0038ah,00357h,00327h,002f9h	; 5a0d
	defw 002cfh,002a6h,00280h,0025ch,0023ah,0021ah	; 5a19

; ----------------------------------------------------------------------
; DATOS tabla_sonidos: Los once sonidos: donde estan sus notas y el canal en
;   que salen (0xEA40 el A, 0xEA43 el B, 0xEA46 el C)
;   0x5a25..0x5a51  (44 bytes)
DATA_tabla_sonidos:
	defw 05a51h,0ea40h	; 5a25  -> DATA_musica_ronda_a 0xea40
	defw 05a78h,0ea43h	; 5a29  -> DATA_musica_ronda_b 0xea43
	defw 05aa3h,0ea46h	; 5a2d  -> DATA_musica_ronda_c 0xea46
	defw 05aceh,0ea40h	; 5a31  -> DATA_musica_final_a 0xea40
	defw 05ae2h,0ea43h	; 5a35  -> DATA_musica_final_b 0xea43
	defw 05af4h,0ea46h	; 5a39  -> DATA_musica_final_c 0xea46
	defw 05b08h,0ea40h	; 5a3d  -> DATA_sonido_disparo 0xea40
	defw 05b14h,0ea43h	; 5a41  -> DATA_sonido_explosion 0xea43
	defw 05b23h,0ea46h	; 5a45  -> DATA_sonido_motor 0xea46
	defw 05b28h,0ea46h	; 5a49  -> DATA_sonido_vida_extra 0xea46
	defw 05fe4h,0ea46h	; 5a4d  -> DATA_sonido_mejora 0xea46

; ----------------------------------------------------------------------
; DATOS musica_ronda_a: La musica de la salida, canal A: un byte por nota (la
;   nota arriba, la octava abajo; 0xC0 silencio), 0xD0 n cambia la duracion a
;   n cuadros y 0xFF acaba
;   0x5a51..0x5a78  (39 bytes)
DATA_musica_ronda_a:
	defb 0c0h,0d0h,008h,051h,061h,0c0h,051h,061h,0c0h,081h,0a1h,0c0h,081h,0a1h,0c0h,0a1h	; 5a51  ...Qa.Qa........
	defb 002h,0c0h,0a1h,002h,0c0h,012h,032h,0b1h,0c0h,032h,032h,0d0h,018h,032h,0d0h,008h	; 5a61  ......2..22..2..
	defb 032h,032h,032h,0d0h,018h,0c0h,0ffh	; 5a71

; ----------------------------------------------------------------------
; DATOS musica_ronda_b: La musica de la salida, canal B
;   0x5a78..0x5aa3  (43 bytes)
DATA_musica_ronda_b:
	defb 031h,0d0h,018h,031h,0d0h,008h,031h,031h,061h,0d0h,018h,061h,0d0h,008h,061h,061h	; 5a78  1..1..11a..a..aa
	defb 081h,0d0h,018h,081h,0d0h,008h,081h,081h,0b1h,0b1h,0b1h,012h,012h,012h,0a1h,0d0h	; 5a88  ................
	defb 018h,0a1h,0d0h,008h,0a1h,0a1h,0a1h,0d0h,018h,0c0h,0ffh	; 5a98  ...........

; ----------------------------------------------------------------------
; DATOS musica_ronda_c: La musica de la salida, canal C
;   0x5aa3..0x5ace  (43 bytes)
DATA_musica_ronda_c:
	defb 0a0h,0d0h,018h,0a0h,0d0h,008h,0a0h,0a0h,011h,0d0h,018h,011h,0d0h,008h,011h,011h	; 5aa3  ................
	defb 031h,0d0h,018h,031h,0d0h,008h,031h,031h,061h,061h,061h,081h,081h,081h,071h,0d0h	; 5ab3  1..1..11aaa...q.
	defb 018h,071h,0d0h,008h,071h,071h,071h,0d0h,018h,0c0h,0ffh	; 5ac3  .q..qqq....

; ----------------------------------------------------------------------
; DATOS musica_final_a: La musica del GAME OVER, canal A
;   0x5ace..0x5ae2  (20 bytes)
DATA_musica_final_a:
	defb 032h,0d0h,006h,012h,032h,0d0h,018h,0a1h,0d0h,008h,081h,061h,031h,031h,031h,031h	; 5ace  2...2......a1111
	defb 0d0h,018h,0c0h,0ffh	; 5ade

; ----------------------------------------------------------------------
; DATOS musica_final_b: La musica del GAME OVER, canal B
;   0x5ae2..0x5af4  (18 bytes)
DATA_musica_final_b:
	defb 0a1h,0d0h,006h,0a1h,0a1h,0d0h,018h,061h,0d0h,008h,051h,021h,0c0h,0d0h,018h,0c0h	; 5ae2  .......a..Q!....
	defb 0c0h,0ffh	; 5af2

; ----------------------------------------------------------------------
; DATOS musica_final_c: La musica del GAME OVER, canal C
;   0x5af4..0x5b08  (20 bytes)
DATA_musica_final_c:
	defb 071h,0d0h,006h,061h,071h,0d0h,018h,031h,0d0h,008h,011h,0a0h,0a0h,0a0h,0a0h,0a0h	; 5af4  q..aq..1........
	defb 0d0h,018h,0c0h,0ffh	; 5b04

; ----------------------------------------------------------------------
; DATOS sonido_disparo: El disparo del jugador
;   0x5b08..0x5b14  (12 bytes)
DATA_sonido_disparo:
	defb 033h,0d0h,001h,023h,003h,092h,072h,052h,032h,022h,002h,0ffh	; 5b08  3..#..rR2"..

; ----------------------------------------------------------------------
; DATOS sonido_explosion: La explosion; sigue en 0x5B23
;   0x5b14..0x5b23  (15 bytes)
DATA_sonido_explosion:
	defb 050h,0d0h,002h,060h,050h,060h,050h,060h,050h,060h,050h,060h,050h,0d0h,00ah	; 5b14  P..`P`P`P`P`P..

; ----------------------------------------------------------------------
; DATOS sonido_motor: El motor del jugador: es la cola de la explosion
;   0x5b23..0x5b28  (5 bytes)
DATA_sonido_motor:
	defb 070h,0d0h,002h,080h,0ffh	; 5b23

; ----------------------------------------------------------------------
; DATOS sonido_vida_extra: La vida extra
;   0x5b28..0x5b34  (12 bytes)
DATA_sonido_vida_extra:
	defb 033h,0d0h,006h,053h,073h,033h,053h,073h,0a3h,0d0h,00ch,0ffh	; 5b28  3..Ss3Ss....

; ======================================================================
; CODIGO 0x5b34..0x5baa  (118 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== CHOQUES =====
; ----------------------------------------------------------------------
choques:		; Cada disparo contra las explosiones, los tanques, la base y las paredes
	ld b,00ah		;5b34   ; dos del jugador y ocho de los enemigos
	ld hl,0e400h		;5b36   ; el primero
choque_disparo:		; Un disparo
	push bc			;5b39
	push hl			;5b3a
	ld a,(hl)			;5b3b
	and a			;5b3c
	jr z,$+115		;5b3d   ; no hay
	inc l			;5b3f
	ld b,008h		;5b40   ; las ocho explosiones de tanque
	ld de,0e540h		;5b42   ; la primera
L_5B45:
	ld c,000h		;5b45
choque_explosion:		; Un tanque que acaba de estallar todavia para los disparos
	push bc			;5b47
	call toca_explosion		;5b48   ; lo toca
	pop bc			;5b4b
	jp c,choque_fuera		;5b4c   ; el disparo desaparece
	ld a,010h		;5b4f   ; 16 bytes por explosion
	call suma_de		;5b51
	djnz L_5B45		;5b54
	ld a,(hl)			;5b56   ; 0: es del jugador
	and a			;5b57
	jr z,choque_enemigos		;5b58   ; es del jugador
	ld de,0e400h		;5b5a   ; de un enemigo: contra los dos disparos del jugador
	ld c,000h		;5b5d
	call toca_tanque		;5b5f   ; el primero
	jr c,choque_anula		;5b62
	ld de,0e420h		;5b64   ; el segundo
	ld c,000h		;5b67
	call toca_tanque		;5b69   ; lo toca
	jr c,choque_anula		;5b6c   ; se anulan los dos
	ld de,0e300h		;5b6e   ; contra el jugador
	ld c,001h		;5b71   ; 0xE300
	call toca_tanque		;5b73
	jp c,da_jugador		;5b76   ; muerto
	jr choque_base		;5b79
choque_enemigos:		; Del jugador: contra los seis enemigos
	ld b,006h		;5b7b
	ld de,0e340h		;5b7d   ; el primero
	ld c,001h		;5b80
choque_enemigo:		; Un enemigo
	push bc			;5b82
	call toca_tanque		;5b83   ; lo toca
	pop bc			;5b86
	jr c,$+72		;5b87   ; le ha dado
	ld a,020h		;5b89   ; 32 bytes por ficha
	call suma_de		;5b8b
	djnz choque_enemigo		;5b8e
choque_base:		; Contra la base, sea de quien sea el disparo
	ld de,0e320h		;5b90   ; 0xE320
	ld c,001h		;5b93
	call toca_tanque		;5b95   ; la toca
	jr c,$+36		;5b98   ; le ha dado
	call toca_pared		;5b9a   ; contra las paredes
	jr c,$+16		;5b9d   ; el borde: desaparece sin mas
	jr z,$+17		;5b9f   ; aire: sigue
	call rompe		;5ba1   ; un ladrillo
	jr $+9		;5ba4
choque_anula:		; Los dos disparos fuera
	xor a			;5ba6
	ld (de),a			;5ba7
	jr $+5		;5ba8

; ----------------------------------------------------------------------
; DATOS codigo_muerto_2: `ld a,2` / `ld (de),a` tras un salto sin condicion:
;   no llega nadie
;   0x5baa..0x5bad  (3 bytes)
DATA_codigo_muerto_2:
	defb 03eh,002h,012h	; 5baa

; ======================================================================
; CODIGO 0x5bad..0x5dff  (594 bytes)
; ======================================================================


choque_fuera:		; El disparo, fuera
	dec hl			;5bad
	ld (hl),000h		;5bae
choque_siguiente:		; El siguiente de los diez
	pop hl			;5bb0
	pop bc			;5bb1
	ld de,00020h		;5bb2   ; 32 bytes por ficha
	add hl,de			;5bb5
	djnz choque_vuelta		;5bb6
	ret			;5bb8
choque_vuelta:		; Queda lejos para un `djnz`
	jp choque_disparo		;5bb9
da_base:		; La base aguanta un disparo: con el primero cambia de color y con el segundo estalla
	ld a,(0e021h)		;5bbc   ; 0xE021: ya le habian dado
	and a			;5bbf
	jr nz,da_base_fin		;5bc0   ; el segundo: se acabo
	inc a			;5bc2
	ld (0e021h),a		;5bc3   ; el primero
	jr choque_fuera		;5bc6   ; y el disparo, fuera
da_base_fin:		; Destruida
	ld a,001h		;5bc8
	ld (0e033h),a		;5bca   ; 0xE033
	jr da_tanque		;5bcd   ; a estallar
da_enemigo:		; Un enemigo: el de clase 3 aguanta varios, y da 300 puntos por cada uno
	inc de			;5bcf
	ld a,(de)			;5bd0
	dec de			;5bd1
	cp 003h		;5bd2   ; la clase
	jr nz,da_enemigo_fin		;5bd4   ; clase 1 o 2: con uno basta
	ld a,(0e09fh)		;5bd6
	dec a			;5bd9   ; 0xE09F, lo que le queda
	ld (0e09fh),a		;5bda
	ld a,004h		;5bdd   ; el premio 4: 300 puntos
	push af			;5bdf
	exx			;5be0   ; con los otros registros
	call suma_puntos		;5be1   ; al marcador
	exx			;5be4
	pop af			;5be5
	jr nz,choque_fuera		;5be6   ; no era el ultimo
da_enemigo_fin:		; Destruido
	push de			;5be8
	push hl			;5be9
	ld a,009h		;5bea   ; su numero de orden
	call suma_de		;5bec   ; su ficha, +9
	ld a,(de)			;5bef
	dec a			;5bf0
	ld hl,0e064h		;5bf1   ; los estados
	call suma_hl		;5bf4
	ld a,004h		;5bf7   ; 4 mas 4: destruido
	add a,(hl)			;5bf9
	ld (hl),a			;5bfa
	pop hl			;5bfb
	pop de			;5bfc
	ld a,(0e018h)		;5bfd   ; uno menos en pantalla
	dec a			;5c00
	ld (0e018h),a		;5c01   ; 0xE018
	ld a,(0e04ch)		;5c04   ; uno menos por destruir
	dec a			;5c07
	ld (0e04ch),a		;5c08   ; 0xE04C
	exx			;5c0b
	ld hl,0ed3ah		;5c0c   ; fuera el icono de uno de los que quedaban
	neg		;5c0f   ; 19 menos los que quedan: el orden del icono
	add a,013h		;5c11
	ld c,a			;5c13
	and 07ch		;5c14   ; su fila de cuatro, por 32
	add a,a			;5c16
	add a,a			;5c17
	add a,a			;5c18
	ld b,a			;5c19
	ld a,c			;5c1a
	and 003h		;5c1b   ; su columna
	add a,b			;5c1d
	call suma_hl		;5c1e   ; su casilla
	xor a			;5c21
	ld (hl),a			;5c22   ; en RAM y en la VRAM
	call 0004dh		;5c23   ; BIOS WRTVRM - Writes data in VRAM
	exx			;5c26
	jr da_tanque		;5c27   ; a estallar
da_jugador:		; El jugador: 0xE019
	ld a,001h		;5c29
	ld (0e019h),a		;5c2b
da_tanque:		; Fuera el tanque, y su explosion
	push hl			;5c2e
	push de			;5c2f
	ex de,hl			;5c30
	call borra_ficha		;5c31   ; el tanque, fuera
	pop de			;5c34
	pop hl			;5c35
	call nace_explosion		;5c36   ; la explosion
	jp choque_fuera		;5c39   ; y el disparo, fuera
nace_explosion:		; Una explosion para el tanque DE alcanzado por el disparo HL (+1); si es un enemigo, sus puntos
	push hl			;5c3c
	push de			;5c3d
	inc l			;5c3e
	ld a,(hl)			;5c3f   ; 0xE043: el rumbo del disparo
	ld (0e043h),a		;5c40
	ld a,007h		;5c43   ; 0xE044: los cuadros que ha volado
	add a,l			;5c45
	ld l,a			;5c46
	ld a,(hl)			;5c47
	ld (0e044h),a		;5c48
	ld b,008h		;5c4b   ; una de las ocho fichas de 0xE540
	ld hl,0e540h		;5c4d
explosion_ficha:		; Una ficha
	ld a,(hl)			;5c50
	and a			;5c51
	jr z,explosion_pone		;5c52   ; libre
	ld a,010h		;5c54   ; 16 bytes por ficha
	call suma_hl		;5c56
	djnz explosion_ficha		;5c59
explosion_pone:		; La ficha: sitio en puntos, clase, sprite de los puntos y cuenta a cero
	ld (hl),001h		;5c5b
	inc de			;5c5d
	ld a,(de)			;5c5e
	ld (0e045h),a		;5c5f   ; 0xE045: la clase
	inc hl			;5c62
	inc hl			;5c63
	inc de			;5c64
	ld a,(de)			;5c65
	ld (0e046h),a		;5c66   ; 0xE046: su rumbo
	inc de			;5c69
	ld a,(de)			;5c6a
	add a,a			;5c6b   ; la Y, de medias casillas a puntos
	add a,a			;5c6c
	ld (hl),a			;5c6d
	inc de			;5c6e
	inc hl			;5c6f
	ld a,(de)			;5c70
	add a,a			;5c71   ; la X
	add a,a			;5c72
	ld (hl),a			;5c73
	inc hl			;5c74
	ld a,(0e045h)		;5c75
	ld (hl),a			;5c78   ; la clase
	inc hl			;5c79
	call premio		;5c7a   ; los puntos
	ld (hl),000h		;5c7d   ; la cuenta
	inc hl			;5c7f
	ld (hl),000h		;5c80   ; 0: explosion de tanque
	pop de			;5c82
	pop hl			;5c83
	ret			;5c84
premio:		; Los puntos del enemigo: por su clase, por si se le da de frente y por lo que ha volado el disparo. Y si toca, la mejora
	ld a,(0e045h)		;5c85
	and a			;5c88
	jr z,premio_nada		;5c89   ; el jugador no da puntos
	cp 004h		;5c8b
	jr z,premio_nada		;5c8d   ; la base tampoco
	dec a			;5c8f   ; ocho premios por clase
	add a,a			;5c90
	add a,a			;5c91
	add a,a			;5c92
	ld d,a			;5c93
	ld b,000h		;5c94   ; de frente...
	ld a,(0e043h)		;5c96   ; el rumbo del disparo
	ld c,a			;5c99   ; el del tanque
	ld a,(0e046h)		;5c9a
	xor 004h		;5c9d   ; ...es que el disparo va al contrario que el tanque
	cp c			;5c9f
	jr z,premio_lado		;5ca0   ; de frente
	inc b			;5ca2   ; de lado o por detras
premio_lado:		; Cuatro premios mas alla
	ld a,b			;5ca3
	add a,a			;5ca4
	add a,a			;5ca5
	add a,d			;5ca6
	ld b,a			;5ca7
	ld a,(0e044h)		;5ca8   ; los cuadros que ha volado
	cp 009h		;5cab   ; menos de 9
	jr c,premio_mejora		;5cad   ; premio 0 de los cuatro
	inc b			;5caf
	cp 028h		;5cb0   ; menos de 40
	jr c,premio_mejora		;5cb2   ; el 1
	inc b			;5cb4
	cp 046h		;5cb5   ; menos de 70
	jr c,premio_mejora		;5cb7   ; el 2
	inc b			;5cb9
premio_mejora:		; A ver si toca mejora
	ld a,b			;5cba
	ld de,05e0fh		;5cbb   ; la tabla de premios
	call suma_de		;5cbe
	ld a,(0e022h)		;5cc1   ; la mejor de esta ronda: ya tuvo la segunda, y no hay mas
	cp 002h		;5cc4
	jr z,premio_suma		;5cc6   ; no hay mas
	ld a,(0e099h)		;5cc8   ; lleva la segunda
	cp 002h		;5ccb
	jr z,premio_suma		;5ccd   ; no hay mas
	and a			;5ccf
	ld a,b			;5cd0   ; A = que premio es: 8 mas en la clase 2 y 16 mas en la 3
	jr nz,premio_mejora_2		;5cd1   ; lleva la primera
	cp 009h		;5cd3   ; sin mejora: la clase 2 de frente, entre 9 y 39 cuadros...
	jr z,premio_mejora_da		;5cd5   ; mejora
	cp 00ch		;5cd7   ; ...o de lado o por detras, a menos de 9
	jr z,premio_mejora_da		;5cd9   ; mejora
premio_mejora_2:		; Con mejora o sin ella: la clase 2 de frente y a menos de 9 cuadros
	cp 008h		;5cdb
	jr nz,premio_suma		;5cdd   ; no toca
premio_mejora_da:		; La mejora siguiente a la que lleva: 0xE020
	push hl			;5cdf
	ld a,(0e099h)		;5ce0
	inc a			;5ce3   ; la siguiente
	ld (0e020h),a		;5ce4
	pop hl			;5ce7
premio_suma:		; El sprite de los puntos, a la ficha, y los puntos al marcador
	ld a,(de)			;5ce8
	ld (hl),a			;5ce9
	exx			;5cea
	sub 030h		;5ceb   ; de sprite (0x30, 0x34...) a premio (1, 2...)
	srl a		;5ced
	srl a		;5cef
	inc a			;5cf1
	call suma_puntos		;5cf2   ; al marcador
	exx			;5cf5
premio_nada:		; Sin puntos
	inc hl			;5cf6
	ret			;5cf7
toca_explosion:		; Acarreo si el disparo HL (+1) toca la explosion DE en sus primeros 32 cuadros
	ld a,(de)			;5cf8
	and a			;5cf9
	ret z			;5cfa
	push de			;5cfb
	ld a,006h		;5cfc   ; su cuenta
	call suma_de		;5cfe   ; su ficha, +6
	ld a,(de)			;5d01
	cp 020h		;5d02   ; ya no para nada
	pop de			;5d04
	ret nc			;5d05
	push hl			;5d06
	push de			;5d07
	inc l			;5d08   ; las dos en puntos
	inc l			;5d09
	inc e			;5d0a
	inc e			;5d0b
	call toca		;5d0c   ; a comparar
	pop de			;5d0f
	pop hl			;5d10
	ret			;5d11
toca_tanque:		; Acarreo si el disparo HL (+1) toca al tanque (C = 1) o disparo (C = 0) DE
	ld a,(de)			;5d12
	and a			;5d13
	ret z			;5d14   ; no esta
	cp 002h		;5d15   ; estado 2: nadie lo pone
	ret z			;5d17   ; no cuenta
	push hl			;5d18
	push de			;5d19
	inc l			;5d1a
	inc l			;5d1b
	inc e			;5d1c
	inc e			;5d1d
	inc e			;5d1e
	call toca		;5d1f   ; a comparar
	pop de			;5d22
	pop hl			;5d23
	ret			;5d24
toca:		; Acarreo si las dos coordenadas distan menos de 7 puntos; con C = 1, las de DE van en medias casillas
	ld b,002h		;5d25   ; la Y y la X
toca_una:		; Una coordenada
	ld a,c			;5d27
	and a			;5d28
	ld a,(de)			;5d29
	jr z,toca_resta		;5d2a
	add a,a			;5d2c   ; a puntos
	add a,a			;5d2d
toca_resta:		; La diferencia, sin signo
	sub (hl)			;5d2e
	jr nc,toca_limite		;5d2f   ; positiva
	neg		;5d31   ; sin signo
toca_limite:		; 7 o mas: no se tocan
	cp 007h		;5d33
	ret nc			;5d35   ; lejos
	inc hl			;5d36
	inc de			;5d37
	djnz toca_una		;5d38   ; la otra coordenada
	ret			;5d3a
toca_pared:		; Que hay en la punta del disparo: acarreo, el borde; cero, nada; si no, que casillas de las dos (bits 0 y 1)
	push hl			;5d3b
	inc l			;5d3c
	ld a,(hl)			;5d3d
	ld (0e043h),a		;5d3e   ; 0xE043: el rumbo
	push af			;5d41
	inc l			;5d42
	ld d,(hl)			;5d43
	inc l			;5d44
	ld e,(hl)			;5d45
	ld bc,05eabh		;5d46   ; la punta
	call suma_bc		;5d49   ; dos bytes por rumbo
	ld a,(bc)			;5d4c
	add a,d			;5d4d   ; la Y de la punta
	ld d,a			;5d4e
	inc bc			;5d4f
	ld a,(bc)			;5d50
	add a,e			;5d51   ; la X
	ld e,a			;5d52
	pop af			;5d53
	call casilla_de_puntos		;5d54   ; su casilla
	ld hl,0ffe0h		;5d57   ; una fila mas arriba
	add hl,de			;5d5a
	add a,a			;5d5b   ; las dos casillas de ese rumbo
	ld de,05dffh		;5d5c   ; las casillas por rumbo
	call suma_de		;5d5f
	call lee_casillas		;5d62   ; a 0xE04E
	call mira_pareja		;5d65
	pop hl			;5d68
	ret			;5d69
mira_pareja:		; Las dos casillas de 0xE04E
	ld bc,(0e04eh)		;5d6a   ; las dos leidas
	ld a,b			;5d6e
	cp c			;5d6f   ; iguales...
	jr nz,mira_ladrillos		;5d70   ; distintas
	cp 030h		;5d72   ; ...y son el borde
	jr nz,mira_ladrillos		;5d74   ; no son el borde
	scf			;5d76
	ret			;5d77
mira_ladrillos:		; Cada una, de 1 a 9 si es ladrillo y 0 si no
	ld hl,0e04eh		;5d78
	ld a,(hl)			;5d7b
	sub 037h		;5d7c   ; 0x38-0x40
	cp 00ah		;5d7e   ; del 1 al 9
	jr c,mira_fila		;5d80
	xor a			;5d82   ; no es ladrillo
mira_fila:		; Por 10
	add a,a			;5d83
	ld b,a			;5d84
	add a,a			;5d85   ; por 4
	add a,a			;5d86
	add a,b			;5d87   ; por 5, y ya iba por 2
	ld c,a			;5d88
	inc hl			;5d89
	ld a,(hl)			;5d8a
	sub 037h		;5d8b   ; la segunda
	cp 00ah		;5d8d   ; del 1 al 9
	jr c,mira_tabla		;5d8f
	xor a			;5d91
mira_tabla:		; La tabla de 10 x 10
	add a,c			;5d92
	ld hl,05e47h		;5d93
	call suma_hl		;5d96   ; su casilla de la tabla
	ld c,(hl)			;5d99
	ld a,(0e043h)		;5d9a   ; dos bits por rumbo
	and a			;5d9d
	jr z,mira_resultado		;5d9e   ; el 0 no corre nada
	ld b,a			;5da0
mira_rumbo_ladrillo:		; Corre un bit por cada unidad del rumbo, que va de dos en dos
	srl c		;5da1   ; un bit
	djnz mira_rumbo_ladrillo		;5da3
mira_resultado:		; Los dos bits
	ld a,c			;5da5
	and 003h		;5da6
	ret			;5da8
rompe:		; Una explosion de pared en 0xE5C0, con lo que quedara en cada casilla
	push hl			;5da9
	ex af,af'			;5daa   ; que casillas toca
	ld b,008h		;5dab   ; ocho fichas
	ld de,0e5c0h		;5dad
rompe_ficha:		; Una ficha
	ld a,(de)			;5db0
	and a			;5db1
	jr z,rompe_pone		;5db2   ; libre
	ld a,010h		;5db4   ; 16 bytes por ficha
	call suma_de		;5db6
	djnz rompe_ficha		;5db9
rompe_pone:		; Rumbo y sitio del disparo
	ld a,001h		;5dbb
	ld (de),a			;5dbd
	inc de			;5dbe
	inc hl			;5dbf
	ld bc,00003h		;5dc0   ; rumbo, Y y X
	ldir		;5dc3
	ex de,hl			;5dc5
	ex af,af'			;5dc6
	rrca			;5dc7   ; el bit 0: la primera casilla
	push af			;5dc8
	ld a,(0e04eh)		;5dc9   ; lo que habia
	call rompe_casilla		;5dcc   ; en que queda
	ld b,a			;5dcf
	pop af			;5dd0
	rrca			;5dd1   ; el bit 1: la segunda
	ld a,(0e04fh)		;5dd2   ; lo que habia
	call rompe_casilla		;5dd5   ; en que queda
	ld (hl),b			;5dd8   ; +4 la primera (B) y +5 la segunda (A)
	inc hl			;5dd9
	ld (hl),a			;5dda
	inc hl			;5ddb
	ld (hl),000h		;5ddc   ; la cuenta
	inc hl			;5dde   ; 0x10: explosion de pared
	ld (hl),010h		;5ddf
	pop hl			;5de1
	ret			;5de2
rompe_casilla:		; En que se queda el ladrillo A: sin acarreo, no se toca (0xFF); de un cuarto, nada
	jr nc,rompe_nada		;5de3   ; esta no
	cp 03dh		;5de5   ; un cuarto de ladrillo
	jr nc,rompe_todo		;5de7   ; un cuarto: fuera
	ld de,05e27h		;5de9   ; los restos
	sub 038h		;5dec   ; 0 entero, 1-4 medio
	ld c,a			;5dee
	ld a,(0e043h)		;5def
	add a,a			;5df2   ; ocho por cada dos rumbos
	add a,a			;5df3
	add a,c			;5df4
	call suma_de		;5df5   ; rumbo y ladrillo
	ld a,(de)			;5df8
	ret			;5df9
rompe_todo:		; Desaparece
	xor a			;5dfa
	ret			;5dfb
rompe_nada:		; No se toca
	ld a,0ffh		;5dfc
	ret			;5dfe

; ----------------------------------------------------------------------
; DATOS casillas_choque: Las dos casillas de pared que toca un disparo, por
;   rumbo; cada pareja acaba en 0
;   0x5dff..0x5e0f  (16 bytes)
DATA_casillas_choque:
	defb 021h,041h,000h,000h	; 5dff
	defb 020h,021h,000h,000h	; 5e03
	defb 020h,040h,000h,000h	; 5e07
	defb 040h,041h,000h,000h	; 5e0b

; ----------------------------------------------------------------------
; DATOS premios: El sprite de los puntos por clase de tanque (8 cada una), si
;   se le da de frente o no (4) y la distancia (0x5C85)
;   0x5e0f..0x5e27  (24 bytes)
DATA_premios:
	defb 040h,03ch,038h,034h	; 5e0f
	defb 03ch,038h,034h,030h	; 5e13
	defb 044h,040h,03ch,038h	; 5e17
	defb 040h,03ch,038h,034h	; 5e1b
	defb 048h,044h,040h,03ch	; 5e1f
	defb 044h,040h,03ch,038h	; 5e23

; ----------------------------------------------------------------------
; DATOS ladrillo_roto: En que se queda un ladrillo (0x38 entero, 0x39-0x3C
;   medio) segun el rumbo del disparo; 0 es que desaparece
;   0x5e27..0x5e47  (32 bytes)
DATA_ladrillo_roto:
	defb 03bh,03eh,040h,000h,000h,000h,000h,000h	; 5e27  ;>@.....
	defb 039h,000h,000h,03eh,03dh,000h,000h,000h	; 5e2f  9..>=...
	defb 03ch,03dh,03fh,000h,000h,000h,000h,000h	; 5e37  <=?.....
	defb 03ah,000h,000h,040h,03fh,000h,000h,000h	; 5e3f  :..@?...

; ----------------------------------------------------------------------
; DATOS choque_ladrillos: Que toca un disparo, por la pareja de ladrillos que
;   tiene delante (10 x 10): dos bits por rumbo, uno por casilla
;   0x5e47..0x5eab  (100 bytes)
DATA_choque_ladrillos:
	defb 000h,0aah,0aah,088h,022h,0aah,0aah,022h,088h,000h	; 5e47  ....".."..
	defb 055h,0ffh,0f7h,05dh,075h,0dfh,0d7h,075h,05dh,055h	; 5e51  U..]u..u]U
	defb 044h,0eah,0eeh,048h,066h,0aeh,0eeh,066h,04ch,044h	; 5e5b  D..Hf..fLD
	defb 055h,0bfh,0b7h,0ddh,075h,09fh,097h,075h,0ddh,055h	; 5e65  U...u..u.U
	defb 055h,0feh,0f6h,05eh,077h,0eeh,0deh,076h,05dh,055h	; 5e6f  U..^w..v]U
	defb 011h,0abh,0abh,099h,022h,0bbh,0bbh,021h,099h,011h	; 5e79  ...."..!..
	defb 000h,0aah,0aah,088h,022h,0aah,0aah,022h,088h,000h	; 5e83  ....".."..
	defb 044h,0eah,0eeh,048h,066h,0eah,0eeh,066h,0cch,044h	; 5e8d  D..Hf..f.D
	defb 011h,0abh,0abh,099h,021h,0bbh,0bbh,021h,099h,011h	; 5e97  ....!..!..
	defb 055h,0beh,0b6h,0ddh,077h,07fh,096h,0b7h,0ddh,055h	; 5ea1  U...w....U

; ----------------------------------------------------------------------
; DATOS punta_disparo: La punta del disparo respecto a su esquina, (y, x), por
;   rumbo
;   0x5eab..0x5eb3  (8 bytes)
DATA_punta_disparo:
	defb 000h,000h	; 5eab
	defb 006h,001h	; 5ead
	defb 000h,006h	; 5eaf
	defb 000h,000h	; 5eb1

; ======================================================================
; CODIGO 0x5eb3..0x5fb8  (261 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EXPLOSIONES =====
; ----------------------------------------------------------------------
explosiones:		; Las 16 explosiones: ocho de tanque y ocho de pared
	ld b,010h		;5eb3
	ld hl,0e540h		;5eb5   ; la primera ficha
explosiones_una:		; Una
	push hl			;5eb8
	push bc			;5eb9
	call explosion		;5eba   ; un cuadro
	pop bc			;5ebd
	pop hl			;5ebe
	ld a,010h		;5ebf   ; 16 bytes por ficha
	call suma_hl		;5ec1
	djnz explosiones_una		;5ec4
	ret			;5ec6
explosion:		; Un cuadro de la explosion HL: cada ocho cambia de paso
	ld a,(hl)			;5ec7
	and a			;5ec8
	ret z			;5ec9   ; no hay
	ld (0e047h),hl		;5eca   ; 0xE047: la ficha
	inc hl			;5ecd
	ld a,(hl)			;5ece
	inc hl			;5ecf
	ld d,(hl)			;5ed0   ; la Y y la X
	inc hl			;5ed1
	ld e,(hl)			;5ed2
	inc l			;5ed3
	ld b,(hl)			;5ed4   ; B la clase y C el sprite de los puntos
	inc hl			;5ed5
	ld c,(hl)			;5ed6
	ex af,af'			;5ed7
	inc hl			;5ed8
	ld a,(hl)			;5ed9   ; la cuenta
	inc (hl)			;5eda   ; un cuadro mas
	and 078h		;5edb   ; entre ocho y por dos: el paso
	rrca			;5edd
	rrca			;5ede
	inc hl			;5edf
	add a,(hl)			;5ee0   ; +7: 0x10 si es de pared, y salta ocho pasos
	ld hl,05fbch		;5ee1   ; la tabla de pasos
	call suma_hl		;5ee4
	push de			;5ee7
	ld e,(hl)			;5ee8   ; DE = la rutina
	inc hl			;5ee9
	ld d,(hl)			;5eea
	ex de,hl			;5eeb
	pop de			;5eec
	ex af,af'			;5eed
	jp (hl)			;5eee   ; al paso, con la Y y la X en DE
estalla_0:		; Tanque, paso 0: el ruido y el tanque convertido en crater
	ld a,001h		;5eef
	ld (0e911h),a		;5ef1   ; el ruido
	ld (0ea07h),a		;5ef4   ; el sonido 7
	call casilla_de_puntos		;5ef7   ; su casilla
	ex de,hl			;5efa
	ld bc,05fb8h		;5efb   ; los cuatro caracteres
	ld de,0498ch		;5efe
estalla_casilla:		; Una casilla
	ld a,(bc)			;5f01
	ld (hl),a			;5f02
	call 0004dh		;5f03   ; BIOS WRTVRM - Writes data in VRAM
	ld a,(de)			;5f06   ; el paso siguiente
	and a			;5f07
	ret z			;5f08
	call suma_hl		;5f09
	inc de			;5f0c
	inc bc			;5f0d
	jr estalla_casilla		;5f0e
estalla_1:		; Paso 1: el estallido pequeno, en rojo oscuro
	ld bc,0060ch		;5f10   ; sprite 0x0C, color 6
	jr estallido		;5f13
estalla_2:		; Paso 2: el grande, en rojo claro
	ld bc,0091ch		;5f15   ; sprite 0x1C, color 9
	jr estallido		;5f18
estalla_3:		; Paso 3: otra vez el pequeno
	ld bc,0060ch		;5f1a   ; sprite 0x0C, color 6
estallido:		; Los cuatro sprites, uno en cada esquina
	ld a,004h		;5f1d
	ld hl,05fd4h		;5f1f   ; los cuatro sitios
estallido_cuarto:		; Un sprite
	ex af,af'			;5f22
	ld a,d			;5f23
	add a,(hl)			;5f24   ; la Y
	ld d,a			;5f25
	inc hl			;5f26
	ld a,e			;5f27
	add a,(hl)			;5f28   ; la X
	ld e,a			;5f29
	call pon_sprite		;5f2a   ; a la lista de sprites
	ld a,004h		;5f2d
	add a,c			;5f2f   ; el cuarto siguiente
	ld c,a			;5f30
	ex af,af'			;5f31
	inc hl			;5f32
	dec a			;5f33
	jr nz,estallido_cuarto		;5f34
	ret			;5f36
estalla_4:		; Paso 4: la base queda en ruinas; de un enemigo, sus puntos; y las casillas, libres
	ld a,b			;5f37
	cp 004h		;5f38   ; la base
	jr z,estalla_base		;5f3a
	and a			;5f3c   ; el jugador no da puntos
	jr z,estalla_limpia		;5f3d
	ld b,00fh		;5f3f   ; en blanco
	call pon_sprite		;5f41   ; el sprite de los puntos
estalla_limpia:		; Cuatro casillas a cero
	ld bc,00000h		;5f44
estalla_pinta:		; 2x2 en su casilla
	call casilla_de_puntos		;5f47   ; su casilla
	ex de,hl			;5f4a
	ld de,0498ch		;5f4b   ; 2x2
	jp pinta_forma		;5f4e
estalla_base:		; La base rota: los caracteres 0x10-0x13
	ld bc,00110h		;5f51
	jr estalla_pinta		;5f54
estalla_5:		; Pasos 5 y 6: los puntos siguen a la vista si era de clase 1 o 2; los de la clase 3 solo se ven en el paso 4
	ld a,b			;5f56
	cp 001h		;5f57   ; la clase 1
	jr z,estalla_puntos		;5f59
	cp 002h		;5f5b   ; la clase 2
	ret nz			;5f5d   ; base y clase 3: nada
estalla_puntos:		; En blanco
	ld b,00fh		;5f5e
	jp pon_sprite		;5f60
estalla_7:		; Paso 7: se acabo
	ld hl,(0e047h)		;5f63
	ld (hl),000h		;5f66
	ret			;5f68
rompe_0:		; Pared, paso 0: la chispa pequena
	ld bc,00600h		;5f69   ; sprite 0, color 6
	jp pon_sprite		;5f6c
rompe_1:		; Paso 1: la segunda
	ld bc,00a04h		;5f6f   ; sprite 4, color 10
	jp pon_sprite		;5f72
rompe_2:		; Paso 2: la grande
	ld bc,00908h		;5f75   ; sprite 8, color 9
	jp pon_sprite		;5f78
rompe_3:		; Paso 3: se acabo, y el ladrillo cambia
	ld hl,(0e047h)		;5f7b
	ld (hl),000h		;5f7e   ; la ficha, libre
	inc hl			;5f80
	ld a,(hl)			;5f81   ; el rumbo
	ld bc,05eabh		;5f82   ; la punta del disparo
	call suma_bc		;5f85
	ld a,(bc)			;5f88
	add a,d			;5f89   ; la Y
	ld d,a			;5f8a
	inc bc			;5f8b
	ld a,(bc)			;5f8c
	add a,e			;5f8d   ; la X
	ld e,a			;5f8e
	call casilla_de_puntos		;5f8f   ; su casilla
	ex de,hl			;5f92
	ld a,(de)			;5f93
	ld bc,05fdch		;5f94   ; las dos casillas de ese rumbo
	call suma_bc		;5f97
	ld a,(bc)			;5f9a
	call suma_hl		;5f9b   ; la primera casilla
	inc e			;5f9e
	inc e			;5f9f
	inc e			;5fa0
	ld a,(de)			;5fa1   ; lo que queda en la primera
	cp 0ffh		;5fa2   ; no se toca
	jr z,rompe_segunda		;5fa4
	ld (hl),a			;5fa6   ; en RAM y en la VRAM
	call 0004dh		;5fa7   ; BIOS WRTVRM - Writes data in VRAM
rompe_segunda:		; La segunda
	inc bc			;5faa
	ld a,(bc)			;5fab
	call suma_hl		;5fac   ; la segunda
	inc de			;5faf
	ld a,(de)			;5fb0
	cp 0ffh		;5fb1   ; no se toca
	ret z			;5fb3
	ld (hl),a			;5fb4   ; en RAM
	jp 0004dh		;5fb5   ; BIOS WRTVRM - Writes data in VRAM

; ----------------------------------------------------------------------
; DATOS dibujo_crater: Los cuatro caracteres del tanque recien alcanzado
;   0x5fb8..0x5fbc  (4 bytes)
DATA_dibujo_crater:
	defb 054h,056h,055h,057h	; 5fb8

; ----------------------------------------------------------------------
; DATOS tabla_explosion: Los doce pasos de las explosiones: ocho del tanque y
;   cuatro de la pared (0x5EEE)
;   0x5fbc..0x5fd4  (24 bytes)
DATA_tabla_explosion:
	defw 05eefh,05f10h,05f15h,05f1ah	; 5fbc  -> estalla_0 estalla_1 estalla_2 estalla_3
	defw 05f37h,05f56h,05f56h,05f63h	; 5fc4  -> estalla_4 estalla_5 estalla_5 estalla_7
	defw 05f69h,05f6fh,05f75h,05f7bh	; 5fcc  -> rompe_0 rompe_1 rompe_2 rompe_3

; ----------------------------------------------------------------------
; DATOS cuartos_estallido: Lo que se mueve (y, x) para cada uno de los cuatro
;   sprites de un estallido
;   0x5fd4..0x5fdc  (8 bytes)
DATA_cuartos_estallido:
	defb 0f8h,0f8h	; 5fd4
	defb 010h,000h	; 5fd6
	defb 000h,010h	; 5fd8
	defb 0f0h,000h	; 5fda

; ----------------------------------------------------------------------
; DATOS casillas_ladrillo: Las dos casillas de ladrillo que cambia un disparo,
;   por rumbo
;   0x5fdc..0x5fe4  (8 bytes)
DATA_casillas_ladrillo:
	defb 001h,020h	; 5fdc
	defb 000h,001h	; 5fde
	defb 000h,020h	; 5fe0
	defb 020h,001h	; 5fe2

; ----------------------------------------------------------------------
; DATOS sonido_mejora: La mejora del tanque
;   0x5fe4..0x5fee  (10 bytes)
DATA_sonido_mejora:
	defb 032h,0d0h,004h,042h,052h,062h,072h,0c0h,0c0h,0ffh	; 5fe4  2..BRbr...

; ----------------------------------------------------------------------
; DATOS relleno: Relleno a 0xFF
;   0x5fee..0x6000  (18 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5fee  ................
	defb 0ffh,0ffh	; 5ffe
