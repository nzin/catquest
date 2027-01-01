#!/usr/bin/env python3
"""Draws the head and neck of every pet, mouth shut and roaring, into
art/portrait/, for the studio card (scripts/opening_card.gd).

The game's own pictures are too small for that: these are put together again
from the parts of the asset packs, as their Spriter files say, only larger.
Needs Pillow and assets/. Run with:  make art
"""
import math
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "portrait"
CAT_PARTS = ROOT / "assets/animatedcatgamecharacterpack--14604e838r2l0z058z/spriter_file_and_png_parts"
DOG_PARTS = ROOT / "assets/2danimateddoggamesprite_DxCssjvKpF/spriter_file_and_body_parts"

CATS = ["white_cat", "orange_cat", "orange_patch", "black_cat", "black_cat_yellow_eyes",
        "black_and_white_cat", "grey_cat", "sandy_cat", "tan_cat"]

SIZE = 720       # the pictures are square
SMOOTH = 2       # drawn this much larger first, for clean edges


def multiply(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def invert(m):
    (a, b, c), (d, e, f) = m[0], m[1]
    det = a * e - b * d
    return [[e / det, -b / det, (b * f - c * e) / det],
            [-d / det, a / det, (c * d - a * f) / det], [0, 0, 1]]


class Spriter:
    """Just enough of the format: one pose of one character, without easing."""

    def __init__(self, path):
        self.root = ET.parse(path).getroot()
        self.folder = path.parent
        self.files = {(f.get("id"), x.get("id")): x.attrib
                      for f in self.root.findall("folder") for x in f.findall("file")}

    def pose(self, entity, animation, number):
        """The pictures of one key frame, back to front: (name, file, transform,
        opacity). The transform goes from pixels of the file to the world, y up."""
        character = next(e for e in self.root.findall("entity")
                         if entity in (None, e.get("name")))
        motion = next(a for a in character.findall("animation") if a.get("name") == animation)
        frame = motion.find("mainline").findall("key")[number]
        timelines = {t.get("id"): t for t in motion.findall("timeline")}

        def values(ref):
            timeline = timelines[ref.get("timeline")]
            key = timeline.findall("key")[int(ref.get("key"))]
            return timeline.get("name"), key[0].attrib

        def place(ref, bones):
            """Position, angle and scale in the world, through the parent bones."""
            name, v = values(ref)
            own = {"x": float(v.get("x", 0)), "y": float(v.get("y", 0)),
                   "angle": float(v.get("angle", 0)),
                   "sx": float(v.get("scale_x", 1)), "sy": float(v.get("scale_y", 1))}
            parent = ref.get("parent")
            if parent is None:
                return name, v, own
            p = bones[parent]
            turn = math.radians(p["angle"])
            x, y = own["x"] * p["sx"], own["y"] * p["sy"]
            mirrored = -1 if p["sx"] * p["sy"] < 0 else 1
            return name, v, {
                "x": p["x"] + x * math.cos(turn) - y * math.sin(turn),
                "y": p["y"] + x * math.sin(turn) + y * math.cos(turn),
                "angle": p["angle"] + mirrored * own["angle"],
                "sx": p["sx"] * own["sx"], "sy": p["sy"] * own["sy"]}

        bones = {}
        waiting = list(frame.findall("bone_ref"))
        while waiting:
            for ref in list(waiting):
                if ref.get("parent") is None or ref.get("parent") in bones:
                    bones[ref.get("id")] = place(ref, bones)[2]
                    waiting.remove(ref)

        parts = []
        for ref in sorted(frame.findall("object_ref"), key=lambda r: int(r.get("z_index"))):
            name, v, at = place(ref, bones)
            file = self.files[(v["folder"], v["file"])]
            w, h = float(file["width"]), float(file["height"])
            px = float(v.get("pivot_x", file.get("pivot_x", 0)))
            py = float(v.get("pivot_y", file.get("pivot_y", 1)))
            turn = math.radians(at["angle"])
            c, s = math.cos(turn), math.sin(turn)
            matrix = multiply(
                [[c * at["sx"], -s * at["sy"], at["x"]], [s * at["sx"], c * at["sy"], at["y"]],
                 [0, 0, 1]],
                [[1, 0, -px * w], [0, -1, h - py * h], [0, 0, 1]])
            parts.append((name, file["name"], matrix, float(v.get("a", 1))))
        return parts


def centre_of(spriter, part):
    """The middle of a part's picture, in the world."""
    _, name, m, _ = part
    w, h = Image.open(spriter.folder / name).size
    return (m[0][0] * w / 2 + m[0][1] * h / 2 + m[0][2],
            m[1][0] * w / 2 + m[1][1] * h / 2 + m[1][2])


def inside_mouth(canvas, mouth):
    """A tongue at the bottom of the open mouth and a fang on each side: the pack
    has no roaring cat."""
    shape = mouth.getchannel("A")
    left, top, right, bottom = shape.getbbox()
    w, h = right - left, bottom - top

    tongue = Image.new("RGBA", mouth.size)
    ImageDraw.Draw(tongue).ellipse(
        (left + 0.18 * w, top + 0.62 * h, left + 0.88 * w, top + 1.25 * h), fill="#d8495a")
    tongue.putalpha(ImageChops.multiply(tongue.getchannel("A"), shape))
    canvas.alpha_composite(tongue)

    fangs = ImageDraw.Draw(canvas)
    for at in (0.22, 0.72):
        x = left + at * w
        # Down from where the mouth starts at that place.
        y = shape.crop((int(x), top, int(x) + 1, bottom)).getbbox()[1] + top
        fangs.polygon([(x - 0.08 * w, y), (x + 0.08 * w, y), (x + 0.01 * w, y + 0.34 * h)],
                      fill="white", outline="#1a1012", width=3 * SMOOTH)


def draw(spriter, parts, wanted, zoom, shift, out):
    """The wanted parts, with the middle of the head at `shift` from the middle
    of the picture (pixels), `zoom` pixels to a unit of the world."""
    head = next(p for p in parts if p[0].startswith("head"))
    hx, hy = centre_of(spriter, head)
    side = SIZE * SMOOTH
    k = zoom * SMOOTH
    screen = [[k, 0, side / 2 + shift[0] * SMOOTH - k * hx],
              [0, -k, side / 2 + shift[1] * SMOOTH + k * hy], [0, 0, 1]]
    canvas = Image.new("RGBA", (side, side))
    for name, file, matrix, alpha in parts:
        change = wanted(name, file)
        if change is None:
            continue
        picture, grow, shown = change
        if not shown and alpha <= 0:    # hidden in this pose, and not asked for
            continue
        image = Image.open(spriter.folder / picture).convert("RGBA")
        if grow != 1:    # about its middle
            w, h = image.size
            matrix = multiply(matrix, [[grow, 0, w / 2 * (1 - grow)],
                                       [0, grow, h / 2 * (1 - grow)], [0, 0, 1]])
        back = invert(multiply(screen, matrix))
        layer = image.transform((side, side), Image.Transform.AFFINE,
                                (*back[0], *back[1]), Image.Resampling.BICUBIC)
        canvas.alpha_composite(layer)
        if grow > 1:
            inside_mouth(canvas, layer)
    canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS).save(out)
    print(f"  {out.relative_to(ROOT)}")


