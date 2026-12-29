"""make_shaders.py <game copy folder> <work folder>
Extracts the needed shaders from the player's OWN game archives, applies the edits and writes <work folder>/wic70.sdf.
Contains no lines of the game's shader source: each line to change is recognised by a checksum, read from the player's own files and changed there.
Stops if a line is not found the expected number of times (different game build)."""
import hashlib, os, re, sys, glob, subprocess
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import mksdf
if len(sys.argv) != 3: sys.exit(__doc__)
game, work = sys.argv[1:]; EX = os.path.join(work, 'extracted'); OUT = os.path.join(work, 'edited')
if os.path.exists(EX) or os.path.exists(OUT): sys.exit('Use a new, empty work folder.')
if os.path.exists(os.path.join(game, 'wic70.sdf')): sys.exit('wic70.sdf is already in the game folder: move it out first, so the original shaders are read.')
os.makedirs(work, exist_ok=True); subprocess.run([sys.executable, os.path.join(H, 'sdf.py'), 'x', game, EX, r'^surfaces/.*\.sur$'], check=True)
def latest(n): return max(glob.glob(os.path.join(EX, 'wic*', *n.split('/'))), key=lambda f: int(re.search(r'extracted.wic(\d+)', f).group(1)))
def split(l):      # indentation, code, trailing blanks and comment
    c = l.split('//', 1)[0]; code = c.strip(); i = c.index(code) if code else 0
    return l[:i], code, l[i + len(code):]
def mark(l): return hashlib.sha256(split(l)[1].encode('latin1')).hexdigest()[:16]
def load(n): return open(latest(n), encoding='latin1', newline='').read().replace('\r\n', '\n').split('\n')
def edit(n, *E, section=None):
    L = load(n); a, b = 0, len(L)
    if section: M = [mark(l) for l in L]; a, b = (M.index(x) for x in section)
    for key, count, change in E:
        hits = [i for i in range(a, b) if mark(L[i]) == key]
        if len(hits) != count: sys.exit('%s: line %s found %d times, expected %d (different game build?). No archive written.' % (n, key, len(hits), count))
        for i in hits: pre, code, post = split(L[i]); L[i] = pre + change(code) + post
    o = os.path.join(OUT, *n.split('/')); os.makedirs(os.path.dirname(o), exist_ok=True); open(o, 'w', encoding='latin1', newline='').write('\n'.join(L).replace('\n', '\r\n')); print(n, len(E), 'edits')
def value(old, new): return lambda c: c.replace(old, new)
def before(new): return lambda c: new + c
# shadows reach 1400 units instead of 400; the constant 77341.625 lets the add-on recognise this pass
CONTACT = """@ifdef DX10_RENDER
				{	// fine sun shadows: march from the visible surface towards the sun through the depth picture
					float3 rayC = aVSOut.myUV2.xyz; float3 rx = ddx(aVSOut.myUV2.xyz); float3 ry = ddy(aVSOut.myUV2.xyz); float2 ux = ddx(aVSOut.myUV0.xy); float2 uy = ddy(aVSOut.myUV0.xy);
					float3 fwd = normalize(cross(rx, ry)); fwd *= sign(dot(fwd, rayC)); float3 sunDir = normalize(cross(setConstant4.xyz, setConstant5.xyz)); sunDir *= sign(sunDir.y);
					float3 rel = rayC * depth; float3 nrm = normalize(cross(ddx(rel), ddy(rel))); nrm *= -sign(dot(nrm, rayC));
					float reach = 1.2 + depth * 0.022; float jit = frac(52.9829189 * frac(dot(floor(aVSOut.myUV0.xy / float2(abs(ux.x) + abs(uy.x), abs(ux.y) + abs(uy.y))), float2(0.06711056, 0.00583715))));
					float hit = 0.0;
					for (int i = 0; i < 20; i++)
					{
						float t = (i + jit + 0.3) / 20.0; float3 q = rel + nrm * depth * 0.0012 + sunDir * reach * t * t; float qz = dot(q, fwd); float3 dq = q / qz - rayC;
						float2 suv = aVSOut.myUV0.xy + ux * (dot(dq, rx) / dot(rx, rx)) + uy * (dot(dq, ry) / dot(ry, ry));
						float dz = qz - tex2Dlod(sampler2, float4(suv, 0.0, 0.0)).r * 10000.0;
						if (dz > depth * 0.0012 && dz < 0.8 + reach * 0.45) hit = max(hit, 1.0 - t * t * t);
					}
					shadowStrength = max(shadowStrength, hit * 0.9 * saturate(dot(nrm, sunDir) * 6.0) * saturate((900.0 - depth) * 0.002));
				}
				@endif
				"""
