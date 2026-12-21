"""Pair two readbacks from a single Godot render frame. Requires Pillow and imageio-ffmpeg."""
import subprocess
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from imageio_ffmpeg import get_ffmpeg_exe

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / ".godot/staff121"
OUT = ROOT / "artifacts/prompt14_12_1"
ITEMS = ["can", "cereal", "watermelon", "tv", "microwave", "bat", "extinguisher", "mop", "cart"]
FONT = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-SemiBold.otf"), 32)
NAVY = "#192e49"


def pair(key, tick):
    frames = []
    for side in ["local", "external"]:
        with Image.open(RAW / f"{side}_{key}_{tick:04d}.png") as snap:
            frames.append(snap.convert("RGB").resize((960, 540), Image.Resampling.LANCZOS))
    strip = Image.new("RGB", (1920, 600), NAVY)
    draw = ImageDraw.Draw(strip)
    for i, title in enumerate(["01   플레이어 시점", "02   외부 관찰 시점"]):
        strip.paste(frames[i], (i*960, 60))
        draw.text((i*960+23, 11), title, font=FONT, fill="#faf6e8")
    draw.text((1890, 28), key.upper(), font=FONT, fill="#ffb159", anchor="rm")
    return strip


def encode(name, shots):
    cmd = [get_ffmpeg_exe(), "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo",
           "-pix_fmt", "rgb24", "-s", "1920x600", "-r", "20", "-i", "-", "-an", "-threads", "4",
           "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
           str(OUT / f"{name}.mp4")]
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        for key, first, end in shots:
            for tick in range(first, end, 3):
                encoder.stdin.write(pair(key, tick).tobytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError(f"Encoding failed for {name}")


if __name__ == "__main__":
    grid = Image.new("RGB", (4*354, 3*518), "#dfeaf3")
    for i in range(12):
        with Image.open(RAW / f"combo_{i:02d}.png") as frame:
            grid.paste(frame.crop((172, 110, 526, 628)), ((i%4)*354, (i//4)*518))
    grid.save(OUT / "wardrobe.png")
    comparison = Image.new("RGB", (1600, 1512), NAVY)
    for i, source in enumerate(["prompt14_12", "prompt14_12_1"]):
        with Image.open(OUT.parent / source / "front.png") as img:
            comparison.paste(img.resize((1600, 696), Image.Resampling.LANCZOS), (0, 60+i*756))
        ImageDraw.Draw(comparison).text((25, 10+i*756), ["14.12    변경 전", "14.12.1    변경 후"][i], font=FONT, fill="#ffb159")
    comparison.save(OUT / "before_after.png")
    contacts = Image.new("RGB", (1920, 1500))
    for i, key in enumerate(ITEMS):
        contacts.paste(pair(key, 66 if key=="mop" else 42).resize((960,300),Image.Resampling.LANCZOS), (960*(i%2),300*(i//2)))
    contacts.paste(pair("restock", 129).resize((960,300),Image.Resampling.LANCZOS),(960,1200))
    contacts.save(OUT / "contact_sheet.png")
    encode("carry_sync", [(key, 0, 129) for key in ITEMS])
    encode("restock_throw", [("restock", 0, 225), ("can", 0, 129)])
