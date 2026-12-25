#!/usr/bin/env python3
"""EL CONTENIDO de la web de este juego: lo unico que es de este juego. Las cifras las comprueba tests/test_web.py."""

NOMBRE = 'Champion Ice Hockey'
EDITOR = 'Sega'
ANIO = 1986
REPOSITORIO = 'https://github.com/antxiko/ChampionIceHockey-disassembly'
SHA1 = 'ebb46dd4cf36407ad82d9f50d9bef3e938dc144e'
TAM = 32768
CODIGO = 14449
DATOS = 18319
RUTINAS = 844
INSTRUCCIONES = 6704
COMENTARIOS = 3409


def densidad(idioma):
    """El porcentaje comentado, con la coma o el punto de cada idioma."""
    d = "%.1f" % (100.0 * COMENTARIOS / INSTRUCCIONES)
    return d.replace(".", ",") if idioma == "es" else d


PIE_LEGAL = {'es': '<em>Champion Ice Hockey</em> es un juego de Sega de 1986 para MSX. Todos los derechos sobre el juego siguen siendo de '
       'sus titulares. Este trabajo es de preservaci&oacute;n, estudio y documentaci&oacute;n, y la imagen del original no se '
       'distribuye.',
 'en': '<em>Champion Ice Hockey</em> is a 1986 Sega game for the MSX. All rights in the game remain with their holders. This is '
       'preservation, study and documentation work, and the image of the original is not distributed.'}

PORTADA = {'es': {'titulo': 'Champion Ice Hockey - desensamblado comentado',
        'claim': 'Hockey sobre hielo, tres contra tres. Aqu&iacute; est&aacute; la pista entera, <b>desde d&oacute;nde entra un '
                 'tiro y desde d&oacute;nde no entra nunca</b>, y c&oacute;mo juega el ordenador en cada nivel. Y su secreto: '
                 '<b>deja apretados los dos botones</b> y no volver&aacute; a tirar ni a pasar. Adem&aacute;s, <b>un '
                 '&aacute;rbitro que no sale</b> y un letrero en japon&eacute;s que se qued&oacute; dentro.',
        'ficha': ['Sega - <b>(c) 1986</b>',
                  'editado por <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Volcado <b>ebb46dd4...</b>'],
        'aviso': '<b>Aqu&iacute; no hay capturas de otro emulador.</b> Cada imagen sale de <b>leer la ROM</b> o de '
                 '<b>ejecutarla</b> en un emulador nuestro. Los partidos est&aacute;n jugados solo con las teclas.'},
 'en': {'titulo': 'Champion Ice Hockey - commented disassembly',
        'claim': 'Ice hockey, three against three. Here is the whole rink, <b>where a shot goes in from and where it never '
                 'does</b>, and how the computer plays at each level. And its secret: <b>keep both buttons down</b> and it will '
                 'never shoot or pass again. Plus <b>a referee who never appears</b> and a sign in Japanese that was left '
                 'inside.',
        'ficha': ['Sega - <b>(c) 1986</b>',
                  'published by <b>Pony Canyon</b>',
                  '<b>32 KB</b>',
                  '<b>MSX</b>',
                  'Dump <b>ebb46dd4...</b>'],
        'aviso': '<b>There are no screenshots from another emulator here.</b> Every picture comes from <b>reading the ROM</b> or '
                 '<b>running it</b> on an emulator of ours. The matches are played with the keys alone.'}}

PAGINAS = [[('THE-GAME.html',
   'EL-JUEGO.html',
   'The game',
   'El juego',
   'the controls, the puck, the bumps and the rules',
   'los mandos, el disco, los choques y las reglas'),
  ('THE-GOAL.html',
   'EL-GOL.html',
   'The goal',
   'El gol',
   'where a shot goes in from, and how to use the goalkeeper',
   'desde d&oacute;nde entra un tiro, y c&oacute;mo usar al portero'),
  ('THE-COMPUTER.html',
   'EL-ORDENADOR.html',
   'The computer',
   'El ordenador',
   'how it plays at each of the three levels',
   'c&oacute;mo juega en cada uno de los tres niveles'),
  ('THE-PICTURES.html',
   'LOS-DIBUJOS.html',
   'The pictures',
   'Los dibujos',
   'the rink, the players, the goalkeepers and the endings',
   'la pista, los jugadores, los porteros y los finales'),
  ('THE-SOUND.html',
   'EL-SONIDO.html',
   'The sound',
   'El sonido',
   'the five tunes and the effects, in MP3',
   'las cinco m&uacute;sicas y los efectos, en MP3'),
  ('THE-TEXTS.html', 'LOS-TEXTOS.html', 'The texts', 'Los textos', 'all of them, translated', 'todos, traducidos')],
 [('SECRETS-AND-BUGS.html',
   'SECRETOS-Y-FALLOS.html',
   'Secrets and bugs',
   'Secretos y fallos',
   'the two buttons, the machine that forgets the R, the hidden referee and the bugs',
   'los dos botones, la m&aacute;quina que se deja la R, el &aacute;rbitro oculto y los fallos')],
 [('UNDER-THE-HOOD.html',
   'POR-DENTRO.html',
   'Under the hood',
   'Por dentro',
   'rebuilding the ROM, the figures and the memory',
   'rehacer la ROM, las cifras y la memoria')]]

VIEJAS = {}

LOGOTIPO = 'pantalla_titulo.png'
