# Uso: python3 gerar_plantas_2ano.py <pasta_saida>   (precisa de matplotlib)
# Plantas, itinerário e diagramas de Carroll do 2.º ano, desenhados por código.
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Ellipse, Rectangle, Polygon, RegularPolygon, Wedge
OUT = sys.argv[1]
INK, MUTED, GRID = '#1E2233', '#5A6072', '#7C8394'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)
R = lambda ax, x, y, w, h, fc, ec='none', lw=0, z=2: ax.add_patch(Rectangle((x, y), w, h, fc=fc, ec=ec, lw=lw, zorder=z))

# ---------- ícones: (cx, cy) centro, u = lado da casa ----------
def house(ax, cx, cy, u):
    R(ax, cx - .28*u, cy - .05*u, .56*u, .36*u, '#F4C27A', '#8A5A2B', 2)
    ax.add_patch(Polygon([(cx - .36*u, cy - .03*u), (cx, cy - .34*u), (cx + .36*u, cy - .03*u)], fc='#D9483B', ec='#8A2A20', lw=2, zorder=3))
    R(ax, cx - .07*u, cy + .1*u, .14*u, .21*u, '#8A5A2B', z=3)
def school(ax, cx, cy, u):
    R(ax, cx - .34*u, cy - .12*u, .68*u, .42*u, '#F6E3B4', '#8A5A2B', 2)
    ax.add_patch(Polygon([(cx - .38*u, cy - .1*u), (cx, cy - .3*u), (cx + .38*u, cy - .1*u)], fc='#3F6FB5', ec='#24477A', lw=2, zorder=3))
    ax.plot([cx, cx], [cy - .3*u, cy - .44*u], color='#444', lw=2, zorder=3); R(ax, cx, cy - .44*u, .14*u, .08*u, '#E53935', z=3)
    for dx in (-.22, .12): R(ax, cx + dx*u, cy, .1*u, .1*u, '#8EC5FF', '#24477A', 1, 3)
    R(ax, cx - .06*u, cy + .1*u, .12*u, .2*u, '#8A5A2B', z=3)
def tree(ax, cx, cy, u):
    R(ax, cx - .05*u, cy + .02*u, .1*u, .3*u, '#8A5A2B')
    for dx, dy, r in ((0, -.14, .24), (-.15, -.02, .17), (.15, -.02, .17)): ax.add_patch(Circle((cx + dx*u, cy + dy*u), r*u, fc='#43A047', zorder=3))
def fountain(ax, cx, cy, u):
    ax.add_patch(Ellipse((cx, cy + .14*u), .66*u, .26*u, fc='#B0BEC5', ec='#607D8B', lw=2, zorder=2))
    ax.add_patch(Ellipse((cx, cy + .12*u), .5*u, .15*u, fc='#4FC3F7', zorder=3))
    R(ax, cx - .04*u, cy - .18*u, .08*u, .3*u, '#90A4AE', z=3)
    for dx in (-.16, 0, .16): ax.add_patch(Circle((cx + dx*u, cy - .24*u + abs(dx)*u), .045*u, fc='#4FC3F7', zorder=4))
def ball(ax, cx, cy, u):
    ax.add_patch(Circle((cx, cy), .3*u, fc='#FB8C00', ec='#6D3B00', lw=2, zorder=3))
    ax.plot([cx - .3*u, cx + .3*u], [cy, cy], color='#6D3B00', lw=2, zorder=4); ax.plot([cx, cx], [cy - .3*u, cy + .3*u], color='#6D3B00', lw=2, zorder=4)
def slide(ax, cx, cy, u):
    ax.plot([cx - .3*u, cx - .3*u], [cy + .32*u, cy - .3*u], color='#5D4037', lw=4, zorder=3)
    for k in range(4): ax.plot([cx - .36*u, cx - .24*u], [cy + .22*u - k*.15*u] * 2, color='#5D4037', lw=3, zorder=3)
    ax.add_patch(Polygon([(cx - .3*u, cy - .3*u), (cx - .2*u, cy - .3*u), (cx + .36*u, cy + .3*u), (cx + .24*u, cy + .32*u)], fc='#E53935', zorder=3))
def door(ax, cx, cy, u):
    R(ax, cx - .2*u, cy - .34*u, .4*u, .68*u, '#A1673A', '#5D3A1A', 2, 3); ax.add_patch(Circle((cx + .1*u, cy), .04*u, fc='#F9D65C', zorder=4))
def window(ax, cx, cy, u):
    R(ax, cx - .3*u, cy - .26*u, .6*u, .52*u, '#BDE3FF', '#3F6FB5', 3, 3)
    ax.plot([cx, cx], [cy - .26*u, cy + .26*u], color='#3F6FB5', lw=3, zorder=4); ax.plot([cx - .3*u, cx + .3*u], [cy, cy], color='#3F6FB5', lw=3, zorder=4)
