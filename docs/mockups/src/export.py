"""Writes the app's pictures to Resources: the mole's poses at one image pixel per art pixel, and the icon."""
from px import *
from sprites import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../Resources")
poses = {
    "up": mole().crop((0, 0, 34, 31)),
    "digging": digging(),
    "waiting": mole("shut").crop((0, 0, 34, 31)),
    "rock": rock(),
}
for name, pose in poses.items():
    image, _ = canvas(38, 38)
    image.alpha_composite(pose, ((38 - pose.width) // 2, 38 - pose.height))
    image.save(f"{OUT}/mole-{name}.png", optimize=True)
large = up(icon("mole"), 40).convert("RGB")
for points in (29, 40, 76):
    for factor, end in ((1, ""), (2, "@2x")):
        side = points * factor
        exact = side % 38 == 0
        small = up(icon("mole"), side // 38).convert("RGB") if exact else large.resize((side, side), Image.LANCZOS)
        small.save(f"{OUT}/Icon-{points}{end}.png", optimize=True)
