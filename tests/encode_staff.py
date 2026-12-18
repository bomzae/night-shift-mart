"""Encode the Main captures at real simulation speed. Requires imageio-ffmpeg."""
from pathlib import Path
import subprocess
from imageio_ffmpeg import get_ffmpeg_exe

PROJECT = Path(__file__).resolve().parents[1]
SOURCE = PROJECT / ".godot/staff1412"
OUT = PROJECT / "artifacts/prompt14_12"
ITEMS = ["can", "cereal", "watermelon", "bat", "cart", "extinguisher", "mop"]


def encode(name, view, shots):
    # The source takes are 60 Hz with every third frame captured.
    files = []
    for key in shots:
        length = {"motion": 390, "downed": 78, "bat": 120}.get(key, 102)
        files.extend(SOURCE / f"{view}_{key}_{i:04d}.png" for i in range(0, length, 3))
    cmd = [get_ffmpeg_exe(), "-hide_banner", "-loglevel", "error", "-y",
           "-framerate", "20", "-f", "image2pipe", "-vcodec", "png", "-i", "-",
           "-an", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", str(OUT / f"{name}.mp4")]
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as encoder:
        for image in files:
            encoder.stdin.write(image.read_bytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError(f"Encoding failed for {name}")
    print(name, len(files), "frames")


if __name__ == "__main__":
    encode("first_person", "local", ITEMS)
    encode("movement", "external", ["motion", "downed"])
    encode("handling", "external", ITEMS)
