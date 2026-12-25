# Champion Ice Hockey - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Champion Ice Hockey** (Sega / Pony Canyon, 1986) for the MSX, a 32 KB cartridge.

- **100 %** of the binary explained: 14,449 bytes of code and 18,319 of named data; not one byte unassigned.
- **50.9 %** of the instructions commented, 844 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- The whole rink, the controls and the rules it applies: [THE GAME](docs/THE-GAME.md). Where a shot goes in from: [THE GOAL](docs/THE-GOAL.md).
- The two keys that cancel the computer out and other finds: [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).
- Every picture and sound comes from reading the ROM or running it on an MSX emulated by us.

The site: <https://antxiko.github.io/ChampionIceHockey-disassembly/>
(in Spanish: <https://antxiko.github.io/ChampionIceHockey-disassembly/es/>).

## Rebuilding it

The image of the original is not distributed. Put yours in the root as `icehockey.rom` (sha1 `ebb46dd4...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
