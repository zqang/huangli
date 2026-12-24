# /// script
# dependencies = ["fonttools"]
# ///
"""Makes the four fonts of the Android app: Chinese characters from one free font, Latin letters from Libre Baskerville.

Run: uv run Tools/make-android-fonts.py FOLDER
FOLDER holds NotoSerifSC.ttf, LibreBaskerville.ttf (the variable fonts of Google Fonts), WenKai.ttf (LXGWWenKai-Medium)
and lunar/ (the unpacked sources of cn.6tail:lunar). Only the characters that the app can show are kept.
The fonts have new names, because the SIL licence reserves the old ones for the original files.
"""
import pathlib, sys
from fontTools import merge, subset
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem
from fontTools.varLib import instancer

src, root = pathlib.Path(sys.argv[1]), pathlib.Path(__file__).parent.parent
out = root / "android/app/src/main/res/font"
code = [*(root / "android/app/src/main/kotlin").rglob("*.kt"), *(root / "Huangli").rglob("*.swift"), *(src / "lunar").rglob("*.java")]
used = {ord(c) for f in code for c in f.read_text()} | set(map(ord, "年月日星期一二三四五六七八九十、，。：；！？（）“”《》"))
latin = set(range(0x20, 0x17F)) | {0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2026, 0x2060}
han = {c for c in used if c >= 0x2E80} | {0x3000}
missing = set()

def cut(font, chars):
    o = subset.Options(layout_features=["kern"], hinting=False, notdef_outline=True, name_IDs=[0, 13, 14])
    s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(font)
    return font

def make(name, han_file, han_weight, latin_weight):
    a = TTFont(src / "LibreBaskerville.ttf")
    a = cut(instancer.instantiateVariableFont(a, {"wght": latin_weight}), latin)
    scale_upem(a, 920); a["head"].unitsPerEm = 1000  # this face is wide: 92 % matches the size of the Chinese
    b = TTFont(src / han_file)
    if han_weight: b = instancer.instantiateVariableFont(b, {"wght": han_weight})
    missing.update(c for c in han if c not in b.getBestCmap())
    b = cut(b, han)
    if b["head"].unitsPerEm != 1000: scale_upem(b, 1000)
    for f in (a, b):
        for tag in ("GDEF", "GSUB", "vhea", "vmtx", "VORG", "BASE", "STAT", "MVAR", "HVAR", "avar", "gasp", "DSIG", "meta", "FFTM", "prep", "fpgm", "cvt "):
            if tag in f: del f[tag]
    if "GPOS" in b: del b["GPOS"]
    a.save(src / "a.ttf"); b.save(src / "b.ttf")
    font = merge.Merger().merge([str(src / "a.ttf"), str(src / "b.ttf")])
    # The middle of a line is the middle of a Chinese character.
    font["hhea"].ascent, font["hhea"].descent, font["hhea"].lineGap = 980, -220, 0
    o = font["OS/2"]; o.sTypoAscender, o.sTypoDescender, o.sTypoLineGap, o.usWinAscent, o.usWinDescent = 980, -220, 0, 1100, 320
    notices = {TTFont(src / f)["name"].getDebugName(0) for f in ("LibreBaskerville.ttf", han_file)}
    table = font["name"]; table.names = []
    family = "Huangli " + name.capitalize()
    for i, text in {0: "; ".join(sorted(notices)), 1: family, 2: "Regular", 3: family, 4: family, 6: family.replace(" ", ""), 13: "SIL Open Font License, Version 1.1", 14: "https://openfontlicense.org"}.items():
        table.setName(text, i, 3, 1, 0x409)
    font.save(out / f"{name}.ttf")
    print(name, len(font.getBestCmap()), "characters", (out / f"{name}.ttf").stat().st_size // 1024, "KB")

make("song_regular", "NotoSerifSC.ttf", 400, 400)
make("song_bold", "NotoSerifSC.ttf", 600, 600)
make("song_black", "NotoSerifSC.ttf", 900, 700)
make("brush", "WenKai.ttf", None, 600)
(src / "a.ttf").unlink(); (src / "b.ttf").unlink()
print("not in every font:", "".join(map(chr, sorted(missing))))
