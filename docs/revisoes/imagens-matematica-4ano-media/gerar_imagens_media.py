#!/usr/bin/env python3
"""Imagens de prioridade média (geometria) — Matemática 4.º ano.

Uso: python3 gerar_imagens_media.py <pasta_svg>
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
RED = "#EF4444"
GREEN = "#22C55E"
SW = 8

DEFS = f'''<defs><marker id="ah" markerWidth="4" markerHeight="4" refX="2" refY="2" orient="auto">
<path d="M0,0 L4,2 L0,4 z" fill="{ORANGE}"/></marker></defs>'''


def pts(points):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def poly(points, fill=FILL, stroke=INK, sw=SW):
    return f'<polygon points="{pts(points)}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>'


def regular(n, r, cx=CX, cy=CY, rot=-90):
    return [(cx + r * math.cos(math.radians(rot + 360 * i / n)),
             cy + r * math.sin(math.radians(rot + 360 * i / n))) for i in range(n)]


def on_edge(p1, p2, n):
    """Polígono regular de n lados com a aresta p1→p2, construído do lado esquerdo do sentido p1→p2."""
    out = [p1, p2]
    side = math.dist(p1, p2)
    ang = math.atan2(p2[1] - p1[1], p2[0] - p1[0])
    turn = 2 * math.pi / n
    for _ in range(n - 2):
        ang -= turn
        x, y = out[-1]
        out.append((x + side * math.cos(ang), y + side * math.sin(ang)))
    return out


def apex_on_edge(p1, p2, h):
    mx, my = (p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2
    dx, dy = p2[0] - p1[0], p2[1] - p1[1]
    L = math.hypot(dx, dy)
    return (mx + dy / L * h, my - dx / L * h)


def letters(chars, size=360, gap=300):
    x0 = CX - gap * (len(chars) - 1) / 2
    return "".join(
        f'<text x="{x0 + i * gap}" y="{CY}" font-family="Arial, Helvetica, sans-serif" font-weight="bold" '
        f'font-size="{size}" fill="{INK}" text-anchor="middle" dominant-baseline="central">{c}</text>'
        for i, c in enumerate(chars))


def clock_xy(a, r, cx=CX, cy=CY):
    return cx + r * math.sin(math.radians(a)), cy - r * math.cos(math.radians(a))


def arc(a0, a1, r, cx=CX, cy=CY, color=ORANGE, sw=14):
    x0, y0 = clock_xy(a0, r, cx, cy)
    x1, y1 = clock_xy(a1, r, cx, cy)
    large = 1 if (a1 - a0) % 360 > 180 else 0
    return (f'<path d="M{x0:.1f},{y0:.1f} A{r},{r} 0 {large} 1 {x1:.1f},{y1:.1f}" fill="none" '
            f'stroke="{color}" stroke-width="{sw}" stroke-linecap="round" marker-end="url(#ah)"/>')


def clock(hour_a=None, minute_a=None, numbers=True):
    s = f'<circle cx="{CX}" cy="{CY}" r="400" fill="#FFFFFF" stroke="{INK}" stroke-width="14"/>'
    for h in range(12):
        x1, y1 = clock_xy(h * 30, 385)
        x2, y2 = clock_xy(h * 30, 355)
        s += f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{INK}" stroke-width="8"/>'
        if numbers:
            x, y = clock_xy(h * 30, 305)
            s += (f'<text x="{x:.1f}" y="{y:.1f}" font-family="Arial, Helvetica, sans-serif" font-size="60" '
                  f'fill="{INK}" text-anchor="middle" dominant-baseline="central">{h or 12}</text>')
    for a, length, w in ((hour_a, 190, 22), (minute_a, 270, 14)):
        if a is not None:
            x, y = clock_xy(a, length)
            s += f'<line x1="{CX}" y1="{CY}" x2="{x:.1f}" y2="{y:.1f}" stroke="{INK}" stroke-width="{w}" stroke-linecap="round"/>'
    return s + f'<circle cx="{CX}" cy="{CY}" r="16" fill="{INK}"/>'


IMAGES = []


def img(name, body):
    IMAGES.append((name, body))


# ── Simetria de reflexão (sem eixos desenhados) ──
SQUARE = [(262, 262), (762, 262), (762, 762), (262, 762)]
RHOMBUS = [(512, 150), (762, 512), (512, 874), (262, 512)]
PARALLELOGRAM = [(150, 680), (690, 680), (874, 344), (334, 344)]

img("01-reflexao-01-q1-quadrado", poly(SQUARE))
img("02-reflexao-01-q3-letras-H-F-T", letters("HFT"))
img("03-reflexao-01-q5-triangulo-equilatero", poly(regular(3, 400, cy=590)))
img("04-reflexao-02-q3-letras-L-M-N", letters("LMN"))
img("05-reflexao-02-q8-losango", poly(RHOMBUS))
img("06-reflexao-02-q9-hexagono-regular", poly(regular(6, 380, rot=0)))
img("07-reflexao-03-q8-pentagono-regular", poly(regular(5, 400, cy=540)))
img("08-reflexao-03-q10-dois-quadrados",
    poly([(172, 342), (512, 342), (512, 682), (172, 682)]) + poly([(512, 342), (852, 342), (852, 682), (512, 682)]))
img("09-reflexao-04-q2-sinal-mais",
    poly([(432, 192), (592, 192), (592, 432), (832, 432), (832, 592), (592, 592), (592, 832),
          (432, 832), (432, 592), (192, 592), (192, 432), (432, 432)]))
img("10-reflexao-04-q6-octogono-regular", poly(regular(8, 400, rot=-67.5), fill=RED, stroke="#991B1B"))
img("11-reflexao-04-q7-paralelogramo", poly(PARALLELOGRAM))
star = []
for i in range(10):
    r = 400 if i % 2 == 0 else 150
    a = math.radians(-90 + 36 * i)
    star.append((CX + r * math.cos(a), 545 + r * math.sin(a)))
img("12-reflexao-04-q10-estrela-do-mar",
    f'<polygon points="{pts(star)}" fill="{ORANGE}" stroke="#B45309" stroke-width="40" stroke-linejoin="round"/>'
    + "".join(f'<circle cx="{CX + d * math.cos(math.radians(-90 + 72 * k)):.1f}" '
              f'cy="{545 + d * math.sin(math.radians(-90 + 72 * k)):.1f}" r="14" fill="#FDE68A"/>'
              for k in range(5) for d in (110, 200, 290)))

# ── Simetria de rotação ──
img("13-rotacao-01-q1-retangulo-quadrado-triangulo",
    poly([(50, 437), (330, 437), (330, 577), (50, 577)])
    + poly([(412, 412), (612, 412), (612, 612), (412, 612)])
    + poly([(834, 352), (964, 632), (704, 632)]))
img("14-rotacao-02-q6-relogio-12-ao-6", clock(minute_a=0) + arc(8, 172, 215))
img("15-rotacao-03-q2-letras-A-S-L", letters("ASL"))
img("16-rotacao-03-q5-losango", poly(RHOMBUS))
img("17-rotacao-03-q8-numero-86",
    f'<text x="{CX}" y="{CY}" font-family="Arial, Helvetica, sans-serif" font-weight="bold" font-size="300" '
    f'fill="{INK}" text-anchor="middle" dominant-baseline="central">86</text>' + arc(-30, 170, 380))
blade = [(0, 0), (0, -170), (110, -70)]
pinwheel = "".join(
    poly([(512 + x * math.cos(math.radians(90 * k)) - y * math.sin(math.radians(90 * k)),
           420 + x * math.sin(math.radians(90 * k)) + y * math.cos(math.radians(90 * k))) for x, y in blade],
         fill=[BLUE, ORANGE, GREEN, RED][k], stroke=INK, sw=6) for k in range(4))
img("18-rotacao-04-q4-porta-cata-vento-seta",
    poly([(90, 300), (270, 300), (270, 720), (90, 720)], fill="#D6A26B", stroke="#7C4A1E")
    + f'<circle cx="240" cy="520" r="14" fill="#7C4A1E"/>'
    + f'<line x1="512" y1="420" x2="512" y2="760" stroke="{INK}" stroke-width="12" stroke-linecap="round"/>'
    + pinwheel + f'<circle cx="512" cy="420" r="14" fill="{INK}"/>'
    + poly([(744, 460), (874, 460), (874, 400), (984, 510), (874, 620), (874, 560), (744, 560)], fill=BLUE))
img("19-rotacao-04-q6-paralelogramo", poly(PARALLELOGRAM))
img("20-rotacao-04-q10-relogio-12-ao-9", clock(hour_a=0) + arc(8, 262, 215))

# ── Planificações ──
sq = [(392, 392), (632, 392), (632, 632), (392, 632)]
img("21-planificacoes-01-q1-quadrado-4-triangulos",
    poly(sq) + "".join(poly([sq[i], apex_on_edge(sq[i], sq[(i + 1) % 4], 220), sq[(i + 1) % 4]]) for i in range(4)))
rw, rh, x0, y0 = 200, 300, 212, 362
rects = [[(x0 + i * rw, y0), (x0 + (i + 1) * rw, y0), (x0 + (i + 1) * rw, y0 + rh), (x0 + i * rw, y0 + rh)] for i in range(3)]
mid = rects[1]
img("22-planificacoes-01-q3-2-triangulos-3-retangulos",
    "".join(poly(r) for r in rects) + poly(on_edge(mid[0], mid[1], 3)) + poly(on_edge(mid[2], mid[3], 3)))
img("23-planificacoes-01-q8-6-quadrados-em-fila",
    "".join(poly([(92 + i * 140, 442), (92 + (i + 1) * 140, 442), (92 + (i + 1) * 140, 582), (92 + i * 140, 582)])
            for i in range(6)))
hexa = regular(6, 170, rot=0)
img("24-planificacoes-01-q10-hexagono-6-triangulos",
    poly(hexa) + "".join(poly([hexa[i], apex_on_edge(hexa[i], hexa[(i + 1) % 6], 220), hexa[(i + 1) % 6]]) for i in range(6)))
rw, rh, x0, y0 = 150, 230, 137, 397
rects = [[(x0 + i * rw, y0), (x0 + (i + 1) * rw, y0), (x0 + (i + 1) * rw, y0 + rh), (x0 + i * rw, y0 + rh)] for i in range(5)]
mid = rects[2]
img("25-planificacoes-02-q3-2-pentagonos-5-retangulos",
    "".join(poly(r) for r in rects) + poly(on_edge(mid[0], mid[1], 5)) + poly(on_edge(mid[2], mid[3], 5)))
big = regular(3, 420, cy=600)
mids = [((big[i][0] + big[(i + 1) % 3][0]) / 2, (big[i][1] + big[(i + 1) % 3][1]) / 2) for i in range(3)]
img("26-planificacoes-02-q10-4-triangulos",
    poly(big) + f'<polygon points="{pts(mids)}" fill="none" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>')
A, B, C = (210, 760), (430, 380), (650, 760)
off = (190, -110)
B2, C2 = (B[0] + off[0], B[1] + off[1]), (C[0] + off[0], C[1] + off[1])
img("27-planificacoes-03-q1-tenda",
    f'<ellipse cx="560" cy="740" rx="440" ry="70" fill="#BBF7D0"/>'
    + poly([B, B2, C2, C], fill="#FB923C", stroke="#9A3412")
    + poly([A, B, C], fill="#FDBA74", stroke="#9A3412")
    + poly([(430, 520), (490, 760), (370, 760)], fill="#7C2D12", stroke="#7C2D12", sw=4))

# ── Círculo e circunferência ──
img("28-circulo-01-q1-centro", f'<circle cx="{CX}" cy="{CY}" r="360" fill="none" stroke="{INK}" stroke-width="10"/>'
    f'<circle cx="{CX}" cy="{CY}" r="14" fill="{INK}"/>')
img("29-circulo-02-q1-circunferencia-e-circulo",
    f'<circle cx="270" cy="{CY}" r="200" fill="none" stroke="{INK}" stroke-width="10"/>'
    f'<circle cx="754" cy="{CY}" r="200" fill="{BLUE}" stroke="{INK}" stroke-width="10"/>')
nx, ny, px, py, hx, hy = 362, 700, 662, 700, 512, 260
img("30-circulo-02-q8-compasso",
    f'<path d="M{nx + 300},{ny} A300,300 0 0 0 {nx - 212:.0f},{ny - 212:.0f}" fill="none" stroke="#64748B" stroke-width="8"/>'
    f'<line x1="{hx}" y1="{hy}" x2="{nx}" y2="{ny}" stroke="#64748B" stroke-width="22" stroke-linecap="round"/>'
    f'<line x1="{hx}" y1="{hy}" x2="{px - 10}" y2="{py - 40}" stroke="#64748B" stroke-width="22" stroke-linecap="round"/>'
    f'<polygon points="{px - 22},{py - 60} {px + 4},{py - 50} {px},{py}" fill="{ORANGE}" stroke="#B45309" stroke-width="4"/>'
    f'<rect x="{hx - 18}" y="{hy - 90}" width="36" height="80" rx="10" fill="{INK}"/>'
    f'<circle cx="{hx}" cy="{hy}" r="26" fill="{INK}"/>'
    f'<circle cx="{nx}" cy="{ny}" r="10" fill="{INK}"/>')


def coin(cx):
    return (f'<circle cx="{cx}" cy="{CY}" r="220" fill="#FACC15" stroke="#A16207" stroke-width="10"/>'
            f'<circle cx="{cx}" cy="{CY}" r="175" fill="none" stroke="#CA8A04" stroke-width="8"/>')


img("31-circulo-03-q10-duas-moedas", coin(292) + coin(732))
rx, ry = clock_xy(60, 360)
img("32-circulo-04-q2-raio-e-diametro",
    f'<circle cx="{CX}" cy="{CY}" r="360" fill="none" stroke="{INK}" stroke-width="10"/>'
    f'<line x1="{CX - 360}" y1="{CY}" x2="{CX + 360}" y2="{CY}" stroke="{BLUE}" stroke-width="12"/>'
    f'<line x1="{CX}" y1="{CY}" x2="{rx:.1f}" y2="{ry:.1f}" stroke="{ORANGE}" stroke-width="12"/>'
    f'<circle cx="{CX}" cy="{CY}" r="14" fill="{INK}"/>')
img("33-circulo-04-q10-prato-na-caixa",
    poly([(172, 172), (852, 172), (852, 852), (172, 852)], fill="#D6A26B", stroke="#7C4A1E", sw=12)
    + f'<circle cx="{CX}" cy="{CY}" r="334" fill="#FFFFFF" stroke="#64748B" stroke-width="8"/>'
    f'<circle cx="{CX}" cy="{CY}" r="230" fill="none" stroke="#CBD5E1" stroke-width="8"/>')

# ── Quadriláteros ──
img("34-quadrilateros-01-q7-paralelogramo", poly(PARALLELOGRAM))
img("35-quadrilateros-01-q8-trapezio", poly([(130, 720), (894, 720), (700, 320), (324, 320)]))
img("36-quadrilateros-03-q2-losango-triangulo-trapezio",
    poly([(170, 312), (300, 512), (170, 712), (40, 512)])
    + poly([(512, 342), (652, 682), (372, 682)])
    + poly([(694, 682), (994, 682), (914, 382), (774, 382)]))

# ── Retas paralelas e perpendiculares ──
img("37-retas-02-q1-letra-T", letters("T", size=640))
img("38-retas-02-q5-letras-V-E-L", letters("VEL"))
img("39-retas-04-q6-relogio-3h", clock(hour_a=90, minute_a=0))
img("40-retas-04-q7-relogio-6h", clock(hour_a=180, minute_a=0))
img("41-retas-04-q9-relogio-9h", clock(hour_a=270, minute_a=0))


if __name__ == "__main__":
    SVG_DIR.mkdir(parents=True, exist_ok=True)
    for name, body in IMAGES:
        svg = SVG_DIR / f"{name}.svg"
        png = OUT / f"{name}.png"
        svg.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
                       f'{DEFS}<rect width="{W}" height="{H}" fill="#FFFFFF"/>{body}</svg>')
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                        f"--window-size={W},{H}", f"--screenshot={png}", f"file://{svg}"],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
        print(f"{png.name}  {png.stat().st_size // 1024} KB")
