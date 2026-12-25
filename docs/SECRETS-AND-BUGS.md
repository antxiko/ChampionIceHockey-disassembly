# Secrets and bugs

## The two buttons

**Keep space and GRAPH down for the whole match.** The computer will never shoot or pass again.

It is a bug. To know whether it has just pressed a button, the game looks at **your keys** instead of its own (at 0x4E9F and 0x4EB0). With space down it does not shoot; with GRAPH, it does not pass.

A whole match at PROFESSIONAL doing nothing else ended **0-1**, and it scored that goal by skating the puck in. Touching nothing at all, 0-41.

## The prize

![the prize](imagenes/final_premio.gif)

![NICE](imagenes/premio_nice.png)

*Beat the computer **by five or more**, and she comes out to greet you (`pantalla_15`, 0x6647). Against another person, no.*

## The machine that forgets the R

![ten goals apart](imagenes/descanso_diez_goles.gif)

In the break, a machine crosses the rink writing "2ND PERIOD" and comes back erasing it. If somebody is winning **by ten or more**, it leaves the R behind, and has to come back for it.

![the machine](imagenes/pulidora.png)

*A guess of ours:* it is an ice resurfacer.

## The referee who never appears

![the referee](imagenes/figuras_sin_uso.png)

In the cartridge there are three drawings of a referee **standing and facing you**, with his arms down and raised (`DATA_resto_arbitro`, 0xB864). Nothing uses them: the one in the face-offs is drawn from above.

## The sign that never appears

![the sign](imagenes/letrero_kokowa_sin_uso.png)

*Put together by us.*

"KOKOWA DEMO DESUYO", "this is the demo" in Japanese. There is a routine that writes it and another that erases it (`pantalla_12`, 0x65E7). Neither is ever called.

## The bugs

- **At a hundred goals, zero.** The scoreboard has two digits, and that number decides who wins. *Tested by putting 99 in memory.*
- **A fallen player changes teams** for an instant: after a collision he sometimes comes out in the other's colour.
- **The third skating drawing** is never seen.

And others we have only seen by reading the program:

- To know whether it is close to the puck, the computer compares the row of one with the column of the other.
- When they pass, the blues turn to face **one of the reds**.
- A puck right inside the goalkeeper should stay in his hands. It does not.

## The other copies

![PROSOFT](imagenes/otro_volcado_better.png)

*A 1987 reissue signed "PROSOFT", without Sega's logo.*

![on disk](imagenes/otro_volcado_dsk.png)

![on disk, another](imagenes/otro_volcado_dsk_a.png)

*Two disks with the signature "NEMESIS".*

![Italian](imagenes/otro_volcado_cinta.png)

*An Italian tape from 1990, with a bite out of the lettering.*

![in Spanish](imagenes/otro_volcado_wave.png)

*And a translation into Spanish.*
