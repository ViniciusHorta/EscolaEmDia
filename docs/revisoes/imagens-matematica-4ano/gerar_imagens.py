"""Gera as imagens de prioridade alta (Matemática 4.º ano) como SVG 1024x1024."""
import os
import sys

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

W = H = 1024
FONT = "'Helvetica Neue', Helvetica, Arial, sans-serif"
INK = "#1F2937"
MUTED = "#6B7280"
GRID = "#E5E7EB"
BLUE = "#3B82F6"
ORANGE = "#F59E0B"
GREEN = "#22C55E"
SQ = 42   # lado do quadradinho dos pictogramas
GAP = 6


def esc(s):
    return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def text(x, y, s, size=32, anchor="start", weight="normal", fill=INK):
    return (f'<text x="{x}" y="{y}" font-family="{FONT}" font-size="{size}" '
            f'font-weight="{weight}" fill="{fill}" text-anchor="{anchor}" '
            f'dominant-baseline="middle">{esc(s)}</text>')


def rect(x, y, w, h, fill, rx=0, stroke=None, sw=0):
    st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}"{st}/>'


def line(x1, y1, x2, y2, stroke=INK, sw=3):
    return f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round"/>'


def save(name, body):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
           f'<rect width="{W}" height="{H}" fill="#FFFFFF"/>' + "".join(body) + "</svg>")
    with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
        f.write(svg)


def title(lines, y=70, size=40):
    out = []
    for i, s in enumerate(lines):
        out.append(text(W / 2, y + i * (size + 14), s, size, "middle", "bold"))
    return out


def squares(x, y, n, color):
    return [rect(x + i * (SQ + GAP), y, SQ, SQ, color, 6) for i in range(n)]


def legend_unit(x, y, color, label):
    return [rect(x, y - SQ / 2, SQ, SQ, color, 6), text(x + SQ + 14, y, label, 28)]


# ---------- gráficos de barras verticais ----------

def vbar(name, title_lines, bars, ymin, ymax, step, note=None, color=BLUE, axis_label=None):
    body = title(title_lines)
    left, right, top, bottom = 200, 940, 230, 830
    if note:
        body.append(text(W / 2, top - 55, note, 28, "middle", fill=MUTED))
    ph = bottom - top
    v = ymin
    while v <= ymax:
        y = bottom - (v - ymin) / (ymax - ymin) * ph
        body.append(line(left, y, right, y, GRID, 2))
        body.append(text(left - 16, y, f"{v:,}".replace(",", " "), 28, "end", fill=MUTED))
        v += step
    if axis_label:
        body.append(f'<text x="70" y="{(top + bottom) / 2}" font-family="{FONT}" font-size="26" fill="{MUTED}" '
                    f'text-anchor="middle" transform="rotate(-90 70 {(top + bottom) / 2})">{esc(axis_label)}</text>')
    n = len(bars)
    slot = (right - left) / n
    bw = min(170, slot * 0.55)
    for i, (label, value) in enumerate(bars):
        cx = left + slot * (i + 0.5)
        h = (value - ymin) / (ymax - ymin) * ph
        body.append(rect(cx - bw / 2, bottom - h, bw, h, color, 6))
        body.append(text(cx, bottom - h - 30, f"{value:,}".replace(",", " "), 32, "middle", "bold"))
        body.append(text(cx, bottom + 50, label, 34, "middle"))
    body.append(line(left, top - 20, left, bottom))
    body.append(line(left, bottom, right, bottom))
    save(name, body)


# ---------- pictogramas horizontais (uma série) ----------

def hpicto(name, title_lines, rows, unit_label, color=BLUE, show_values=True, label_w=250):
    body = title(title_lines)
    n = len(rows)
    row_h = 92
    total = n * row_h
    y0 = max(220, (H - total) / 2 + 20)
    x0 = 70 + label_w
    for i, (label, count, value) in enumerate(rows):
        y = y0 + i * row_h
        body.append(text(x0 - 24, y + SQ / 2, label, 34, "end"))
        body += squares(x0, y, count, color)
        if show_values and value is not None:
            body.append(text(x0 + count * (SQ + GAP) + 16, y + SQ / 2, value, 32, weight="bold"))
    ly = y0 + n * row_h + 50
    body += legend_unit(W / 2 - 150, ly, color, unit_label)
    save(name, body)


