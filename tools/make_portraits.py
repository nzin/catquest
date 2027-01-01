#!/usr/bin/env python3
"""Draws the head and neck of every pet in moving parts into art/portrait/, for
the studio card to animate (scripts/lion_head.gd).

A cat can turn its head from one side to the other, so each of its features is a
picture of its own, drawn as seen from the front, and its markings are unwrapped
from around the head. The packs have no cat seen from the front: its head is the
plain one, the right half mirrored. The dog stays in profile: its parts are
layers of one square, and rig.json has their order and where they turn.

The game's own pictures are too small for that: these are put together again
from the parts of the asset packs, as their Spriter files say, only larger.
Needs Pillow and assets/. Run with:  make art
"""
import json
import math
import shutil
import xml.etree.ElementTree as ET
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "portrait"
CAT_PARTS = ROOT / "assets/animatedcatgamecharacterpack--14604e838r2l0z058z/spriter_file_and_png_parts"
DOG_PARTS = ROOT / "assets/2danimateddoggamesprite_DxCssjvKpF/spriter_file_and_body_parts"

CATS = ["white_cat", "orange_cat", "orange_patch", "black_cat", "black_cat_yellow_eyes",
        "black_and_white_cat", "grey_cat", "sandy_cat", "tan_cat"]

SIZE = 720       # the square pictures
SMOOTH = 2       # drawn this much larger first, for clean edges
UNIT = 0.48      # pixels of the cat's pictures to a unit of the pack
LID = 0.25       # how much of a cat's eye its lid covers
ARCH = 13        # how much higher the edge of the lid is in the middle, pixels
LID_WIDTH = 10
LINE = "#07191a"    # of the pack's outlines
TURNED = -30     # degrees: how far to the left the pack draws the cat looking
OUTLINE = 40     # units: the dark line round the head
ROWS = 40        # of the head, to wrap its markings on
EYE = 0.84       # the cat's eyes, smaller than the pack's: both are seen from the front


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


def render(spriter, parts, zoom, shift):
    """The given parts alone in the square, the middle of the head at `shift`
    from its middle (pixels), `zoom` pixels to a unit of the world."""
    head = next(p for p in spriter.whole if p[0].startswith("head"))
    hx, hy = centre_of(spriter, head)
    side = SIZE * SMOOTH
    k = zoom * SMOOTH
    screen = [[k, 0, side / 2 + shift[0] * SMOOTH - k * hx],
              [0, -k, side / 2 + shift[1] * SMOOTH + k * hy], [0, 0, 1]]
    canvas = Image.new("RGBA", (side, side))
    for _, file, matrix, _ in parts:
        image = Image.open(spriter.folder / file).convert("RGBA")
        back = invert(multiply(screen, matrix))
        canvas.alpha_composite(image.transform((side, side), Image.Transform.AFFINE,
                               (*back[0], *back[1]), Image.Resampling.BICUBIC))
    return canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


# The start of the names of the dog's parts, and the group each moves with.
DOG_GROUPS = [("ear_000", "ear_back"), ("ear", "ear_top"), ("neck", "neck"), ("jaw", "jaw"),
              ("tongue", "jaw"), ("head", "head"), ("eye", "eyes"), ("pupil", "pupils"),
              ("nose", "muzzle")]


