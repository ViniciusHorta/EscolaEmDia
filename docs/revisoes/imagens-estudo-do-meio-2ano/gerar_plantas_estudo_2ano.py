# Uso: python3 gerar_plantas_estudo_2ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 2.º ano: plantas simplificadas (bairro, aldeia, escola) e o quarto da Clara.
# Emojis: PNG do Noto Emoji (Apache 2.0).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch, Rectangle, FancyArrowPatch
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED, ROAD, ROUTE = '#1E2233', '#5A6072', '#CFD4DE', '#E53935'

def canvas(title):
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off')
    ax.add_patch(FancyBboxPatch((3, 3), 94, 94, boxstyle='round,pad=0,rounding_size=3', fc='#EAF4DF', ec='#B9CFA0', lw=2.5))
    T(ax, 50, 9, title, 30, 'bold'); return fig, ax
def T(ax, x, y, s, size=22, w='normal', c=INK, ha='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center', linespacing=1.2, zorder=6)
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=5)
def road(ax, x0, y0, x1, y1): ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc=ROAD, ec='none', zorder=1))
def place(ax, e, x, y, label, s=12, below=True):
    ax.add_patch(FancyBboxPatch((x - 8.5, y - 8.5), 17, 17, boxstyle='round,pad=0,rounding_size=2', fc='white', ec='#9FB38A', lw=2, zorder=4))
    E(ax, e, x, y - 1, s); T(ax, x, y + 10.5 if below else y - 10.5, label, 20, 'bold')
def route(ax, pts):
    for a, b in zip(pts, pts[1:-1] + [None]):
        pass
    xs, ys = zip(*pts[:-1]); ax.plot(xs, ys, color=ROUTE, lw=6, ls=(0, (2, 1.4)), zorder=3, solid_capstyle='butt')
    ax.add_patch(FancyArrowPatch(pts[-2], pts[-1], arrowstyle='-|>', mutation_scale=38, color=ROUTE, lw=6, zorder=3, shrinkA=0, shrinkB=0))
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

# ---------- bairro da Ana ----------
fig, ax = canvas('Planta do bairro da Ana')
road(ax, 8, 52, 92, 64); road(ax, 78, 28, 90, 64)
T(ax, 50, 74, 'Rua das Flores', 20, 'bold', c=MUTED)
place(ax, '🏠', 16, 73, 'Casa da Ana')
place(ax, '🥖', 48, 40, 'Padaria', below=False)
place(ax, '🌳', 84, 73, 'Jardim')
place(ax, '🏫', 84, 25, 'Escola', below=False)
route(ax, [(16, 65), (16, 58), (84, 58), (84, 34)])
save(fig, 'itinerario-01')

# ---------- aldeia de Vale Verde ----------
fig, ax = canvas('Planta da aldeia de Vale Verde')
road(ax, 6, 38, 68, 50); road(ax, 56, 38, 68, 60)
ax.text(75, 56, 'Rua Larga', fontsize=17, fontweight='bold', color=MUTED, rotation=90, ha='center', va='center', zorder=2)
place(ax, '🏪', 14, 29, 'Mercearia', below=False)
place(ax, '⛪', 32, 29, 'Igreja', below=False)
place(ax, '⛲', 50, 29, 'Fonte', below=False)
place(ax, '🏥', 14, 59, 'Centro\nde saúde')
place(ax, '🏫', 62, 70, 'Escola')
route(ax, [(62, 61.5), (62, 44), (36, 44)])
ax.add_patch(FancyBboxPatch((6, 73), 46, 21, boxstyle='round,pad=0,rounding_size=2', fc='white', ec='#9FB38A', lw=2, zorder=4))
T(ax, 29, 76.5, 'Legenda', 18, 'bold', c=MUTED)
for i, (e, n) in enumerate([('🏫', 'escola'), ('⛲', 'fonte'), ('⛪', 'igreja'), ('🏪', 'mercearia'), ('🏥', 'centro de saúde')]):
    col, row = (i % 2), i // 2; x, y = 10 + col * 26.5, 81.5 + row * 5
    E(ax, e, x, y, 4.6); T(ax, x + 3.6, y, n, 15, ha='left')
