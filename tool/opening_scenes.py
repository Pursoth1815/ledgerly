#!/usr/bin/env python3
"""Turns the approved opening screens (docs/mockups/Splash.dc.html, group 41)
into the scenes the app plays, assets/openings/*.json (ADR 0027).

Run it again after the board changes:  python3 tool/opening_scenes.py

Only what the board uses is understood; anything else stops with an error.
lib/app/opening/opening_scene.dart reads the result.
"""

import json
import math
import re
from html.parser import HTMLParser
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOARD = ROOT / "docs/mockups/Splash.dc.html"
OUT = ROOT / "assets/openings"

# The label on the board, and LoopdIcon's name in FestivalIcons.kt.
NAMES = {
    "New Year": "new_year", "Pongal": "pongal", "Republic and Independence Day": "india",
    "Valentine’s Day": "valentines", "Ramzan and Bakrid": "ramzan", "Tamil New Year": "tamil_new_year",
    "May Day": "may_day", "Vinayagar Chaturthi": "vinayagar", "Teachers’ Day": "teachers",
    "Ayudha Pooja": "ayudha_pooja", "Deepavali": "deepavali", "Halloween": "halloween",
    "Karthigai Deepam": "karthigai", "Christmas": "christmas",
}  # fmt: skip
EASES = {"linear": None, "ease-in-out": [0.42, 0, 0.58, 1], "ease-in": [0.42, 0, 1, 1], "ease-out": [0, 0, 0.58, 1]}
# x, y, turn, scale x, scale y, skew, opacity, how much of the line is drawn
STILL = [0, 0, 0, 1, 1, 0, 1, 1]
INHERITED = ("fill", "stroke", "stroke-width", "stroke-linecap", "stroke-linejoin")


def num(v):
    v = round(float(v), 3)
    return int(v) if v == int(v) else v


class Tree(HTMLParser):
    """The drawing as (tag, attributes, children); names come in lower case."""

    def __init__(self):
        super().__init__()
        self.stack = [("root", {}, [])]

    def handle_starttag(self, tag, attrs):
        node = (tag, dict(attrs), [])
        self.stack[-1][2].append(node)
        self.stack.append(node)

    def handle_endtag(self, tag):
        assert self.stack.pop()[0] == tag, tag


def frames(css):
    """The @keyframes, as [when 0 to 1, *STILL]."""
    out = {}
    for name, body in re.findall(r"@keyframes (\w+)\{((?:[^{}]*\{[^{}]*\})+)\}", css):
        rows = []
        for stops, rule in re.findall(r"([^{}]+)\{([^{}]*)\}", body):
            v = list(STILL)
            for prop, value in (p.split(":", 1) for p in rule.split(";") if p.strip()):
                if prop == "opacity":
                    v[6] = num(value)
                elif prop == "stroke-dashoffset":
                    v[7] = num(1 - float(value) / 100)
                else:
                    assert prop == "transform", prop
                    move(value, v)
            for stop in stops.split(","):
                at = {"from": 0, "to": 100}.get(stop.strip()) if "%" not in stop else float(stop.strip()[:-1])
                rows.append([num(at / 100)] + v)
        out[name] = sorted(rows, key=lambda r: r[0])
    return out


def move(value, v):
    """A CSS transform: always written as move, turn, scale, skew."""
    for name, args in re.findall(r"(\w+)\(([^)]*)\)", value):
        a = [float(re.sub(r"[a-z]+$", "", x.strip())) for x in args.split(",")]
        if name == "translate":
            v[0], v[1] = num(a[0]), num(a[1])
        elif name == "translateX":
            v[0] = num(a[0])
        elif name == "translateY":
            v[1] = num(a[0])
        elif name == "rotate":
            v[2] = num(a[0])
        elif name == "scale":
            v[3], v[4] = num(a[0]), num(a[-1])
        elif name == "scaleX":
            v[3] = num(a[0])
        elif name == "skewY":
            v[5] = num(a[0])
        else:
            raise ValueError(value)


def matrix(value):
    """An SVG transform attribute, as [a, b, c, d, e, f]."""
    m = [1, 0, 0, 1, 0, 0]
    for name, args in re.findall(r"(\w+)\(([^)]*)\)", value):
        a = [float(x) for x in re.split(r"[\s,]+", args.strip())]
        if name == "translate":
            steps = [[1, 0, 0, 1, a[0], a[1] if len(a) > 1 else 0]]
        elif name == "scale":
            steps = [[a[0], 0, 0, a[-1], 0, 0]]
        elif name == "rotate":
            c, s = math.cos(math.radians(a[0])), math.sin(math.radians(a[0]))
            steps = [[c, s, -s, c, 0, 0]]
            if len(a) == 3:
                steps = [[1, 0, 0, 1, a[1], a[2]], *steps, [1, 0, 0, 1, -a[1], -a[2]]]
        else:
            raise ValueError(value)
        for n in steps:
            m = [
                m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1],
                m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
                m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5],
            ]  # fmt: skip
    return [num(x) for x in m]


