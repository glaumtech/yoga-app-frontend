"""Renders every page of a guide PDF and checks what a reader would notice.
   python check_pdf.py <file.pdf> <output dir>      (needs pymupdf, pillow)"""
import re, sys
from pathlib import Path
import fitz
from PIL import Image

pdf, out = Path(sys.argv[1]), Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
doc = fitz.open(pdf)
bad, links, images = [], set(), 0
shots = []
for i, page in enumerate(doc):
    n, r = i + 1, page.rect
    if abs(r.width - 595.28) > 1 or abs(r.height - 841.89) > 1:
        bad.append(f'p{n}: not A4 {r}')
    text = page.get_text()
    if re.search('[\ue000-\uf8ff\ufffd]', text):
        bad.append(f'p{n}: text layer has private or replacement characters')
    for b in page.get_text('dict')['blocks']:
        x0, y0, x1, y1 = b['bbox']
        if x0 < 0 or x1 > r.width + 1 or y1 > r.height + 1 or y0 < -1:
            bad.append(f'p{n}: content outside the page {[round(v) for v in b["bbox"]]}')
        images += b['type'] == 1
    for l in page.get_links():
        links.add(l.get('uri') or f"page {l.get('page', -1) + 1}")
    if n > 1 and str(n) not in text:
        bad.append(f'p{n}: no page number')
    if len(text) < 60 and n > 1:
        bad.append(f'p{n}: almost empty')
    pix = page.get_pixmap(dpi=100)
    shots.append(Image.frombytes('RGB', (pix.width, pix.height), pix.samples))
    # How much of the text area is used, to spot bad page breaks.
    ys = [b['bbox'][3] for b in page.get_text('dict')['blocks'] if b['bbox'][3] < r.height - 50]
    if ys and max(ys) < r.height * .5 and n > 2:
        print(f'  p{n}: only {max(ys) / r.height:.0%} filled')
for k in range(0, len(shots), 6):
    part = shots[k:k + 6]
    w, h = part[0].size
    sheet = Image.new('RGB', (w * 3 + 20, (h + 10) * ((len(part) + 2) // 3)), '#777')
    for j, im in enumerate(part):
        sheet.paste(im, (j % 3 * (w + 10), j // 3 * (h + 10)))
    sheet.save(out / f'pages_{k + 1:02d}.png')
print(f'{pdf.name}: {len(doc)} pages, {images} images, outline {len(doc.get_toc())}, {len(links)} link targets')
print('  web links:', sorted(l for l in links if l.startswith('http')))
print('  fonts:', sorted({f[3] for p in doc for f in p.get_fonts()}))
print('  PROBLEMS:' if bad else '  no problems found', *bad, sep='\n    ')
sys.exit(1 if bad else 0)
