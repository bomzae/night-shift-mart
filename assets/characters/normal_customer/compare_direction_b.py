"""Prepare the photographic reference and compare registered, unwarped silhouettes.

python compare_direction_b.py --prepare-reference "path/to/reference.png"
python compare_direction_b.py  # after rendering customer_reference.png
"""

import argparse
import csv
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

PROJECT = Path(__file__).resolve().parents[3]
ARTIFACTS = PROJECT / "artifacts"
OUT = ARTIFACTS / "prompt14_5"
REFERENCE = OUT / "reference" / "direction_b_character.png"
BEFORE = ARTIFACTS / "prompt14_4" / "blender" / "customer_front.png"
AFTER = OUT / "blender" / "customer_reference.png"

# Hand-traced outer edges in each source's native pixel coordinates. Trace the
# space between the legs as background and keep the cast shadow off the shoes.
CONCEPT_OUTLINE = [
    (537, 261),
    (553, 213),
    (675, 169),
    (749, 173),
    (754, 147),
    (797, 150),
    (824, 156),
    (868, 190),
    (856, 207),
    (872, 215),
    (892, 242),
    (912, 266),
    (895, 294),
    (861, 305),
    (862, 324),
    (888, 325),
    (912, 348),
    (912, 389),
    (888, 414),
    (861, 414),
    (842, 440),
    (825, 451),
    (831, 460),
    (849, 467),
    (878, 479),
    (890, 489),
    (940, 584),
    (958, 620),
    (943, 634),
    (966, 698),
    (941, 732),
    (900, 742),
    (903, 755),
    (873, 770),
    (834, 770),
    (850, 834),
    (856, 833),
    (865, 873),
    (844, 879),
    (845, 885),
    (852, 889),
    (895, 919),
    (901, 956),
    (905, 958),
    (905, 990),
    (808, 997),
    (729, 979),
    (729, 945),
    (732, 945),
    (732, 906),
    (738, 902),
    (737, 890),
    (723, 890),
    (718, 851),
    (723, 849),
    (712, 760),
    (705, 760),
    (697, 849),
    (701, 850),
    (698, 890),
    (683, 890),
    (684, 899),
    (690, 906),
    (690, 945),
    (692, 946),
    (692, 977),
    (613, 997),
    (514, 990),
    (514, 957),
    (521, 955),
    (526, 920),
    (570, 886),
    (576, 885),
    (576, 877),
    (554, 872),
    (561, 833),
    (570, 833),
    (587, 745),
    (565, 742),
    (563, 716),
    (551, 747),
    (496, 731),
    (484, 700),
    (506, 651),
    (491, 639),
    (510, 598),
    (517, 600),
    (560, 504),
    (594, 455),
    (615, 453),
    (595, 441),
    (578, 410),
    (552, 410),
    (529, 387),
    (529, 345),
    (554, 322),
    (580, 321),
    (582, 301),
    (558, 292),
]
OLD_OUTLINE = [
    (355, 255),
    (362, 148),
    (393, 116),
    (427, 110),
    (469, 87),
    (511, 110),
    (556, 116),
    (618, 148),
    (645, 239),
    (633, 243),
    (635, 282),
    (644, 282),
    (656, 298),
    (656, 322),
    (644, 338),
    (627, 338),
    (617, 408),
    (597, 427),
    (615, 443),
    (641, 437),
    (663, 456),
    (672, 521),
    (679, 521),
    (685, 529),
    (685, 645),
    (688, 652),
    (688, 681),
    (671, 702),
    (644, 702),
    (628, 680),
    (628, 658),
    (600, 658),
    (605, 754),
    (606, 776),
    (600, 783),
    (615, 783),
    (633, 804),
    (633, 872),
    (629, 877),
    (634, 881),
    (634, 909),
    (622, 924),
    (518, 924),
    (506, 912),
    (505, 884),
    (508, 879),
    (508, 806),
    (525, 784),
    (530, 784),
    (526, 777),
    (526, 761),
    (529, 756),
    (525, 653),
    (476, 653),
    (471, 758),
    (474, 763),
    (473, 778),
    (469, 784),
    (477, 784),
    (493, 805),
    (493, 872),
    (490, 877),
    (495, 881),
    (495, 910),
    (483, 924),
    (378, 924),
    (366, 909),
    (366, 882),
    (370, 876),
    (367, 872),
    (367, 804),
    (384, 783),
    (398, 783),
    (394, 776),
    (394, 762),
    (397, 755),
    (399, 654),
    (393, 654),
    (371, 625),
    (371, 643),
    (374, 651),
    (374, 680),
    (356, 702),
    (329, 702),
    (312, 681),
    (312, 652),
    (318, 644),
    (316, 638),
    (319, 590),
    (315, 583),
    (315, 561),
    (325, 549),
    (337, 456),
    (359, 437),
    (385, 443),
    (400, 426),
    (383, 408),
    (373, 338),
    (356, 338),
    (343, 321),
    (343, 299),
    (356, 282),
    (365, 282),
    (366, 254),
]


