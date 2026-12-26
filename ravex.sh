#!/usr/bin/env bash
# المرحلة 1: جلب كود modrinth/code وتحويل الهوية إلى Ravex
set -euo pipefail
SHA=40db6f53103793ff08b8b725e09094a7091bba91
[ -e apps ] && { echo "مجلد apps موجود، توقفت حتى ما أمسح شي"; exit 1; }
t=$(mktemp -d); git -C "$t" init -q
git -C "$t" fetch -q --depth 1 https://github.com/modrinth/code.git $SHA
git -C "$t" archive FETCH_HEAD | tar -x --exclude=.github --exclude=.idea

python3 - <<'PY'
import glob, json, os, shutil, struct, zlib, base64
def w(p, s, m='w'):
    with open(p, m) as f: f.write(s)
shapes = [('ff5c7a','14,10 24,10 24,54 14,48'), ('ff8fa3','24,10 42,10 52,20 24,20'),
  ('e0365a','52,20 52,30 42,38 42,24 38,20'), ('ff5c7a','24,30 42,30 42,38 24,38'), ('b92547','29,38 41,38 53,54 41,54')]
body = '<rect width="64" height="64" rx="14" fill="#1f1418"/>' + ''.join(f'<polygon points="{p}" fill="#{c}"/>' for c, p in shapes)
svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">{body}</svg>\n'
F = 'apps/frontend/src/'

# الصور المحمية
for p in glob.glob('packages/assets/branding/**/*.svg', recursive=True) + [F+'assets/images/logo.svg', F+'assets/images/404.svg']:
    w(p, svg)
blank = base64.b64decode('UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==')
for p in glob.glob('packages/assets/branding/**/*.webp', recursive=True): w(p, blank, 'wb')

# مكونات اللوگو
mark = f'<template>\n\t<svg viewBox="0 0 64 64" role="img" aria-label="Ravex" height="1em">{body}</svg>\n</template>\n'
text = '<template>\n\t<svg viewBox="0 0 120 32" role="img" aria-label="Ravex" height="1em"><text x="0" y="25" font-size="30" font-weight="800" font-family="system-ui, sans-serif" fill="currentColor">Ravex</text></svg>\n</template>\n'
for p in [F+'components/brand/LogoAnimated.vue', F+'components/brand/ModrinthServersIcon.vue', 'packages/ui/src/components/brand/AnimatedLogo.vue']: w(p, mark)
for p in [F+'components/brand/TextLogo.vue', 'packages/ui/src/components/brand/TextLogo.vue']: w(p, text)

# favicon (يرسم PNG بدون مكتبات)
def inside(x, y, pts):
    r = False
    for i in range(len(pts)):
        (a, b), (c, d) = pts[i], pts[i-1]
        if (b > y) != (d > y) and x < (c-a)*(y-b)/(d-b)+a: r = not r
    return r
polys = [(c, [tuple(map(int, q.split(','))) for q in p.split()]) for c, p in shapes]
raw = b''
for y in range(32):
    raw += b'\0'
    for x in range(32):
        col = '1f1418'
        for c, pts in polys:
            if inside(2*x+1, 2*y+1, pts): col = c
        raw += bytes.fromhex(col)
chunk = lambda k, d: struct.pack('>I', len(d))+k+d+struct.pack('>I', zlib.crc32(k+d))
png = b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR', struct.pack('>IIBBBBB', 32, 32, 8, 2, 0, 0, 0))+chunk(b'IDAT', zlib.compress(raw))+chunk(b'IEND', b'')
ico = struct.pack('<HHHBBBBHHII', 0, 1, 1, 32, 32, 0, 0, 1, 24, len(png), 22)+png
pub = F+'public/'
for p in glob.glob(pub+'**/favicon*', recursive=True) + glob.glob(pub+'dev-favicons/*'):
    if p.endswith('.png'): w(p, png, 'wb')
    elif p.endswith('.ico'): w(p, ico, 'wb')
    elif p.endswith('.svg'): w(p, svg)

# أخبار وإعلانات Modrinth
for d in [pub+'news', 'packages/blog/public']:
    for root, _, files in os.walk(d):
        for n in files:
            p = os.path.join(root, n)
            if n.endswith(('.png', '.jpg', '.jpeg', '.webp', '.svg')): w(p, png if n.endswith('.png') else blank if n.endswith('.webp') else svg.encode(), 'wb')
if os.path.exists(pub+'ads.txt'): os.remove(pub+'ads.txt')
w(pub+'inmobi.js', '')

# الاسم في نصوص الترجمة
def ren(o):
    if isinstance(o, dict): return {k: ren(v) if k != 'message' else v.replace('Modrinth', 'Ravex') for k, v in o.items()}
    return o
for p in glob.glob(F+'locales/*/*.json') + glob.glob('packages/ui/src/locales/*/*.json'):
    with open(p) as f: d = json.load(f)
    w(p, json.dumps(ren(d), ensure_ascii=False, indent='\t')+'\n')
p = pub+'opensearch.xml'
s = open(p).read(); w(p, s.replace('Modrinth', 'Ravex'))

w(F+'components/ui/ModrinthFooter.vue', '''<template>
	<footer class="border-0 border-t border-solid border-divider px-6 py-8 text-center text-sm text-secondary">
		<p>Data and files come from <a class="text-link" href="https://modrinth.com">Modrinth</a>. Ravex is not affiliated with or endorsed by Modrinth. Each project belongs to its authors.</p>
		<p>NOT AN OFFICIAL MINECRAFT SERVICE. NOT APPROVED BY OR ASSOCIATED WITH MOJANG OR MICROSOFT.</p>
		<p><a class="text-link" href="https://github.com/Ravex0/games">Source code</a> (AGPL-3.0). Modified from modrinth/code.</p>
	</footer>
</template>
''')
w('NOTICE-RAVEX.md', '# Ravex\nModified in December 2026 from https://github.com/modrinth/code. Each package keeps its original license.\n')
PY
echo "تم. راجع: git status"
