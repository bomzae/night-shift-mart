"""Publish matched Blender comparisons and actual 20 fps Main footage for 14.9.1."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / ".godot/p1491_frames"
OUTPUT = ROOT / "artifacts/prompt14_9_1"
OLD = ROOT / "artifacts/prompt14_9/blender"


def comparisons():
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-SemiBold.otf"), 25)
    for shot, title in [("front", "정면"), ("three_quarter", "45도"), ("face", "표정")]:
        board = Image.new("RGB", (1500, 810), "#172439")
        draw = ImageDraw.Draw(board)
        previous = OLD / (shot + ".png") if shot != "face" else OUTPUT / "blender/face_14_9.png"
        for i, path in enumerate([previous, OUTPUT / "blender" / (shot + ".png")]):
            with Image.open(path) as frame:
                board.paste(frame.convert("RGB"), (750 * i, 60))
            draw.text((26 + 750*i, 15), ("14.9" if i == 0 else "14.9.1") + "   /   " + title,
                      font=font, fill="#fff1d8")
        board.save(OUTPUT / ("compare_" + shot + ".jpg"), quality=95, subsampling=0)


def publish(shot, ticks):
    frames = []
    for tick in range(0, ticks, 3):
        with Image.open(FRAMES / f"{shot}_{tick:03d}.png") as image:
            frames.append(image.convert("RGB"))
    frames[0].save(OUTPUT / f"{shot}.gif", save_all=True, append_images=frames[1:],
                   duration=50, loop=0, optimize=False, disposal=2)


if __name__ == "__main__":
    comparisons()
    for name in ["front", "side", "rear"]:
        publish(name, 264)
    for name in ["idle", "blink"]:
        publish(name, 246)
    publish("bump", 174)