def shelf(ax, cx, cy, u):
    R(ax, cx - .3*u, cy - .34*u, .6*u, .68*u, '#C8A27A', '#5D3A1A', 2, 3)
    cols = ['#E53935', '#1E88E5', '#43A047', '#FDD835', '#8E24AA', '#FB8C00']
    for row, y in enumerate((cy - .28*u, cy + .04*u)):
        for k in range(3): R(ax, cx - .24*u + k*.17*u, y, .13*u, .26*u, cols[row*3 + k], z=4)
def teacher_desk(ax, cx, cy, u):
    R(ax, cx - .36*u, cy - .08*u, .72*u, .36*u, '#8D6E63', '#4E342E', 2, 3)
    ax.add_patch(Circle((cx, cy - .24*u), .12*u, fc='#F2C9A0', ec='#8A5A2B', lw=1.5, zorder=4))
    ax.add_patch(Wedge((cx, cy - .02*u), .2*u, 180, 360, fc='#5C6BC0', zorder=4))

def grid(ax, cells, x0, y0, u, empty='#FFFFFF', blocked='#59606E'):
    """cells: lista de linhas; '.'=casa livre, '#'=bloqueada, 'M'=mesa (castanho), letra=ícone."""
    icons = {'H': house, 'S': school, 'T': tree, 'F': fountain, 'B': ball, 'E': slide, 'D': door, 'W': window, 'L': shelf, 'P': teacher_desk}
    for i, row in enumerate(cells):
        for j, c in enumerate(row):
            x, y = x0 + j*u, y0 + i*u
            fc = blocked if c == '#' else '#8B5A2B' if c == 'M' else empty
            R(ax, x, y, u, u, fc, GRID, 2.5, 1)
            if c in icons: icons[c](ax, x + u/2, y + u/2, u)

