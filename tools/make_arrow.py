# Draws Nolvus_Guides/Media/Arrow.tga: our own compact navigation arrowhead (64x64, points up).
# Rendered 8x larger and shrunk with premultiplied alpha, so the edge is smooth with no halo;
# the colour of fully clear pixels is spread from the outline so bilinear filtering in the
# game cannot pull in a dark or light fringe.
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S, N = 8, 64
W = N * S

def poly(pts):
    return [(x * S, y * S) for x, y in pts]

# Arrowhead (64 grid): tip, right wing, notch, left wing
TIP, R, NOTCH, L = (32, 3.5), (55, 59), (32, 44), (9, 59)
shape = [TIP, R, NOTCH, L]

def mask_from(points, grow=0.0):
    im = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(im)
    p = poly(points)
    d.polygon(p, fill=255)
    if grow > 0:
        w = int(grow * 2 * S)
        d.line(p + [p[0]], fill=255, width=w, joint="curve")
        for x, y in p:
            r = grow * S
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return np.asarray(im, dtype=np.float32) / 255.0

outer = mask_from(shape, 1.6)                         # whole shape including outline
inner_im = Image.fromarray((mask_from(shape, 0.0) * 255).astype(np.uint8))
inner_im = inner_im.filter(ImageFilter.MinFilter(2 * int(3.2 * S) + 1))   # fill = shape shrunk by outline width
inner = np.asarray(inner_im, dtype=np.float32) / 255.0
inner = np.minimum(inner, outer)

yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
u = xx / W
v = yy / W
# Two facets split down the middle: left lighter, right darker, gold, soft vertical gradient
left = (xx < W * 0.5)
base_l = np.stack([1.00 - 0.10 * v, 0.84 - 0.18 * v, 0.28 - 0.10 * v], -1)
base_r = np.stack([0.86 - 0.10 * v, 0.62 - 0.16 * v, 0.10 - 0.04 * v], -1)
fill = np.where(left[..., None], base_l, base_r)
# thin bright edge along the top of the left facet and a light inner rim for crispness
rim_im = Image.fromarray((inner * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(2 * int(1.1 * S) + 1))
rim = inner - np.asarray(rim_im, dtype=np.float32) / 255.0
fill = fill + rim[..., None] * np.array([0.18, 0.18, 0.12], dtype=np.float32) * np.where(left, 1.0, 0.45)[..., None]
fill = np.clip(fill, 0, 1)
outline_col = np.array([0.09, 0.06, 0.03], dtype=np.float32)

color = outline_col[None, None, :] * (1 - inner[..., None]) + fill * inner[..., None]
alpha = outer
# premultiplied downsample (box average) = no fringe
pm = color * alpha[..., None]
pm = pm.reshape(N, S, N, S, 3).mean((1, 3))
a = alpha.reshape(N, S, N, S).mean((1, 3))
rgb = np.where(a[..., None] > 1e-6, pm / np.maximum(a[..., None], 1e-6), outline_col)
# clear texels carry the outline colour (no black/white matte under filtering)
rgb = np.where(a[..., None] < 1 / 255.0, outline_col, rgb)
a = np.where(a < 1 / 255.0, 0, a)
out = np.dstack([np.clip(rgb, 0, 1), a])
img = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
img.save("/workspace/ng_303/Nolvus_Guides/Media/Arrow.tga", compression=None)
img.save("/tmp/arrow64.png")
print("saved", img.size, "bbox", img.getbbox())
