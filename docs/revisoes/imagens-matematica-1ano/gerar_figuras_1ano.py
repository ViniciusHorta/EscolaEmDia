# Uso: python3 gerar_figuras_1ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estante, mapa do recreio, figuras no papel quadriculado e figura em quadradinhos do 1.º ano.
# Emojis: PNG do Noto Emoji (Apache 2.0), ver gerar_graficos_1ano.py.
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import Rectangle, FancyBboxPatch
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED = '#1E2233', '#5A6072'
BLUE = '#1E88E5'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=3)
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

# ---------- estante com 3 prateleiras ----------
fig, ax = canvas(); WOOD, DARK = '#C8955B', '#8A5A2B'
x0, x1, y0, h = 12, 88, 10, 26
ax.add_patch(Rectangle((x0 - 3, y0 - 3), x1 - x0 + 6, 3 * h + 6, fc=WOOD, ec=DARK, lw=3))
for i, row in enumerate([['🧸', '⚽', '🚗'], ['📕', '🎨', '🧩'], ['🥁', '🪀', '🎲']]):
    y = y0 + i * h
    ax.add_patch(Rectangle((x0, y), x1 - x0, h - 3, fc='#FFF4E2', ec=DARK, lw=2))
    for j, e in enumerate(row): E(ax, e, x0 + (x1 - x0) * (j + .5) / 3, y + (h - 3) / 2 + 1, 15)
ax.add_patch(Rectangle((x0 - 3, y0 + 3 * h), 6, 6, fc=DARK)); ax.add_patch(Rectangle((x1 - 3, y0 + 3 * h), 6, 6, fc=DARK))
save(fig, 'posicao-03')

# ---------- mapa do recreio (3 linhas × 4 colunas) ----------
fig, ax = canvas(); u = 21; gx, gy = 50 - 2 * u, 50 - 1.5 * u
grid = [['🌳', '', '', '🏠'], ['', '🐶', '', ''], ['🧒', '', '', '⚽']]
for i, row in enumerate(grid):
    for j, e in enumerate(row):
        ax.add_patch(Rectangle((gx + j * u, gy + i * u), u, u, fc='#E6F4D7', ec='#5B7F3A', lw=3))
        if e: E(ax, e, gx + (j + .5) * u, gy + (i + .5) * u, u * .72)
T(ax, 50, gy - 8, 'Mapa do recreio', 30, 'bold')
save(fig, 'posicao-04')

# ---------- figuras no papel quadriculado ----------
fig, ax = canvas(); u = 5; ox, oy = 5, 12; cols, rows = 18, 15
for i in range(cols + 1): ax.plot([ox + i * u] * 2, [oy, oy + rows * u], color='#C9D6EA', lw=1.2)
for j in range(rows + 1): ax.plot([ox, ox + cols * u], [oy + j * u] * 2, color='#C9D6EA', lw=1.2)
# todas da mesma cor: a q7 tem «tem outra cor» como opção errada
FIG = {'A': ((1, 2), 2, 2, BLUE), 'B': ((6, 1), 3, 3, BLUE), 'C': ((13, 2), 2, 2, BLUE),
       'D': ((2, 9), 4, 2, BLUE), 'E': ((11, 8), 2, 4, BLUE)}   # (col, linha), largura, altura
for k, ((c, r), w, hh, col) in FIG.items():
    for a in range(w):
        for b in range(hh): ax.add_patch(Rectangle((ox + (c + a) * u, oy + (r + b) * u), u, u, fc=col, ec='white', lw=2, alpha=.9))
    ax.add_patch(Rectangle((ox + c * u, oy + r * u), w * u, hh * u, fc='none', ec='#263238', lw=3))
    T(ax, ox + (c + w / 2) * u, oy + r * u - 3.5, k, 30, 'bold')
save(fig, 'congruentes-03')

# ---------- figura do Leo: 2 filas de 3 ----------
fig, ax = canvas(); u = 18
for i in range(2):
    for j in range(3): ax.add_patch(Rectangle((50 - 1.5 * u + j * u, 50 - u + i * u), u, u, fc=BLUE, ec='#37474F', lw=3))
save(fig, 'composicao-04')
