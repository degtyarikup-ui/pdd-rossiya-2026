"""Spoken explanation captions for the overhead ticket reel."""

from bisect import bisect_right
from functools import lru_cache
from math import ceil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


FONT_PATH = Path(__file__).resolve().parents[2]/'assets/fonts/Onest-SemiBold.ttf'
FONT = ImageFont.truetype(str(FONT_PATH), 52 * 2)


@lru_cache(maxsize=64)
def caption_badge(words):
    # Supersampling smooths both the curved ends and the type on the moving shot.
    scale = 2
    width = max(90, ceil(FONT.getlength(words) / scale) + 60)
    height = 87
    badge = Image.new("RGBA", (width * scale, height * scale))
    draw = ImageDraw.Draw(badge)
    draw.rounded_rectangle(
        (0, 0, badge.width - 1, badge.height - 1),
        radius=23 * scale,
        fill="#0574F8",
    )
    draw.text((badge.width / 2, 60 * scale), words, font=FONT, fill="white", anchor="ms")
    return badge.resize((width, height), Image.Resampling.LANCZOS)


def draw_captions(frame, media_t, cues):
    """Draw the active one- or two-word caption in place on an RGBA video frame."""
    voice_t = media_t
    i = bisect_right([cue[0] for cue in cues], voice_t + 1e-8) - 1
    if i < 0:
        return
    start, end, words = cues[i]
    if voice_t >= end:
        return

    badge = caption_badge(words)
    progress = min(1.0, max(0.0, (voice_t - start) / 0.08))
    eased = 1 - (1 - progress) ** 2
    opacity = 0.45 + 0.55 * eased
    if i == len(cues) - 1 or cues[i + 1][0] > end + 0.10:
        opacity *= min(1.0, max(0.0, (end - voice_t) / 0.08))
    if opacity < 1:
        badge = badge.copy()
        badge.putalpha(badge.getchannel("A").point(lambda a: round(a * opacity)))
    x = (frame.width - badge.width) // 2
    y = 1538 + round(5 * (1 - eased))
    frame.alpha_composite(badge, (x, y))
