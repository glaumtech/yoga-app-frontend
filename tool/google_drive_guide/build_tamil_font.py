"""Builds the guide fonts from Noto Sans Tamil ("full" build, SIL OFL 1.1).

The Dart `pdf` package draws one glyph per code point and does not run OpenType
shaping, so Tamil vowel signs would be misplaced. HarfBuzz shapes every Tamil
consonant + sign here, and each result is stored as one flattened glyph at

    0xE000 + consonantIndex * 16 + signIndex      (sign 0 = no sign)

`lib/.../guide_tamil_shaper.dart` applies the same formula. Keep both in sync.

    pip install fonttools uharfbuzz
    python build_tamil_font.py <dir with NotoSansTamil-*.ttf> <output dir>
"""
import os
import sys

import uharfbuzz as hb
from fontTools import subset
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont

CONSONANTS = [chr(c) for c in (
    0x0B95, 0x0B99, 0x0B9A, 0x0B9C, 0x0B9E, 0x0B9F, 0x0BA3, 0x0BA4, 0x0BA8, 0x0BA9, 0x0BAA, 0x0BAE,
    0x0BAF, 0x0BB0, 0x0BB1, 0x0BB2, 0x0BB3, 0x0BB4, 0x0BB5, 0x0BB6, 0x0BB7, 0x0BB8, 0x0BB9)]
CONSONANTS.append('\u0b95\u0bcd\u0bb7')  # ksha
SIGNS = [''] + [chr(c) for c in (
    0x0BBE, 0x0BBF, 0x0BC0, 0x0BC1, 0x0BC2, 0x0BC6, 0x0BC7, 0x0BC8, 0x0BCA, 0x0BCB, 0x0BCC, 0x0BCD)]
SRI = ['\u0bb8\u0bcd\u0bb0\u0bc0', '\u0bb6\u0bcd\u0bb0\u0bc0']
PUA = 0xE000
FAMILY = 'Yoga Guide Tamil'


def clusters():
    for ci, c in enumerate(CONSONANTS):
        for si, s in enumerate(SIGNS):
            if si == 0 and len(c) == 1:
                continue
            yield PUA + ci * 16 + si, c + s
    for i, s in enumerate(SRI):
        yield PUA + len(CONSONANTS) * 16 + i, s


def build(src, dst, style):
    font = TTFont(src)
    order = font.getGlyphOrder()
    glyph_set = font.getGlyphSet()
    hb_font = hb.Font(hb.Face(hb.Blob.from_file_path(src)))
    glyf, hmtx = font['glyf'], font['hmtx']
    new = {}
    for code, text in clusters():
        buf = hb.Buffer()
        buf.add_str(text)
        buf.guess_segment_properties()
        hb.shape(hb_font, buf)
        pen = TTGlyphPen(None)
        x = 0
        for info, pos in zip(buf.glyph_infos, buf.glyph_positions):
            rec = DecomposingRecordingPen(glyph_set)
            glyph_set[order[info.codepoint]].draw(rec)
            rec.replay(TransformPen(pen, (1, 0, 0, 1, x + pos.x_offset, pos.y_offset)))
            assert order[info.codepoint] != '.notdef', text
            x += pos.x_advance
        new[code] = (f'uni{code:04X}', pen.glyph(), x)
    for name, glyph, advance in new.values():
        glyf[name] = glyph
        glyph.recalcBounds(glyf)
        hmtx[name] = (advance, getattr(glyph, 'xMin', 0) or 0)
    order = list(dict.fromkeys(list(order) + [n for n, _, _ in new.values()]))
    font.setGlyphOrder(order)
    glyf.glyphOrder = order
    for table in font['cmap'].tables:
        if table.isUnicode():
            for code, (name, _, _) in new.items():
                table.cmap[code] = name
    font['maxp'].numGlyphs = len(font.getGlyphOrder())

    options = subset.Options(hinting=False, layout_features=['*'], name_IDs=['*'], notdef_outline=True)
    sub = subset.Subsetter(options)
    sub.populate(unicodes=(
        list(range(0x20, 0x7F)) + list(range(0xA0, 0x100)) + list(range(0x0B80, 0x0C00)) + list(new)
        + [0x200B, 0x200C, 0x200D, 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026, 0x20B9, 0x25CC]))
    sub.subset(font)

    # Flatten Latin composites: the pdf package re-indexes them unreliably.
    glyf, glyph_set = font['glyf'], font.getGlyphSet()
    flat = {}
    for name in font.getGlyphOrder():
        if glyf[name].isComposite():
            pen = TTGlyphPen(None)
            rec = DecomposingRecordingPen(glyph_set)
            glyph_set[name].draw(rec)
            rec.replay(pen)
            flat[name] = pen.glyph()
    for name, glyph in flat.items():
        glyf[name] = glyph

    for rec in font['name'].names:
        if rec.nameID in (1, 16):
            rec.string = FAMILY
        elif rec.nameID == 4:
            rec.string = f'{FAMILY} {style}'
        elif rec.nameID in (3, 6):
            rec.string = f"{FAMILY.replace(' ', '')}-{style}"
    font.save(dst)
    print(dst, os.path.getsize(dst), 'bytes', len(new), 'clusters')


if __name__ == '__main__':
    for style in ('Regular', 'Bold'):
        build(os.path.join(sys.argv[1], f'NotoSansTamil-{style}.ttf'),
              os.path.join(sys.argv[2], f'YogaGuideTamil-{style}.ttf'), style)
