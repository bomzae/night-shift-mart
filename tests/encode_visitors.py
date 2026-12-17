"""Assemble the Main footage from prompt14_11_visitors.gd (60 Hz, every third tick)."""
from pathlib import Path
from PIL import Image

root = Path(__file__).resolve().parents[1]
shots = root / ".godot/visitors1411"
output = root / "artifacts/prompt14_11"
clip = []
for name in ("entry", "theft", "turn", "run", "caught"):
    frames = sorted(shots.glob(f"{name}_*.png"))
    if not frames:
        raise FileNotFoundError(f"Missing Main shot {name}")
    for path in frames:
        with Image.open(path) as image:
            clip.append(image.convert("RGB").resize((768, 480), Image.Resampling.LANCZOS))
clip[0].save(output / "pursuit.gif", save_all=True, append_images=clip[1:],
             duration=50, loop=0, optimize=False, disposal=2)

pair = Image.new("RGB", (1208, 600), "#19283D")
for i, name in enumerate(("before","after")):
    with Image.open(output / f"{name}.png") as image:
        pair.paste(image.crop((180, 0, 780, 600)), (608*i, 0))
pair.save(output / "thief.png")
