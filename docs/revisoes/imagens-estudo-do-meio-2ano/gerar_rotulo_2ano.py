# Uso: python3 gerar_rotulo_2ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 2.º ano: rótulo do pacote de sumo de laranja.
# Emojis: PNG do Noto Emoji (Apache 2.0).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch, Rectangle, Circle
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED = '#1E2233', '#5A6072'

fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off')
def T(x, y, s, size=24, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center', linespacing=1.3)
def E(e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=5)

ax.add_patch(FancyBboxPatch((12, 6), 76, 88, boxstyle='round,pad=0,rounding_size=4', fc='#FFFBF2', ec='#E0A24A', lw=4))
ax.add_patch(FancyBboxPatch((12, 6), 76, 22, boxstyle='round,pad=0,rounding_size=4', fc='#FB8C00', ec='none'))
ax.add_patch(Rectangle((12, 20), 76, 8, fc='#FB8C00', ec='none'))
[ax.add_patch(Circle((x, 17), 7.5, fc='white', ec='none', zorder=4)) for x in (25, 75)]
E('🍊', 25, 17, 10); E('🧃', 75, 17, 10); T(50, 17, 'Sumo de\nlaranja', 30, 'bold', c='white', ha='center')
rows = [('Ingredientes', 'sumo de laranja.'), ('Quantidade', '1 L'), ('Consumir de preferência antes de', '03/02/2027')]
y = 36
for lab, val in rows:
    T(18, y, lab, 20, c=MUTED); T(18, y + 5.2, val, 30 if 'preferência' in lab else 26, 'bold'); y += 12.5
ax.plot([18, 82], [y - 3.5, y - 3.5], color='#E8D9BC', lw=2)
T(18, y + 4.5, 'Depois de aberto, guardar no\nfrigorífico e consumir em 3 dias.', 22)
E('♻️', 21.5, 87.5, 7); T(27, 87.5, 'Embalagem reciclável', 22, 'bold', c='#2E7D32')
fig.savefig(f'{OUT}/rotulo-sumo.png', dpi=100, facecolor='white'); plt.close(fig)
