# Faithful high-res redraws of four Forever in-game arrow icons.
# Each is drawn 8x oversize, then downsampled with premultiplied alpha so edges
# are smooth and fully-clear texels carry the outline colour (no halo/fringe).
import os, numpy as np
from PIL import Image, ImageDraw, ImageFilter

S, N = 4, 128
W = N * S
OUT = "/workspace/ng_303/Nolvus_Guides/Media"
os.makedirs(OUT, exist_ok=True)

def mask_from(shapes, grow=0.0):
    """shapes: list of ('poly', pts) or ('ellipse', (cx,cy,rx,ry)) in 0..N coords."""
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    for kind, data in shapes:
        if kind == "poly":
            p = [(x * S, y * S) for x, y in data]
            d.polygon(p, fill=255)
            if grow > 0:
                w = max(1, int(grow * 2 * S))
                d.line(p + [p[0]], fill=255, width=w, joint="curve")
                r = grow * S
                for x, y in p:
                    d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        else:
            cx, cy, rx, ry = data
            growx, growy = (grow, grow * (ry / rx if rx else 1))
            box = ((cx - rx - growx) * S, (cy - ry - growy) * S,
                   (cx + rx + growx) * S, (cy + ry + growy) * S)
            d.ellipse(box, fill=255)
    return np.asarray(im, dtype=np.float32) / 255.0

def shrink(mask, px):
    if px <= 0:
        return mask
    k = 2 * int(px * S) + 1
    im = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8))
    im = im.filter(ImageFilter.MinFilter(k))
    return np.asarray(im, dtype=np.float32) / 255.0

def downsample(color, alpha, outline_col):
    pm = color * alpha[..., None]
    pm = pm.reshape(N, S, N, S, 3).mean((1, 3))
    a = alpha.reshape(N, S, N, S).mean((1, 3))
    rgb = np.where(a[..., None] > 1e-6, pm / np.maximum(a[..., None], 1e-6), outline_col)
    rgb = np.where(a[..., None] < 1 / 255.0, outline_col, rgb)
    a = np.where(a < 1 / 255.0, 0, a)
    out = np.dstack([np.clip(rgb, 0, 1), a])
    return Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")

def save(name, img):
    path = os.path.join(OUT, name)
    img.save(path, compression=None)
    print(name, img.size, "bbox", img.getbbox())
    return img

yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
u, v = xx / W, yy / W  # 0..1 over the 256 grid

# ---------------------------------------------------------------------------
# 1  Navigation chevron  (Interface\Navigation\IngameNavigationUI crop)
# Wide squat gold triangle, darker left, lighter right, heavy black outline.
# The source art sits in the top of a 26x29 crop; we centre it in 256.
# ---------------------------------------------------------------------------
# Source pixels roughly: tip ~ (12, 2), left (2, 16), right (22, 16) in 26x29,
# with ~2px black outline. Scaled into a 256 canvas with padding.
nav_tip   = (64,  24)
nav_left  = (14,  94)
nav_right = (114, 94)
nav_poly  = [nav_tip, nav_right, nav_left]
nav_outline = np.array([0.04, 0.03, 0.02], dtype=np.float32)
nav_outer = mask_from([("poly", nav_poly)], grow=5.0)
nav_fill  = shrink(nav_outer, 5.0)
# two facets split down the vertical midline
left = xx < W * 0.5
col_l = np.stack([0.82 - 0.10 * v, 0.48 - 0.10 * v, 0.04 + 0.00 * v], -1)  # darker gold
col_r = np.stack([0.98 - 0.06 * v, 0.72 - 0.10 * v, 0.10 + 0.02 * v], -1)  # brighter gold
# slightly lighter near the tip
tip_boost = np.clip(1.0 - (v - 0.20) / 0.35, 0, 1) * 0.10
fill = np.where(left[..., None], col_l, col_r) + tip_boost[..., None]
# a thin highlight along the right inner edge of the outline
rim = nav_fill - shrink(nav_fill, 1.5)
fill = fill + rim[..., None] * np.array([0.12, 0.10, 0.04]) * np.where(left, 0.35, 1.0)[..., None]
fill = np.clip(fill, 0, 1)
color = nav_outline[None, None, :] * (1 - nav_fill[..., None]) + fill * nav_fill[..., None]
save("ArrowNav.tga", downsample(color, nav_outer, nav_outline))

