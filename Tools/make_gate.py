"""Optional regeneration only. The two bundled gate fonts require fontTools to rebuild."""
from pathlib import Path
import shutil
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

root = Path(__file__).resolve().parents[1]
for parity in [0, 1]:
    name = ['MotionEven', 'MotionOdd'][parity]
    fb = FontBuilder(1000, isTTF=True)
    cmap = {48+i: 'd'+str(i) for i in range(10)}
    cmap[58] = 'colon'
    glyphs = {}
    for glyph in ['.notdef'] + list(cmap.values()):
        pen = TTGlyphPen(None)
        if glyph.startswith('d') and int(glyph[1]) % 2 == parity:
            pen.moveTo((0, 0))
            for point in [(0,1000), (1000,1000), (1000,0)]:
                pen.lineTo(point)
            pen.closePath()
        glyphs[glyph] = pen.glyph()
    fb.setupGlyphOrder(list(glyphs))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({g:(1000,0) for g in glyphs})
    fb.setupHorizontalHeader(ascent=1000, descent=0)
    fb.setupNameTable(dict(familyName=name,styleName='Regular',psName=name,fullName=name))
    fb.setupOS2(sTypoAscender=1000,sTypoDescender=0,usWinAscent=1000,usWinDescent=0)
    fb.setupPost()
    path = root/'IslandGarage'/(name+'.ttf')
    fb.save(str(path))
    shutil.copy(path,root/'IslandGarageWidget')
