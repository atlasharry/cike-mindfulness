#!/usr/bin/env python3
"""Rebuild the offline Chinese reading face from the original variable TTF.

Only needed if the vocabulary changes. Install fonttools==4.60.1 in a local
venv. Source and redistributable license are recorded in docs/research.md.
Usage: python3 scripts/subset-reading-font.py /path/to/NotoSerifSC.ttf
"""
import hashlib
import re
import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]
ORIGINAL_SHA256 = "050080d9255a86808f2945bffac582b31ef32bc36411ce29563b4961670c66f9"


def reading_alphabet():
    texts = [ROOT / "Shared/Resources/practices.json"]
    for folder in ("App", "Shared/Core"):
        texts.extend((ROOT / folder).rglob("*.swift"))
    chars = set("".join(p.read_text(encoding="utf8") for p in texts))
    return set(range(32, 127)) | {ord(c) for c in chars if re.match(r"[\u3000-\u303f\u3400-\u9fff\uff01-\uff60“”‘’…—·]", c)}


def main(source):
    if hashlib.sha256(source.read_bytes()).hexdigest() != ORIGINAL_SHA256:
        raise SystemExit("Unexpected source font. Check the upstream version and license first.")
    font = TTFont(source, recalcTimestamp=False)
    alphabet = reading_alphabet()
    missing = alphabet.difference(font.getBestCmap())
    if missing:
        raise SystemExit("Missing glyphs: " + "".join(map(chr, sorted(missing))))
    options = subset.Options()
    options.name_IDs = ["*"]
    options.layout_features = ["kern", "locl", "palt"]
    subsetter = subset.Subsetter(options=options)
    subsetter.populate(unicodes=alphabet)
    subsetter.subset(font)
    instantiateVariableFont(font, {"wght": 480}, inplace=True)
    # Keep upstream copyright, attribution and OFL metadata. This derivative
    # has its own family and PostScript names and ships only in the app.
    del font["STAT"]
    names = font["name"]
    for entry in list(names.names):
        if entry.nameID in (1, 2, 3, 4, 6, 16, 17, 25) or entry.nameID >= 256:
            names.names.remove(entry)
    for key, value in {1: "Cike Reading", 2: "Regular", 3: "Cike Reading 2.003 subset 480",
                       4: "Cike Reading", 6: "CikeReading"}.items():
        names.setName(value, key, 3, 1, 1033)
    output = ROOT / "App/Fonts/CikeReading.ttf"
    font.save(output)
    assert not alphabet.difference(TTFont(output).getBestCmap())
    print(f"{len(alphabet)} characters, {output.stat().st_size} bytes")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
