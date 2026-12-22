# Tank Battalion - commented disassembly

*(También [en español](README.es.md).)*

The commented disassembly of **Tank Battalion** (Namcot, 1984) for the MSX: an 8 KB cartridge.

- **100 %** of the binary explained: 5,452 bytes of code and 2,740 of named data; not one byte unassigned.
- **50.2 %** of the instructions commented, 341 routines and labels.
- The listing reassembles into the dump **byte for byte** (`make verify`).
- Every picture and sound comes from reading the ROM or running it on a Z80 written in Python (`make imagenes`, `make gif`, `make musica`); the maps, the graphics, the difficulty tables and the tunes read from the ROM are checked against the running cartridge.
- A complete map that no round uses, a misspelt name in the header and two instructions missing from the sound engine are in [SECRETS AND BUGS](docs/SECRETS-AND-BUGS.md).

The site: <https://antxiko.github.io/TankBattalion-disassembly/>
(in Spanish: <https://antxiko.github.io/TankBattalion-disassembly/es/>).

## Rebuilding it

The ROM image is not distributed. Put yours in the root as `tankbattalion.rom` (sha1 `5bbcbd47...`) and run `make`. The details are in [UNDER THE HOOD](docs/UNDER-THE-HOOD.md).

## Legal

The game belongs to Namco (Bandai Namco) and its rights holders. The licence in `LICENSE` covers only the tools, comments, analysis and documentation here. See [LEGAL-NOTICE.md](LEGAL-NOTICE.md).