# ---------- pictogramas horizontais agrupados (duas séries) ----------

def grouped(name, title_lines, series_names, cats, unit_label, label_w=270):
    body = title(title_lines)
    row_h = SQ + 10
    group_gap = 40
    n = len(cats)
    total = n * (2 * row_h) + (n - 1) * group_gap
    y0 = (280 if len(title_lines) > 1 else 250) + (620 - total) / 2
    x0 = 50 + label_w
    for i, (label, a, b) in enumerate(cats):
        y = y0 + i * (2 * row_h + group_gap)
        body.append(text(x0 - 24, y + row_h - 5, label, 34, "end"))
        body += squares(x0, y, a, BLUE)
        body += squares(x0, y + row_h, b, ORANGE)
    # legenda
    ly = 175 if len(title_lines) == 1 else 205
    body += legend_unit(170, ly, BLUE, series_names[0])
    body += legend_unit(560, ly, ORANGE, series_names[1])
    fy = y0 + total + 70
    body.append(rect(W / 2 - 150, fy - SQ / 2, SQ, SQ, "#FFFFFF", 6, MUTED, 3))
    body.append(text(W / 2 - 150 + SQ + 14, fy, unit_label, 28))
    save(name, body)


# ---------- caule-e-folhas duplo ----------

def stem_leaf(name, title_lines, left_name, right_name, rows, key_lines):
    body = title(title_lines)
    pitch = 34
    lw, sw_, rw = 410, 140, 410
    x_l = (W - (lw + sw_ + rw)) / 2
    x_s = x_l + lw
    x_r = x_s + sw_
    row_h = 74
    n = len(rows)
    content = 40 + row_h * n + 80 + 46 * len(key_lines)
    y0 = max(230, (H - content) / 2 + 40)
    # cabeçalho
    body.append(text(x_s - 30, y0, left_name, 32, "end", "bold", BLUE))
    body.append(text(x_s + sw_ / 2, y0, "Caule", 32, "middle", "bold"))
    body.append(text(x_r + 30, y0, right_name, 32, "start", "bold", ORANGE))
    top = y0 + 40
    body.append(line(x_l, top, x_r + rw, top, MUTED, 2))
    for i, (lefts, stem, rights) in enumerate(rows):
        cy = top + row_h * (i + 0.5)
        lv = lefts.split()
        for j, d in enumerate(reversed(lv)):
            body.append(text(x_s - 34 - j * pitch, cy, d, 36, "middle"))
        body.append(text(x_s + sw_ / 2, cy, stem, 36, "middle", "bold"))
        for j, d in enumerate(rights.split()):
            body.append(text(x_r + 34 + j * pitch, cy, d, 36, "middle"))
    bottom = top + row_h * n
    body.append(line(x_s, top, x_s, bottom, INK, 3))
    body.append(line(x_r, top, x_r, bottom, INK, 3))
    for k, s in enumerate(key_lines):
        body.append(text(W / 2, bottom + 80 + k * 46, s, 30, "middle", fill=MUTED))
    save(name, body)


# =================== imagens ===================

# 1–4 Análise crítica de gráficos dos media
vbar("01-analise-graficos-media-01", ["«Venda de gelados explode em julho!» 🍦"],
     [("Junho", 920), ("Julho", 1000)], 900, 1000, 20, note="Gráfico do jornal",
     axis_label="Gelados vendidos")

vbar("02-analise-graficos-media-02", ["«Os cães são o animal", "preferido dos portugueses!»"],
     [("Cães 🐶", 8), ("Gatos 🐱", 7), ("Peixes 🐟", 5)], 0, 10, 2,
     axis_label="Votos")
# nota da amostra (acrescentada por baixo do eixo)
with open(os.path.join(OUT, "02-analise-graficos-media-02.svg"), encoding="utf-8") as f:
    s = f.read()
s = s.replace("</svg>", text(W / 2, 960, "Inquérito a 20 pessoas da mesma rua", 30, "middle", fill=MUTED) + "</svg>")
# afastar as barras do título de 2 linhas: o título ocupa até ~150, o gráfico começa em 210 — ok
with open(os.path.join(OUT, "02-analise-graficos-media-02.svg"), "w", encoding="utf-8") as f:
    f.write(s)

