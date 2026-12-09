# Uso: python3 gerar_tracinhos_1ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Tabelas de contagem com tracinhos do 1.º ano (o 5.º tracinho corta os 4 anteriores).
# Emojis: PNG do Noto Emoji (Apache 2.0), ver gerar_graficos_1ano.py.
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch, Rectangle
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED, PEN = '#1E2233', '#5A6072', '#2B3A67'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def E(ax, e, x, y, s):
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    ax.imshow(mpimg.imread(f'{EMO}/{n}'), extent=(x - s/2, x + s/2, y + s/2, y - s/2), interpolation='antialiased', zorder=3)
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

def tally(ax, x, y, n, h=8, dx=1.9, gap=3.6, lw=5):
    """n tracinhos a partir de (x, y=centro), em grupos de 5. Devolve a largura usada."""
    x0 = x
    while n > 0:
        k = min(5, n)
        for i in range(min(4, k)): ax.plot([x + i*dx, x + i*dx], [y - h/2, y + h/2], color=PEN, lw=lw, solid_capstyle='round')
        if k == 5: ax.plot([x - dx*.6, x + 3*dx + dx*.6], [y + h*.38, y - h*.38], color=PEN, lw=lw, solid_capstyle='round')
        x += (min(4, k) - 1)*dx + gap + (dx*.6 if k == 5 else 0); n -= k
    return x - x0

def tabela(name, title, rows):
    """rows: [(emoji, rótulo, n)]"""
    fig, ax = canvas(); T(ax, 50, 9, title[0], 30, 'bold', ha='center')
    if len(title) > 1: T(ax, 50, 15.5, title[1], 30, 'bold', ha='center')
    x0, cw, rh = 4, [40, 52], 14
    top = 23 if len(title) > 1 else 17
    y0 = top + (96 - top - (rh*.8 + rh*len(rows) + 10)) / 2   # tabela e legenda ao centro
    xs = [x0, x0 + cw[0]]
    for j, h in enumerate(['Resposta', 'Contagem']):
        ax.add_patch(Rectangle((xs[j], y0), cw[j], rh * .8, fc='#E8ECF6', ec='#37474F', lw=2.5))
        T(ax, xs[j] + cw[j]/2, y0 + rh*.4, h, 25, 'bold', ha='center')
    for i, (e, lab, n) in enumerate(rows):
        y = y0 + rh*.8 + rh*i
        for j in range(2): ax.add_patch(Rectangle((xs[j], y), cw[j], rh, fc='white', ec='#37474F', lw=2.5))
        E(ax, e, xs[0] + 5.5, y + rh/2, 7.5); T(ax, xs[0] + 11, y + rh/2, lab, 26)
        tally(ax, xs[1] + 4, y + rh/2, n, h=8.5, dx=2.0, gap=3.8, lw=5)
    yl = y0 + rh*.8 + rh*len(rows) + 7
    T(ax, 50, yl, 'cada tracinho vale 1', 25, c=MUTED, ha='center')
    save(fig, name)

def registos(name, rows):
    """rows: [(letra, n)]; um registo por linha, grande."""
    fig, ax = canvas()
    ax.add_patch(FancyBboxPatch((4, 6), 92, 88, boxstyle='round,pad=0,rounding_size=3', fc='#FFFDF5', ec='#E3DCC2', lw=2))
    k = 2.0; step = 84 / len(rows)
    for i, (lab, n) in enumerate(rows):
        y = 8 + step*(i + .5)
        T(ax, 12, y, f'Registo {lab}', 32, 'bold')
        tally(ax, 50, y, n, h=8*k, dx=1.9*k, gap=3.6*k, lw=4*k)
        if i < len(rows) - 1: ax.plot([10, 90], [y + step/2]*2, color='#E9E2C9', lw=1.5)
    save(fig, name)

tabela('tabelas-contagem-01', ['Desporto preferido da turma'],
       [('⚽', 'Futebol', 7), ('🏊', 'Natação', 4), ('🤸', 'Ginástica', 3)])
tabela('tabelas-contagem-02', ['Animais da quinta'],
       [('🐔', 'Galinhas', 9), ('🐄', 'Vacas', 3), ('🐑', 'Ovelhas', 6), ('🐷', 'Porcos', 5)])
registos('tabelas-contagem-02-q3', [('A', 6), ('B', 4), ('C', 9)])
tabela('tabelas-contagem-04', ['Livros lidos pela turma', 'este mês'],
       [('🐉', 'Aventuras', 12), ('🦊', 'Animais', 8), ('🧚', 'Fadas', 10), ('🚀', 'Espaço', 5)])
tabela('representacoes-04', ['Lanches vendidos hoje', 'no bar da escola'],
       [('🥪', 'Sandes', 8), ('🧃', 'Sumo', 5), ('🍎', 'Fruta', 10), ('🥛', 'Leite', 3)])
