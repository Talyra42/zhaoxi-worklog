"""生成朝夕工时的应用图标与启动图资源（无需第三方设计工具）。

依赖 Pillow。运行：python tool/generate_icons.py
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ICON_DIR = ROOT / "assets" / "icon"
RES_DIR = ROOT / "android" / "app" / "src" / "main" / "res"

PINE = "#173F34"
PINE_LIGHT = "#2B6251"
IVORY = "#FFF7E6"
GOLD = "#EAB66A"
WARM = "#F0A47A"
SCALE = 3
SIZE = 1024


def draw_mark(size: int, *, include_warm_glow: bool = False) -> Image.Image:
    """透明底的品牌符号：地平线上的半轮太阳、三束晨光和一条金色地平线。"""
    s = size * SCALE
    image = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)

    def p(x: float, y: float) -> tuple[int, int]:
        return (round(x * s / SIZE), round(y * s / SIZE))

    # 半轮太阳
    cx, cy, radius = 512.0, 558.0, 148.0
    box = [p(cx - radius, cy - radius), p(cx + radius, cy + radius)]
    draw.pieslice(box, start=180, end=360, fill=IVORY)

    # 三束晨光
    for angle_deg in (-144, -90, -36):
        angle = math.radians(angle_deg)
        inner, outer = 218.0, 286.0
        start = (cx + math.cos(angle) * inner, cy + math.sin(angle) * inner)
        end = (cx + math.cos(angle) * outer, cy + math.sin(angle) * outer)
        draw.line([p(*start), p(*end)], fill=IVORY, width=round(42 * s / SIZE))
        cap = 21 * s / SIZE
        for x, y in (start, end):
            px, py = p(x, y)
            draw.ellipse((px - cap, py - cap, px + cap, py + cap), fill=IVORY)

    # 主地平线
    draw.line(
        [p(210, cy + 1), p(814, cy + 1)],
        fill=IVORY,
        width=round(48 * s / SIZE),
    )
    cap = 24 * s / SIZE
    for x in (210, 814):
        px, py = p(x, cy + 1)
        draw.ellipse((px - cap, py - cap, px + cap, py + cap), fill=IVORY)

    # 金色短地平线，像晨光落在地面上
    draw.line(
        [p(348, cy + 110), p(676, cy + 110)],
        fill=GOLD,
        width=round(30 * s / SIZE),
    )
    cap = 15 * s / SIZE
    for x in (348, 676):
        px, py = p(x, cy + 110)
        draw.ellipse((px - cap, py - cap, px + cap, py + cap), fill=GOLD)

    if include_warm_glow:
        glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        glow_draw = ImageDraw.Draw(glow)
        gx, gy, gr = round(830 * s / SIZE), round(180 * s / SIZE), round(280 * s / SIZE)
        glow_draw.ellipse((gx - gr, gy - gr, gx + gr, gy + gr), fill=(240, 164, 122, 40))
        glow = glow.filter(ImageFilter.GaussianBlur(round(90 * s / SIZE)))
        image = Image.alpha_composite(glow, image)

    return image.resize((size, size), Image.Resampling.LANCZOS)


def draw_background(size: int, *, round_corners: bool) -> Image.Image:
    s = size * SCALE
    image = Image.new("RGBA", (s, s), PINE)
    draw = ImageDraw.Draw(image)
    # 左上角的柔和冷绿高光
    overlay = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    radius = round(760 * s / SIZE)
    gx, gy = round(140 * s / SIZE), round(40 * s / SIZE)
    od.ellipse((gx - radius, gy - radius, gx + radius, gy + radius), fill=(50, 111, 89, 135))
    overlay = overlay.filter(ImageFilter.GaussianBlur(round(70 * s / SIZE)))
    image = Image.alpha_composite(image, overlay)
    draw = ImageDraw.Draw(image)
    # 右上角淡淡的暖光
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gx, gy, gr = round(840 * s / SIZE), round(145 * s / SIZE), round(280 * s / SIZE)
    gd.ellipse((gx - gr, gy - gr, gx + gr, gy + gr), fill=(240, 164, 122, 64))
    glow = glow.filter(ImageFilter.GaussianBlur(round(90 * s / SIZE)))
    image = Image.alpha_composite(image, glow)

    if round_corners:
        mask = Image.new("L", (s, s), 0)
        md = ImageDraw.Draw(mask)
        md.rounded_rectangle((0, 0, s - 1, s - 1), radius=round(228 * s / SIZE), fill=255)
        image.putalpha(mask)
    return image.resize((size, size), Image.Resampling.LANCZOS)


def main() -> None:
    ICON_DIR.mkdir(parents=True, exist_ok=True)

    # 旧版 / 桌面图标：松绿底 + 品牌符号
    legacy = draw_background(SIZE, round_corners=True)
    mark = draw_mark(SIZE)
    # 把符号稍微放大并居中，让桌面图标更清晰
    enlarged = mark.resize((round(SIZE * 0.92), round(SIZE * 0.92)), Image.Resampling.LANCZOS)
    legacy.alpha_composite(enlarged, ((SIZE - enlarged.width) // 2, (SIZE - enlarged.height) // 2 + 10))
    legacy.save(ICON_DIR / "app_icon.png")

    # Android 自适应图标前景：透明底，符号留在 66% 安全区内
    foreground = draw_mark(SIZE)
    foreground.save(ICON_DIR / "app_icon_foreground.png")

    # 启动时使用的小符号（圆角松绿底），给旧版桌面临时图标用
    splash_dir = RES_DIR / "drawable-nodpi"
    splash_dir.mkdir(parents=True, exist_ok=True)
    splash_bg = draw_background(384, round_corners=True)
    splash_mark = draw_mark(384).resize((round(384 * 0.92), round(384 * 0.92)), Image.Resampling.LANCZOS)
    splash_bg.alpha_composite(splash_mark, ((384 - splash_mark.width) // 2, (384 - splash_mark.height) // 2 + 4))
    splash_bg.save(splash_dir / "splash_icon.png")

    # 方便在 README / 交付说明里预览
    preview = Image.new("RGBA", (900, 460), "#F4F0E6")
    preview.alpha_composite(legacy.resize((360, 360), Image.Resampling.LANCZOS), (60, 50))
    adaptive = draw_background(SIZE, round_corners=False)
    adaptive.alpha_composite(foreground)
    preview.alpha_composite(adaptive.resize((360, 360), Image.Resampling.LANCZOS), (480, 50))
    preview.convert("RGB").save(ICON_DIR / "app_icon_preview.png")
    print("Icons generated.")


if __name__ == "__main__":
    main()
