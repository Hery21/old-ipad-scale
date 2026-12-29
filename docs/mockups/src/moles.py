"""Hand-placed pixel moles, 24 x 24. Each cell is 6 x 6 screen pixels on the iPad 3 (icon) and in the app."""
import os
from PIL import Image

COLORS = {
    "o": "#241A38", "d": "#3D2E5E", "f": "#584582", "l": "#7A64AC", "h": "#A58FD4",
    "e": "#0F0B18", "W": "#FFFFFF", "p": "#EE7F7C", "q": "#FFC0B0", "r": "#B5525C",
    "m": "#E9D3BC", "n": "#BC9C8C", "w": "#F7C7A2", "x": "#D08F74", "t": "#FFF3DF",
    "k": "#8A5A44", "K": "#B57B4D", "j": "#5A3A3E", "y": "#F4B73F", "Y": "#FFE08A", "z": "#C07F24", "a": "#FFFBE0", "s": "#A39DAE", "S": "#CFCAD8", "u": "#777185",
}

FRONT = [  # left half; the right half is mirrored, then shaded
    "............", "............", "........oooo", "......oollll", ".....olhhhll", "....olhhllll",
    "...olhllllff", "...ollllffff", "..ollfffffff", "..olffeeffff", "..offfeeffff", "..offfffffff",
    ".offfffmmmoo", ".offffmmmpqq", ".offdmmmmppp", ".offfnmmmrpp", ".odffmmmmmmo", ".oddffnmmmoo",
    "oooooddfnnnn", "owwwwoddffff", "owxwxwoodddd", "otototokkkkk", "KkKKkKkKkKKk", "jkjjkkjjkjjk",
]
HAT = [  # replaces the top of FRONT
    "............", "........oooo", "......ooYYyy", ".....oYYyooo", "....oYYyyoaa", "....oYyyyoaa",
    "...oyyyyyyoo", "..oooooooooo", "..ozzzzzzzzz", "..oooooooooo",
]
SIDE = [  # whole picture, facing left
    "........................", "........................", "........................", "........................",
    "..........ooooooo.......", "........oolllllllooo....", ".......olhhhlllllffffo..", "......olhhlllllffffffdo.",
    ".....olhllllffffffffffdo", "....ollffeeffffffffffddo", "...olfffffeeffffffffffdo", "..ooffffffffffffffffffdo",
    ".oqpofmmffffffffffffffdo", "oqpppmmmmfffffffffffffdo", "orppommmmfffffffffffffdo", ".ooo.onnmffffffffffffddo",
    "......oonffffffffffffdo.", "....oowwwwofffffffffddo.", "...owwwwwxwodfffffdddoo.", "..otwxwwxxxoodddddoo....",
    ".ototwtotxooKKkoooKKkk..", "kKooKKoKKoKkKkKKkKkKKkKk", "KkKjkKkKkKkjKkKkjKkKkKjK", "jjkjjjkjjkjjjkjjkjjkjjjk",
]


def mirrored(half):
    rows = []
    for row in half:
        right = row[::-1]
        right = right.replace("l", "f").replace("h", "l")        # the light comes from the left
        right = right[:7] + right[7:].replace("f", "d")          # and the right edge is in shadow
        rows.append(row + right)
    return rows


def front(hat=False, eyes="open"):
    half = (HAT + FRONT[len(HAT):]) if hat else FRONT
    if hat:
        half = half[:10] + ["..offfeeffff"] + half[11:]
    rows = [list(r) for r in mirrored(half)]
    top = 10 if hat else 9
    for x in (6, 16):
        if eyes == "open":
            rows[top][x] = "W"
        else:
            for dx in (0, 1):
                rows[top][x + dx] = "f"
                rows[top + 1][x + dx] = "e"
    if hat:  # the lamp is not mirrored into shadow
        rows[4][12] = rows[4][13] = rows[5][12] = "W"
    return ["".join(r) for r in rows]


def image(rows, scale=1):
    assert len(rows) == 24 and all(len(r) == 24 for r in rows), [len(r) for r in rows]
    out = Image.new("RGBA", (24, 24))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                out.putpixel((x, y), tuple(int(COLORS[c][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    return out.resize((24 * scale, 24 * scale), Image.NEAREST)


def icon(rows):
    out = Image.new("RGBA", (152, 152), "#C98F5E")
    for x, y in ((14, 20), (128, 14), (22, 62), (134, 70), (118, 40), (8, 104), (140, 108)):
        out.paste("#DBA878", (x, y, x + 6, y + 6))
    out.paste("#8A5A44", (0, 136, 152, 152))
    out.alpha_composite(image(rows, 6), (4, 4))
    return out


def poses():
    """The miner, which the user chose: the mole of the app in its four moods."""
    awake, shut = front(hat=True), front(hat=True, eyes="shut")
    dirt = awake[22:]
    empty = "." * 24

    def shifted(rows, down, floor):
        return [empty] * down + rows[:floor - down]

    digging = shifted(shut, 7, 21) + ["." * 3 + "kKkkKkkKkkKkkKkkKk" + "." * 3] + dirt
    digging = [list(r) for r in digging]
    for x, y, c in ((2, 17, "k"), (1, 14, "K"), (4, 11, "k"), (20, 12, "K"), (22, 16, "k"), (19, 8, "k"), (21, 19, "K")):
        for dx, dy in ((0, 0), (1, 0), (0, 1)):
            digging[y + dy][x + dx] = c
    rock = [
        "........oooooooo........", ".......oSSSSSSsso.......", "......oSSsssssssso......", "......osssssssssuo......",
        "......ouuuuuuuuuuo......", ".......oooooooooo.......",
    ]
    return {"up": awake, "digging": ["".join(r) for r in digging], "waiting": shut,
            "rock": rock + shut[1:17] + dirt}


CHOICES = {"A": front(), "B": front(hat=True), "C": SIDE}

if __name__ == "__main__":
    from PIL import ImageDraw, ImageFont
    fonts = os.environ.get("GALMURI", "../../../Resources")
    font = ImageFont.truetype(f"{fonts}/Galmuri11-Bold.ttf", 24)
    sheet = Image.new("RGBA", (1400, 720), "#CFE6F2")
    draw = ImageDraw.Draw(sheet)
    draw.fontmode = "1"
    names = {"A": "A. Peeker", "B": "B. Miner", "C": "C. Digger"}
    for i, (key, rows) in enumerate(CHOICES.items()):
        x = 40 + i * 460
        draw.text((x, 24), names[key], "#241A38", font)
        sheet.alpha_composite(image(rows, 16), (x, 70))
        mask = Image.new("L", (608, 608))
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 607, 607), 136, fill=255)
        mask = mask.resize((152, 152), Image.LANCZOS)
        sheet.paste(icon(rows), (x, 490), mask)
        sheet.alpha_composite(image(rows, 6), (x + 200, 494))
    draw.text((40, 668), "Top: enlarged. Bottom: the icon and the mole in the app, at the iPad's real pixel size.", "#241A38", font)
    sheet.convert("RGB").save("../mole-redesign.png", optimize=True)
