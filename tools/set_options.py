"""set_options.py <path to the COPY's Game Options.txt> key=value ...   changes only the named lines; keeps a one-time backup beside the file"""
import sys, os, re, shutil
if len(sys.argv) < 3: sys.exit(__doc__)
p = sys.argv[1]; s = open(p, encoding='utf-8-sig', newline='').read()
for a in sys.argv[2:]:
    k, v = a.split('=', 1); s, n = re.subn(r'(?m)^%s [^\r\n]*' % re.escape(k), lambda m: k + ' ' + v, s)
    if n != 1: sys.exit('%s found %d times; nothing written.' % (k, n))
if not os.path.exists(p + '.backup'): shutil.copyfile(p, p + '.backup')
open(p, 'w', encoding='utf-8', newline='').write(s); print('set', *sys.argv[2:])
