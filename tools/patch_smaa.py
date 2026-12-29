"""patch_smaa.py <MartysMods_SMAA.fx>   changes two settings in the player's own download of iMMERSE SMAA (the file itself is not redistributed).
Needed because the effect runs in the middle of the frame, where automatic sRGB conversion does not happen: without this, dark lines appear round every edge."""
import re, sys
p = sys.argv[1]; s = open(p, encoding='utf-8', newline='').read()
for name, pattern in (('colour input sampler', r'(sampler\s+sColorInputTexLinear\s*\{[^}]*?\bSRGBTexture\s*=\s*)true'), ('sRGB output', r'(\bSRGBWriteEnable\s*=\s*)true')):
    s, n = re.subn(pattern, r'\1false', s)
    if n != 1: sys.exit('%s: found %d times, expected 1 (other version, or already patched?). Nothing written.' % (name, n))
open(p, 'w', encoding='utf-8', newline='').write(s); print('patched')
