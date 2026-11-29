#!/usr/bin/env python3
"""Garante importação "pixel perfect" de texturas e sprites: sem compressão com
perda (VRAM/ETC2 borraria o pixel art) e sem conversão automática para 3D.
Texturas de cenário ganham mipmaps (evitam cintilação à distância).
Rode após `godot --headless --import` quando adicionar PNGs:
    python3 -I tools/fix_imports.py && godot --headless --import --path .
"""
import glob, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
changed = 0
for path in glob.glob(os.path.join(ROOT, "assets/**/*.png.import"), recursive=True) + glob.glob(os.path.join(ROOT, "assets/**/*.jpg.import"), recursive=True):
    s = open(path).read()
    mip = "true" if "/textures/" in path else "false"
    new = re.sub(r"compress/mode=\d+", "compress/mode=0", s)
    new = re.sub(r"detect_3d/compress_to=\d+", "detect_3d/compress_to=0", new)
    new = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=" + mip, new)
    if new != s:
        open(path, "w").write(new)
        changed += 1
print("arquivos .import ajustados:", changed)