hpicto("03-analise-graficos-media-03", ["«Museu bate recorde em 2024!» 🏛️", "Visitantes do museu"],
       [("2021", 4, "4 000"), ("2022", 6, "6 000"), ("2023", 9, "9 000"), ("2024", 7, "7 000")],
       "= 1 000 visitantes", label_w=150)

# 4: dois pictogramas com escalas diferentes
body = title(["Livros lidos numa semana 📚"])
x0 = 300
body.append(text(W / 2, 220, "Gráfico A", 34, "middle", "bold"))
body.append(text(x0 - 24, 300 + SQ / 2, "Turma A", 34, "end"))
body += squares(x0, 300, 6, BLUE)
body += legend_unit(x0, 400, BLUE, "= 1 livro")
body.append(line(80, 490, W - 80, 490, GRID, 3))
body.append(text(W / 2, 570, "Gráfico B", 34, "middle", "bold"))
body.append(text(x0 - 24, 650 + SQ / 2, "Turma B", 34, "end"))
body += squares(x0, 650, 5, ORANGE)
body += legend_unit(x0, 750, ORANGE, "= 2 livros")
save("04-analise-graficos-media-04", body)

# 5–8 Gráficos de barras justapostas
grouped("05-barras-justapostas-01", ["Fruta preferida do 4.º A 🍎"], ["Rapazes", "Raparigas"],
        [("Maçã", 5, 3), ("Banana", 2, 4), ("Laranja", 4, 4), ("Morango", 3, 6)], "= 1 aluno")
grouped("06-barras-justapostas-02", ["Livros lidos por turma 📚"], ["4.º A", "4.º B"],
        [("Janeiro", 7, 5), ("Fevereiro", 4, 6), ("Março", 8, 8), ("Abril", 6, 9)], "= 1 livro")
grouped("07-barras-justapostas-03", ["Como vêm os alunos do 4.º D", "para a escola?"], ["2025", "2026"],
        [("A pé 🚶", 6, 9), ("Carro 🚗", 12, 8), ("Autocarro 🚌", 5, 4), ("Bicicleta 🚲", 2, 4)],
        "= 1 aluno", label_w=250)
grouped("08-barras-justapostas-04", ["Garrafas recolhidas para reciclar ♻️"], ["4.º A", "4.º B"],
        [("Semana 1", 6, 4), ("Semana 2", 8, 9), ("Semana 3", 5, 7), ("Semana 4", 10, 8)], "= 2 garrafas")

# 9–11 Interpretação de dados e conclusões
hpicto("09-interpretacao-dados-01", ["Fruta preferida no 4.º B"],
       [("Maçã 🍎", 6, "6"), ("Banana 🍌", 4, "4"), ("Laranja 🍊", 8, "8"), ("Pera 🍐", 2, "2")],
       "= 1 aluno")
hpicto("10-interpretacao-dados-02", ["Minutos de leitura do Tomás 📖"],
       [("Seg", 3, "15"), ("Ter", 5, "25"), ("Qua", 3, "15"), ("Qui", 6, "30"), ("Sex", 2, "10")],
       "= 5 minutos", label_w=150)
hpicto("11-interpretacao-dados-04", ["Garrafas recolhidas para reciclar ♻️"],
       [("Jan", 4, "40"), ("Fev", 6, "60"), ("Mar", 5, "50"), ("Abr", 8, "80"), ("Mai", 9, "90")],
       "= 10 garrafas", color=GREEN, label_w=150)

# 12–15 Caule-e-folhas duplos
stem_leaf("12-caule-folhas-01", ["Pontos num jogo de cestos 🏀"], "Equipa Azul", "Equipa Verde",
          [("8 5 2", "1", "0 4"), ("3 3 1", "2", "2 5 7"), ("4 0", "3", "1 3 6")],
          ["Lê-se: 3 | 2 | 2 → 23 na Equipa Azul", "e 22 na Equipa Verde."])
stem_leaf("13-caule-folhas-02", ["Pontos num jogo de tabuada (0 a 50) ✖️"], "4.º A", "4.º B",
          [("8", "1", ""), ("7 5 3", "2", "1 6 9"), ("8 4 1 1", "3", "3 6 6 6"),
           ("7 5 2", "4", "0 1 4 8"), ("", "5", "0")],
          ["Lê-se: 2 | 4 | 1 → 42 no 4.º A e 41 no 4.º B."])
