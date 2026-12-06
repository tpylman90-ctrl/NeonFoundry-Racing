"""Original texture baker for painted, corroded, cast, and printed surfaces."""
from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

TILE = 128
GUTTER = 4
FONT_DIR = Path("/usr/share/fonts/truetype/liberation")
PALETTE = {
    # sRGB paint, exposed substrate, metallic, roughness, texture family
    "steel": ("#8d9898", "#635b53", .73, .58, "steel"),
    "darksteel": ("#515858", "#7a634f", .55, .62, "steel"),
    "galv": ("#b7c0bd", "#815a38", .64, .51, "zinc"),
    "rust": ("#644b3b", "#a36b40", .24, .78, "steel"),
    "cream": ("#c2b9a2", "#78523a", .14, .55, "paint"),
    "teal": ("#4a686b", "#966745", .18, .58, "paint"),
    "sage": ("#687861", "#9b7552", .08, .62, "paint"),
    "red": ("#914434", "#a17e59", .17, .52, "paint"),
    "gold": ("#ce9e52", "#826851", .12, .58, "paint"),
    "rubber": ("#343a3c", "#655e53", .0, .84, "rubber"),
    "black": ("#303739", "#856f59", .20, .65, "paint"),
    "wood": ("#8e7358", "#b19a78", .0, .83, "wood"),
    "woodgray": ("#777569", "#9b866a", .0, .86, "wood"),
    "concrete": ("#9b9485", "#645e4d", .0, .91, "cast"),
    "grime": ("#736a58", "#534b39", .0, .95, "cast"),
    "light": ("#dddcc7", "#a29a7e", .0, .39, "rubber"),
    "amber": ("#d29b45", "#75562f", .18, .46, "reflector"),
    "white": ("#cbc8aa", "#7f7b5d", .12, .48, "reflector"),
    "optic": ("#637078", "#323b41", .35, .34, "rubber"),
    "hazard": ("#c79b4d", "#76624e", .14, .64, "hazard"),
    "park_sign": ("#314b45", "#987e62", .0, .67, "sign"),
    "dock_sign": ("#39494a", "#8d6846", .13, .56, "sign"),
    "timing_sign": ("#323e40", "#836142", .13, .56, "sign"),
    "display": ("#242c2e", "#565b51", .19, .48, "sign"),
    "utility": ("#828d72", "#7f6647", .10, .62, "sign"),
    "timing_control": ("#64746c", "#8a684e", .10, .65, "sign"),
    "drawer": ("#864233", "#98745a", .16, .58, "sign"),
    "drained": ("#cdad64", "#765940", .0, .72, "sign"),
    "salvage": ("#a19777", "#625b4a", .0, .79, "sign"),
    "culvert": ("#939084", "#655844", .0, .91, "sign"),
}
for i in range(1, 5):
    PALETTE[f"lot_{i}"] = (*PALETTE[("cream", "sage", "teal", "cream")[i - 1]][:4], "sign")


