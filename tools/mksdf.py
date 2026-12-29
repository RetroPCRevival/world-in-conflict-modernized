"""mksdf.py <srcdir> <out.sdf>   packs srcdir (paths = game paths) into a World in Conflict archive, then reads it back and compares"""
import sys, os, struct, zlib, time
def build(src, out):
    F = {}
    for r, _, fs in os.walk(src):
        for f in fs: p = os.path.join(r, f); d = open(p, 'rb').read(); F[os.path.relpath(p, src).replace('\\', '/').lower()] = d.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n') if f.lower().endswith('.sur') else d     # the game crashes (0x006ce850) on .sur files without Windows line endings
    E = sorted((zlib.adler32(n.upper().encode()), n, d) for n, d in F.items()); assert len({e[0] for e in E}) == len(E), 'name hash clash'
    body = bytearray(b'RYS\n\0\0\0\0'); ent = []; stamp = int(time.time()) - 946684800     # file dates count from 2000
    for h, n, d in E: z = zlib.compress(d, 9); ent.append((h, n, len(d), len(z), len(body))); body += z
    dirs = {''}
    for e in ent:
        d = os.path.dirname(e[1])
        while d: dirs.add(d); d = os.path.dirname(d)
    D = sorted((zlib.adler32(d.upper().encode()), d) for d in dirs); assert len({x[0] for x in D}) == len(D), 'folder hash clash'
    pad = lambda b: b + b'\0' * (-len(b) % 4); base = 4 + 8 * len(ent) + 4 + 8 * len(D); blob = b''; pos = {}
    for _, d in D: pos[d] = base + len(blob); blob += pad(d.encode() + b'\0')
    idx = b''; recs = b''; rpos = {}; r0 = base + len(blob)
    for h, n, us, cs, off in ent:
        rpos[n] = r0 + len(recs); idx += struct.pack('<II', h, rpos[n]); recs += pad(struct.pack('<5I', stamp, us, cs | 0x40000000, off, pos[os.path.dirname(n)]) + os.path.basename(n).encode() + b'\0')
    didx = b''                                                    # folder table: sub-folder names, then file records
    for h, d in D:
        subs = [x for x in sorted(dirs) if x and os.path.dirname(x) == d]; fs = [n for _, n, *_ in ent if os.path.dirname(n) == d]
        didx += struct.pack('<II', h, r0 + len(recs)); recs += struct.pack('<I', len(subs)) + b''.join(struct.pack('<I', pos[x] + len(x) - len(os.path.basename(x))) for x in subs) + struct.pack('<I', len(fs)) + b''.join(struct.pack('<I', rpos[n]) for n in fs)
    toc = struct.pack('<I', len(ent)) + idx + struct.pack('<I', len(D)) + didx + blob + recs; zt = zlib.compress(toc, 9); struct.pack_into('<I', body, 4, len(body))
    a = zlib.compress(b'\xff' * 4); b = zlib.compress(b'\0' * 8 * len(ent))                  # empty DDS-header tables
    body += struct.pack('<II', len(toc), len(zt) | 0x40000000) + zt + struct.pack('<7I', len(ent), 0, 4, len(a) | 0x40000000, 0, 8 * len(ent), len(b) | 0x40000000) + a + b
    open(out, 'wb').write(body); import sdf
    back = {e[0]: sdf.read(out, e) for e in sdf.toc(out)}; assert back == F; print('packed', len(F), 'files', len(body), 'bytes, read-back identical')
if __name__ == '__main__': build(sys.argv[1], sys.argv[2])
