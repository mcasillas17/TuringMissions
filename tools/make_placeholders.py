"""Writes the placeholder character sheets in art/placeholder/ as SVG.

Each character is a set of balls placed in 3D (forward, right, up, in metres), drawn from the
game camera's angle, so every one of the 8 rows shows its real left and right markings.
Rows: E, SE, S, SW, W, NW, N, NE. Columns: 4 walk drawings; the first doubles as standing.
"""
import math
import pathlib

CELL, SCALE, GROUND = 192, 130, 160
TILT = math.radians(20)
OUT = pathlib.Path(__file__).parent.parent / "art" / "placeholder"
INK = "#2b2430"


def legs(front, back, half_width, height, step, colors):
    """colors: front left, front right, back left, back right, each (upper, foot)."""
    swing = [0, 1, 0, -1][step] * 0.09
    spots = [(front, -1, swing), (front, 1, -swing), (back, -1, -swing), (back, 1, swing)]
    balls = []
    for (f, side, move), (upper, foot) in zip(spots, colors):
        balls.append((f + move * 0.5, side * half_width, height * 0.6, 0.075, upper))
        balls.append((f + move, side * half_width, 0.07, 0.07, foot))
    return balls


def turing(step):
    silver, black, white, copper = "#b9bcc8", "#25232b", "#f7f2e8", "#c98a4b"
    red, blue, brown = "#d6322f", "#7cc4ee", "#5b3218"
    b = [(f, 0, 0.42, 0.19, silver) for f in (-0.28, -0.14, 0.0, 0.14)]
    b += [(-0.02, 0, 0.55, 0.13, black), (0.16, -0.12, 0.45, 0.10, black), (0.16, 0.12, 0.45, 0.10, black),
          (-0.27, -0.13, 0.42, 0.08, black)]
    b += [(0.27, 0, 0.42, 0.15, white)]
    b += [(0.30, 0, 0.56, 0.13, red), (0.38, 0, 0.47, 0.08, red)]
    b += [(0.40, 0, 0.74, 0.17, silver), (0.50, 0, 0.78, 0.09, white), (0.58, 0, 0.68, 0.09, white),
          (0.67, 0, 0.70, 0.045, INK)]
    b += [(0.50, s * 0.10, 0.70, 0.075, copper) for s in (-1, 1)]
    b += [(0.33, s * 0.19, 0.74 - d, 0.085, black) for s in (-1, 1) for d in (0, 0.09)]
    b += [(0.555, -0.085, 0.79, 0.034, brown), (0.555, 0.085, 0.79, 0.034, blue)]
    b += [(-0.45, 0, 0.60, 0.09, "#6d6b78"), (-0.52, 0, 0.72, 0.11, silver), (-0.47, 0, 0.85, 0.10, white)]
    return b + legs(0.20, -0.28, 0.11, 0.30, step,
                    [(white, white), (copper, white), (copper, white), (copper, white)])


def sheep(step):
    wool, dark = "#f3ead6", "#3b3640"
    b = [(f, s * 0.12, 0.48 + u, 0.20, wool) for f in (-0.28, -0.05, 0.16) for s in (-1, 1) for u in (0, 0.12)]
    b += [(-0.45, 0, 0.55, 0.09, wool)]
    b += [(0.40, 0, 0.72, 0.15, dark), (0.52, 0, 0.66, 0.11, dark), (0.32, 0, 0.86, 0.13, wool)]
    b += [(0.34, s * 0.19, 0.74, 0.07, dark) for s in (-1, 1)]
    b += [(0.53, s * 0.09, 0.76, 0.035, "#ffffff") for s in (-1, 1)]
    return b + legs(0.18, -0.28, 0.13, 0.28, step, [(dark, dark)] * 4)


def ribbon(_step):
    """A bow on the chest and one on the tail, so the color shows from every direction."""
    bows = [(f, side * 0.10, up, 0.08, "#ffffff") for f, up in ((0.50, 0.44), (-0.54, 0.62)) for side in (-1, 1)]
    return bows + [(0.54, 0, 0.44, 0.045, "#ffffff"), (-0.58, 0, 0.62, 0.045, "#ffffff")]


def project(ball, row):
    f, r, u, size, color = ball
    a = row * math.pi / 4
    x, z = f * math.cos(a) - r * math.sin(a), f * math.sin(a) + r * math.cos(a)
    return (CELL / 2 + x * SCALE, GROUND + (z * math.sin(TILT) - u * math.cos(TILT)) * SCALE,
            size * SCALE, color, z * math.cos(TILT) + u * math.sin(TILT))


def cell(balls, row, hiders=()):
    drawn = sorted((project(b, row) for b in balls), key=lambda b: b[4])
    front = [project(b, row) for b in hiders]
    drawn = [b for b in drawn if not any(
        h[4] + h[2] / SCALE * 0.5 > b[4] + 0.05 and math.hypot(h[0] - b[0], h[1] - b[1]) < h[2] for h in front)]
    circle = '<circle cx="{:.1f}" cy="{:.1f}" r="{:.1f}" fill="{}"/>'
    return ([circle.format(x, y, r + 2.5, INK) for x, y, r, _, _ in drawn]
            + [circle.format(x, y, r, c) for x, y, r, c, _ in drawn])


def sheet(name, make, hide_with=None):
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{CELL * 4}" height="{CELL * 8}">']
    for row in range(8):
        for step in range(4):
            parts.append(f'<g transform="translate({step * CELL} {row * CELL})">')
            parts += cell(make(step), row, hide_with(step) if hide_with else ())
            parts.append("</g>")
    (OUT / name).write_text("\n".join(parts + ["</svg>\n"]))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet("turing.svg", turing)
    sheet("sheep.svg", sheep)
    sheet("sheep_ribbon.svg", ribbon, hide_with=sheep)
