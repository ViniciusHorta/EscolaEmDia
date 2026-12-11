# Uso: python3 gerar_area.py <pasta_saida>   (precisa de numpy, scipy e matplotlib)
# Gera as figuras de «Área por enquadramento» a partir das grelhas em emoji das perguntas.
# Campo suave: ⬛=1, 🟧=valor ajustável, ⬜=0, desfocado; o contorno é a curva de nível 0,5.
# Depois verifica célula a célula: ⬛ toda dentro, 🟧 em parte, ⬜ nada dentro.
import json, os, sys
import numpy as np
from scipy.ndimage import gaussian_filter
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from grids import parse, grid
OUT = sys.argv[1]
ITEMS = json.load(open(os.path.join(HERE, 'grelhas.json')))
R = 60  # amostras por célula
COL = {'K': '#4A4A4F', 'O': '#F59B42', 'W': '#FFFFFF'}

def field(g, ov, sigma):
    h, w = len(g), len(g[0]); P = 2
    a = np.zeros(((h + 2 * P) * R, (w + 2 * P) * R))
    for i, row in enumerate(g):
        for j, c in enumerate(row):
            v = 1.0 if c == 'K' else ov.get((i, j), 0.6) if c == 'O' else 0.0
            a[(i + P) * R:(i + P + 1) * R, (j + P) * R:(j + P + 1) * R] = v
    return gaussian_filter(a, sigma * R), P

def check(g, f, P):
    bad = []
    for i, row in enumerate(g):
        for j, c in enumerate(row):
            cell = f[(i + P) * R:(i + P + 1) * R, (j + P) * R:(j + P + 1) * R] > 0.5
            ok = cell.mean() > 0.995 if c == 'K' else cell.mean() < 0.005 if c == 'W' else (cell.mean() > 0.12 and cell.mean() < 0.88)
            if not ok: bad.append((i, j, c, round(float(cell.mean()), 2)))
    return bad

def solve(g):
    ov = {}
    for sigma in (0.30, 0.25, 0.35, 0.22):
        ov = {}
        for _ in range(40):
            f, P = field(g, ov, sigma); bad = check(g, f, P)
            if not bad: return f, P, sigma
            fixed = False
            for i, j, c, m in bad:
                if c == 'O':
                    cur = ov.get((i, j), 0.6)
                    ov[(i, j)] = min(1.6, cur + 0.08) if m <= 0.12 else max(0.0, cur - 0.08); fixed = True
                elif c in 'KW':
                    for di in (-1,0,1):
                        for dj in (-1,0,1):
                            a,b=i+di,j+dj
                            if 0<=a<len(g) and 0<=b<len(g[0]) and g[a][b]=='O':
                                cur=ov.get((a,b),0.6); ov[(a,b)]=cur+0.04 if c=='K' else cur-0.04; fixed=True
            if not fixed: break
    raise SystemExit(f'sem solução: {bad}')

def draw(g, path):
    f, P, sigma = solve(g)
    h, w = len(g), len(g[0])
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    side = max(w, h) + 1.2
    ax.set_xlim(w / 2 - side / 2, w / 2 + side / 2); ax.set_ylim(h / 2 + side / 2, h / 2 - side / 2)
    ax.set_aspect('equal'); ax.axis('off'); fig.patch.set_facecolor('white')
    for i, row in enumerate(g):
        for j, c in enumerate(row):
            ax.add_patch(plt.Rectangle((j, i), 1, 1, facecolor=COL[c], edgecolor='#555', lw=3))
    ys = (np.arange(f.shape[0]) + 0.5) / R - P; xs = (np.arange(f.shape[1]) + 0.5) / R - P
    ax.contour(xs, ys, f, levels=[0.5], colors=['#1F3A93'], linewidths=7)
    fig.savefig(path, dpi=100, facecolor='white'); plt.close(fig)
    return sigma

for it in ITEMS:
    t = it['ficha']
    if not t.startswith('Área por enquadramento'): continue
    _, m, _ = parse(it['enunciado_original'])
    g = grid(m); name = f"area-{t[-2:]}-{it['pergunta']}.png"
    s = draw(g, f'{OUT}/{name}')
    print(name, f'{len(g)}x{len(g[0])}', 'K=', sum(r.count("K") for r in g), 'O=', sum(r.count("O") for r in g), 'sigma', s, 'verificada ✓')