save(fig, 'itinerario-02')

# ---------- escola do Diogo ----------
fig, ax = canvas('Planta da escola do Diogo')
ax.add_patch(FancyBboxPatch((10, 12), 80, 11, boxstyle='round,pad=0,rounding_size=2', fc='#FFF3E0', ec='#9FB38A', lw=2, zorder=2)); E(ax, '🍽️', 24, 17.5, 6.5); T(ax, 56, 17.5, 'Refeitório', 22, 'bold')
ax.add_patch(FancyBboxPatch((10, 26), 80, 13, boxstyle='round,pad=0,rounding_size=2', fc='#C8E6A0', ec='#9FB38A', lw=2, zorder=2)); E(ax, '⚽', 24, 32.5, 7); T(ax, 56, 32.5, 'Recreio', 22, 'bold')
road(ax, 44, 42, 56, 84); T(ax, 50, 63, '', 1)
ax.text(50, 64, 'Corredor', fontsize=18, fontweight='bold', color=MUTED, rotation=90, ha='center', va='center', zorder=2)
for (x0, y0, lab, e) in [(10, 44, 'Sala do\n1.º ano', ''), (10, 64, 'Sala do\n2.º ano', ''), (58, 44, 'Biblioteca', '📚'), (58, 64, 'Casas de\nbanho', '🚻')]:
    ax.add_patch(FancyBboxPatch((x0, y0), 32, 18, boxstyle='round,pad=0,rounding_size=2', fc='white', ec='#9FB38A', lw=2, zorder=2))
    if e: E(ax, e, x0 + 9, y0 + 9, 8); T(ax, x0 + 22, y0 + 9, lab, 19, 'bold')
    else: T(ax, x0 + 16, y0 + 9, lab, 21, 'bold')
E(ax, '🚪', 50, 41.5, 6); T(ax, 57, 41, 'Porta para o recreio', 16, 'bold', ha='left')
E(ax, '🚪', 50, 88.5, 8); T(ax, 57, 88.5, 'Entrada', 21, 'bold', ha='left')
save(fig, 'itinerario-03')

# ---------- quarto da Clara (visto de cima) ----------
fig, ax = canvas('O quarto da Clara')
ax.add_patch(Rectangle((12, 24), 76, 64, fc='#FFF8E7', ec='#7A6A53', lw=7, zorder=1))
ax.add_patch(Rectangle((58, 85), 14, 6, fc='#EAF4DF', ec='none', zorder=2))                  # abertura da porta
E(ax, '🚪', 65, 91, 8); T(ax, 80, 94.5, 'Porta', 18, 'bold', ha='left')
ax.add_patch(Rectangle((40, 21), 20, 6, fc='#BFE3F7', ec='none', zorder=2)); E(ax, '🪟', 50, 19, 7); T(ax, 62, 19, 'Janela', 18, 'bold', ha='left')
def mobile(x, y, w, h, label, col, size=19):
    ax.add_patch(Rectangle((x, y), w, h, fc=col, ec='#7A5A33', lw=3, zorder=3)); T(ax, x + w / 2, y + h / 2, label, size, 'bold')
mobile(40, 28, 20, 10, 'Secretária', '#E8C99B')
mobile(15, 52, 22, 24, 'Cama', '#F8BBD0'); E(ax, '🛏️', 26, 68, 7)
mobile(15, 40, 12, 9, 'Mesinha de\ncabeceira', '#E8C99B', 13)
mobile(31, 79, 26, 7, 'Armário', '#E8C99B')
ax.add_patch(Rectangle((46, 50), 28, 18, fc='#EF9A9A', ec='#C62828', lw=3, hatch='////', zorder=2)); ax.add_patch(Rectangle((50, 54), 20, 10, fc='#FFEBEE', ec='none', zorder=3)); T(ax, 60, 59, 'Tapete', 19, 'bold')
save(fig, 'quarto-clara')
