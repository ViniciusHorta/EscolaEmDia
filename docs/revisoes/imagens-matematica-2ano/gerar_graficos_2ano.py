# Uso: python3 gerar_graficos_2ano.py <pasta_saida>   (precisa de matplotlib)
# Gráficos de barras e pictogramas do 2.º ano, desenhados por código (valores exatos).
# Os símbolos imitam os emojis usados nos enunciados (🟫 🟩 🟧 🟪 😀 ⭐ 🔵 🐾).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Ellipse, Arc, Rectangle
OUT = sys.argv[1]
INK, MUTED = '#1E2233', '#5A6072'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')

# ---------- símbolos (centro x, y; tamanho s) ----------
def square(color):
    def f(ax, x, y, s): ax.add_patch(FancyBboxPatch((x - s / 2, y - s / 2), s, s, boxstyle=f'round,pad=0,rounding_size={s*.12}', fc=color, ec='none'))
    return f
def smiley(ax, x, y, s):
    r = s / 2; ax.add_patch(Circle((x, y), r, fc='#FFCC33', ec='#E0A800', lw=1.5))
    for dx in (-.35, .35): ax.add_patch(Ellipse((x + dx * r, y - .25 * r), .16 * r, .3 * r, fc='#3B2A12'))
    ax.add_patch(Arc((x, y + .1 * r), 1.1 * r, .9 * r, theta1=20, theta2=160, color='#3B2A12', lw=3))  # eixo y invertido: 20–160 = sorriso
def star(ax, x, y, s): ax.plot(x, y, marker='*', ms=s * 7.4, color='#F7B500', mec='#D99A00', mew=1)
def blue_circle(ax, x, y, s): ax.add_patch(Circle((x, y), s / 2, fc='#2E7BE6', ec='none'))
def paw(ax, x, y, s):
    s *= 1.25; c = '#7A4E2D'; ax.add_patch(Ellipse((x, y + .16 * s), .5 * s, .42 * s, fc=c))
    for dx, dy in ((-.3, -.12), (-.11, -.32), (.11, -.32), (.3, -.12)): ax.add_patch(Ellipse((x + dx * s, y + dy * s), .17 * s, .22 * s, fc=c))

def chart(name, title, rows, symbol, legend, dots=None):
    """rows: [(rótulo, quantidade)]. Uma linha por categoria; símbolos iguais e separados, fáceis de contar."""
    n = max(v for _, v in rows); lw = 30
    step = min(6.6, (93 - 8 - lw) / n); s = step * .82
    fig, ax = canvas()
    ax.add_patch(FancyBboxPatch((3, 4), 94, 92, boxstyle='round,pad=0,rounding_size=3', fc='#F6F7FB', ec='#DADDE6', lw=2))
    T(ax, 50, 12, title[0], 30, 'bold', ha='center')
    if len(title) > 1: T(ax, 50, 18.5, title[1], 30, 'bold', ha='center')
    gap = min(15, 58 / len(rows)); y0 = 34
    for i, (lab, v) in enumerate(rows):
        y = y0 + i * gap
        ax.plot([8, 95], [y + gap / 2, y + gap / 2], color='#E3E6EE', lw=1.5) if i < len(rows) - 1 else None
        x = 8
        if dots: ax.add_patch(Circle((x + 1.8, y), 1.8, fc=dots[i], ec='none')); x += 5
        T(ax, x, y, lab, 26)
        for k in range(v): symbol(ax, 8 + lw + s / 2 + k * step, y, s)
    yl = 89; T(ax, 8, yl, 'cada', 26, c=MUTED); symbol(ax, 21, yl, 5.2); T(ax, 25, yl, f'= {legend}', 26, c=MUTED)
    fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

BROWN, GREEN, ORANGE, PURPLE = '#8B5A2B', '#43A047', '#FB8C00', '#8E44AD'
chart('graficos-barras-01', ['Cor preferida', 'na turma da Matilde'],
      [('Vermelho', 6), ('Azul', 9), ('Verde', 4), ('Amarelo', 7)], square(BROWN), '1 aluno',
      dots=['#E53935', '#1E88E5', '#43A047', '#FDD835'])
chart('graficos-barras-02', ['Estação do ano preferida', 'na turma do Gonçalo'],
      [('Primavera', 5), ('Verão', 8), ('Outono', 3), ('Inverno', 10)], square(GREEN), '1 aluno')
chart('graficos-barras-03', ['Animal selvagem preferido', 'na turma da Beatriz'],
      [('Leão', 7), ('Elefante', 4), ('Girafa', 11), ('Macaco', 9)], square(ORANGE), '1 aluno')
chart('graficos-barras-04', ['Brinquedo preferido', 'na turma do Rodrigo'],
      [('Peluche', 3), ('Comboio', 5), ('Papagaio', 2), ('Puzzle', 6)], square(PURPLE), '2 alunos')
chart('interpretacao-02', ['Animais de estimação', 'dos alunos'],
      [('Cão', 5), ('Gato', 3), ('Peixe', 2), ('Pássaro', 1)], paw, '2 animais')
chart('pictogramas-01', ['Sabor de gelado preferido', 'na turma da Rita'],
      [('Chocolate', 4), ('Baunilha', 2), ('Limão', 5), ('Coco', 3)], smiley, '2 alunos')
chart('pictogramas-02', ['Instrumento musical preferido', 'na turma do Pedro'],
      [('Tambor', 3), ('Guitarra', 6), ('Piano', 2), ('Trompete', 4)], star, '2 alunos')
chart('pictogramas-03', ['Animal da quinta preferido', 'na Escola do Sol'],
      [('Vaca', 2), ('Porco', 4), ('Ovelha', 1), ('Cavalo', 3)], blue_circle, '5 alunos')
chart('pictogramas-04', ['Tipo de história preferido', 'na Escola da Ribeira'],
      [('Dragões', 3), ('Fadas', 5), ('Espaço', 2), ('Dinossauros', 4)], square(GREEN), '10 alunos')
chart('poster-03', ['Cor preferida'],
      [('Vermelho', 4), ('Azul', 6), ('Verde', 3)], star, '2 alunos', dots=['#E53935', '#1E88E5', '#43A047'])