def legend(ax, items, y, x0=8, size=22, u=6.5, cols=2, colw=43):
    for k, (draw, label) in enumerate(items):
        x = x0 + (k % cols) * colw; yy = y + (k // cols) * 8
        if callable(draw): draw(ax, x + u/2, yy, u)
        else: R(ax, x, yy - u/2, u, u, draw, GRID, 2)
        T(ax, x + u + 2, yy, label, size)


# ícones das divisões (iguais aos emojis do texto: 🛏️ 🛁 🍳 🛋️)
def bed(ax, cx, cy, u):
    R(ax, cx - .5*u, cy - .1*u, u, .4*u, '#7E57C2', '#4527A0', 2, 3); R(ax, cx - .5*u, cy - .35*u, .12*u, .65*u, '#8D6E63', z=3)
    R(ax, cx - .36*u, cy - .2*u, .26*u, .14*u, '#FFFFFF', '#9E9E9E', 1, 4)
def bath(ax, cx, cy, u):
    ax.add_patch(FancyBboxPatch((cx - .5*u, cy - .1*u), u, .36*u, boxstyle='round,pad=0,rounding_size=1.2', fc='#FFFFFF', ec='#546E7A', lw=2, zorder=3))
    R(ax, cx - .44*u, cy - .08*u, .88*u, .1*u, '#4FC3F7', z=4); ax.plot([cx + .4*u, cx + .4*u, cx + .3*u], [cy - .1*u, cy - .4*u, cy - .4*u], color='#546E7A', lw=3, zorder=3)
def pan(ax, cx, cy, u):
    ax.add_patch(Circle((cx - .12*u, cy), .3*u, fc='#424242', zorder=3)); ax.plot([cx + .15*u, cx + .55*u], [cy, cy], color='#424242', lw=6, zorder=3)
    ax.add_patch(Circle((cx - .12*u, cy), .14*u, fc='#FFFFFF', zorder=4)); ax.add_patch(Circle((cx - .12*u, cy), .07*u, fc='#FBC02D', zorder=5))
def sofa(ax, cx, cy, u):
    R(ax, cx - .45*u, cy - .25*u, .9*u, .25*u, '#E57373', '#B71C1C', 2, 3); R(ax, cx - .5*u, cy, u, .25*u, '#EF5350', '#B71C1C', 2, 3)
    for dx in (-.5, .38): R(ax, cx + dx*u, cy - .12*u, .12*u, .37*u, '#C62828', z=4)
ROOM_ICONS = [bed, bath, pan, sofa]

# 1. Itinerários - 02 (o Tiago só anda nas casas brancas)
fig, ax = canvas(); T(ax, 50, 9, 'Caminho do Tiago', 32, 'bold', ha='center')
u = 19; grid(ax, ['H...', '###.', '###S'], 12, 18, u)
legend(ax, [('#FFFFFF', 'pode andar'), ('#59606E', 'não pode andar'), (house, 'casa do Tiago'), (school, 'escola')], 82, size=24, u=8, cols=2, colw=42)
save(fig, 'itinerarios-02')

# 2. Plantas - 02 (sala de aula vista de cima)
fig, ax = canvas(); T(ax, 50, 7, 'Planta da sala (vista de cima)', 30, 'bold', ha='center')
u = 15; grid(ax, ['D..W', '.MM.', '.MM.', 'L..P'], 20, 14, u)
legend(ax, [(door, 'porta'), (window, 'janela'), ('#8B5A2B', 'mesas'), (shelf, 'estante'), ('#FFFFFF', 'casa livre'), (teacher_desk, 'secretária da professora')], 79, size=22, u=7.5, cols=2, colw=40)
save(fig, 'plantas-02')

# 3. Plantas - 03 (casa da Rita: 4 divisões)
fig, ax = canvas(); T(ax, 50, 9, 'Planta da casa da Rita', 32, 'bold', ha='center')
x0, y0, w, h = 12, 18, 38, 30
rooms = [('Quarto', '#FFE0B2'), ('Casa de banho', '#B3E5FC'), ('Cozinha', '#FFF9C4'), ('Sala', '#C8E6C9')]
for k, (name, fc) in enumerate(rooms):
    x, y = x0 + (k % 2) * w, y0 + (k // 2) * h
    R(ax, x, y, w, h, fc, '#37474F', 5, 1); T(ax, x + w/2, y + h*.3, name, 28, 'bold', ha='center')
    ROOM_ICONS[k](ax, x + w/2, y + h*.66, 14)
# porta de entrada na parede de baixo da sala
R(ax, x0 + w + w/2 - 5, y0 + 2*h - 1.2, 10, 2.4, '#A1673A', z=3); T(ax, x0 + w + w/2, y0 + 2*h + 5, 'porta de entrada', 22, c=MUTED, ha='center')
save(fig, 'plantas-03')

# 4. Plantas - 04 (recreio; cada casa = 1 passo)
fig, ax = canvas(); T(ax, 50, 8, 'Planta do recreio', 32, 'bold', ha='center'); T(ax, 50, 15, 'cada casa = 1 passo', 24, c=MUTED, ha='center')
u = 17; grid(ax, ['T...F', '.....', 'B...E'], 7.5, 24, u)
legend(ax, [(tree, 'árvore'), (fountain, 'fonte'), (ball, 'cesto'), (slide, 'escorrega')], 82, size=24, u=8.5, cols=2, colw=42)
save(fig, 'plantas-04')

# ---------- Diagramas de Carroll ----------
def shape(ax, kind, color, cx, cy, s):
    if kind == 'c': ax.add_patch(Circle((cx, cy), s/2, fc=color, zorder=3))
    elif kind == 'q': R(ax, cx - s/2, cy - s/2, s, s, color, z=3)
    elif kind == 't': ax.add_patch(Polygon([(cx - s/2, cy + s*.43), (cx + s/2, cy + s*.43), (cx, cy - s*.5)], fc=color, zorder=3))
    elif kind == 's': ax.plot(cx, cy, marker='*', ms=s*7.4, color=color, zorder=3)

def carroll(name, cols, rows, cells):
    fig, ax = canvas(); T(ax, 50, 8, 'Diagrama de Carroll', 32, 'bold', ha='center')
    x0, y0, hw, hh, cw, ch = 4, 16, 24, 12, 36, 34
    for j, lab in enumerate(cols): R(ax, x0 + hw + j*cw, y0, cw, hh, '#E8ECF6', '#37474F', 3); T(ax, x0 + hw + j*cw + cw/2, y0 + hh/2, lab, 24, 'bold', ha='center')
    for i, lab in enumerate(rows):
        R(ax, x0, y0 + hh + i*ch, hw, ch, '#E8ECF6', '#37474F', 3); T(ax, x0 + hw/2, y0 + hh + i*ch + ch/2, lab.replace(' ', '\n', 1) if lab.startswith('não') else lab, 22, 'bold', ha='center')
        for j in range(2):
            x, y = x0 + hw + j*cw, y0 + hh + i*ch; R(ax, x, y, cw, ch, '#FFFFFF', '#37474F', 3)
            items = cells[i][j]; n = len(items); per = 2 if n > 1 else 1; s = 10
            for k, (kind, color) in enumerate(items):
                r_, c_ = divmod(k, per); nr = (n + per - 1) // per
                shape(ax, kind, color, x + cw/2 + (c_ - (per - 1)/2) * 14, y + ch/2 + (r_ - (nr - 1)/2) * 14, s)
    save(fig, name)

RED, BLUE, GREEN, YELLOW = '#E53935', '#1E88E5', '#43A047', '#FDD835'
carroll('carroll-01', ['vermelho', 'não vermelho'], ['círculo', 'não círculo'],
        [[[('c', RED)], [('c', BLUE), ('c', GREEN), ('c', YELLOW)]],
         [[('q', RED), ('t', RED)], [('q', BLUE), ('q', GREEN), ('q', YELLOW)]]])
carroll('carroll-03', ['amarelo', 'não amarelo'], ['quadrado', 'não quadrado'],
        [[[('q', YELLOW)], [('q', RED), ('q', BLUE), ('q', GREEN)]],
         [[('c', YELLOW), ('s', '#F7B500')], [('c', RED), ('c', BLUE), ('t', RED), ('c', GREEN)]]])