class Scene:
    def __init__(self, svg, keyframes):
        self.keyframes, self.ids = keyframes, {}
        self.index(svg)
        self.nodes = self.kids(svg, {})

    def index(self, node):
        if "id" in node[1]:
            self.ids[node[1]["id"]] = node
        for kid in node[2]:
            self.index(kid)

    def kids(self, node, inherited):
        out = []
        for kid in node[2]:
            out += self.node(kid, inherited)
        return out

    def node(self, node, inherited):
        tag, a, _ = node
        if tag == "defs":
            return []
        look = {**inherited, **{k: a[k] for k in INHERITED if k in a}}
        out = {}
        if "transform" in a and matrix(a["transform"]) != [1, 0, 0, 1, 0, 0]:
            out["m"] = matrix(a["transform"])
        if "style" in a:
            out["a"] = self.animation(a["style"])
        opacity = float(a.get("opacity", 1))
        if tag == "g":
            if "clip-path" in a:
                (shape,) = self.ids[a["clip-path"][5:-1]][2]
                out["c"] = self.shape(shape[0], shape[1])
                if "style" in shape[1]:
                    out["c"]["a"] = self.animation(shape[1]["style"])
            if opacity < 1:
                out["o"] = num(opacity)
            kids = self.kids(node, look)
            if not out or not kids:
                return kids
            return [{**out, "k": kids}]
        out.update(self.shape(tag, a))
        fill, stroke = self.paint(look.get("fill", "#000"), 1), None
        if "stroke" in look:
            stroke = self.paint(look["stroke"], float(a.get("stroke-opacity", 1)))
        if fill and stroke and opacity < 1:
            out["o"] = num(opacity)
        elif opacity < 1:
            fill, stroke = self.faded(fill, opacity), self.faded(stroke, opacity)
        if fill and tag != "line":
            out["f"] = fill
        if stroke:
            out["s"], out["w"] = stroke, num(look.get("stroke-width", 1))
            if look.get("stroke-linecap") == "round":
                out["cap"] = 1
            if look.get("stroke-linejoin") == "round":
                out["join"] = 1
            if "stroke-dasharray" in a and "pathlength" not in a:
                dash = [num(x) for x in re.split(r"[\s,]+", a["stroke-dasharray"])]
                out["dash"] = [dash[0], dash[-1]]
        return [out] if "f" in out or "s" in out else []

    def shape(self, tag, a):
        n = lambda k: num(a.get(k, 0))  # noqa: E731
        if tag == "rect":
            return {"r": [n("x"), n("y"), n("width"), n("height"), n("rx")]}
        if tag in ("circle", "ellipse"):
            return {"e": [n("cx"), n("cy"), n("r" if tag == "circle" else "rx"), n("r" if tag == "circle" else "ry")]}
        if tag == "line":
            return {"d": f'M{n("x1")} {n("y1")}L{n("x2")} {n("y2")}'}
        if tag == "polygon":
            return {"d": "M" + "L".join(re.split(r"\s+(?=\S+,)", a["points"].strip())) + "z"}
        assert tag == "path", tag
        return {"d": a["d"]}

    def paint(self, value, opacity):
        if value == "none":
            return None
        if not value.startswith("url"):
            return colour(value, opacity)
        tag, a, stops = self.ids[value[5:-1]]
        unit = lambda k, d: num(float(a[k].rstrip("%")) / 100 if a.get(k, "").endswith("%") else a.get(k, d))  # noqa: E731
        row = [[unit_of(s[1]["offset"]), colour(s[1]["stop-color"], float(s[1].get("stop-opacity", 1)) * opacity)] for s in stops]
        if tag == "lineargradient":
            return {"l": [unit("x1", 0), unit("y1", 0), unit("x2", 1), unit("y2", 0)], "s": row}
        assert tag == "radialgradient", tag
        return {"g": [unit("cx", 0.5), unit("cy", 0.5), unit("r", 0.5)], "s": row}

    def faded(self, paint, opacity):
        if paint is None:
            return None
        if isinstance(paint, str):
            return colour("#" + paint[2:], opacity * int(paint[:2], 16) / 255)
        return {**paint, "s": [[at, self.faded(c, opacity)] for at, c in paint["s"]]}

    def animation(self, style):
        m = re.fullmatch(r"animation: (\w+) ([\d.]+)s (\S+)(?: -([\d.]+)s)? infinite( alternate)?", style)
        assert m, style
        name, seconds, ease, ahead, back = m.groups()
        curve = EASES[ease] if ease in EASES else [num(x) for x in re.findall(r"[\d.]+", ease)]
        rows = []
        for row in self.keyframes[name]:
            row = list(row)
            while len(row) > 1 and row[-1] == STILL[len(row) - 2]:
                row.pop()
            rows.append(row)
        out = {"t": num(seconds), "k": rows}
        if curve:
            out["e"] = curve
        if ahead:
            out["d"] = num(ahead)
        if back:
            out["b"] = 1
        return out


def unit_of(offset):
    return num(float(offset[:-1]) / 100 if offset.endswith("%") else offset)


def colour(value, opacity=1):
    """Flutter's order: alpha, red, green, blue."""
    h = value[1:]
    h = "".join(c * 2 for c in h) if len(h) == 3 else h
    if len(h) == 8:  # CSS writes the alpha last
        h, opacity = h[:6], opacity * int(h[6:], 16) / 255
    assert re.fullmatch("[0-9a-fA-F]{6}", h), value
    return f"{round(255 * opacity):02X}{h.upper()}"


def main():
    page = BOARD.read_text()
    css = re.search(r"<style>(.*?)</style>", page, re.S).group(1)
    keyframes = frames(css)
    OUT.mkdir(parents=True, exist_ok=True)
    seen = set()
    for svg in re.findall(r'<svg role="img".*?</svg>', page, re.S):
        tree = Tree()
        tree.feed(svg)
        (root,) = tree.stack[0][2]
        scene, name = Scene(root, keyframes), NAMES[root[1]["aria-label"]]
        text = json.dumps(scene.nodes, separators=(",", ":"), ensure_ascii=False)
        (OUT / f"{name}.json").write_text(text + "\n")
        seen.add(name)
        print(f"{name}: {len(text) // 1024} KB")
    assert seen == set(NAMES.values()), set(NAMES.values()) - seen


main()