def trace(image, outline):
    # Supersample the mask edge without resampling the original RGB pixels.
    mask = Image.new("L", (image.width * 2, image.height * 2))
    ImageDraw.Draw(mask).polygon([(2 * x, 2 * y) for x, y in outline], fill=255)
    image = image.convert("RGBA")
    image.putalpha(mask.resize(image.size, Image.Resampling.LANCZOS))
    return tight_crop(image)


def tight_crop(image):
    bbox = image.getchannel("A").point(lambda v: 255 if v >= 128 else 0).getbbox()
    if not bbox:
        raise ValueError("Empty character silhouette")
    return image.crop(bbox)


def prepare(source):
    image = Image.open(source)
    if image.size != (1448, 1086):
        raise ValueError("Expected the 1448 x 1086 Direction B original")
    REFERENCE.parent.mkdir(parents=True, exist_ok=True)
    trace(image, CONCEPT_OUTLINE).save(REFERENCE)


HEIGHT = 620
WIDTH = 420
FIELD = (30, 37, 50)
CREAM = (244, 226, 187)
CYAN = (91, 220, 225)
CORAL = (242, 139, 115)


def register(image):
    image = tight_crop(image)
    # Register to the gap between the two shoes above the sole, keeping any
    # sideways lean of the head or asymmetry of the hands in the comparison.
    alpha = np.array(image.getchannel("A")) >= 128
    midpoints = []
    for y in range(round(image.height * 0.92), round(image.height * 0.98)):
        solid = np.flatnonzero(alpha[y])
        gaps = np.flatnonzero(np.diff(solid) > 1)
        if len(gaps):
            gap = max(gaps, key=lambda j: solid[j + 1] - solid[j])
            midpoints.append((solid[gap] + solid[gap + 1]) / 2)
    if not midpoints:
        raise ValueError("No visible gap between the shoes for registration")
    foot_axis = float(np.median(midpoints)) * HEIGHT / image.height
    w = round(HEIGHT * image.width / image.height)
    left = round(WIDTH / 2 - foot_axis)
    if left < 0 or left + w > WIDTH:
        raise ValueError("Character exceeded comparison panel")
    res = image.resize((w, HEIGHT), Image.Resampling.LANCZOS)
    panel = Image.new("RGBA", (WIDTH, HEIGHT + 12))
    panel.paste(res, (left, 6))
    return panel


def annotation(canvas, xy, text, size, color=CREAM):
    try:
        font = ImageFont.truetype("arial.ttf", size)
    except OSError:
        font = ImageFont.load_default(size=size)
    ImageDraw.Draw(canvas).text(xy, text, font=font, fill=color)


