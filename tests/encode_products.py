"""Encode the actual 60 Hz Main fixture's alternate-frame captures (imageio-ffmpeg)."""
from pathlib import Path
import subprocess
import sys

from imageio_ffmpeg import get_ffmpeg_exe

base = Path(__file__).resolve().parents[1]
if "--household" in sys.argv:
    folder, film, cart_count = "prompt14_16", "householdFilm", 86
elif "--pantry" in sys.argv:
    folder, film, cart_count = "prompt14_15", "pantryFilm", 116
else:
    folder, film, cart_count = "prompt14_14", "marketFilm", 101
raw = base / ".godot" / film
out = base / "artifacts" / folder / "animation"
out.mkdir(exist_ok=True, parents=True)
clips = [("cart", cart_count), ("throw", 48), ("restock", 113)]
if "--household" in sys.argv:
    clips.append(("pan_hit", 84))
for key, count in clips:
    cmd = [get_ffmpeg_exe(), "-v", "error", "-y"]
    for suffix in (["_player", ""] if key != "cart" else [""]):
        for index in range(count):
            if not (raw / f"{key}_{index:04d}{suffix}.png").is_file():
                raise FileNotFoundError(f"{key} {index} {suffix}")
        cmd += ["-framerate", "30", "-i", str(raw / (key+"_%04d"+suffix+".png"))]
    if key != "cart":
        cmd += ["-filter_complex", "hstack=inputs=2"]
    subprocess.run(cmd + ["-frames:v", str(count), "-c:v", "libx264", "-crf", "16",
                          "-threads", "6", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
                          str(out/(key+".mp4"))], check=True)
