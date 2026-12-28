"""The three characters. Each is drawn once, small enough for the 38-pixel icon (4 x 4 screen pixels each on the iPad 3)."""
from px import *

INK = "#2B2140"


def fish(eye="open", tail=0, dead=False):
    """A coelacanth: thought extinct for 66 million years, then found alive."""
    body, dark, light, spot = ("#4B63B8", "#35468F", "#6F8BDB", "#CFE8F2") if not dead else ("#8A8FA8", "#6C718C", "#A5AABF", "#C9CDDB")
    s = Sprite(38, 30)
    t = tail
    s.add(dark, poly((11, 7), (14, 2), (18, 2), (18, 8)))                     # first back fin
    s.add(dark, rect(20, 5, 24, 9)).add(dark, rect(21, 4, 23, 4))             # the second, and its twin below
    s.add(dark, rect(20, 19, 24, 23)).add(dark, rect(21, 24, 23, 24))
    s.add(dark, rect(29, 8, 31, 20)).add(dark, rect(30, 6 + t, 33, 12)).add(dark, rect(30, 16, 33, 22 - t))
    s.add(body, rect(29, 13, 35, 15))                                         # the third lobe, which no other fish has
    s.add(body, oval(2, 6, 26, 21))
    s.add(body, poly((18, 8), (30, 12), (30, 16), (18, 20)))
    s.add(dark, rect(9, 19, 13, 25)).add(dark, rect(8, 23, 14, 25))        # the leg-like fin
    s.on(light, lambda d: d.arc((2, 6, 26, 21), 190, 300, fill=1))
    s.on(light, lambda d: d.arc((3, 7, 25, 21), 200, 290, fill=1))
    s.on(dark, lambda d: d.arc((2, 6, 26, 21), 30, 150, fill=1))
    s.on(dark, lambda d: d.arc((2, 5, 26, 20), 40, 140, fill=1))
    s.on(dark, lambda d: d.line(((12, 9), (13, 12), (13, 16), (11, 19)), fill=1))   # gill
    s.on(spot, dots((17, 10), (18, 10), (21, 13), (16, 14), (17, 14), (20, 17), (24, 11), (25, 15), (28, 13), (24, 18), (16, 18)))
    s.on(spot, dots((21, 14), (25, 14), (28, 14), (17, 9)))
    s.ink(INK)
    if eye == "open":
        s.on("#F6F1E4", rect(6, 10, 9, 13)).on(INK, rect(6, 11, 7, 13))
    else:
        s.on(INK, rect(6, 12, 9, 12))
    s.on(INK, rect(3, 17, 8, 17))
    return s.image


def mole(eye="open"):
    """Digs tunnels. Does not see the fuss."""
    fur, dark, light, paw = "#6B5A8E", "#4F4170", "#8A79AE", "#F2D9C0"
    s = Sprite(34, 32)
    s.add(fur, oval(5, 2, 28, 28)).add(fur, rect(5, 15, 28, 31))
    s.on(light, lambda d: d.arc((5, 2, 28, 28), 190, 285, fill=1)).on(light, lambda d: d.arc((6, 3, 28, 28), 200, 275, fill=1))
    s.on(dark, rect(26, 12, 28, 31)).on(dark, rect(25, 18, 25, 31))
    s.on("#CBBEE0", oval(10, 13, 23, 23))                                     # muzzle
    s.add(paw, rect(1, 24, 8, 30)).add(paw, rect(25, 24, 32, 30))
    s.ink(INK)
    s.on(INK, dots((3, 27), (3, 28), (3, 29), (3, 30), (6, 27), (6, 28), (6, 29), (6, 30), (27, 27), (27, 28), (27, 29), (27, 30), (30, 27), (30, 28), (30, 29), (30, 30)))
    s.on("#E88B7D", rect(14, 13, 19, 16)).on("#F6B5A6", rect(15, 13, 16, 13)).on(INK, rect(13, 20, 20, 20))
    if eye == "open":
        s.on(INK, rect(10, 8, 11, 10)).on(INK, rect(22, 8, 23, 10))
    else:
        s.on(INK, rect(9, 10, 12, 10)).on(INK, rect(21, 10, 24, 10))
    return s.image


