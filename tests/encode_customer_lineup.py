"""Publish the 14.8 contact sheets and animated Main review from real Godot frames."""

from pathlib import Path
from shutil import copyfile

from PIL import Image, ImageDraw, ImageFont
from encode_customer_motion import SHOTS, encode

ROOT = Path(__file__).resolve().parents[1]
FRAMES = ROOT / ".godot/p148_motion_frames"
OUTPUT = ROOT / "artifacts/prompt14_8"
PRESETS = {
    "approved": "시트러스 · 승인 원본",
    "dairy": "우유",
    "granola": "시리얼",
    "paprika": "파프리카 칩",
    "marina": "마린 스트라이프",
    "lilac": "라일락",
    "orchard": "과수원",
    "espresso": "에스프레소",
    "tide": "씨글라스",
}
VIEWS = {"front": "정면", "three_quarter": "45도", "side": "측면", "rear": "후면"}


def sheets():
    fonts = ROOT / "assets/fonts"
    title = ImageFont.truetype(str(fonts / "Pretendard-Bold.otf"), 38)
    caption = ImageFont.truetype(str(fonts / "Pretendard-SemiBold.otf"), 22)
    secondary = ImageFont.truetype(str(fonts / "Pretendard-Medium.otf"), 18)
    card_w, card_h, label_h, margin, gap = 390, 450, 43, 24, 12
    out = OUTPUT / "portraits"
    out.mkdir(parents=True, exist_ok=True)
    for view, label in VIEWS.items():
        width = margin * 2 + 3 * card_w + 2 * gap
        top = 88
        height = top + 3 * (card_h + label_h) + 2 * gap + margin
        board = Image.new("RGB", (width, height), "#f5f2eb")
        draw = ImageDraw.Draw(board)
        draw.text((margin, 23), "일반 고객  /  " + label, font=title, fill="#243b42")
        draw.text((width - margin, 46), "NIGHT SHIFT MART", font=secondary,
                  anchor="rm", fill="#476169")
        for i, (preset, name) in enumerate(PRESETS.items()):
            x, y = margin + (i % 3) * (card_w + gap), top + (i // 3) * (card_h + label_h + gap)
            path = FRAMES / "studio" / f"{preset}_{view}.png"
            with Image.open(path) as frame:
                board.paste(frame.convert("RGB").resize((card_w, card_h), Image.Resampling.LANCZOS), (x, y))
            draw.rectangle((x, y + card_h, x + card_w - 1, y + card_h + label_h - 1), fill="#e8e7dd")
            draw.text((x + 14, y + card_h + 9), name, font=caption, fill="#243b42")
            draw.text((x + card_w - 14, y + card_h + 22), preset.upper(), anchor="rm",
                      font=secondary, fill="#466169")
            if view == "three_quarter":
                copyfile(path, out / f"{preset}.png")
        board.save(OUTPUT / f"lineup_{view}.png", optimize=True)


def publish():
    sheets()
    # In this frame all three moving customers are visible between their neighbours.
    copyfile(FRAMES / "multiple_0022.png", OUTPUT / "multiple.png")
    encode(FRAMES, OUTPUT, {**SHOTS, "checkout_idle": "계산대 대기 · 호흡"})


if __name__ == "__main__":
    publish()