stem_leaf("14-caule-folhas-03", ["Alturas dos alunos do 4.º C, em cm 📏"], "Rapazes", "Raparigas",
          [("8 4", "12", "2 6 7"), ("9 5 5 3 1", "13", "0 2 6 8 8"), ("7 5 2", "14", "1"), ("", "15", "0")],
          ["Lê-se: 8 | 12 | 2 → 128 cm (rapaz)", "e 122 cm (rapariga)."])
stem_leaf("15-caule-folhas-04", ["Temperaturas máximas em 12 dias", "de maio, em °C 🌡️"], "Faro", "Bragança",
          [("", "0", "8 9"), ("9", "1", "1 2 2 4 5 5 5 7 9"), ("8 7 6 5 4 4 4 3 2 2 1", "2", "1")],
          ["Lê-se: 9 | 1 | 1 → 19 °C em Faro e 11 °C em Bragança.", "No caule 0, a folha 8 lê-se 8 °C."])

# 16 Mesas e cadeiras
TABLE = "#A16207"
CHAIR = "#2563EB"


def chair(cx, cy, r=20):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{CHAIR}"/>'


body = title(["Mesas juntas em fila"])
T = 110  # lado da mesa
for k, n in enumerate([1, 2, 3]):
    y = 230 + k * 250
    body.append(text(70, y + T / 2, f"Figura {n}", 34, "start", "bold"))
    x = 330
    for m in range(n):
        tx = x + m * T
        body.append(rect(tx, y, T, T, TABLE, 4, "#FFFFFF", 3))
        body.append(chair(tx + T / 2, y - 34))
        body.append(chair(tx + T / 2, y + T + 34))
    body.append(chair(x - 34, y + T / 2))
    body.append(chair(x + n * T + 34, y + T / 2))
body.append(rect(260, 950 - 22, 44, 44, TABLE, 4))
body.append(text(318, 950, "= mesa", 28))
body.append(chair(560, 950, 20))
body.append(text(594, 950, "= cadeira", 28))
save("16-sequencias-pictoricas-03", body)

# 17 Mapa do bairro
body = []
body.append(rect(0, 0, W, H, "#ECFDF5"))
ROAD = 70
yb, yv, xa = 300, 700, 560
# quarteirões: casas e árvores


def house(x, y, c):
    return (rect(x, y, 70, 55, c, 4) +
            f'<polygon points="{x - 8},{y} {x + 35},{y - 38} {x + 78},{y}" fill="#B91C1C"/>' +
            rect(x + 27, y + 25, 16, 30, "#78350F", 2))


def tree(x, y):
    return rect(x - 6, y, 12, 30, "#78350F") + f'<circle cx="{x}" cy="{y - 6}" r="30" fill="#16A34A"/>'


for (x, y, c) in [(110, 130, "#FDE68A"), (300, 150, "#BFDBFE"), (700, 120, "#FBCFE8"),
                  (130, 500, "#DDD6FE"), (760, 480, "#FED7AA"), (220, 860, "#BBF7D0"), (760, 870, "#FDE68A")]:
    body.append(house(x, y, c))
for (x, y) in [(460, 160), (880, 160), (320, 520), (420, 470), (900, 540), (100, 880), (420, 900), (660, 900)]:
    body.append(tree(x, y))
# ruas
body.append(rect(0, yb - ROAD / 2, W, ROAD, "#3B82F6"))
body.append(rect(0, yv - ROAD / 2, W, ROAD, "#22C55E"))
body.append(rect(xa - ROAD / 2, 0, ROAD, H, "#FACC15"))
for y in (yb, yv):
    for x in range(20, W, 80):
        if x + 40 < xa - ROAD / 2 - 10 or x > xa + ROAD / 2 + 10:
            body.append(rect(x, y - 3, 40, 6, "#FFFFFF", 3))
for y in range(20, H, 80):
    if not any(yy - ROAD / 2 - 20 < y < yy + ROAD / 2 for yy in (yb, yv)):
        body.append(rect(xa - 3, y, 6, 40, "#FFFFFF", 3))
save("17-retas-paralelas-perpendiculares-03", body)

print("ok")