def digging():
    image, d = canvas(38, 32)
    image.paste(mole("shut").crop((0, 0, 34, 20)), (2, 10))
    d.rectangle((1, 28, 36, 31), fill="#8A5A44")
    for x, y in ((3, 22), (6, 16), (33, 20), (30, 12), (1, 26), (35, 25)):
        d.rectangle((x, y, x + 2, y + 1), fill="#8A5A44")
    return image


def rock():
    image, d = canvas(38, 34)
    image.paste(mole("shut").crop((0, 0, 34, 32)), (2, 6))
    box(d, 9, 0, 20, 10, INK), box(d, 10, 1, 18, 8, "#A39DAE"), d.rectangle((12, 1, 22, 2), fill="#CFCAD8")
    return image


def scale(load=0, needle=0, eye="open"):
    """A kitchen scale. `needle` -1, 0, 1: nothing on it, looking, right."""
    body, dark, light = "#7CC7B2", "#559C8C", "#B2E3D3"
    s = Sprite(38, 38)
    s.add("#F6E7C8", rect(4, 5, 33, 7)).add("#F6E7C8", rect(6, 8, 31, 10))                # tray
    s.on("#D9BE92", rect(4, 9, 33, 10)).on("#FFF8E6", rect(4, 5, 33, 5))
    s.add(dark, rect(16, 11, 21, 12))
    s.add(body, poly((8, 13), (29, 13), (33, 34), (4, 34)))
    s.on(light, rect(4, 13, 33, 14)).on(light, poly((8, 13), (10, 13), (6, 34), (4, 34)))
    s.on(dark, poly((27, 13), (29, 13), (33, 34), (31, 34))).on(dark, rect(4, 33, 33, 34))
    s.add(INK, rect(6, 35, 10, 35)).add(INK, rect(27, 35, 31, 35))
    s.ink(INK)
    s.on(INK, oval(9, 15, 28, 32)).on("#FFF8E6", oval(10, 16, 27, 31))
    s.on("#8C7FA0", dots((18, 17), (19, 17), (12, 20), (25, 20)))
    end = {-1: (15, 18), 0: (18, 18), 1: (21, 18)}[needle]
    s.on("#E0644F", lambda d: d.line(((18, 25), end), fill=1, width=1)).on("#E0644F", lambda d: d.line(((19, 25), (end[0] + 1, end[1])), fill=1))
    if eye == "open":
        s.on(INK, rect(13, 22, 14, 24)).on(INK, rect(23, 22, 24, 24))
    else:
        s.on(INK, rect(12, 24, 15, 24)).on(INK, rect(22, 24, 25, 24))
    s.on(INK, rect(16, 28, 21, 28))
    return s.image


def icon(which):
    if which == "fish":
        image, d = canvas(38, 38, "#A9E0D2")
        d.rectangle((0, 0, 37, 5), fill="#D3F2E8"), d.rectangle((0, 30, 37, 37), fill="#7CC7B9"), d.rectangle((0, 34, 37, 37), fill="#5BAAA0")
        for x in range(0, 38, 8):
            d.rectangle((x, 6, x + 3, 6), fill="#D3F2E8")
        image.alpha_composite(fish(), (0, 4))
    elif which == "mole":
        image, d = canvas(38, 38, "#C98F5E")
        d.ellipse((1, 1, 36, 40), fill=INK), d.ellipse((2, 2, 35, 40), fill="#8A5A44"), d.ellipse((4, 4, 33, 40), fill="#4A2F3C")
        d.point(((2, 3), (34, 2), (35, 5), (1, 8), (36, 12)), fill="#E8B883")
        image.alpha_composite(mole(), (2, 1)), d.rectangle((0, 33, 37, 37), fill="#8A5A44"), d.rectangle((0, 32, 37, 32), fill=INK)
    else:
        image, d = canvas(38, 38, "#F2B84B")
        d.rectangle((0, 31, 37, 37), fill="#D9953A")
        image.alpha_composite(scale(needle=1), (0, 1))
    return image
