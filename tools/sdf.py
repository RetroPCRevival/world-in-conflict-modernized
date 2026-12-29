"""World in Conflict .sdf reader (read-only).  list: sdf.py list <gamedir> [regex]   extract: sdf.py x <gamedir> <outdir> <regex>"""
import sys, struct, zlib, os, re, glob
def cstr(b, o): return b[o:b.index(b'\0', o)].decode('latin1')
def toc(path):
    with open(path, 'rb') as f:
        h = f.read(8); assert h[:4] == b'RYS\n', path
        f.seek(struct.unpack('<I', h[4:])[0]); us, cs = struct.unpack('<II', f.read(8))
        raw = f.read(cs & 0x3fffffff); t = zlib.decompress(raw) if cs >> 30 else raw
    n = struct.unpack_from('<I', t, 0)[0]
    for i in range(n):
        _, r = struct.unpack_from('<II', t, 4 + 8 * i)
        crc, usz, csz, off, dn = struct.unpack_from('<5I', t, r)
        d = cstr(t, dn); nm = cstr(t, r + 20)
        yield (d + '/' + nm if d else nm), usz, csz & 0x3fffffff, bool(csz >> 30), off
def read(path, e):
    with open(path, 'rb') as f:
        f.seek(e[4]); b = f.read(e[2])
    if not e[3]: return b
    o = b''                       # large .dds are stored as several zlib streams (header kept elsewhere: result is 128 bytes short)
    while b:
        d = zlib.decompressobj(); o += d.decompress(b); b = d.unused_data
    return o
def archives(g): return sorted(glob.glob(os.path.join(g, '*.sdf')), key=lambda p: (('loc' in os.path.basename(p)), int(re.sub(r'\D', '', os.path.basename(p)))))
if __name__ == '__main__':
    g = sys.argv[2]; rx = re.compile(sys.argv[-1] if len(sys.argv) > 3 else '.', re.I)
    for p in archives(g):
        for e in toc(p):
            if rx.search(e[0]):
                if sys.argv[1] == 'list': print('%s\t%d\t%s' % (os.path.basename(p), e[1], e[0]))
                else:
                    o = os.path.normpath(os.path.join(sys.argv[3], os.path.basename(p)[:-4], e[0])); assert o.startswith(os.path.normpath(sys.argv[3]))
                    os.makedirs(os.path.dirname(o), exist_ok=True); open(o, 'wb').write(read(p, e))