def shut_lines(dog, eyes, zoom, shift):
    """The dog's eyes shut: a curved line where each is. The pack only has a
    disc of fur, which looks like a pair of goggles."""
    square = Image.new("RGBA", (SIZE * SMOOTH, SIZE * SMOOTH))
    pen = ImageDraw.Draw(square)
    for eye in eyes:
        left, top, right, bottom = opaque(render(dog, [eye], zoom, shift)).getbbox()
        x, y = (left + right) / 2, (top + bottom) / 2
        half = (right - left) * 0.36
        box = [(x - half) * SMOOTH, (y - half) * SMOOTH, (x + half) * SMOOTH, (y + half / 2) * SMOOTH]
        pen.arc(box, 20, 160, fill="#1a1209", width=7 * SMOOTH)
    return square.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def export_dog(zoom, shift):
    """Writes the dog's layers, back to front, and its rig.json. Parts that
    follow each other and move together share a layer."""
    dog = Spriter(DOG_PARTS / "alsation.scml")
    dog.whole = parts = dog.pose(None, "idle", 0)

    def group_of(name):
        return next((group for start, group in DOG_GROUPS if name.startswith(start)), None)

    runs = []
    for part in parts:
        group = group_of(part[0])
        if group is None:
            continue
        if runs and runs[-1][0] == group:
            runs[-1][1].append(part)
        else:
            runs.append([group, [part]])
    layers = [[group, render(dog, run, zoom, shift)] for group, run in runs]

    # The eyes shut, over the pupils.
    eyes = [part for part in parts if group_of(part[0]) == "eyes"]
    after = max(i for i, (group, _) in enumerate(layers) if group == "pupils")
    layers.insert(after + 1, ["lids", shut_lines(dog, eyes, zoom, shift)])

    folder = OUT / "alsatian"
    folder.mkdir()
    rig = {"layers": [], "pivots": {}}
    boxes = {}
    for number, (group, picture) in enumerate(layers):
        name = f"{number:02d}_{group}"
        picture.save(folder / f"{name}.png")
        rig["layers"].append([name, group])
        box = picture.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()
        old = boxes.get(group, box)
        boxes[group] = (min(old[0], box[0]), min(old[1], box[1]),
                        max(old[2], box[2]), max(old[3], box[3]))

    def at(group, across, down):
        """A point of the group's box, from the middle of the square."""
        left, top, right, bottom = boxes[group]
        return [round(left + across * (right - left) - SIZE / 2),
                round(top + down * (bottom - top) - SIZE / 2)]

    rig["pivots"] = {"skull": at("head", 0.6, 0.85), "neck": at("neck", 0.5, 1.0),
                     "ear_back": at("ear_back", 0.5, 0.85), "ear_top": at("ear_top", 0.5, 0.85),
                     "eyes": at("eyes", 0.5, 0.5), "jaw": at("jaw", 0.88, 0.3),
                     "lip": at("jaw", 0.12, 0.25)}    # lip: the tip of the mouth
    (folder / "rig.json").write_text(json.dumps(rig) + "\n")
    print(f"  {folder.relative_to(ROOT)}")


def opaque(image):
    return image.getchannel("A").point(lambda a: 255 if a > 128 else 0)


def sized(image, units=None):
    """A part at the size it has on the card, `units` wide and high in the pack's."""
    w, h = units or image.size
    return image.resize((max(1, round(w * UNIT)), max(1, round(h * UNIT))),
                        Image.Resampling.LANCZOS)


def mirrored(half):
    """A right half and its mirror image, side by side."""
    both = Image.new("RGBA", (2 * half.width, half.height))
    both.paste(ImageOps.mirror(half), (0, 0))
    both.paste(half, (half.width, 0))
    return both


