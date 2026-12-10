# Uso: python3 gerar_linhas_tempo_3ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 3.º ano: linha do tempo a.C./d.C. e cartões das construções e das personalidades.
# Os cartões ficam na ordem do texto da ficha (não por data): as perguntas pedem para ordenar.
# Emojis: PNG do Noto Emoji (Apache 2.0).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch, Circle
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED, LINE = '#1E2233', '#5A6072', '#2B3A67'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center', linespacing=1.25)
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=3)
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)
def card(ax, x, y, w, h, fc='#F6F7FB', ec='#DADDE6'):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle='round,pad=0,rounding_size=2.5', fc=fc, ec=ec, lw=2))

# ---------- linha do tempo a.C. / d.C. ----------
fig, ax = canvas(); card(ax, 3, 28, 94, 44)
T(ax, 50, 36, 'Linha do tempo', 30, 'bold'); y0 = 56
ax.add_patch(FancyBboxPatch((7, y0 - 1.2), 43, 2.4, boxstyle='round,pad=0', fc='#FB8C00', ec='none'))
ax.add_patch(FancyBboxPatch((50, y0 - 1.2), 43, 2.4, boxstyle='round,pad=0', fc='#1E88E5', ec='none'))
ax.annotate('', xy=(95, y0), xytext=(85, y0), arrowprops=dict(arrowstyle='-|>', color='#1E88E5', lw=5, mutation_scale=30))
for x in [14, 22, 30, 38, 58, 66, 74, 82]: ax.plot([x, x], [y0 - 2.2, y0 + 2.2], color=LINE, lw=3)
ax.add_patch(Circle((50, y0), 2.2, fc='white', ec=LINE, lw=4, zorder=4)); ax.plot([50, 50], [y0 - 9, y0 - 3], color=LINE, lw=3)
T(ax, 50, y0 - 12, 'ano 1 d.C.', 26, 'bold')
T(ax, 28, y0 + 11, 'antes de Cristo\n(a.C.)', 24, 'bold', c='#E67A00'); T(ax, 72, y0 + 11, 'depois de Cristo\n(d.C.)', 24, 'bold', c='#1565C0')
save(fig, 'ac-dc-03')

# ---------- construções de Monte Verde (2 × 2, na ordem do texto) ----------
fig, ax = canvas(); T(ax, 50, 12, 'Construções antigas de Monte Verde', 30, 'bold')
items = [('🏰', 'Castelo', 'século XII'), ('⛪', 'Igreja', 'século XVI'), ('🌬️', 'Moinho de vento', 'século XIX'), ('🌉', 'Ponte romana', 'século I')]
cols = ['#E3F2FD', '#FCE4EC', '#E8F5E9', '#FFF3E0']
for i, (e, nome, sec) in enumerate(items):
    x, y = 6 + (i % 2) * 46, 22 + (i // 2) * 38
    card(ax, x, y, 42, 34, fc=cols[i], ec='#B0BEC5'); E(ax, e, x + 21, y + 11, 14)
    T(ax, x + 21, y + 22, nome, 26, 'bold'); T(ax, x + 21, y + 28.5, sec, 24, c=MUTED)
save(fig, 'vestigios-03')

# ---------- personalidades de Ribeira Clara (3 cartões, na ordem do texto) ----------
fig, ax = canvas(); T(ax, 50, 12, 'Personalidades de Ribeira Clara', 30, 'bold')
items = [('✍️', 'Tomás Neves', 'escritor', 'nasceu em 1870'), ('👩‍⚕️', 'Luísa Pires', 'enfermeira', 'nasceu em 1925'),
         ('⚙️', 'Carlos Mota', 'inventor de um moinho\nmais rápido', 'nasceu em 1810')]
cols = ['#E3F2FD', '#FCE4EC', '#E8F5E9']
for i, (e, nome, prof, ano) in enumerate(items):
    y = 22 + i * 25.5
    card(ax, 6, y, 88, 22, fc=cols[i], ec='#B0BEC5'); E(ax, e, 17, y + 11, 13)
    T(ax, 28, y + 4.5, nome, 27, 'bold', ha='left')
    T(ax, 28, y + (10 if '\n' not in prof else 11), prof, 21, ha='left')
    T(ax, 28, y + 18, ano, 22, 'bold', c=MUTED, ha='left')
save(fig, 'personalidades-04')
