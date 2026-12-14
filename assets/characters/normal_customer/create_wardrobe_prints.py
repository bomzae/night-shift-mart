"""Rebuild the variant shirt atlas on the existing carton's Print UV (Python + Pillow)."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
FONTS = HERE.parents[1] / "fonts"
TILE = 512
CREAM = "#FFF0CE"


def lettering(draw, center, text, size, color):
    font = ImageFont.truetype(str(FONTS / "Cafe24Ssurround-v2.0.ttf"), size)
    draw.text(center, text, fill=color, font=font, anchor="mm")


def milk_ground(d):
    # Creamy diagonal pour, with three sizes of bubble and an old dairy roundel.
    d.polygon([(0, 321), (512, 215), (512, 455), (0, 455)], fill="#D3E8DF")
    d.polygon([(0, 407), (512, 302), (512, 385), (0, 490)], fill="#254E72")


def milk(d):
    d.ellipse((74, 117, 298, 341), fill="#254E72")
    d.ellipse((83, 126, 289, 332), fill=CREAM)
    d.ellipse((100, 143, 272, 315), outline="#5B94AB", width=4)
    lettering(d, (186, 226), "MILK", 55, "#254E72")
    for x, y, radius in [(151, 178, 5), (185, 166, 8), (219, 178, 5)]:
        d.ellipse((x-radius, y-radius, x+radius, y+radius), fill="#74AEB7")
    d.arc((162, 240, 210, 263), start=10, end=170, fill="#5B94AB", width=5)


def cereal_ground(d):
    # A shallow cereal bowl with ring-shaped grains; these read at checkout distance.
    d.polygon([(0, 70), (512, 70), (512, 220), (0, 293)], fill="#F8CB72")


def cereal(d):
    lettering(d, (208, 165), "OAT", 90, "#784438")
    d.polygon([(86, 341), (339, 341), (300, 404), (267, 424), (168, 424), (129, 405)], fill=CREAM)
    d.polygon([(100, 360), (328, 360), (319, 374), (111, 374)], fill="#6B9CA1")
    for x, y, r in [(144, 307, 24), (211, 309, 23), (276, 303, 25), (180, 264, 17), (251, 245, 14)]:
        d.ellipse((x-r, y-r, x+r, y+r), fill="#F1AE4F")
        d.ellipse((x-r//2, y-r//2, x+r//2, y+r//2), fill="#A56143")


def crisps_ground(d):
    d.polygon([(0, 47), (512, 177), (512, 263), (0, 146)], fill="#D97F3C")
    d.polygon([(0, 394), (512, 308), (512, 486), (0, 486)], fill="#923D32")


def crisps(d):
    # Three folded triangular chips with a printed shadow and seasoning flecks.
    for x, y in [(169, 225), (255, 203), (198, 167)]:
        outline = [(x-66, y+52), (x+12, y-47), (x+69, y+42), (x-18, y+72)]
        d.polygon([(a+5, b+9) for a,b in outline], fill="#A74B32")
        d.polygon(outline, fill="#FFDC82")
        d.polygon([outline[1], outline[2], outline[3]], fill="#F1AF48")
        for dx, dy in [(-23, 20), (-5, 6), (18, 27)]:
            d.ellipse((x+dx, y+dy, x+dx+5, y+dy+4), fill="#B87A42")
    lettering(d, (206, 367), "CRISP", 68, CREAM)


def stripe(d):
    for y, width, color in [(155, 42, "#9CC1A3"), (215, 19, "#F0DEAF"), (254, 56, "#224F53")]:
        d.polygon([(-10, y+72), (522, y-62), (522, y-62+width), (-10, y+72+width)], fill=color)


def orchard_ground(d):
    # Flat cut-paper pears. Each fruit has a single printed shadow and generous margins.
    d.polygon([(0, 398), (512, 312), (512, 370), (0, 456)], fill="#7C8B57")


def orchard(d):
    for x, y, scale in [(249, 194, 0.73), (160, 247, 1.05)]:
        def outline(coords):
            return [(round(x+u*scale), round(y+v*scale)) for u,v in coords]
        d.polygon(outline([(-14,-43), (-1,-57), (15,-45), (26,-17), (46,3),
                           (52,28), (40,52), (19,65), (-16,66), (-42,52), (-51,27),
                           (-46,6), (-25,-16)]), fill="#F3C55E")
        d.polygon(outline([(29,-12), (46,3), (52,28), (40,52), (19,65), (-14,65),
                           (15,48), (31,24)]), fill="#DCA44A")
        d.polygon(outline([(-5,-54), (1,-71), (10,-77), (7,-55)]), fill="#423D36")
        d.polygon(outline([(4,-57), (15,-79), (46,-82), (37,-65), (19,-56)]), fill="#B0C466")
    lettering(d, (217, 366), "GROVE", 40, CREAM)


def build(tote=False):
    # Top-to-bottom in the imported glTF UV. The original bag keeps its own atlas.
    tiles = [("#4C83AA", milk), ("#8F4E44", cereal), ("#C86D38", crisps),
             ("#326F6C", stripe), ("#766487", None), ("#596B47", orchard)]
    atlas = Image.new("RGB", (3*TILE, 2*TILE))
    for index, (ground, paint) in enumerate(tiles):
        tile = Image.new("RGB", (TILE, TILE), ground)
        if paint in (milk, cereal, crisps, orchard):
            background, scale = {milk: (milk_ground, .90), cereal: (cereal_ground, .95),
                                 crisps: (crisps_ground, .96), orchard: (orchard_ground, 1.06)}[paint]
            background(ImageDraw.Draw(tile))
            ink = Image.new("RGBA", tile.size)
            paint(ImageDraw.Draw(ink))
            if tote:
                tile.paste(ink, (0, 0), ink)
            else:
                left, top, right, bottom = ink.getbbox()
                emblem = ink.crop((left, top, right, bottom))
                emblem = emblem.resize(tuple(round(n*scale) for n in emblem.size), Image.Resampling.LANCZOS)
                origin = ((TILE-emblem.width)//2, (top+bottom-emblem.height)//2)
                tile.paste(emblem, origin, emblem)
        elif paint:
            paint(ImageDraw.Draw(tile))
        atlas.paste(tile, (index % 3 * TILE, index // 3 * TILE))
    filename = "wardrobe_tote_prints.png" if tote else "wardrobe_prints.png"
    atlas.save(HERE / "textures" / filename, optimize=True)


if __name__ == "__main__":
    build()
    build(tote=True)