class FrontHead:
    """The plain head of a colour, made the same on both sides."""

    def __init__(self, colour):
        self.plain = Image.open(CAT_PARTS / colour / "head_05.png").convert("RGBA")
        left, self.top, right, self.bottom = opaque(self.plain).getbbox()
        self.axis = (left + right) // 2
        self.middle = self.plain.height / 2    # where the pack places the head
        self.picture = mirrored(self.plain.crop((self.axis, 0, self.plain.width,
                                                 self.plain.height)))
        # Half the width inside the line, row by row from the top.
        mask = opaque(self.picture)
        self.widths = []
        for row in range(ROWS):
            y = round(self.top + OUTLINE + (self.bottom - self.top - 2 * OUTLINE) * row / (ROWS - 1))
            box = mask.crop((0, y, mask.width, y + 1)).getbbox()
            self.widths.append(max(0, (box[2] - box[0]) / 2 - OUTLINE))

    def markings(self, fancy, both_sides):
        """What the fancy head has that the plain one has not, unwrapped: across,
        the way round the head from the back (0) by the face (half) to the back
        again; down, the rows of the head. `both_sides` repeats on the left what
        is on the right side."""
        other = ImageChops.difference(fancy.convert("RGB"), self.plain.convert("RGB"))
        red, green, blue = other.split()
        differs = ImageChops.lighter(ImageChops.lighter(red, green), blue) \
            .point(lambda v: 255 if v > 24 else 0)
        # Not the slivers where the two drawings shade a little differently.
        differs = differs.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(13))
        small = (self.plain.width // 5, self.plain.height // 5)
        inside = opaque(self.plain).resize(small).filter(ImageFilter.MinFilter(15)) \
            .resize(self.plain.size, Image.Resampling.BILINEAR)
        marks = fancy.copy()
        marks.putalpha(ImageChops.multiply(ImageChops.multiply(differs, inside),
                                           fancy.getchannel("A")))

        wide, high = 720, round((self.bottom - self.top - 2 * OUTLINE) * UNIT)

        def source(u, v):
            view = math.radians(max(-90, min(90, u / wide * 360 - 180 + TURNED)))
            row = v / high * (ROWS - 1)
            i = min(int(row), ROWS - 2)
            half = self.widths[i] + (self.widths[i + 1] - self.widths[i]) * (row - i)
            return self.axis + half * math.sin(view), self.top + OUTLINE + v / UNIT

        tiles = []
        for x in range(0, wide, 8):
            for y in range(0, high, 8):
                box = (x, y, min(x + 8, wide), min(y + 8, high))
                corners = ((box[0], box[1]), (box[0], box[3]), (box[2], box[3]), (box[2], box[1]))
                tiles.append((box, [n for corner in corners for n in source(*corner)]))
        unwrapped = marks.transform((wide, high), Image.Transform.MESH, tiles,
                                    Image.Resampling.BILINEAR)

        def between(image, first, last):
            """Only the part of the unwrapped head between two azimuths."""
            mask = Image.new("L", image.size)
            mask.paste(255, (round((first + 180) * 2), 0, round((last + 180) * 2), high))
            cut = image.copy()
            cut.putalpha(ImageChops.multiply(image.getchannel("A"), mask))
            return cut

        # The pack's drawing shows nothing behind its two edges.
        unwrapped = between(unwrapped, -90 - TURNED, 90 - TURNED)
        if not both_sides:
            # The patch by the left eye ends where the pack's drawing does, with a
            # bite out of it: its other side, mirrored, rounds it off.
            unwrapped.paste(ImageOps.mirror(unwrapped.crop((280, 0, 380, high))), (180, 0))
            return unwrapped
        # Those of the sides a little further back, to leave the face clear.
        side = ImageChops.offset(between(unwrapped, 45, 165), 30, 0)    # 15 degrees
        whole = between(unwrapped, -45, 45)
        whole.alpha_composite(side)
        whole.alpha_composite(ImageOps.mirror(side))
        return whole


def roaring_mouth(file, units):
    """The pack's open mouth made the same on both sides, with a tongue at the
    bottom and a fang on each side: the pack has no roaring cat."""
    image = Image.open(file).convert("RGBA")
    both = mirrored(image.crop((image.width // 2, 0, image.width, image.height)))
    both = both.crop(both.getbbox())
    both = both.resize((round(units[0] * UNIT * SMOOTH), round(units[1] * UNIT * SMOOTH)),
                       Image.Resampling.LANCZOS)
    shape = both.getchannel("A")
    w, h = both.size

    tongue = Image.new("RGBA", both.size)
    ImageDraw.Draw(tongue).ellipse((0.15 * w, 0.6 * h, 0.85 * w, 1.25 * h), fill="#d8495a")
    tongue.putalpha(ImageChops.multiply(tongue.getchannel("A"), shape))
    both.alpha_composite(tongue)

    fangs = ImageDraw.Draw(both)
    for at in (0.22, 0.78):
        x = at * w
        y = shape.crop((int(x), 0, int(x) + 1, h)).getbbox()[1]    # where it starts there
        fangs.polygon([(x - 0.08 * w, y), (x + 0.08 * w, y), (x, y + 0.34 * h)],
                      fill="white", outline="#1a1012", width=3 * SMOOTH)
    return both.resize((w // SMOOTH, h // SMOOTH), Image.Resampling.LANCZOS)


def glossy_pupil(file):
    """The pack's pupil with a larger black middle, from its all black one: the
    small one gives a startled look, seen this close."""
    eye = Image.open(CAT_PARTS / file).convert("RGBA")
    black = Image.open(CAT_PARTS / "pupils/large_black.png").convert("RGBA")
    black = black.resize((round(black.width * 0.66), round(black.height * 0.66)),
                         Image.Resampling.LANCZOS)
    eye.alpha_composite(black, ((eye.width - black.width) // 2, (eye.height - black.height) // 2))
    return eye


def lidded(white, pupil):
    """Cuts the tops off the white of an eye and off its pupil, along a low arch,
    and draws the edge of the lid there: a relaxed look, not eyes wide open.
    Returns the two, and the lid, which is drawn over both."""
    k = 4    # drawn this much larger first
    half = white.width / 2
    cut = white.height * LID    # from the top of the white, at the corners

    def arch(left, top, spread=half):
        """The edge of the lid, in a picture whose socket is at `left`, `top`."""
        return [((left + x) * k, (top - ARCH * (1 - (x / half) ** 2)) * k)
                for x in (spread * (i / 20 - 1) for i in range(41))]

    def below(image, left, top):
        edge = arch(left, top, 2 * half)
        mask = Image.new("L", (image.width * k, image.height * k))
        ImageDraw.Draw(mask).polygon(
            edge + [(image.width * k, image.height * k), (0, image.height * k)], fill=255)
        image = image.copy()
        image.putalpha(ImageChops.multiply(image.getchannel("A"),
                                           mask.resize(image.size, Image.Resampling.LANCZOS)))
        return image

    # The pupil sits 5 pixels under the middle of the white (lion_head.gd).
    trimmed = below(white, half, cut)
    pupil = below(pupil, pupil.width / 2, pupil.height / 2 - 5 - white.height / 2 + cut)

    solid = trimmed.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    row = solid.crop((0, round(cut), white.width, round(cut) + 1)).getbbox()
    margin = 12
    lid = Image.new("RGBA", ((white.width + 2 * margin) * k, (white.height + 2 * margin) * k))
    pen = ImageDraw.Draw(lid)
    edge = arch(margin + half, margin + cut, (row[2] - row[0]) / 2)
    pen.line(edge, fill=LINE, width=LID_WIDTH * k, joint="curve")
    for x, y in (edge[0], edge[-1]):    # round ends
        r = LID_WIDTH * k / 2
        pen.ellipse((x - r, y - r, x + r, y + r), fill=LINE)
    lid = lid.resize((white.width + 2 * margin, white.height + 2 * margin),
                     Image.Resampling.LANCZOS)
    return trimmed, pupil, lid


def export_cat(cats, cat):
    parts = cats.pose(cat, "sitting", 0)
    cats.whole = parts
    files = {name: file for name, file, _, _ in parts}
    head_file = next(file for name, file in files.items() if name.startswith("head"))
    front = FrontHead(head_file.split("/")[0])
    folder = OUT / cat
    folder.mkdir()
    rig = {}

    def part(name):
        return Image.open(CAT_PARTS / files[name]).convert("RGBA")

    sized(front.picture).save(folder / "base.png")
    rig["rows"] = [round(front.top + OUTLINE - front.middle),
                   round(front.bottom - OUTLINE - front.middle)]
    rig["widths"] = [round(width) for width in front.widths]

    # Patches stay where they are on the head; stripes and fur are on both sides.
    fancy = Image.open(CAT_PARTS / head_file).convert("RGBA")
    number = int(head_file[-6:-4])
    rig["marks"] = number != 5
    if rig["marks"]:
        front.markings(fancy, number in (1, 2, 3)).save(folder / "marks.png")

    # The tufts that stick out of the cheek, behind the head.
    rig["fluff"] = None
    if number in (1, 3):
        outside = ImageChops.subtract(opaque(fancy), opaque(front.plain)) \
            .filter(ImageFilter.MinFilter(5))
        box = outside.crop((0, 300, 260, fancy.height)).getbbox()
        box = (box[0] - 4, box[1] + 296, box[0] + 190, box[3] + 304)
        sized(fancy.crop(box)).save(folder / "fluff.png")
        rig["fluff"] = [round((box[0] + box[2]) / 2 - front.axis),
                        round((box[1] + box[3]) / 2 - front.middle)]

    sized(part("ear_top")).save(folder / "ear.png")
    rig["hair"] = "hair" in files
    if rig["hair"]:
        sized(part("hair")).save(folder / "hair.png")

    def right_one(image):
        """The right eye of a picture of both."""
        half = image.crop((image.width // 2, 0, image.width, image.height))
        return half.crop(half.getbbox())

    # The white of one eye, without the pack's outline, which looked like glasses.
    white = right_one(Image.open(CAT_PARTS / files["eyes_open"].replace("_bordered", ""))
                      .convert("RGBA"))
    left = white.crop((0, 0, white.width // 2, white.height))
    white = mirrored(ImageOps.mirror(left))
    eye, pupil, lid = lidded(sized(white, (white.width * EYE, white.height * EYE)),
                             sized(glossy_pupil(files["blue"]), (224, 240)))    # "blue": any colour
    eye.save(folder / "eye.png")
    pupil.save(folder / "pupil.png")
    lid.save(folder / "lid.png")

    # The eye shut: a curved line, light on a fur too dark to show a black one,
    # and grey where black patches on white pass under it (head_06).
    colour = files["eyes_open"].split("/")[0]
    shut = right_one(Image.open(CAT_PARTS / colour / "eyes_sleeping.png").convert("RGBA"))
    fur = front.picture.convert("L").getpixel((front.picture.width // 2, round(front.middle)))
    tint = "#c8dce6" if fur < 60 else "#6f8a96" if number == 6 else None
    if tint:
        line = Image.new("RGBA", shut.size, tint)
        line.putalpha(shut.getchannel("A"))
        shut = line
    sized(shut).save(folder / "shut.png")
    sized(part("eye_brow")).save(folder / "brow.png")
    sized(part("nose")).save(folder / "muzzle.png")
    sized(part("whisker_black")).save(folder / "whisker.png")
    roaring_mouth(CAT_PARTS / files["mouth"], (384, 412)).save(folder / "mouth.png")

    # The neck and what it wears, 150 pixels under the middle of the head.
    neck = [p for p in parts if p[0].startswith(("neck", "collar", "tag"))]
    render(cats, neck, UNIT, (0, -150)).save(folder / "neck.png")
    rig["neck"] = [round((front.plain.width / 2 - front.axis) * UNIT), 150]

    (folder / "rig.json").write_text(json.dumps(rig) + "\n")
    print(f"  {folder.relative_to(ROOT)}")


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    print("Drawing portraits:")
    cats = Spriter(CAT_PARTS / "cats.scml")
    for cat in CATS:
        export_cat(cats, cat)
    export_dog(0.76, (45, -30))


if __name__ == "__main__":
    main()