def rgb(hex_color):
    return np.array([int(hex_color[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)


def noise(rng, w, h, dimension):
    low = rng.integers(0, 256, size=(h, w), dtype=np.uint8)
    return np.asarray(Image.fromarray(low).resize((dimension, dimension), Image.Resampling.BICUBIC)).astype(np.float32) / 255 - .5


def lettering(image, key):
    draw = ImageDraw.Draw(image)
    dim = image.width
    def rect(coords, color, line=None, width=1):
        draw.rectangle(tuple(round(v * dim) for v in coords), fill=color, outline=line, width=width)
    def text(word, y, size, color, font="LiberationSans-Bold.ttf", x=.5):
        face = ImageFont.truetype(str(FONT_DIR / font), round(size * dim))
        draw.text((round(x * dim), round(y * dim)), word, fill=color, font=face, anchor="mm")
    ivory, amber = "#e3d6ac", "#d7ad64"
    if key == "park_sign":
        rect((.035, .07, .965, .93), None, "#c6bc8b", 3)
        rect((.06, .13, .94, .87), None, "#959570", 1)
        # A small creek and tree emblem above the lettering.
        for i in range(3):
            draw.arc((dim * (.40 + .011*i), dim * (.15 + .04*i),
                      dim * (.60 + .011*i), dim * (.30 + .04*i)), 5, 169, fill=amber, width=2)
        text("HOLLOW CREEK", .48, .097, ivory, "LiberationSerif-Bold.ttf")
        text("TRAILER PARK", .67, .107, ivory)
        text("LOTS 01–24   |   10 MPH", .81, .067, amber)
    elif key in ("dock_sign", "timing_sign"):
        rect((.025, .09, .975, .91), None, "#8c8e76", 2)
        rect((.065, .17, .088, .83), amber)
        text("FORGE", .37, .30, ivory, "LiberationSans-BoldItalic.ttf", .54)
        text("RECEIVING  /  DOCK 02" if key == "dock_sign" else "PROVING GROUNDS", .73, .076, amber)
    elif key == "display":
        rect((.08, .13, .92, .87), "#212728", "#4e5b57", 1)
        text("LANE  A   /   B", .28, .089, "#978d66", "LiberationMono-Bold.ttf")
        text("— — : — —", .62, .163, "#9d7e45", "LiberationMono-Bold.ttf")
    elif key == "utility":
        rect((.19, .19, .81, .59), "#d7c99d", "#635743", 2)
        text("LOT 04", .29, .116, "#3d4239")
        text("SERVICE", .44, .101, "#5b4931")
        text("120 / 240 V", .53, .060, "#5b4931")
    elif key == "timing_control":
        rect((.12, .18, .88, .62), "#a59f80", "#665a42", 2)
        text("TRACK I/O", .30, .106, "#333b36")
        text("CONTROL 02", .50, .075, "#54462e")
    elif key == "drawer":
        rect((.07, .12, .34, .88), "#b69265", "#55372d", 2)
        text("HC", .50, .162, "#3d3932", x=.205)
    elif key == "drained":
        rect((.07, .14, .93, .86), None, "#685136", 2)
        text("LIFT  /  07", .36, .180, "#383c36")
        text("DRAINED", .68, .128, "#5b3728")
    elif key == "salvage":
        rect((.07, .12, .93, .88), None, "#77664d", 2)
        text("SALVAGE", .36, .158, "#3a4238")
        text("CORE RETURN", .64, .106, "#4e4c3d")
    elif key == "culvert":
        text("HC  /  24", .39, .135, "#595643")
        text("STORM DRAIN", .56, .085, "#5c5847")
    elif key.startswith("lot_"):
        num = key[-1]
        rect((.11, .12, .89, .42), "#3d4540", "#92917c", 1)
        text(f"LOT  0{num}", .275, .154, ivory)


def bake_tile(key):
    base, substrate, metal, rough, family = PALETTE[key]
    seed = sum((i + 11) * ord(c) for i, c in enumerate(key))
    rng = np.random.default_rng(seed)
    d = TILE - GUTTER * 2
    y, x = np.mgrid[:d, :d] / (d - 1)
    broad = noise(rng, 5, 7, d)
    spots = noise(rng, 22, 20, d)
    fine = noise(rng, 64, 64, d)
    edge = np.minimum.reduce((x, y, 1-x, 1-y))
    streak = noise(rng, 27, 4, d)
    wear = np.clip((spots + broad*.27 + (np.exp(-edge * 24) * .63) - .46) * 1.8, 0, .72)
    shade = broad * 14 + spots * 8 + fine * 6
    height = spots * .32 + fine * .13
    if family in ("sign", "hazard"):
        if family == "hazard":
            slash = (x * 3 + y * 1.8) % 1 < .42
            colors = np.where(slash[..., None], rgb("#42443a"), rgb(base)) + shade[..., None]
        else:
            artwork = Image.new("RGB", (d * 2, d * 2), base)
            lettering(artwork, key)
            colors = np.asarray(artwork.resize((d, d), Image.Resampling.LANCZOS)).astype(np.float32)
        colors = colors * (1-wear[..., None]) + rgb(substrate) * wear[..., None]
    else:
        if family == "wood":
            grain = np.sin((x * 51 + streak * 2.7 + broad * 2.0) * math.pi)
            shade += streak * 20 + grain * 3
            height += grain * .10 + streak * .19
        if family == "cast":
            pits = np.clip((-fine - .27) * 6, 0, 1)
            shade += broad * 19 + streak * 14 - pits * 16
            height -= pits * .30
            wear += np.clip((streak + .14) * y**7, 0, .36)
        if family in ("steel", "zinc", "paint"):
            shade += streak * 8
            height += np.maximum(0, .025 - streak**2) * 2
        if family == "zinc":
            # Faceted mottling from the orientation of zinc blossoms.
            spangle = noise(rng, 15, 17, d)
            shade += np.floor(spangle * 5) * 4
        if family == "reflector":
            shade += np.cos(x*105*math.pi) * np.cos(y*105*math.pi) * 9
        colors = rgb(base) * (1-wear[..., None]) + rgb(substrate) * wear[..., None]
    colors = np.clip(colors + shade[..., None], 0, 255).astype(np.uint8)
    gradients = np.gradient(height)
    normal = np.stack((128 - 42 * gradients[1], 128 + 42 * gradients[0], np.full_like(x, 255)), axis=-1)
    normal = np.rint((normal-128)/2)*2+128
    ao = 1 - wear * .09 - np.clip(-spots, 0, 1)*.05
    packed = np.stack((ao, np.clip(rough + broad * .12 + wear * .18, .1, 1),
                       np.clip(metal * (1 - wear * .48), 0, 1)), axis=-1)
    packed = (np.round(packed * 54) / 54 * 255).astype(np.uint8)
    def pad(array):
        return Image.fromarray(np.pad(np.clip(array, 0, 255).astype(np.uint8),
                                     ((GUTTER, GUTTER), (GUTTER, GUTTER), (0, 0)), mode="edge"))
    return pad(colors), pad(normal), pad(packed)


def make_atlas(keys, directory):
    keys = sorted(keys)
    columns = 1 if len(keys) == 1 else 2 if len(keys) <= 4 else 4
    rows = 1 << (math.ceil(len(keys) / columns)-1).bit_length()
    size = (TILE * columns, TILE * rows)
    layers = [Image.new("RGB", size, value) for value in ((110, 110, 100), (128, 128, 255), (255, 165, 0))]
    coords = {}
    for index, key in enumerate(keys):
        px, py = index % columns * TILE, index // columns * TILE
        for atlas, tile in zip(layers, bake_tile(key)):
            atlas.paste(tile, (px, py))
        coords[key] = (px, py)
    paths = [directory / name for name in ("base_color.jpg", "normal.png", "orm.png")]
    layers[0].save(paths[0], quality=89, optimize=True, subsampling=0)
    for layer, path in zip(layers[1:], paths[1:]):
        layer.save(path, optimize=True)
    return coords, size, paths
