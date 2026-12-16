"""Small static SVG line charts for the balance report (no plotting library needed).

Style follows the report's chart rules: white surface, hairline grid, 2px lines, >= 8px markers with a 2px surface
ring, text in ink colours (never the series colour), a legend for 2+ series, sparing direct labels.
"""
from __future__ import annotations

import math
from xml.sax.saxutils import escape

SURFACE = "#ffffff"
INK = "#191919"
INK2 = "#666666"
GRID = "#e7e7e7"
AXIS = "#c2c2c2"
SERIES = ["#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"]
BLUES = ["#84b9f3", "#519ced", "#257de0", "#1b64be", "#0f4a96", "#0e3d7e"]  # ordinal ramp, light to dark
FONT = 'system-ui, -apple-system, "Segoe UI", sans-serif'


def text_w(s, size):
    return len(s) * size * 0.56


class Chart:
    def __init__(self, width=920, height=480, left=120, right=170, top=86, bottom=56):
        self.W, self.H = width, height
        self.l, self.r, self.t, self.b = left, right, top, bottom
        self.parts = []
        self.labels = []  # placed label boxes, to avoid overlaps
        self.x0, self.x1, self.y0, self.y1 = 0.0, 1.0, 0.0, 1.0
        self.ylog = False

    # --- scales ---------------------------------------------------------------------------------------------------
    def domain(self, x0, x1, y0, y1, ylog=False):
        self.x0, self.x1, self.y0, self.y1, self.ylog = x0, x1, y0, y1, ylog

    def px(self, x):
        return self.l + (x - self.x0) / (self.x1 - self.x0) * (self.W - self.l - self.r)

    def py(self, y):
        if self.ylog:
            y = math.log10(max(y, 1e-300))
            a, b = math.log10(self.y0), math.log10(self.y1)
        else:
            a, b = self.y0, self.y1
        return self.H - self.b - (y - a) / (b - a) * (self.H - self.t - self.b)

    # --- pieces ----------------------------------------------------------------------------------------------------
    def add(self, s):
        self.parts.append(s)

    def text(self, x, y, s, size=12, color=INK2, anchor="start", weight=400, avoid=False, bg=False):
        """avoid: move up past labels already placed. bg: a surface-coloured box behind the text, so lines under a
        direct label don't cut through it."""
        if avoid:
            w = text_w(s, size)
            x_left = x - (w if anchor == "end" else w / 2 if anchor == "middle" else 0)
            for _ in range(12):
                box = (x_left, y - size, x_left + w, y + 3)
                hit = next((b for b in self.labels if not (box[2] < b[0] or box[0] > b[2] or box[3] < b[1] or box[1] > b[3])), None)
                if not hit:
                    break
                y = hit[1] - 4  # move above the label in the way
            self.labels.append((x_left, y - size, x_left + w, y + 3))
        if bg:
            w = text_w(s, size)
            x_left = x - (w if anchor == "end" else w / 2 if anchor == "middle" else 0)
            self.add(f'<rect x="{x_left - 3:.1f}" y="{y - size:.1f}" width="{w + 6:.1f}" height="{size + 4:.1f}" '
                     f'rx="3" fill="{SURFACE}" opacity="0.92"/>')
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" fill="{color}" text-anchor="{anchor}" '
                 f'font-weight="{weight}">{escape(s)}</text>')

    def hline(self, y, color=GRID, width=1, dash=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        self.add(f'<line x1="{self.l}" x2="{self.W - self.r}" y1="{y:.1f}" y2="{y:.1f}" stroke="{color}" stroke-width="{width}"{d}/>')

    def vline(self, x, color=GRID, width=1):
        self.add(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{self.t}" y2="{self.H - self.b}" stroke="{color}" stroke-width="{width}"/>')

    def line(self, pts, color, width=2, opacity=1.0, step=False):
        if len(pts) < 2:
            return
        out = []
        prev = None
        for x, y in pts:
            X, Y = self.px(x), self.py(y)
            if step and prev is not None:
                out.append(f"{X:.1f},{prev[1]:.1f}")
            out.append(f"{X:.1f},{Y:.1f}")
            prev = (X, Y)
        self.add(f'<polyline points="{" ".join(out)}" fill="none" stroke="{color}" stroke-width="{width}" '
                 f'stroke-linejoin="round" stroke-linecap="round" opacity="{opacity}"/>')

    def dot(self, x, y, color, r=4.5):
        self.add(f'<circle cx="{self.px(x):.1f}" cy="{self.py(y):.1f}" r="{r + 2}" fill="{SURFACE}"/>')
        self.add(f'<circle cx="{self.px(x):.1f}" cy="{self.py(y):.1f}" r="{r}" fill="{color}"/>')

    def title(self, title, subtitle=None):
        self.text(16, 28, title, size=17, color=INK, weight=600)
        if subtitle:
            self.text(16, 50, subtitle, size=12.5, color=INK2)

    def legend(self, items, y=None):
        """items: (label, color, kind) with kind 'line' or 'dot'; one row under the subtitle."""
        x, y = 16, y or 72
        for label, color, kind in items:
            if kind == "line":
                self.add(f'<line x1="{x}" x2="{x + 18}" y1="{y - 4}" y2="{y - 4}" stroke="{color}" stroke-width="3" stroke-linecap="round"/>')
            else:
                self.add(f'<circle cx="{x + 9}" cy="{y - 4}" r="4.5" fill="{color}"/>')
            self.text(x + 24, y, label, size=12, color=INK2)
            x += 24 + text_w(label, 12) + 22

    def x_axis(self, ticks, fmt=str, label=None):
        base = self.H - self.b
        self.add(f'<line x1="{self.l}" x2="{self.W - self.r}" y1="{base}" y2="{base}" stroke="{AXIS}" stroke-width="1"/>')
        for v in ticks:
            X = self.px(v)
            self.add(f'<line x1="{X:.1f}" x2="{X:.1f}" y1="{base}" y2="{base + 4}" stroke="{AXIS}" stroke-width="1"/>')
            self.text(X, base + 18, fmt(v), size=11.5, anchor="middle")
        if label:
            self.text((self.l + self.W - self.r) / 2, base + 40, label, size=12, anchor="middle")

    def svg(self):
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.W}" height="{self.H}" viewBox="0 0 {self.W} {self.H}" '
                f'font-family=\'{FONT}\'>')
        bg = f'<rect width="{self.W}" height="{self.H}" fill="{SURFACE}"/>'
        return "\n".join([head, bg] + self.parts + ["</svg>"])

    def save(self, path):
        with open(path, "w", encoding="utf-8") as f:
            f.write(self.svg())