edit('surfaces/game/postfx_softshadows.sur',
    ('a420aaea5071e3b6', 1, before(CONTACT)),
    ('462f2897e6cb0ac2', 1, lambda c: re.sub(r'= (\w+);', r'= depth < 77341.625 ? \1 : 0.0;', c)),
    ('f4c11d6dc7b35f66', 1, lambda c: c.replace('400', '1400').replace('0.005', '0.0015')),
    section=('0ca109e30af46b5c', 'c973fbfeadd11cfa'))
# terrain: relief from the detail textures, stronger detail
RELIEF = '''half2 reliefStep = half2(0.0028, 0.0020);
				half reliefDetail = dot(details1.xyz, mtrlweights0.xyz) + dot(details2.xy, mtrlweights1.xy);
				reliefDetail -= dot(tex2D(sampler0, aVSOut.myUV2 + reliefStep).xyz, mtrlweights0.xyz) + dot(tex2D(sampler1, aVSOut.myUV3 + reliefStep).xy, mtrlweights1.xy);
				details = 0.5 + (details - 0.5) * 1.12 + clamp(reliefDetail * 0.55, -0.08, 0.10);
				'''
edit('surfaces/game/map_renderer.sur', ('120ed6f8891a7424', 1, lambda c: RELIEF + re.sub(r', (\w+),', r', max(\1, 0.05),', c, count=1)))
# surfaces: deeper relief, tighter highlight on top of the soft one, sky sheen at grazing angles (view direction rebuilt from half vector and light)
SHEEN = '''half3 hv = normalize(aVSOut.myTsHalf.xyz); half3 lv = normalize(tsLight.xyz); half3 vv = normalize(2.0 * dot(hv, lv) * hv - lv);
		half sheen = pow(1.0 - saturate(dot(normal.xyz, vv)), 4.0);
		'''
edit('surfaces/normalmap_units.sur',
    ('c64d0e0afbe5feef', 1, value('2.5', '3.8')),
    ('21d0a22d363cc001', 1, value('2.5', '3.8')),
    ('f291e0e74e08748f', 1, lambda c: SHEEN + re.sub(r'(pow\(\w+, )16\.0\)', r'(\g<0> + \g<1>90.0) * 1.6)', c)),
    ('c25781900f059396', 1, before('extras.rgb += (specmap.rgb * 0.8 + 0.05) * sheen * setConstant1.rgb * 1.8;\n\t\t\t')))
edit('surfaces/normalmap_ob_spec_mask_h2n_rad.sur', ('f229677dfe2e0da5', 1, value('2.5', '3.8')), ('238d51ff52433a15', 1, value('5.0', '7.0')))
edit('surfaces/normalmap_ob_spec_mask_h2n.sur')      # packed unchanged, as in the tested set: the tested build has no matching line here
edit('surfaces/roads.sur', ('1f8a9d377f1c47e9', 1, value('2.5', '4.0')), ('2d62f9b538f1f94b', 1, value('2.5', '4.0')))
# water: finer ripples, stronger and clearer reflection, brighter sun glitter
RIPPLES = '''half3 fine0 = tex2D(s2d_normals, aVSOut.myUV02.xy * 3.7 + aVSOut.myUV13.wz * 0.31) * 0.5 - 0.25; half3 fine1 = tex2D(s2d_normals, aVSOut.myUV13.xy * 4.3 - aVSOut.myUV02.wz * 0.27) * 0.5 - 0.25;
					normal += (fine0 + fine1) * dot(rippleScale, half4(0.25, 0.25, 0.25, 0.25)) * 0.9 * saturate(260.0 / (aVSOut.myPointToCamera.w + 60.0));
					'''
edit('surfaces/game/wicwater.sur',
    ('8314d6cb35dad991', 1, before(RIPPLES)),
    ('2ff79bff39034421', 1, lambda c: re.sub(r'clamp\((\w+),', r'clamp(\1 * 1.25 + 0.06,', c)),
    ('76e2bf0fc119e0aa', 1, value(';', ' * 1.5;')))
mksdf.build(OUT, os.path.join(work, 'wic70.sdf'))
