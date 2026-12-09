# Uso: python3 gerar_tracinhos_2ano.py <pasta_saida>   (precisa de matplotlib)
# Registos com tracinhos (o 5.º tracinho corta os 4 anteriores) e tabelas de frequências do 2.º ano.
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Rectangle
OUT = sys.argv[1]
INK, MUTED, PEN = '#1E2233', '#5A6072', '#2B3A67'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

def tally(ax, x, y, n, h=8, dx=1.9, gap=3.6, lw=5):
    """Desenha n tracinhos a partir de (x, y=centro). Devolve a largura usada."""
    x0 = x
    while n > 0:
        k = min(5, n)
        for i in range(min(4, k)): ax.plot([x + i*dx, x + i*dx], [y - h/2, y + h/2], color=PEN, lw=lw, solid_capstyle='round')
        if k == 5: ax.plot([x - dx*.6, x + 3*dx + dx*.6], [y + h*.38, y - h*.38], color=PEN, lw=lw, solid_capstyle='round')
        x += (min(4, k) - 1)*dx + gap + (dx*.6 if k == 5 else 0); n -= k
    return x - x0

def card(ax, title=None):
    ax.add_patch(FancyBboxPatch((4, 6), 92, 88, boxstyle='round,pad=0,rounding_size=3', fc='#FFFDF5', ec='#E3DCC2', lw=2))
    if title: T(ax, 50, 15, title, 30, 'bold', ha='center')

# ---------- registos ----------
def registos(name, rows, title=None, letters=False):
    """rows: [(rótulo, n)]; um registo por linha, centrado e grande."""
    fig, ax = canvas(); card(ax, title)
    k = 2.6 if len(rows) == 1 else 2.0          # escala dos tracinhos
    lab_w = 0 if all(not l for l, _ in rows) else 16
    widths = [tally(ax, 500, 500, n, h=8*k, dx=1.9*k, gap=3.6*k, lw=4*k) for _, n in rows]
    x = 50 - (lab_w + max(widths)) / 2
    top, bottom = (24 if title else 10), 92
    step = (bottom - top) / len(rows)
    for i, (lab, n) in enumerate(rows):
        y = top + step*(i + .5)
        if lab: T(ax, x, y, lab, 34 if letters else 30, 'bold' if letters else 'normal')
        tally(ax, x + lab_w + .8*k, y, n, h=8*k, dx=1.9*k, gap=3.6*k, lw=4*k)
        if i < len(rows) - 1: ax.plot([10, 90], [y + step/2, y + step/2], color='#E9E2C9', lw=1.5)
    save(fig, name)

# ---------- tabelas de frequências ----------
def tabela(name, title, rows):
    """rows: [(resposta, n, mostrar_frequência)]"""
    fig, ax = canvas(); T(ax, 50, 9, title[0], 28, 'bold', ha='center')
    if len(title) > 1: T(ax, 50, 15.5, title[1], 28, 'bold', ha='center')
    x0, y0, cw, rh = 3, 24, [30, 41, 23], 14.5
    heads = ['Resposta', 'Contagem', 'Frequência']
    xs = [x0, x0 + cw[0], x0 + cw[0] + cw[1]]
    for j, h in enumerate(heads):
        ax.add_patch(Rectangle((xs[j], y0), cw[j], rh, fc='#E8ECF6', ec='#37474F', lw=2.5))
        T(ax, xs[j] + cw[j]/2, y0 + rh/2, h, 24, 'bold', ha='center')
    for i, (lab, n, show) in enumerate(rows):
        y = y0 + rh*(i + 1)
        for j in range(3): ax.add_patch(Rectangle((xs[j], y), cw[j], rh, fc='white', ec='#37474F', lw=2.5))
        T(ax, xs[0] + 2.5, y + rh/2, lab, 26)
        tally(ax, xs[1] + 3, y + rh/2, n, h=8.5, dx=1.75, gap=3.3, lw=5)
        T(ax, xs[2] + cw[2]/2, y + rh/2, str(n) if show else '?', 32, 'bold', c=INK if show else '#D9483B', ha='center')
    save(fig, name)

tabela('tabela-frequencias-01', ['Fruta preferida no 2.º A'], [('Maçã', 7, 1), ('Banana', 5, 1), ('Morango', 9, 1), ('Laranja', 3, 1)])
tabela('tabela-frequencias-02', ['Animal de estimação preferido', 'no 2.º B'], [('Cão', 8, 1), ('Gato', 11, 1), ('Coelho', 6, 0), ('Peixe', 4, 1)])
tabela('tabela-frequencias-03', ['Desporto preferido no 2.º C'], [('Futebol', 10, 1), ('Natação', 7, 0), ('Basquetebol', 12, 1), ('Ginástica', 5, 1)])
tabela('tabela-frequencias-04', ['Como vêm para a escola', 'os alunos do 2.º D'], [('A pé', 6, 0), ('Carro', 9, 1), ('Autocarro', 4, 1), ('Bicicleta', 13, 1)])

registos('recolha-01-q3', [('', 13)])
registos('recolha-02-q7', [('', 9)], 'Dias de chuva')
registos('recolha-02-q8', [('', 9)], 'Dias de sol')
registos('recolha-02-q10', [('A', 10), ('B', 11), ('C', 12)], letters=True)
registos('recolha-03-q1', [('', 7)], 'Votos registados pela Ana')
registos('recolha-03-q5', [('A', 8), ('B', 7), ('C', 9)], letters=True)
registos('recolha-03-q6', [('', 6)])
registos('recolha-03-q8', [('Sim', 7), ('Não', 4)], 'Registo do Pedro')
registos('recolha-04-q2', [('', 10)])
registos('recolha-04-q4', [('', 12)], 'Carros vermelhos')
registos('recolha-04-q8', [('', 15)], 'Preferem maçã')
registos('recolha-04-q10', [('', 14)])
