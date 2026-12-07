# Uso: python3 gerar_figuras.py <pasta_saida>   (precisa de matplotlib)
# Figuras em quadradinhos (Figuras equivalentes, Reflexão, Rotação) a partir das grelhas em emoji.
import json, os, sys, re
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from grids import parse, grid
OUT = sys.argv[1]
ITEMS = json.load(open(os.path.join(HERE, 'grelhas.json')))
FILL = {'K': '#26408B', 'W': '#FFFFFF'}
EDGE = '#8A8F9C'; AXIS = '#E0312B'

def split_axis(g):
    """Grelha com eixo 🟥: devolve ('v', esq, dir) ou ('h', cima, baixo) ou None."""
    if not any('R' in r for r in g): return None
    full = [i for i, r in enumerate(g) if set(r) == {'R'}]
    if full: i = full[0]; return ('h', g[:i], g[i + 1:])
    j = g[0].index('R'); return ('v', [r[:j] for r in g], [r[j + 1:] for r in g])

GAP_AX = 0.18  # distância de cada figura ao eixo (igual dos dois lados)
def size(g):
    a = split_axis(g)
    if not a: return len(g[0]), len(g)
    if a[0] == 'v': return len(a[1][0]) + len(a[2][0]) + 2 * GAP_AX, len(g)
    return len(g[0]), len(a[1]) + len(a[2]) + 2 * GAP_AX

def cells(ax, g, x0, y0):
    for i, r in enumerate(g):
        for j, c in enumerate(r):
            ax.add_patch(plt.Rectangle((x0 + j, y0 + i), 1, 1, facecolor=FILL[c], edgecolor=EDGE, lw=2.5))

def draw_grid(ax, g, x0, y0):
    a = split_axis(g)
    if not a: cells(ax, g, x0, y0); return
    if a[0] == 'v':
        L, Rr = a[1], a[2]; cells(ax, L, x0, y0); xa = x0 + len(L[0]) + GAP_AX
        cells(ax, Rr, xa + GAP_AX, y0); ax.plot([xa, xa], [y0 - 0.5, y0 + len(g) + 0.5], color=AXIS, lw=9, solid_capstyle='round')
    else:
        T, B = a[1], a[2]; cells(ax, T, x0, y0); ya = y0 + len(T) + GAP_AX
        cells(ax, B, x0, ya + GAP_AX); ax.plot([x0 - 0.5, x0 + len(g[0]) + 0.5], [ya, ya], color=AXIS, lw=9, solid_capstyle='round')

def layout(main, opts, vertical):
    GAP, LET = 1.3, 1.1
    mw, mh = size(main) if main else (0, 0)
    sz = {k: size(g) for k, g in opts.items()}
    if not opts: return max(mw, 0), mh
    if vertical:
        ow = LET + max(w for w, h in sz.values()); oh = sum(h for w, h in sz.values()) + 0.9 * (len(sz) - 1)
    else:
        ow = sum(w for w, h in sz.values()) + GAP * (len(sz) - 1); oh = LET + max(h for w, h in sz.values())
    return max(ow, mw), mh + (1.4 if main else 0) + oh

def render(main, opts, path):
    GAP, LET = 1.3, 1.1
    cand = [False] + ([True] if len(opts) >= 2 else [])
    vertical = min(cand, key=lambda v: max(layout(main, opts, v)))
    W, H = layout(main, opts, vertical)
    side = max(W, H, 6) + 1.4   # mínimo 6: figuras pequenas não ficam gigantes
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(W / 2 - side / 2, W / 2 + side / 2); ax.set_ylim(H / 2 + side / 2, H / 2 - side / 2)
    ax.set_aspect('equal'); ax.axis('off')
    fs = max(28, min(56, 520 / side))
    y = 0
    if main:
        mw, mh = size(main); draw_grid(ax, main, (W - mw) / 2, y); y += mh + (1.4 if opts else 0)
        if opts: ax.plot([W * 0.05, W * 0.95], [y - 0.7, y - 0.7], color='#D5D8E0', lw=2)
    if vertical:
        bw = LET + max(size(g)[0] for g in opts.values()); x0 = (W - bw) / 2
        for k, g in opts.items():
            w, h = size(g)
            ax.text(x0 + LET * 0.4, y + h / 2, k, ha='center', va='center', fontsize=fs, fontweight='bold', color='#222')
            draw_grid(ax, g, x0 + LET, y); y += h + 0.9
    else:
        ow = sum(size(g)[0] for g in opts.values()) + GAP * (len(opts) - 1); x = (W - ow) / 2
        for k, g in opts.items():
            w, h = size(g)
            ax.text(x + w / 2, y + LET * 0.45, k, ha='center', va='center', fontsize=fs, fontweight='bold', color='#222')
            draw_grid(ax, g, x, y + LET); x += w + GAP
    fig.savefig(path, dpi=100, facecolor='white'); plt.close(fig)

slug = lambda t: ('equivalentes' if t.startswith('Figuras') else 'reflexao' if t.startswith('Reflex') else 'rotacao') + '-' + t[-2:]
for it in ITEMS:
    t = it['ficha']
    if not re.match(r'(Figuras equiv|Reflexão|Rotação)', t): continue
    _, m, lab = parse(it['enunciado_original'])
    name = f"{slug(t)}-{it['pergunta']}.png"
    render(grid(m) if m else None, {k: grid(v) for k, v in lab.items()}, f'{OUT}/{name}'); print(name)
