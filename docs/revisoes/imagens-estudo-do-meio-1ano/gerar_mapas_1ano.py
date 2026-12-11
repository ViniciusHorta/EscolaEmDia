# Uso: python3 gerar_mapas_1ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 1.º ano: mapa do bairro (grelha 3×3), mapa do parque e mapa da aldeia, com legenda.
# Emojis: PNG do Noto Emoji (Apache 2.0).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch, Rectangle, Circle, Ellipse
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED = '#1E2233', '#5A6072'

def canvas(title):
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off')
    T(ax, 50, 8, title, 30, 'bold'); return fig, ax
def T(ax, x, y, s, size=22, w='normal', c=INK, ha='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center', linespacing=1.2, zorder=8)
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=6)
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

def legenda(ax, y0, items, cols):
    """items: [(tipo, valor, rótulo)]; tipo = 'emoji', 'quadrado' ou 'circulo'. cols = posições x das colunas."""
    h = 8 + 8.5 * ((len(items) + len(cols) - 1) // len(cols))
    ax.add_patch(FancyBboxPatch((8, y0), 84, h, boxstyle='round,pad=0,rounding_size=2', fc='white', ec='#9FB38A', lw=2.5, zorder=4))
    T(ax, 14, y0 + 4.5, 'Legenda', 21, 'bold', c=MUTED, ha='left')
    for i, (k, v, lab) in enumerate(items):
        x, y = cols[i % len(cols)], y0 + 4.5 + 8.5 * (i // len(cols) + 1)
        if k == 'emoji': E(ax, v, x + 2.5, y, 5.6)
        elif k == 'quadrado': ax.add_patch(Rectangle((x, y - 2.8), 5.6, 5.6, fc=v, ec='#37474F', lw=1.5, zorder=6))
        else: ax.add_patch(Circle((x + 2.8, y), 2.8, fc=v, ec='#37474F', lw=1.5, zorder=6))
        T(ax, x + 7.5, y, lab, 19, ha='left')

# ---------- mapa do bairro: grelha 3 × 3 ----------
fig, ax = canvas('Mapa do bairro')
grid = [[('🌳', 'árvore'), ('🏪', 'loja'), ('🏫', 'escola')],
        [('🏠', 'casa'), ('🛣️', 'estrada'), ('⛪', 'igreja')],
        [('🏥', 'centro\nde saúde'), ('🅿️', 'parque'), ('🏊', 'piscina')]]
u = 26; gx, gy = 11, 16
for i, row in enumerate(grid):
    for j, (e, lab) in enumerate(row):
        ax.add_patch(Rectangle((gx + j * u, gy + i * u), u, u, fc='#D5DAE3' if e == '🛣️' else '#E6F4D7', ec='#5B7F3A', lw=3, zorder=2))
        E(ax, e, gx + (j + .5) * u, gy + i * u + 10, 12); T(ax, gx + (j + .5) * u, gy + i * u + 20.5, lab, 17, 'bold')
save(fig, 'mapa-bairro')

# ---------- mapa do parque ----------
fig, ax = canvas('Mapa do parque')
ax.add_patch(Rectangle((8, 14), 84, 54, fc='#9BD66F', ec='#4C7A2E', lw=4, zorder=1))
ax.add_patch(Ellipse((75, 35), 28, 22, fc='#4FC3F7', ec='#0277BD', lw=3, zorder=3))
ax.plot([22, 62, 62, 68], [58, 58, 43, 43], color='black', lw=26, solid_joinstyle='round', solid_capstyle='butt', zorder=2)
for x in (45, 51, 57): ax.add_patch(Circle((x, 49), 2.6, fc='#E53935', ec='#7F0000', lw=2, zorder=5))
ax.add_patch(FancyBboxPatch((15, 52), 12, 12, boxstyle='round,pad=0,rounding_size=1.5', fc='white', ec='#37474F', lw=2, zorder=5)); E(ax, '🚻', 21, 58, 8.5)
legenda(ax, 72, [('quadrado', '#4FC3F7', 'lago'), ('quadrado', '#9BD66F', 'relva'), ('circulo', '#E53935', 'baloiços'),
                 ('emoji', '🚻', 'casas de banho'), ('quadrado', 'black', 'caminho')], [14, 46, 72])
save(fig, 'mapa-parque')

# ---------- mapa da aldeia ----------
fig, ax = canvas('Mapa da aldeia')
ax.add_patch(Rectangle((8, 14), 84, 54, fc='#FFF1CC', ec='#B08A2E', lw=4, zorder=1))
ax.plot([47, 50, 57, 55], [14, 30, 46, 68], color='#4FC3F7', lw=46, solid_joinstyle='round', solid_capstyle='butt', zorder=2)
for x, y in [(15, 22), (24, 19), (32, 24), (18, 33), (27, 31), (35, 36), (16, 45), (26, 43), (14, 58), (24, 56), (34, 50)]: E(ax, '🌲', x, y, 8)
E(ax, '🌉', 54, 43, 12)
E(ax, '🚉', 78, 26, 11); E(ax, '⛪', 78, 52, 11)
legenda(ax, 72, [('emoji', '🌲', 'floresta'), ('quadrado', '#4FC3F7', 'rio'), ('emoji', '🌉', 'ponte'),
                 ('emoji', '⛪', 'igreja'), ('emoji', '🚉', 'estação de comboios')], [14, 46, 72])
save(fig, 'mapa-aldeia')