# ---------------------------------------------------------------------------
# 6  Super-tracker  (Interface\Minimap\SuperTrackerArrow)
# Gold chevron with a gold disc sitting over the bottom point.
# ---------------------------------------------------------------------------
# Chevron: tip (128, 40), left (20, 150), right (236, 150)
# Disc centred just under the chevron's bottom, ~ r=46
st_tip, st_l, st_r = (64, 18), (9, 78), (119, 78)
st_poly = [st_tip, st_r, st_l]
st_cx, st_cy, st_rdisc = 64.0, 84.0, 23.0
st_outline = np.array([0.05, 0.04, 0.02], dtype=np.float32)
st_outer = np.maximum(
    mask_from([("poly", st_poly)], grow=4.0),
    mask_from([("ellipse", (st_cx, st_cy, st_rdisc, st_rdisc))], grow=4.0),
)
st_fill = np.maximum(
    shrink(mask_from([("poly", st_poly)], grow=4.0), 4.0),
    shrink(mask_from([("ellipse", (st_cx, st_cy, st_rdisc, st_rdisc))], grow=4.0), 4.0),
)
# chevron: left darker, right mid-gold; disc: even gold with a top highlight
ones = np.ones_like(v)
chev_l = np.stack([0.78 - 0.08 * v, 0.62 - 0.12 * v, 0.10 * ones], -1)
chev_r = np.stack([0.90 - 0.08 * v, 0.74 - 0.12 * v, 0.14 * ones], -1)
chev = np.where((xx < W * 0.5)[..., None], chev_l, chev_r)
# disc: slightly brighter gold, radial highlight at top-left
dx = (xx / S - st_cx) / st_rdisc
dy = (yy / S - st_cy) / st_rdisc
rad = np.sqrt(dx * dx + dy * dy)
disc_hl = np.clip(1.0 - ((dx + 0.25) ** 2 + (dy + 0.35) ** 2) / 0.7, 0, 1)
disc = np.array([0.92, 0.74, 0.12], dtype=np.float32) + disc_hl[..., None] * np.array([0.08, 0.10, 0.04], dtype=np.float32)
disc = np.clip(disc, 0, 1)
# where the disc sits, use disc colour (it covers the chevron's bottom)
disc_mask = shrink(mask_from([("ellipse", (st_cx, st_cy, st_rdisc, st_rdisc))], grow=4.0), 4.0)
fill = chev * (1 - disc_mask[..., None]) + disc * disc_mask[..., None]
fill = np.clip(fill, 0, 1)
color = st_outline[None, None, :] * (1 - st_fill[..., None]) + fill * st_fill[..., None]
save("ArrowSuper.tga", downsample(color, st_outer, st_outline))

# ---------------------------------------------------------------------------
# 7  Quest arrow  (Interface\Minimap\Minimap-QuestArrow)  -- default
# Classic gold arrow: pointed head, short flared stem, darker right / bottom,
# brighter left / top, heavy black outline.
# ---------------------------------------------------------------------------
# Head: tip (128, 16), left wing (28, 128), right wing (228, 128)
# Stem flares slightly at the bottom: (88, 128) -> (72, 232) / (168, 128) -> (184, 232)
# A small V-notch under the head is implied by the darker mid-band; we keep a
# continuous stem that meets the head.
q_head = [(64, 8), (114, 64), (84, 64), (92, 118), (36, 118), (44, 64), (14, 64)]
q_outline = np.array([0.05, 0.03, 0.01], dtype=np.float32)
q_outer = mask_from([("poly", q_head)], grow=4.5)
q_fill  = shrink(q_outer, 4.5)
# lighting: left/top bright gold, right/bottom darker; a centre crease
bright = np.stack([0.98, 0.86, 0.28], 0)
mid    = np.stack([0.90, 0.70, 0.16], 0)
dark   = np.stack([0.62, 0.42, 0.08], 0)
# shade by a diagonal from top-left (bright) to bottom-right (dark)
shade = np.clip((u * 0.55 + v * 0.70) / 1.0, 0, 1)
fill = bright * (1 - shade)[..., None] + dark * shade[..., None]
# a bright ridge down the left of the centre line
ridge = np.exp(-((u - 0.42) ** 2) / (2 * 0.03 ** 2)) * np.clip(1.2 - v * 0.6, 0, 1)
fill = fill + ridge[..., None] * np.array([0.10, 0.08, 0.02])
# slightly darker on the stem (v > head base ~128/256)
stem = np.clip((v - 0.48) / 0.15, 0, 1)
fill = fill * (1 - 0.18 * stem)[..., None]
fill = np.clip(fill, 0, 1)
color = q_outline[None, None, :] * (1 - q_fill[..., None]) + fill * q_fill[..., None]
save("ArrowQuest.tga", downsample(color, q_outer, q_outline))

# ---------------------------------------------------------------------------
# 9  Vignette arrow  (Interface\Minimap\Minimap-VignetteArrow)
# Same silhouette as the quest arrow, but cool blue-lilac, left almost white,
# right mid-blue, very dark navy outline.
# ---------------------------------------------------------------------------
v_head = [(64, 8), (114, 64), (84, 64), (92, 118), (36, 118), (44, 64), (14, 64)]
v_outline = np.array([0.07, 0.07, 0.16], dtype=np.float32)
v_outer = mask_from([("poly", v_head)], grow=4.5)
v_fill  = shrink(v_outer, 4.5)
bright = np.stack([0.86, 0.88, 0.96], 0)
mid    = np.stack([0.62, 0.66, 0.82], 0)
dark   = np.stack([0.38, 0.40, 0.56], 0)
# split almost down the middle: left bright, right mid/dark
t = np.clip((u - 0.46) / 0.10, 0, 1)  # sharp-ish centre crease
fill = bright * (1 - t)[..., None] + mid * t[..., None]
# a touch darker toward the bottom-right of the right facet
fill = fill * (1 - 0.18 * t * v)[..., None]
stem = np.clip((v - 0.48) / 0.15, 0, 1)
fill = fill * (1 - 0.12 * stem)[..., None]
fill = np.clip(fill, 0, 1)
color = v_outline[None, None, :] * (1 - v_fill[..., None]) + fill * v_fill[..., None]
save("ArrowVignette.tga", downsample(color, v_outer, v_outline))
