# Uso: python3 gerar_linhas_tempo_2ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Estudo do Meio 2.º ano: linhas do tempo (Joana, Rafael e família do Kiko). Os acontecimentos ficam em ordem e igualmente espaçados
# (não está à escala: as perguntas pedem para calcular a diferença entre os anos).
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

def friso(name, title, events, colors):
    """events: [(ano, nome, emoji ou '')], em ordem; os rótulos alternam em cima e em baixo da seta."""
    fig, ax = canvas()
    ax.add_patch(FancyBboxPatch((3, 8), 94, 84, boxstyle='round,pad=0,rounding_size=3', fc='#F6F7FB', ec='#DADDE6', lw=2))
    T(ax, 50, 13.5, title, 30, 'bold')
    y0 = 52; n = len(events); xs = [16 + i * (67 / (n - 1)) for i in range(n)]
    ax.annotate('', xy=(96, y0), xytext=(4, y0), arrowprops=dict(arrowstyle='-|>', color=LINE, lw=5, mutation_scale=30))
    for i, ((ano, nome, emo), x) in enumerate(zip(events, xs)):
        d = -1 if i % 2 == 0 else 1; col = colors[i % len(colors)]       # -1 = em cima, 1 = em baixo
        ax.plot([x, x], [y0, y0 + d * 6], color=col, lw=3)
        ax.add_patch(Circle((x, y0), 1.7, fc=col, ec='white', lw=3, zorder=4))
        T(ax, x, y0 + d * 10, ano, 28, 'bold', c=col)
        T(ax, x, y0 + d * 19.5, nome, 20)
        if emo: E(ax, emo, x, y0 + d * 31, 7.5)
    fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

C = ['#1E88E5', '#E53935', '#43A047', '#FB8C00', '#8E44AD', '#00897B']
friso('linha-tempo-joana', 'Linha do tempo da Joana',
      [('0 anos', 'Nasceu', '👶'), ('1 ano', 'Começou\na andar', '🚶‍♀️'), ('3 anos', 'Entrou no jardim\nde infância', '🧸'),
       ('6 anos', 'Entrou\nno 1.º ano', '🏫'), ('7 anos', 'Aprendeu a andar\nde bicicleta', '🚲')], C)
friso('linha-tempo-rafael', 'Linha do tempo do Rafael',
      [('2018', 'Nasceu', '👶'), ('2019', 'Disse as primeiras\npalavras', '🗣️'), ('2021', 'Nasceu\na prima Eva', '🍼'),
       ('2024', 'Entrou\nno 1.º ano', '🏫'), ('2025', 'Entrou\nno 2.º ano', '📚')], C)
friso('linha-tempo-kiko', 'Factos da família do Kiko',
      [('2016', 'Os pais do Kiko\ncasaram', '💍'), ('2018', 'O Kiko\nnasceu', '👶'), ('2021', 'A família mudou-se\npara o Porto', '🚚'),
       ('2023', 'Nasceu\na irmã Lara', '🍼')], C)
