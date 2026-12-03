"""Paper, ink and hand compositing primitives."""
import math
import numpy as np
from PIL import Image, ImageFilter

W,H=1080,1920

def clamp(value):
    return min(max(value, 0), 1)

def progress(t, a, b):
    return clamp((t - a) / (b - a))

def ease(x):
    return x * x * (3 - 2 * x)

def between(a, b, x):
    return a + (b - a) * x

def marker_height(x, height=0):
    return math.sin(x * 0.014 + 0.3) * 2.7 + math.sin(x * .031) * 1.15 + height

def make_ink(width, height, rgb, seed):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:height, 0:width]
    theta = x * .014 + .3
    wobble = np.sin(theta) * 2.7 + np.sin(x * .031) * 1.15
    lower = 9 + wobble + .8 * np.sin(.065 * x) + .4 * np.sin(.30 * x)
    upper = height - 11 + wobble + 1.2 * np.sin(.053 * x) - .55 * np.sin(.28 * x)
    strand = (.8 * np.sin(y * .87) + .7 * np.sin(y * 1.65 + x * .05))
    edge = np.clip((y - lower) / 2.6, 0, 1) * np.clip((upper - y) / 2.8, 0, 1)
    start = np.clip((x - .10 * (y - height / 2) - 1) / 8, 0, 1)
    end = np.clip((width - x - .12 * (y - height / 2)) / 10, 0, 1)
    alpha = edge * start * end * (104 + 9 * strand + rng.normal(0, 3.1, size=x.shape))
    rgba = np.zeros((height, width, 4), dtype=np.uint8)
    rgba[:, :, :3] = rgb
    rgba[:, :, 3] = np.uint8(np.clip(alpha, 0, 255))
    return Image.fromarray(rgba)

def place_stroke(frame, ink, fraction, x, y):
    shown = round(ink.width * fraction)
    if shown:
        frame.alpha_composite(ink.crop((0, 0, shown, ink.height)), (x, y - ink.height // 2))

def extend_forearm(im):
    # The source cuts the forearm diagonally at the corner of the image.
    # Extend its visible length in the direction of the arm so that cut stays offscreen.
    angle = math.radians(38)
    c, s = math.cos(angle), math.sin(angle)
    margin = 420
    aligned = im.transform((1970, 960), Image.Transform.AFFINE,
                           (c, -s, s * margin, s, c, -c * margin),
                           resample=Image.Resampling.BICUBIC)
    start = 1130
    arm_end = aligned.crop((start, 0, aligned.width, aligned.height))
    arm_end = arm_end.resize((arm_end.width * 3, aligned.height), Image.Resampling.BICUBIC)
    long_arm = Image.new('RGBA', (start + arm_end.width, aligned.height))
    long_arm.paste(aligned.crop((0, 0, start, aligned.height)))
    long_arm.paste(arm_end, (start, 0))
    return long_arm.transform((2540, 2200), Image.Transform.AFFINE,
                              (c, s, 0, -s, c, margin), resample=Image.Resampling.BICUBIC)

def load_hand(path):
    im = Image.open(path).convert('RGBA')
    mask = im.getchannel('A')
    assert mask.getextrema()[0] == 0 and mask.getextrema()[1] > 245
    assert mask.crop((im.width - 3, 0, im.width, im.height)).getextrema()[1] > 235
    ys, xs = np.asarray(mask).nonzero()
    left = xs.min()
    opaque = np.asarray(mask) > 160
    ys, xs = opaque.nonzero()
    min_x = xs.min()
    tip_y = int(np.median(ys[xs <= min_x + 12]))
    print(path.name, im.size, 'left',left, 'nib pivot', (min_x + 3, tip_y), flush=True)
    return extend_forearm(im), (min_x + 3, tip_y)

def paint_hand(frame, hand, x, y, angle, scale):
    im, (tip_x, tip_y) = hand
    # Inverse affine sampling around the marker tip. The forearm continues beyond the frame.
    a = math.radians(angle)
    c, s = math.cos(a) / scale, math.sin(a) / scale
    x0 = max(0, math.floor(x - 85))
    y0 = max(0, math.floor(y - 230))
    y1 = min(H, math.ceil(y + 1050))
    if x0 >= W or y0 >= y1:
        return
    dx, dy = x0 - x, y0 - y
    matrix = (c, -s, tip_x + c * dx - s * dy,
              s, c, tip_y + s * dx + c * dy)
    patch = im.transform((W - x0, y1 - y0), Image.Transform.AFFINE,
                         matrix, resample=Image.Resampling.BICUBIC)
    box = patch.getchannel('A').getbbox()
    if box:
        patch = patch.crop(box)
        px, py = x0 + box[0], y0 + box[1]
        alpha = patch.getchannel('A')
        for shift,blur,opacity in ((24,13,.44),(8,4,.34)):
            matte=Image.new('L',(patch.width+80,patch.height+80))
            matte.paste(alpha.point(lambda v: round(v*opacity)),(40,40))
            shadow=Image.new('RGBA',matte.size,(28,22,22))
            shadow.putalpha(matte.filter(ImageFilter.GaussianBlur(blur)))
            frame.alpha_composite(shadow,(px-40+shift,py-40+shift))
        frame.alpha_composite(patch,(px,py))

def on_table(m, p):
    a, b, d = (m @ (p[0], p[1], 1))
    return a / d, b / d

def lay_paper(frame, paper_tex, mat, corners):
    x0 = max(0, math.floor(min(p[0] for p in corners)) - 2)
    y0 = max(0, math.floor(min(p[1] for p in corners)) - 2)
    x1 = min(W, math.ceil(max(p[0] for p in corners)) + 2)
    y1 = min(H, math.ceil(max(p[1] for p in corners)) + 2)
    if x0 >= x1 or y0 >= y1:
        return
    inv = np.linalg.inv(mat) @ np.array(((1,0,x0), (0,1,y0), (0,0,1)))
    inv = inv / inv[2,2]
    region = paper_tex.transform((x1-x0,y1-y0), Image.Transform.PERSPECTIVE,
                                 inv.flatten()[:8], Image.Resampling.BICUBIC)
    frame.alpha_composite(region, (x0,y0))

def placement_grip(im):
    a = np.asarray(im.getchannel('A'))
    ys, xs = np.nonzero(a > 170)
    tip_x = int(xs.min()) + 8
    tip_y = int(np.median(ys[xs <= tip_x + 6]))
    print('placement hand pivot:', (tip_x, tip_y), flush=True)
    return extend_forearm(im), (tip_x, tip_y)