CAT_HEAD = ("neck", "collar", "tag", "ear", "head", "hair", "eye", "mouth", "tongue", "nose",
            "whisker", "blue", "green", "yellow", "brown", "black", "large", "small")


def cat_part(roaring):
    def wanted(name, file):
        if not name.startswith(CAT_HEAD) or file.startswith("effects"):
            return None
        if roaring and name.startswith("mouth"):
            return file, 1.45, True    # wide open
        return file, 1, False
    return wanted


def dog_part(name, file):
    if file.split("/")[-1].split("_")[0].split(".")[0] in ("neck", "head", "ear", "eye", "pupil",
                                                           "nose", "jaw", "tongue"):
        return file, 1, False
    return None


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    print("Drawing portraits:")
    cats = Spriter(CAT_PARTS / "cats.scml")
    for cat in CATS:
        draw(cats, cats.pose(cat, "sitting", 0), cat_part(False), 0.48, (0, -40),
             OUT / f"{cat}_shut.png")
        draw(cats, cats.pose(cat, "beg", 5), cat_part(True), 0.48, (0, -40),
             OUT / f"{cat}_roar.png")
    dog = Spriter(DOG_PARTS / "alsation.scml")
    draw(dog, dog.pose(None, "idle", 0), dog_part, 0.76, (45, -45), OUT / "alsatian_shut.png")
    draw(dog, dog.pose(None, "bark", 3), dog_part, 0.76, (45, 5), OUT / "alsatian_roar.png")


if __name__ == "__main__":
    main()
