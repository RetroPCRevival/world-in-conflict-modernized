"""make_exe.py <wic.exe> <out.exe> [documents folder name]
Writes a changed COPY of the player's own wic.exe; the input is never modified.
1. sets the Large Address Aware flag (4 GB instead of 2 GB address space on 64-bit Windows)
2. optional: gives the copy its own Documents folder (default name in the game: World in Conflict; 17 plain characters or fewer)
The output name must contain "wic", otherwise the CPU fix does not load. No copy protection is touched."""
import sys, struct, hashlib, os
TESTED = '41017f352cabd5fb3dc2b4457727c6e32678fdbdd89e881b11a8868edba18ebc'; OFFSET = 0x900d88; OLD = b'World in Conflict'
if len(sys.argv) not in (3, 4): sys.exit(__doc__)
src, out = sys.argv[1:3]; name = sys.argv[3].encode('ascii') if len(sys.argv) > 3 else None
if os.path.exists(out): sys.exit('Output exists already; nothing written.')
if 'wic' not in os.path.basename(out).lower(): sys.exit('The output name must contain "wic".')
b = bytearray(open(src, 'rb').read()); tested = hashlib.sha256(b).hexdigest() == TESTED; print('tested build' if tested else 'NOT the tested build')
pe = struct.unpack_from('<I', b, 0x3c)[0]
if b[:2] != b'MZ' or b[pe:pe + 4] != b'PE\0\0' or struct.unpack_from('<H', b, pe + 4)[0] != 0x14c: sys.exit('Not a 32-bit Windows program.')
c = pe + 22; old = struct.unpack_from('<H', b, c)[0]; struct.pack_into('<H', b, c, old | 0x20); print('characteristics 0x%04x -> 0x%04x' % (old, old | 0x20))
if name:
    if not tested: sys.exit('Folder name: the position is known only for the tested build. Nothing written.')
    if not 0 < len(name) <= 17 or any(ch in b'\\/:*?"<>|' for ch in name): sys.exit('Folder name must be 1-17 valid characters.')
    if b[OFFSET:OFFSET + 18] != OLD + b'\0': sys.exit('Expected text not found. Nothing written.')
    b[OFFSET:OFFSET + 17] = name.ljust(17, b'\0'); print('Documents folder:', name.decode())
open(out, 'wb').write(b); print('written', out, hashlib.sha256(b).hexdigest())
