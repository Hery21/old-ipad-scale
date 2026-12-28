"""Small pixel-art kit for the concept mock-ups. One art pixel is 2 x 2 points, 4 x 4 on the iPad 3's screen."""
import os
from PIL import Image, ImageChops, ImageDraw, ImageFont

FONTS = os.environ.get("GALMURI", os.path.expanduser("~/yt-old-idevice/Resources"))
BOLD = ImageFont.truetype(f"{FONTS}/Galmuri11-Bold.ttf", 12)
TEXT = ImageFont.truetype(f"{FONTS}/Galmuri11.ttf", 12)
SMALL = ImageFont.truetype(f"{FONTS}/Galmuri9.ttf", 10)


def canvas(w, h, color=(0, 0, 0, 0)):
    image = Image.new("RGBA", (w, h), color)
    draw = ImageDraw.Draw(image)
    draw.fontmode = "1"
    return image, draw


class Sprite:
    """Shapes on masks: `add` grows the body, `on` paints only where the body is, `ink` outlines all of it."""

    def __init__(self, w, h):
        self.image, _ = canvas(w, h)
        self.size = (w, h)

    def mask(self, shape):
        m = Image.new("1", self.size)
        shape(ImageDraw.Draw(m))
        return m

    def add(self, color, shape):
        self.image.paste(color, (0, 0), self.mask(shape))
        return self

    def on(self, color, shape):
        body = self.image.getchannel("A").point(lambda a: 255 if a else 0).convert("1")
        self.image.paste(color, (0, 0), ImageChops.logical_and(self.mask(shape), body))
        return self

    def ink(self, color):
        body = self.image.getchannel("A").point(lambda a: 255 if a else 0).convert("1")
        grown = Image.new("1", self.size)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            moved = Image.new("1", self.size)
            moved.paste(body, (dx, dy))
            grown = ImageChops.logical_or(grown, moved)
        out, _ = canvas(*self.size)
        out.paste(color, (0, 0), grown)
        out.alpha_composite(self.image)
        self.image = out
        return self


def poly(*points):
    return lambda d: d.polygon(points, fill=1)


def oval(*box):
    return lambda d: d.ellipse(box, fill=1)


def rect(*box):
    return lambda d: d.rectangle(box, fill=1)


def dots(*points):
    return lambda d: d.point(points, fill=1)


def box(d, x, y, w, h, fill):
    """A plain rectangle with its corner pixel stepped off."""
    d.rectangle((x + 1, y, x + w - 2, y + h - 1), fill=fill)
    d.rectangle((x, y + 1, x + w - 1, y + h - 2), fill=fill)


def key(d, x, y, w, h, fill, below, text, ink, font=BOLD):
    box(d, x, y + 1, w, h, below)
    box(d, x, y, w, h - 1, fill)
    d.text((x + (w - d.textlength(text, font)) // 2, y + (h - 14) // 2), text, ink, font)


def right(d, x, y, text, ink, font=SMALL):
    d.text((x - d.textlength(text, font), y), text, ink, font)


def center(d, x, y, text, ink, font=TEXT):
    d.text((x - d.textlength(text, font) // 2, y), text, ink, font)


def fake_code(d, x, y, ink, paper, cell=4, n=25):
    """Looks like a QR code and is none."""
    import random
    r = random.Random(3)
    d.rectangle((x - cell * 2, y - cell * 2, x + cell * (n + 2) - 1, y + cell * (n + 2) - 1), fill=paper)
    for i in range(n):
        for j in range(n):
            if r.random() < 0.48:
                d.rectangle((x + i * cell, y + j * cell, x + i * cell + cell - 1, y + j * cell + cell - 1), fill=ink)
    for i, j in ((0, 0), (n - 7, 0), (0, n - 7)):
        for a, b, c in ((-1, 9, paper), (0, 7, ink), (1, 5, paper), (2, 3, ink)):
            p, q = x + (i + a) * cell, y + (j + a) * cell
            d.rectangle((max(p, x - cell), max(q, y - cell), p + b * cell - 1, q + b * cell - 1), fill=c)


def up(image, n):
    return image.resize((image.width * n, image.height * n), Image.NEAREST)
