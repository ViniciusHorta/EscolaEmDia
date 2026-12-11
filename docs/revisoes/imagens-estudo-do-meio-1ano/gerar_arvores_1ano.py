# Uso: python3 gerar_arvores_1ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 1.º ano: árvores genealógicas da Rita e do Duarte (avós em cima, pais no meio, filhos em baixo).
# Emojis: PNG do Noto Emoji (Apache 2.0).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch
OUT, EMO = sys.argv[1], sys.argv[2]
INK, LINE = '#1E2233', '#6D4C41'

def canvas(title):
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off')
    ax.add_patch(FancyBboxPatch((3, 3), 94, 94, boxstyle='round,pad=0,rounding_size=3', fc='#EAF4DF', ec='#B9CFA0', lw=2.5))
    ax.text(50, 11, title, fontsize=30, fontweight='bold', color=INK, ha='center', va='center'); return fig, ax
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=5)
def card(ax, x, y, emojis, label, w=24, h=20):
    """cartão com centro (x, y); devolve (x, topo, base)."""
    ax.add_patch(FancyBboxPatch((x - w/2, y - h/2), w, h, boxstyle='round,pad=0,rounding_size=2.5', fc='white', ec='#9FB38A', lw=3, zorder=4))
    n = len(emojis); size = 10 if n == 1 else 9
    for i, e in enumerate(emojis): E(ax, e, x + (i - (n - 1) / 2) * (size + 1), y - 3, size)
    ax.text(x, y + 6.5, label, fontsize=21, fontweight='bold', color=INK, ha='center', va='center', zorder=6)
    return x, y - h/2, y + h/2
def ligar(ax, a, filhos):
    """a = (x, topo, base) do pai; filhos = lista de (x, topo, base): linha em cotovelo, atrás dos cartões."""
    ym = (a[2] + min(f[1] for f in filhos)) / 2
    ax.plot([a[0], a[0]], [a[2], ym], color=LINE, lw=5, zorder=2)
    xs = [f[0] for f in filhos] + [a[0]]; ax.plot([min(xs), max(xs)], [ym, ym], color=LINE, lw=5, zorder=2)
    for f in filhos: ax.plot([f[0], f[0]], [ym, f[1]], color=LINE, lw=5, zorder=2)
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

# ---------- árvore da Rita ----------
fig, ax = canvas('A árvore da família da Rita')
avos = card(ax, 50, 28, ['👴', '👵'], 'os avós', w=30)
pais = card(ax, 50, 56, ['👨', '👩'], 'os pais', w=30)
rita = card(ax, 30, 84, ['👧'], 'a Rita'); rui = card(ax, 70, 84, ['👦'], 'o Rui')
ligar(ax, avos, [pais]); ligar(ax, pais, [rita, rui])
save(fig, 'arvore-rita')

# ---------- árvore do Duarte ----------
fig, ax = canvas('A árvore da família do Duarte')
ze = card(ax, 28, 28, ['👴'], 'o avô Zé', w=28); ana = card(ax, 72, 28, ['👵'], 'a avó Ana', w=28)
ax.plot([ze[0], ana[0]], [28, 28], color=LINE, lw=5, zorder=2)
marta = card(ax, 50, 56, ['👩'], 'a mãe Marta', w=30)
ax.plot([50, 50], [28, marta[1]], color=LINE, lw=5, zorder=2)
duarte = card(ax, 50, 84, ['👦'], 'o Duarte', w=30)
ligar(ax, marta, [duarte])
save(fig, 'arvore-duarte')
