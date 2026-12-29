"""Writes the app's pictures to Resources: the miner's four moods and the icon."""
from moles import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../Resources")
# The app shows them in 38 x 38 art pixels, which is 152 x 152 on the iPad 3: 24 cells of 6 pixels, on the bottom edge.
for name, rows in poses().items():
    picture = Image.new("RGBA", (152, 152))
    picture.alpha_composite(image(rows, 6), (4, 8))
    picture.save(f"{OUT}/mole-{name}.png", optimize=True)

whole = icon(poses()["up"]).convert("RGB")
large = whole.resize((152 * 8, 152 * 8), Image.NEAREST)
for points in (29, 40, 76):
    for factor, end in ((1, ""), (2, "@2x")):
        side = points * factor
        if side == 152:
            small = whole
        else:
            small = large.resize((side, side), Image.LANCZOS)
        small.save(f"{OUT}/Icon-{points}{end}.png", optimize=True)
