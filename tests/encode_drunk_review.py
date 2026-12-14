"""Publish the in-store physics sequence and matched front views from the 14.9 review."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / ".godot/p149_frames"
OUT = ROOT / "artifacts/prompt14_9"
FONT = str(ROOT / "assets/fonts/Pretendard-SemiBold.otf")


def still(path, size):
    with Image.open(path) as image:
        return image.convert("RGB").resize(size, Image.Resampling.LANCZOS)


def lineup():
    looks = ["approved","dairy","granola","paprika","marina","lilac","orchard","espresso","tide"]
    prior = Image.open(ROOT / "artifacts/prompt14_8/lineup_front.png")
    board = Image.new("RGB",(9*170,448),"#202c38")
    draw = ImageDraw.Draw(board)
    font = ImageFont.truetype(FONT,16)
    for i, name in enumerate(looks):
        x, y = 24+(i%3)*402, 88+(i//3)*505
        before = prior.crop((x,y,x+390,y+450)).resize((170,196),Image.Resampling.LANCZOS)
        after = still(FRAMES/"studio"/(name+"_front.png"),(170,196))
        board.paste(before,(i*170,26))
        board.paste(after,(i*170,248))
        draw.text((i*170+6,225),name.upper(),font=font,fill="#f0e9db")
    draw.text((6,4),"14.8   /   BEFORE",font=font)
    draw.text((9*170-140,4),"14.9   /   BELOW",font=font)
    board.save(OUT/"outfit_comparison.jpg",quality=95)


def compare():
    size = (320,370)
    board = Image.new("RGB",(640,404),"#202c38")
    for i,(path,label) in enumerate([(ROOT/"artifacts/prompt14_5/blender/customer_front.png","일반 고객"),
                                       (OUT/"blender/front.png","취객")]):
        with Image.open(path) as source:
            photo = source.convert("RGB")
            photo.thumbnail(size,Image.Resampling.LANCZOS)
            board.paste(photo,(320*i+(320-photo.width)//2,(370-photo.height)//2))
        ImageDraw.Draw(board).text((320*i+12,375),label,font=ImageFont.truetype(FONT,18),fill="white")
    board.save(OUT/"customer_comparison.jpg",quality=95)


def film():
    shots = [still(path,(600,400)) for path in sorted(FRAMES.glob("walk_*.png"))]
    shots[0].save(OUT/"shelf_bump.gif",save_all=True,append_images=shots[1:],duration=50,loop=0,disposal=2)


if __name__ == "__main__":
    lineup()
    compare()
    film()