def compare(render=AFTER, directory=OUT / "comparison"):
    reference = register(Image.open(REFERENCE))
    old = register(trace(Image.open(BEFORE), OLD_OUTLINE))
    current = Image.open(render).convert("RGBA")
    if current.getchannel("A").getextrema() == (255, 255):
        matte = Image.open(render.with_name("customer_reference_mask.png"))
        alpha = (
            matte.getchannel("A")
            if matte.mode == "RGBA" and matte.getchannel("A").getextrema()[0] == 0
            else matte.convert("L")
        )
        if matte.size != current.size:
            raise ValueError("Beauty and silhouette matte must use the same camera and resolution")
        current.putalpha(alpha)
    new = register(current)
    directory.mkdir(parents=True, exist_ok=True)
    montage = Image.new("RGB", (3 * WIDTH, HEIGHT + 100), FIELD)
    for i, (label, panel) in enumerate(
        zip(("Direction B", "14.4   Front", "14.5   Reference camera"), (reference, old, new))
    ):
        annotation(montage, (i * WIDTH + 20, 14), label, 22)
        montage.paste(panel, (i * WIDTH, 52), panel)
    annotation(
        montage,
        (20, HEIGHT + 70),
        "Equal crown-to-sole height   /   620 px   /   original width-to-height ratios",
        15,
    )
    montage.save(directory / "direction_b_comparison.png")

    overlay = Image.new("RGB", (2 * WIDTH, HEIGHT + 104), FIELD)
    ref_mask = reference.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    silhouettes = [np.array(ref_mask) > 0]
    overlaps = [1.0]
    for i, (label, model) in enumerate((("14.4", old), ("14.5", new))):
        a = np.array(ref_mask) > 0
        model_mask = model.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
        b = np.array(model_mask) > 0
        both = a & b
        silhouettes.append(b)
        iou = both.sum() / (a | b).sum()
        overlaps.append(iou)
        panel = np.full((*a.shape, 3), FIELD, dtype=np.uint8)
        panel[a] = (40, 103, 111)
        panel[b] = (138, 79, 69)
        panel[both] = (105, 107, 115)
        # Trace both outlines over the fills to reveal small local offsets.
        for mask, color in ((ref_mask, CYAN), (model_mask, CORAL)):
            outer = np.array(mask.filter(ImageFilter.MaxFilter(3)))
            inner = np.array(mask.filter(ImageFilter.MinFilter(3)))
            panel[outer != inner] = color
        overlay.paste(Image.fromarray(panel), (i * WIDTH, 52))
        annotation(overlay, (i * WIDTH + 20, 14), f"Direction B   /   {label}", 22)
        print(
            f"{label} silhouette IoU = {iou:.3f}; width/height = {model_mask.getbbox()[2]-model_mask.getbbox()[0]}/{HEIGHT}"
        )
    annotation(overlay, (20, HEIGHT + 72), "Concept", 16, CYAN)
    annotation(overlay, (120, HEIGHT + 72), "Model", 16, CORAL)
    annotation(overlay, (222, HEIGHT + 72), "Overlap", 16, (181, 181, 190))
    overlay.save(directory / "silhouette_overlay.png")

    def span(row):
        occupied = np.flatnonzero(row)
        return (int(occupied[-1]) - int(occupied[0]) + 1) / HEIGHT

    with (directory / "proportions.csv").open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(("measurement", "height_above_soles/H", "direction_b", "14.4", "14.5"))
        writer.writerow(("silhouette_IoU", "", *[f"{x:.4f}" for x in overlaps]))
        writer.writerow(("maximum_span/H", "", *[f"{span(s.any(axis=0)):.4f}" for s in silhouettes]))
        for label, level in (
            ("hair", 0.88),
            ("face", 0.80),
            ("ears", 0.74),
            ("shoulders", 0.60),
            ("sleeves", 0.44),
            ("hands", 0.36),
            ("trousers", 0.19),
            ("shoes", 0.08),
        ):
            row = 6 + round(HEIGHT * (1 - level))
            writer.writerow((label + "_outer_span/H", level, *[f"{span(s[row]):.4f}" for s in silhouettes]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prepare-reference", type=Path)
    parser.add_argument("--render", type=Path, default=AFTER)
    parser.add_argument("--output", type=Path, default=OUT / "comparison")
    args = parser.parse_args()
    if args.prepare_reference:
        prepare(args.prepare_reference)
    else:
        compare(args.render, args.output)
