"""Draws ../fish.png, ../mole.png, ../scale.png and ../icons.png. Set GALMURI to the folder with the Galmuri fonts."""
import random

from px import *
from sprites import INK, fish, icon, mole, scale

W, H = 384, 512
ONLINE = [("nas", "100.64.0.3"), ("desktop", "100.64.0.4"), ("phone", "100.64.0.5"), ("pi", "100.64.0.8")]
OFFLINE = [("old-laptop", "seen yesterday"), ("printer", "seen 3 weeks ago")]


def status_bar(d, ink):
    d.text((6, 1), "iPad", ink, SMALL)
    center(d, W // 2, 1, "14:32", ink, SMALL)
    right(d, W - 6, 1, "71%", ink)


# --- Fish: the page is water, and gets deeper. Who is offline lies at the bottom.

SURFACE, SHALLOW, MIDDLE, DEEP, FLOOR = "#E4F7F0", "#C4ECE1", "#A9E0D2", "#2C4A72", "#223A5C"


def ripples(d, y, over, under):
    d.rectangle((0, y, W, y + 1), fill=over)
    for x in range(0, W, 16):
        d.rectangle((x, y, x + 7, y), fill=under)


def fish_home():
    image, d = canvas(W, H, SURFACE)
    status_bar(d, INK)
    d.rectangle((0, 22, W, H), fill=SHALLOW)
    ripples(d, 22, SHALLOW, SURFACE)
    d.rectangle((0, 116, W, 362), fill=MIDDLE), ripples(d, 116, MIDDLE, SHALLOW)
    d.rectangle((0, 362, W, H), fill=DEEP), ripples(d, 362, DEEP, MIDDLE)
    image.alpha_composite(fish(), (24, 50))
    for x, y in ((18, 58), (14, 50), (17, 41)):
        d.rectangle((x, y, x + 1, y + 1), fill=SURFACE)
    d.text((78, 48), "Not extinct.", INK, BOLD)
    d.text((78, 64), "ipad3, 100.64.0.2", "#35506B", TEXT)
    key(d, W - 100, 50, 84, 24, "#4B63B8", "#35468F", "Disconnect", "#FFFFFF")
    d.text((24, 128), "Swimming", INK, BOLD)
    for i, (name, address) in enumerate(ONLINE):
        y = 148 + i * 40
        box(d, 16, y, W - 32, 34, SURFACE)
        d.rectangle((26, y + 12, 36, y + 17), fill="#4B63B8"), d.rectangle((27, y + 18, 35, y + 19), fill="#4B63B8")   # one fish scale
        d.rectangle((29, y + 20, 33, y + 20), fill="#4B63B8"), d.rectangle((28, y + 13, 34, y + 14), fill="#6F8BDB")
        d.text((46, y + 11), name, INK, BOLD)
        right(d, W - 28, y + 12, address, "#35506B", TEXT)
    d.text((24, 316), "Open an address", "#24408F", BOLD)
    d.line((24, 330, 24 + d.textlength("Open an address", BOLD), 330), fill="#24408F")
    d.text((24, 376), "Lying low", "#F2FBF8", BOLD)
    for i, (name, seen) in enumerate(OFFLINE):
        y = 398 + i * 24
        d.text((46, y), name, "#C4DCEB", BOLD), right(d, W - 28, y, seen, "#C4DCEB", TEXT)
        d.rectangle((26, y + 6, 36, y + 7), fill="#6E8FB4")
    d.rectangle((0, 462, W, H), fill=FLOOR)
    for x, h in ((332, 8), (338, 12), (344, 6), (352, 10)):
        d.rectangle((x, 462 - h, x + 1, 462), fill="#559C8C")
        d.rectangle((x + 2, 462 - h + 2, x + 3, 462 - h + 4), fill="#7CC7B2")
    for x, name in ((24, "Setup"), (100, "Safari"), (176, "Log")):
        key(d, x, 474, 68, 24, "#3A5C8A", "#172A47", name, "#F2FBF8")
    return image


def fish_login():
    image, d = canvas(W, H, SURFACE)
    status_bar(d, INK)
    d.rectangle((0, 22, W, H), fill=MIDDLE), ripples(d, 22, MIDDLE, SURFACE)
    d.rectangle((0, 420, W, H), fill="#7CC7B9"), ripples(d, 420, "#7CC7B9", MIDDLE)
    center(d, 192, 60, "Scan this with your phone", INK, BOLD)
    center(d, 192, 78, "and approve this iPad.", INK)
    box(d, 122, 106, 140, 140, INK), box(d, 124, 108, 136, 136, "#FFFFFF")
    fake_code(d, 142, 126, INK, "#FFFFFF")
    center(d, 192, 262, "Or open this on another device:", "#24485C")
    center(d, 192, 278, "login.tailscale.com/a/1b2c3d4e5f", "#24408F", BOLD)
    image.alpha_composite(fish("shut"), (173, 338))
    center(d, 192, 378, "Waiting. It has done this for 66 million years.", INK)
    key(d, 154, 446, 76, 24, "#E4F7F0", "#559C8C", "Cancel", INK)
    return image


# --- Mole: a cut through the ground. Every device is a room; a tunnel that is caved in leads to whoever is offline.

SKY, GRASS, EARTH, EARTH_DARK, TUNNEL, ROOM = "#CFE6F2", "#7FB069", "#C98F5E", "#B57B4D", "#5A3A3E", "#F6E7C8"


def ground(d, top):
    d.rectangle((0, top, W, H), fill=EARTH)
    d.rectangle((0, top, W, top + 5), fill=GRASS)
    for x in range(0, W, 6):
        d.rectangle((x, top + 6, x + 2, top + 6 + x * 7 % 3), fill=GRASS)
    r = random.Random(7)
    for _ in range(70):
        x, y = r.randrange(0, W, 2), r.randrange(top + 16, H, 2)
        d.rectangle((x, y, x + 2, y + 1), fill=r.choice((EARTH_DARK, "#DBA878")))


def mole_home():
    image, d = canvas(W, H, SKY)
    status_bar(d, INK)
    ground(d, 82)
    d.rectangle((30, 82, 50, 470), fill=INK), d.rectangle((32, 82, 48, 468), fill=TUNNEL)
    d.polygon(((14, 87), (20, 78), (60, 78), (66, 87)), fill="#8A5A44")
    hole = mole().crop((0, 0, 34, 31))
    image.alpha_composite(hole, (23, 50))
    d.text((78, 40), "The tunnel holds.", INK, BOLD)
    d.text((78, 56), "ipad3, 100.64.0.2", "#3F5163", TEXT)
    key(d, W - 100, 42, 84, 24, "#6B5A8E", "#4F4170", "Disconnect", "#FFFFFF")
    y = 108
    for name, address in ONLINE:
        d.rectangle((49, y + 10, 92, y + 27), fill=INK), d.rectangle((47, y + 12, 94, y + 25), fill=TUNNEL)
        box(d, 90, y, W - 106, 38, INK), box(d, 92, y + 2, W - 110, 34, ROOM)
        d.text((104, y + 13), name, INK, BOLD), right(d, W - 30, y + 14, address, "#6B4A3A", TEXT)
        y += 50
    for name, seen in OFFLINE:
        d.rectangle((49, y + 10, 64, y + 27), fill=INK), d.rectangle((47, y + 12, 62, y + 25), fill=TUNNEL)
        for sx, sy in ((66, 14), (70, 20), (75, 12), (80, 18), (84, 23)):       # rubble
            d.rectangle((sx, y + sy, sx + 3, y + sy + 2), fill="#8A5A44")
        box(d, 90, y, W - 106, 38, "#9C6844"), box(d, 92, y + 2, W - 110, 34, "#C08758")
        d.text((104, y + 13), name, "#2B2140", BOLD), right(d, W - 30, y + 14, seen, "#2B2140", TEXT)
        y += 50
    d.rectangle((49, y + 10, 92, y + 27), fill=INK), d.rectangle((47, y + 12, 94, y + 25), fill=TUNNEL)
    box(d, 90, y + 2, W - 106, 32, INK), box(d, 92, y + 4, W - 110, 28, TUNNEL)
    d.text((104, y + 13), "Dig to an address", ROOM, BOLD)
    for x, name in ((90, "Setup"), (166, "Safari"), (242, "Log")):
        key(d, x, 474, 68, 24, ROOM, "#8A5A44", name, INK)
    return image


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


def mole_login():
    image, d = canvas(W, H, SKY)
    status_bar(d, INK)
    ground(d, 330)
    center(d, 192, 40, "Scan this with your phone", INK, BOLD)
    center(d, 192, 58, "and approve this iPad.", INK)
    box(d, 122, 86, 140, 140, INK), box(d, 124, 88, 136, 136, "#FFFFFF")
    d.rectangle((188, 226, 195, 330), fill=INK), d.rectangle((190, 226, 193, 330), fill="#8A5A44")   # a sign on a post
    fake_code(d, 142, 106, INK, "#FFFFFF")
    box(d, 74, 250, 236, 38, INK), box(d, 76, 252, 232, 34, ROOM)
    center(d, 192, 255, "Or open this on another device:", "#6B4A3A")
    center(d, 192, 270, "login.tailscale.com/a/1b2c3d4e5f", "#4F4170", BOLD)
    d.polygon(((254, 335), (260, 326), (308, 326), (314, 335)), fill="#8A5A44")
    image.alpha_composite(mole("shut").crop((0, 0, 34, 31)), (267, 298))
    center(d, 192, 372, "Waiting at the entrance.", INK, BOLD)
    key(d, 154, 446, 76, 24, ROOM, "#8A5A44", "Cancel", INK)
    return image


# --- Scale: a shop counter. Devices are brass weights; the needle says how the connection is.

WALL, COUNTER, EDGE, BRASS, BRASS_DARK, BRASS_LIGHT = "#F3EFF8", "#F2B84B", "#D9953A", "#E9A93A", "#B9772A", "#FFD98A"


def weight(d, x, y, name, note, there=True):
    fill, dark, light, ink = (BRASS, BRASS_DARK, BRASS_LIGHT, INK) if there else ("#DCD5E6", "#BDB2CC", "#EFEAF5", "#5A5070")
    line = INK if there else "#8C7FA0"
    box(d, x + 42, y, 24, 12, line), box(d, x + 44, y + 2, 20, 9, light)
    d.rectangle((x + 49, y + 12, x + 58, y + 17), fill=line), d.rectangle((x + 51, y + 11, x + 56, y + 17), fill=dark)
    box(d, x, y + 16, 108, 54, line), box(d, x + 2, y + 18, 104, 50, fill)
    d.rectangle((x + 3, y + 18, x + 104, y + 19), fill=light), d.rectangle((x + 3, y + 65, x + 104, y + 67), fill=dark)
    center(d, x + 54, y + 28, name, ink, BOLD), center(d, x + 54, y + 45, note, ink, SMALL)


def scale_home():
    image, d = canvas(W, H, WALL)
    status_bar(d, INK)
    d.rectangle((0, 98, W, 104), fill=COUNTER), d.rectangle((0, 105, W, 108), fill=EDGE)
    image.alpha_composite(scale(needle=0), (24, 62))
    d.text((78, 52), "Balanced.", INK, BOLD)
    d.text((78, 68), "ipad3, 100.64.0.2", "#5A5070", TEXT)
    key(d, W - 104, 54, 84, 24, "#559C8C", "#3A7467", "Disconnect", "#1C1530")
    d.text((20, 122), "On the scale", INK, BOLD)
    for i, (name, address) in enumerate(ONLINE):
        weight(d, 20 + i % 3 * 118, 146 + i // 3 * 84, name, address)
    x, y = 20 + 118, 146 + 84
    box(d, x, y + 16, 108, 54, INK), box(d, x + 2, y + 18, 104, 50, WALL)
    center(d, x + 54, y + 36, "An address", INK, BOLD)
    d.text((20, 324), "Not on the scale", INK, BOLD)
    for i, (name, seen) in enumerate(OFFLINE):
        weight(d, 20 + i * 118, 346, name, seen, False)
    d.rectangle((0, 456, W, 460), fill=COUNTER), d.rectangle((0, 461, W, H), fill=EDGE)
    for x, name in ((20, "Setup"), (96, "Safari"), (172, "Log")):
        key(d, x, 474, 68, 24, "#FFF8E6", "#8F5A1E", name, INK)
    return image


def scale_login():
    image, d = canvas(W, H, WALL)
    status_bar(d, INK)
    center(d, 192, 40, "Scan this with your phone", INK, BOLD)
    center(d, 192, 58, "and approve this iPad.", INK)
    box(d, 122, 86, 140, 140, INK), box(d, 124, 88, 136, 136, "#FFFFFF")
    fake_code(d, 142, 106, INK, "#FFFFFF")
    center(d, 192, 242, "Or open this on another device:", "#5A5070")
    center(d, 192, 258, "login.tailscale.com/a/1b2c3d4e5f", "#2D6A5C", BOLD)
    d.rectangle((0, 376, W, 382), fill=COUNTER), d.rectangle((0, 383, W, H), fill=EDGE)
    image.alpha_composite(scale(needle=-1, eye="shut"), (173, 340))
    center(d, 192, 398, "Weighing nothing. Waiting for your approval.", INK, BOLD)
    key(d, 154, 446, 76, 24, "#FFF8E6", "#8F5A1E", "Cancel", INK)
    return image


def board(name, home, login, states, paper, colors):
    out, d = canvas(2 * W + 3 * 16 + 212, H + 32, paper)
    out.paste(home, (16, 16)), out.paste(login, (W + 32, 16))
    x = 2 * W + 48
    out.paste(up(icon(name), 4), (x, 16))
    out.paste(icon(name), (x + 160, 130))
    d.text((x + 160, 116), "Icon", INK, SMALL)
    for i, (sprite, bold, small) in enumerate(states):
        y = 190 + i * 64
        out.alpha_composite(sprite, (x + (40 - sprite.width) // 2, y + 44 - sprite.height))
        d.text((x + 50, y + 16), bold, INK, BOLD), d.text((x + 50, y + 32), small, INK, SMALL)
    for i, color in enumerate(colors):
        d.rectangle((x + i * 26, 484, x + i * 26 + 25, 510), fill=color)
    up(out, 2).convert("RGB").save(f"../{name}.png", optimize=True)


if __name__ == "__main__":
    board("fish", fish_home(), fish_login(), [
        (fish(), "Not extinct.", "Connected"),
        (fish(tail=2), "Looking for the others.", "Connecting"),
        (fish("shut"), "Waiting.", "Needs your approval"),
        (fish("shut", dead=True), "That did not work.", "The reason follows here"),
    ], "#EDF3F1", [SURFACE, SHALLOW, MIDDLE, "#4B63B8", DEEP, INK])
    board("mole", mole_home(), mole_login(), [
        (mole(), "The tunnel holds.", "Connected"),
        (digging(), "Digging.", "Connecting"),
        (mole("shut"), "At the entrance.", "Needs your approval"),
        (rock(), "Hit a rock.", "The reason follows here"),
    ], "#F4EDE6", [SKY, GRASS, EARTH, TUNNEL, "#6B5A8E", INK])
    board("scale", scale_home(), scale_login(), [
        (scale(needle=0), "Balanced.", "Connected"),
        (scale(needle=1), "Weighing it up.", "Connecting"),
        (scale(needle=-1, eye="shut"), "Weighing nothing.", "Needs your approval"),
        (scale(needle=1, eye="shut"), "It does not add up.", "The reason follows here"),
    ], "#EEEAF3", [WALL, "#7CC7B2", COUNTER, BRASS_DARK, "#E0644F", INK])
    # The icons at the size of the iPad's home screen, beside the apps that are there already.
    others = [p for p in os.environ.get("OTHER_ICONS", "").split(":") if p]
    sheet, _ = canvas(16 + (len(others) + 3) * 200, 200, "#33485E")
    row = [Image.open(p).convert("RGBA").resize((152, 152)) for p in others] + [up(icon(n), 4) for n in ("fish", "mole", "scale")]
    corners = Image.new("L", (608, 608))
    ImageDraw.Draw(corners).rounded_rectangle((0, 0, 607, 607), 136, fill=255)
    corners = corners.resize((152, 152), Image.LANCZOS)
    for i, image in enumerate(row):
        under = Image.new("RGBA", (152, 152), "#000000")
        under.alpha_composite(image)
        sheet.paste(under, (32 + i * 200, 24), corners)
    sheet.convert("RGB").save("../icons.png", optimize=True)
