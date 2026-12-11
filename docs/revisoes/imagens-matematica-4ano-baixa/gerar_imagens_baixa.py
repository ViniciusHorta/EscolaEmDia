#!/usr/bin/env python3
"""Imagens de prioridade baixa — Matemática 4.º ano.

Uso: python3 gerar_imagens_baixa.py <pasta_svg>
Cria os SVG na pasta indicada e converte-os para PNG (1024×1024) nesta pasta, com o Chrome em modo headless.
"""
import math
import subprocess
import sys
from pathlib import Path

OUT = Path(__file__).parent
SVG_DIR = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT / "svg"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W = H = 1024
CX = CY = 512

INK = "#1E3A8A"
FILL = "#DBEAFE"
BLUE = "#3B82F6"
ORANGE = "#F59E0B"
YELLOW = "#FACC15"
GREEN = "#22C55E"
FONT = "Arial, Helvetica, sans-serif"


def rect(x, y, w, h, fill=FILL, stroke=INK, sw=6):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>'


def line(x1, y1, x2, y2, color=INK, sw=6):
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{color}" stroke-width="{sw}" stroke-linecap="round"/>'


def text(x, y, s, size=48, anchor="middle", weight="normal", color=INK):
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT}" font-size="{size}" font-weight="{weight}" '
            f'fill="{color}" text-anchor="{anchor}" dominant-baseline="central">{s}</text>')


def wedge(cx, cy, r, a0, a1, fill, stroke=INK, sw=6):
    """Fatia de a0 a a1 graus, medidos a partir do topo, no sentido dos ponteiros."""
    p = lambda a: (cx + r * math.sin(math.radians(a)), cy - r * math.cos(math.radians(a)))
    (x0, y0), (x1, y1) = p(a0), p(a1)
    large = 1 if a1 - a0 > 180 else 0
    return (f'<path d="M{cx},{cy} L{x0:.1f},{y0:.1f} A{r},{r} 0 {large} 1 {x1:.1f},{y1:.1f} Z" '
            f'fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>')


def number_line(mark=None):
    x0, x1, y = 152, 872, 520
    s = line(x0, y, x1, y, sw=8)
    for i in range(11):
        x = x0 + (x1 - x0) * i / 10
        big = i in (0, 10)
        s += line(x, y - (50 if big else 32), x, y + (50 if big else 32), sw=8 if big else 6)
    s += text(x0, y + 100, "0", 64, weight="bold") + text(x1, y + 100, "1", 64, weight="bold")
    if mark is not None:
        x = x0 + (x1 - x0) * mark / 10
        s += (f'<circle cx="{x:.1f}" cy="{y}" r="22" fill="{ORANGE}" stroke="#B45309" stroke-width="6"/>'
              + f'<path d="M{x:.1f},{y - 70} l-30,-60 h60 z" fill="{ORANGE}" stroke="#B45309" stroke-width="6" stroke-linejoin="round"/>')
    return s


def bar_model(rows, unit=150, x0=300):
    s = ""
    for i, (name, parts, color) in enumerate(rows):
        y = 380 + i * 200
        s += text(x0 - 40, y + 50, name, 56, anchor="end", weight="bold")
        for k in range(parts):
            s += rect(x0 + k * unit, y, unit, 100, fill=color)
    return s


def pizza(cx, cy, r, n):
    s = f'<circle cx="{cx}" cy="{cy}" r="{r + 18}" fill="#D97706" stroke="#92400E" stroke-width="6"/>'
    s += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="#FDE68A" stroke="#92400E" stroke-width="4"/>'
    for k in range(n):
        a = math.radians(360 * k / n)
        s += line(cx, cy, cx + (r + 18) * math.sin(a), cy - (r + 18) * math.cos(a), color="#92400E", sw=6)
    for k in range(n * 2):
        a = math.radians(360 * (k + 0.5) / (n * 2))
        d = r * (0.45 if k % 2 else 0.7)
        s += f'<circle cx="{cx + d * math.sin(a):.1f}" cy="{cy - d * math.cos(a):.1f}" r="16" fill="#DC2626"/>'
    return s


def spinner(colors):
    n = len(colors)
    s = "".join(wedge(CX, 540, 360, 360 * k / n, 360 * (k + 1) / n, c) for k, c in enumerate(colors))
    s += f'<circle cx="{CX}" cy="540" r="360" fill="none" stroke="{INK}" stroke-width="10"/>'
    s += f'<path d="M{CX - 34},540 L{CX},300 L{CX + 34},540 Z" fill="#334155" stroke="#0F172A" stroke-width="4" stroke-linejoin="round"/>'
    return s + f'<circle cx="{CX}" cy="540" r="26" fill="#0F172A"/>'


