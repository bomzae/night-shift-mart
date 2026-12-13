"""Encode consecutive Main viewport frames from the 14.7 motion observation."""

import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / ".godot/p147_motion_frames"
REVIEW = ROOT / "artifacts/prompt14_7"
SHOTS = {
    "front_walk": "통로 걷기 · 정면",
    "side_walk": "통로 걷기 · 측면",
    "checkout_idle": "계산대 대기 · 호흡과 쇼핑백",
    "blink": "계산대 대기 · 눈 깜박임",
    "paid_exit": "결제 · 방향 전환과 퇴장",
    "multiple": "입구 · 고객 세 명",
}


def encode(frames_dir=FRAMES, review_dir=REVIEW, shots=SHOTS) -> None:
    data = json.loads((frames_dir / "capture_manifest.json").read_text(encoding="utf-8"))
    font = ImageFont.truetype(str(ROOT / "assets/fonts/Pretendard-SemiBold.otf"), 16)
    frame_paths = []
    for shot, label in shots.items():
        start, end = 0, data["counts"][shot]
        if shot == "blink":
            start = max(0, data["closed_eye"] - 12)
        for index in range(start, end):
            frame_paths.append((frames_dir / f"{shot}_{index:04d}.png", label))

    # One palette for all frames prevents tint changes around the moving character.
    samples = Image.new("RGB", (128, 72 * len(frame_paths[::6])))
    for index, (path, _) in enumerate(frame_paths[::6]):
        with Image.open(path) as raw:
            samples.paste(raw.convert("RGB").resize((128, 72)), (0, index * 72))
    palette = samples.quantize(colors=248)
    table = palette.getpalette()
    table[248 * 3 : 250 * 3] = [27, 32, 43, 244, 244, 240]
    palette.putpalette(table)

    output_frames = []
    for path, label in frame_paths:
        with Image.open(path) as raw:
            frame = raw.convert("RGB").resize((768, 432), Image.Resampling.LANCZOS)
        draw = ImageDraw.Draw(frame)
        width = round(draw.textlength(label, font=font))
        draw.rounded_rectangle((14, 394, 34 + width, 422), radius=5, fill=(27, 32, 43))
        draw.text((24, 399), label, font=font, fill=(244, 244, 240))
        output_frames.append(frame.quantize(palette=palette, dither=Image.Dither.NONE))
    path = review_dir / "customer_motion.gif"
    output_frames[0].save(
        path, save_all=True, append_images=output_frames[1:],
        duration=round(1000 / data["fps"]), loop=0, optimize=False,
    )
    with Image.open(path) as check:
        total = 0
        for index in range(check.n_frames):
            check.seek(index)
            total += check.info["duration"]
    print(f"{path.name}: {len(frame_paths)} source frames, {total / 1000:.2f}s, {path.stat().st_size:,} bytes")


if __name__ == "__main__":
    encode()
