"""Encode the 60 Hz Main fixture sampled every third tick at 20 fps."""
from pathlib import Path
from shutil import copyfile
from PIL import Image

root = Path(__file__).resolve().parents[1]
frames = root / ".godot/family_1410"
out = root / "artifacts/prompt14_10"
out.mkdir(parents=True, exist_ok=True)
for shot, ticks in (("found",135), ("carry",105), ("reunion",72), ("exit",204)):
    clip = []
    for tick in range(0,ticks,3):
        with Image.open(frames / f"{shot}_{tick:03}.png") as frame:
            clip.append(frame.convert("RGB"))
    clip[0].save(out / f"{shot}.gif",save_all=True,append_images=clip[1:],
                 duration=50,loop=0,optimize=False,disposal=2)
copyfile(frames / "pairs_000.png",out / "pairs.png")