def figure_label(x, y, n):
    return text(x, y, f"Figura {n}", 44, weight="bold")


def table_row(x, y, tables, size=110, chair=54, gap=16):
    """Mesas quadradas em fila, com uma cadeira por lugar livre."""
    s = ""
    w = tables * size
    for k in range(tables):
        cx = x + k * size + size / 2
        s += rect(cx - chair / 2, y - gap - chair, chair, chair, fill=ORANGE, stroke="#B45309", sw=5)
        s += rect(cx - chair / 2, y + size + gap, chair, chair, fill=ORANGE, stroke="#B45309", sw=5)
    s += rect(x - gap - chair, y + size / 2 - chair / 2, chair, chair, fill=ORANGE, stroke="#B45309", sw=5)
    s += rect(x + w + gap, y + size / 2 - chair / 2, chair, chair, fill=ORANGE, stroke="#B45309", sw=5)
    for k in range(tables):
        s += rect(x + k * size, y, size, size, fill="#D6A26B", stroke="#7C4A1E", sw=6)
    return s


IMAGES = []


def img(name, body):
    IMAGES.append((name, body))


# Representações múltiplas - 02 · q3
img("01-representacoes-02-q3-barras-rui-ana",
    bar_model([("Rui", 3, BLUE), ("Ana", 1, ORANGE)], unit=170, x0=230)
    + f'<path d="M780,380 q30,0 30,30 v90 q0,30 30,30 q-30,0 -30,30 v90 q0,30 -30,30" '
      f'fill="none" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
    + text(910, 530, "48", 80, weight="bold"))

# Representações múltiplas - 02 · q7
img("02-representacoes-02-q7-reta-0-a-1", number_line())

# Representações múltiplas - 04 · q5
img("03-representacoes-04-q5-barras-leo-mia", bar_model([("Leo", 4, BLUE), ("Mia", 2, ORANGE)], unit=150, x0=260))

# Representações múltiplas - 04 · q7
cell, gx = 72, (W - 72 * 10) / 2
grid = "".join(rect(gx + c * cell, gx + r * cell, cell, cell, fill=BLUE if r * 10 + c < 35 else "#FFFFFF", sw=3)
               for r in range(10) for c in range(10))
img("04-representacoes-04-q7-grelha-10x10", grid)

# Ler, comparar e ordenar decimais - 04 · q3
img("05-decimais-04-q3-reta-7-marca", number_line(mark=7))

# Comparação de frações com o mesmo numerador - 01 · q3
img("06-fracoes-01-q3-duas-pizas", pizza(270, CY, 200, 6) + pizza(754, CY, 200, 3))

# Comparação de frações com o mesmo numerador - 03 · q1
img("07-fracoes-03-q1-duas-fitas",
    "".join(rect(112 + k * 100, 340, 100, 110, fill=BLUE) for k in range(8))
    + "".join(rect(112 + k * 160, 574, 160, 110, fill=ORANGE) for k in range(5)))


# Conjeturar, generalizar e justificar - 02 · q3 (triângulos de palitos)
def stick(x1, y1, x2, y2):
    return (line(x1, y1, x2, y2, color="#B45309", sw=16)
            + f'<circle cx="{x2:.1f}" cy="{y2:.1f}" r="11" fill="#DC2626"/>')


def triangle_sticks(x, y, side=120):
    a, b, c = (x, y), (x + side, y), (x + side / 2, y - side * math.sqrt(3) / 2)
    return stick(*a, *b) + stick(*b, *c) + stick(*c, *a)


def stick_row(n, y, side=170, step=220):
    x0 = CX - (n * step - (step - side)) / 2
    return "".join(triangle_sticks(x0 + k * step, y, side) for k in range(n)) + figure_label(CX, y + 60, n)


img("08-conjeturar-02-q3-palitos", stick_row(1, 300) + stick_row(2, 590) + stick_row(3, 880))

# Conjeturar, generalizar e justificar - 02 · q9 (mesas em fila)
img("09-conjeturar-02-q9-mesas",
    text(512, 100, "2 mesas", 48, weight="bold") + table_row(362, 230, 2, size=150, chair=70)
    + text(512, 560, "3 mesas", 48, weight="bold") + table_row(287, 690, 3, size=150, chair=70))


