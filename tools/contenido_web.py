#!/usr/bin/env python3
"""EL CONTENIDO de la web de este cartucho: lo unico que es de este juego.

jekyll.py y make_web.py son la maquinaria y no llevan dentro el nombre de
ningun juego: lo leen de aqui.

Las cifras estan medidas con las herramientas de tools/: CODIGO y DATOS los imprime tools/presupuesto.py
(make sanity), sobre los 8 KB del cartucho; INSTRUCCIONES, COMENTARIOS y RUTINAS los da tools/densidad.py
(make densidad: "de N" rutinas, "N instrucciones, M comentarios").
"""

NOMBRE = "Tank Battalion"
EDITOR = "Namcot"
ANIO = 1984
REPOSITORIO = "https://github.com/antxiko/TankBattalion-disassembly"
SHA1 = "5bbcbd47f05a2742cfb0cad88856eb2df6e469fe"          # tankbattalion.rom

CODIGO = 5452
DATOS = 2740
RUTINAS = 341
INSTRUCCIONES = 2999
COMENTARIOS = 1505


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {
    "es": "<em>Tank Battalion</em> es una recreativa de Namco de 1980; esta versi&oacute;n para MSX la public&oacute; "
          "Namcot en 1984 en un cartucho de 8 KB. Todos los derechos sobre el juego siguen siendo de sus titulares. "
          "Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen de la ROM no se "
          "distribuye.",
    "en": "<em>Tank Battalion</em> is a 1980 Namco arcade game; this MSX version was published by Namcot in 1984 on an "
          "8 KB cartridge. All rights in the game remain with their holders. This is preservation, study and "
          "documentation work, and the ROM image is not distributed.",
}

PORTADA = {
    "es": dict(
        titulo="Tank Battalion - desensamblado comentado",
        claim="Un tanque, un &aacute;guila que defender y veinte tanques enemigos por ronda entre paredes de ladrillo "
              "que se rompen a trozos. El cartucho entero, 8 KB, desmontado y comentado: tres corrutinas con su "
              "propia pila, un mapa que ocupa la misma direcci&oacute;n en la RAM y en la VRAM, tanques dibujados en "
              "un solo rumbo y girados al empezar, la regla que da la mejora del tanque, un mapa completo que ninguna "
              "ronda usa y un nombre mal escrito en la cabecera. Todas las im&aacute;genes y los sonidos salen de "
              "leer la ROM o de ejecutarla.",
        ficha=["Namcot - <b>(c) 1984</b> (recreativa de Namco, 1980)",
               "Cartucho de <b>8 KB</b>", "<b>MSX</b>", "Volcado <b>5bbcbd47...</b>"],
        aviso="<b>Aqu&iacute; no hay capturas.</b> Cada imagen sale de <b>leer la ROM</b> o de <b>ejecutarla</b> en un "
              "Z80 escrito en Python; los gr&aacute;ficos, los mapas, los textos y las melod&iacute;as "
              "le&iacute;dos de la ROM, cotejados con el cartucho en marcha.",
    ),
    "en": dict(
        titulo="Tank Battalion - commented disassembly",
        claim="One tank, an eagle to defend and twenty enemy tanks per round among brick walls that crumble piece by "
              "piece. The whole cartridge, 8 KB, taken apart and commented: three coroutines with a stack each, a map "
              "that sits at the same address in RAM and in VRAM, tanks drawn facing one way and rotated at the start, "
              "the rule behind the tank upgrade, a complete map that no round uses and a misspelt name in the header. "
              "Every picture and sound comes from reading the ROM or running it.",
        ficha=["Namcot - <b>(c) 1984</b> (Namco arcade, 1980)",
               "<b>8 KB</b> cartridge", "<b>MSX</b>", "Dump <b>5bbcbd47...</b>"],
        aviso="<b>There are no screenshots here.</b> Every picture comes from <b>reading the ROM</b> or <b>running it</b> "
              "on a Z80 written in Python; the graphics, the maps, the texts and the tunes read from the ROM, "
              "checked against the running cartridge.",
    ),
}

PAGINAS = [
    [("THE-GAME.html", "LA-PARTIDA.html", "The game", "La partida",
      "the controls, a game played in our emulator, the three enemy tanks, the points, the upgrade and the rounds",
      "los mandos, una partida jugada en nuestro emulador, los tres tanques enemigos, los puntos, la mejora y las "
      "rondas"),
     ("THE-MAPS.html", "LOS-MAPAS.html", "The maps", "Los mapas",
      "the six maps drawn from the ROM, the open rounds, the bricks and the map that no round uses",
      "los seis mapas dibujados desde la ROM, las rondas sin paredes, los ladrillos y el mapa que ninguna ronda usa"),
     ("THE-SPRITES.html", "LOS-DIBUJOS.html", "The graphics", "Los dibujos",
      "the six tanks, the sprites, the eagle and the character sets",
      "los seis tanques, los sprites, el &aacute;guila y los juegos de caracteres"),
     ("THE-TEXTS.html", "LOS-TEXTOS.html", "The texts", "Los textos",
      "every text in the ROM, translated", "todos los textos de la ROM, traducidos"),
     ("THE-SOUND.html", "EL-SONIDO.html", "The sound", "El sonido",
      "the seven sounds, in MP3, and the engine that plays them",
      "los siete sonidos, en MP3, y el motor que los toca")],
    [("SECRETS-AND-BUGS.html", "SECRETOS-Y-FALLOS.html", "Secrets and bugs", "Secretos y fallos",
      "the unused map, the misspelt name, two missing instructions in the sound engine, randomness that always "
      "starts the same",
      "el mapa sin uso, el nombre mal escrito, dos instrucciones que faltan en el sonido, un azar que siempre "
      "empieza igual")],
    [("UNDER-THE-HOOD.html", "POR-DENTRO.html", "Under the hood", "Por dentro",
      "rebuilding the ROM, the coroutines, the frame, how the enemies think, the RAM and the tools",
      "rehacer la ROM, las corrutinas, el cuadro, c&oacute;mo piensan los enemigos, la RAM y las herramientas")],
]

# Repositorio nuevo: no hay paginas viejas que redirigir.
VIEJAS = {}

LOGOTIPO = "titulo.png"