# Conjeturar, generalizar e justificar - 02 · q10 (quadrados 1, 4, 9)
def square_fig(x, y, n, cell=80):
    return "".join(rect(x + c * cell, y + r * cell, cell, cell, fill=BLUE, stroke=INK, sw=5) for r in range(n) for c in range(n))


img("10-conjeturar-02-q10-quadrados",
    square_fig(70, 600, 1, 100) + figure_label(120, 770, 1)
    + square_fig(260, 500, 2, 100) + figure_label(360, 770, 2)
    + square_fig(570, 400, 3, 100) + figure_label(720, 770, 3))


# Conjeturar, generalizar e justificar - 04 · q11 (azulejos 3, 5, 7)
def tiles(x, y, n, cell=70):
    s = "".join(rect(x + c * cell, y + r * cell, cell, cell, fill=GREEN, stroke="#15803D", sw=5) for r in range(2) for c in range(n))
    return s + rect(x + n * cell, y + cell, cell, cell, fill=GREEN, stroke="#15803D", sw=5)


img("11-conjeturar-04-q11-azulejos",
    tiles(CX - 90, 90, 1, 90) + figure_label(CX, 300, 1)
    + tiles(CX - 135, 380, 2, 90) + figure_label(CX, 590, 2)
    + tiles(CX - 180, 670, 3, 90) + figure_label(CX, 880, 3))

# Unidades de área - 02 · q3
img("12-area-02-q3-grelha-3x4", "".join(rect(232 + c * 140, 302 + r * 140, 140, 140, sw=6) for r in range(3) for c in range(4)))

# Área do retângulo e do quadrado - 03 · q9
img("13-area-retangulo-03-q9-parede-janela",
    rect(152, 242, 720, 540, fill="#FDE68A", stroke="#92400E", sw=10)
    + rect(432, 382, 200, 200, fill="#BAE6FD", stroke=INK, sw=10)
    + line(532, 382, 532, 582, sw=6) + line(432, 482, 632, 482, sw=6)
    + text(512, 190, "4 m", 60, weight="bold") + text(940, 512, "3 m", 60, weight="bold")
    + text(532, 640, "janela: 2 m²", 44, weight="bold"))

# Impossível, improvável… - 01 · q10
img("14-probabilidades-01-q10-roleta-3-azuis-1-amarela", spinner([BLUE, BLUE, YELLOW, BLUE]))

# Impossível, improvável… - 02 · q7
img("15-probabilidades-02-q7-roleta-azul-amarela", spinner([BLUE, YELLOW]))

# Frações, decimais e ângulos - 01 · q2
img("16-angulos-01-q2-angulo-reto",
    line(262, 762, 862, 762, sw=14) + line(262, 762, 262, 162, sw=14)
    + f'<path d="M262,682 H342 V762" fill="none" stroke="{ORANGE}" stroke-width="10"/>'
    + f'<circle cx="262" cy="762" r="16" fill="{INK}"/>')

# Frações, decimais e ângulos - 01 · q6
cake = f'<ellipse cx="{CX}" cy="560" rx="380" ry="380" fill="#F9A8D4" stroke="#9D174D" stroke-width="10"/>'
cake += f'<circle cx="{CX}" cy="560" r="300" fill="#FBCFE8" stroke="#9D174D" stroke-width="4"/>'
cake += "".join(line(CX, 560, CX + 380 * math.sin(math.radians(45 * k)), 560 - 380 * math.cos(math.radians(45 * k)),
                     color="#9D174D", sw=8) for k in range(8))
cake += "".join(f'<circle cx="{CX + 340 * math.sin(math.radians(45 * k + 22.5)):.1f}" '
                f'cy="{560 - 340 * math.cos(math.radians(45 * k + 22.5)):.1f}" r="20" fill="#DC2626"/>' for k in range(8))
img("17-fracoes-angulos-01-q6-bolo-8-fatias", cake)


if __name__ == "__main__":
    SVG_DIR.mkdir(parents=True, exist_ok=True)
    for name, body in IMAGES:
        svg = SVG_DIR / f"{name}.svg"
        png = OUT / f"{name}.png"
        svg.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
                       f'<rect width="{W}" height="{H}" fill="#FFFFFF"/>{body}</svg>')
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                        f"--window-size={W},{H}", f"--screenshot={png}", f"file://{svg}"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        print(f"{png.name}  {png.stat().st_size // 1024} KB")
