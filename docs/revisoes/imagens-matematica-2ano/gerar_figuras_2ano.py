# Uso: python3 gerar_figuras_2ano.py <pasta_saida>   (precisa de matplotlib)
# Áreas, perímetros, tiras de frações, blocos (centenas, dezenas, unidades) e cubos do 2.º ano.
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Polygon
OUT = sys.argv[1]
INK, MUTED = '#1E2233', '#5A6072'
YEL, BLUE, RED, GREEN, ORANGE = '#FDD835', '#1E88E5', '#E53935', '#43A047', '#FB8C00'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=28, w='normal', c=INK, ha='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def save(fig, name): fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)
def sq(ax, x, y, u, fc, ec='#37474F', lw=3): ax.add_patch(Rectangle((x, y), u, u, fc=fc, ec=ec, lw=lw))

def block(ax, x, y, rows, cols, u, fc):
    for i in range(rows):
        for j in range(cols): sq(ax, x + j*u, y + i*u, u, fc)

# ---------- áreas e perímetro ----------
fig, ax = canvas(); u = 18; block(ax, 50 - 1.5*u, 50 - u, 2, 3, u, YEL); save(fig, 'area-01')

fig, ax = canvas(); u = 10
for lab, (r, c), (x, y) in [('Figura A', (1, 4), (8, 20)), ('Figura B', (2, 2), (62, 20)), ('Figura C', (2, 3), (35, 58))]:
    T(ax, x + c*u/2, y - 6, lab, 28, 'bold'); block(ax, x, y, r, c, u, BLUE)
save(fig, 'area-03')

fig, ax = canvas(); u = 14; T(ax, 50, 10, 'Cada quadradinho tem 1 cm de lado.', 26, c=MUTED)
T(ax, 8 + 1.5*u, 30, 'Figura A', 28, 'bold'); block(ax, 8, 40, 1, 3, u, GREEN)
T(ax, 64 + u, 30, 'Figura B', 28, 'bold'); block(ax, 64, 40, 2, 2, u, GREEN)
save(fig, 'perimetro-04')

# ---------- tiras ----------
def strip(ax, y, parts, painted, fc, x=12, w=76, h=14, label=None):
    if label: T(ax, x - 1, y + h/2, label, 28, 'bold', ha='right')
    pw = w / parts
    for k in range(parts): ax.add_patch(Rectangle((x + k*pw, y), pw, h, fc=fc[k] if isinstance(fc, list) else (fc if k < painted else 'white'), ec='#37474F', lw=3))

fig, ax = canvas(); T(ax, 50, 14, 'Fitas do mesmo tamanho', 30, 'bold')
for k, (lab, n, c) in enumerate([('A', 2, BLUE), ('B', 3, YEL), ('C', 5, RED)]): strip(ax, 30 + k*22, n, n, c, x=20, w=70, label=f'Fita {lab}')
save(fig, 'fracoes-comparacao-03')
fig, ax = canvas(); strip(ax, 43, 4, 0, [GREEN, GREEN, RED, RED]); save(fig, 'fracoes-metade-03')
fig, ax = canvas(); strip(ax, 43, 6, 5, YEL); save(fig, 'numerador-02-q6')
fig, ax = canvas(); strip(ax, 43, 5, 3, GREEN); save(fig, 'numerador-03-q4')
fig, ax = canvas(); strip(ax, 43, 8, 5, GREEN); save(fig, 'numerador-04-q4')

# ---------- blocos: centenas (placa 10×10), dezenas (barra de 10), unidades (cubinho) ----------
def mab(name, c, d, un):
    fig, ax = canvas(); s = 1.45   # lado de um cubinho
    for x, lab in [(23, 'Centenas'), (63, 'Dezenas'), (89, 'Unidades')]: T(ax, x, 10, lab, 24, 'bold')
    ax.plot([47, 47], [6, 94], color='#CFD4DE', lw=2); ax.plot([79, 79], [6, 94], color='#CFD4DE', lw=2)
    for k in range(c):  # placas em 2 colunas
        x0, y0 = 6 + (k % 2) * 21, 18 + (k // 2) * 21
        ax.add_patch(Rectangle((x0, y0), 10*s, 10*s, fc=ORANGE, ec='#8A4B00', lw=2.5))
        for i in range(1, 10):
            ax.plot([x0 + i*s, x0 + i*s], [y0, y0 + 10*s], color='#C46A00', lw=.8); ax.plot([x0, x0 + 10*s], [y0 + i*s, y0 + i*s], color='#C46A00', lw=.8)
    for k in range(d):  # barras verticais
        x0, y0 = 53 + k*4.6, 22
        ax.add_patch(Rectangle((x0, y0), s*1.6, 10*s*3, fc=GREEN, ec='#1B5E20', lw=2))
        for i in range(1, 10): ax.plot([x0, x0 + s*1.6], [y0 + i*s*3, y0 + i*s*3], color='#1B5E20', lw=1)
    for k in range(un):  # cubinhos em 2 colunas
        x0, y0 = 83 + (k % 2) * 6.5, 22 + (k // 2) * 7
        ax.add_patch(Rectangle((x0, y0), 4.6, 4.6, fc='#64B5F6', ec='#0D47A1', lw=2))
    save(fig, name)
mab('numeros-01-q3', 4, 5, 6); mab('numeros-02-q6', 3, 4, 6); mab('numeros-03-q5', 3, 2, 2)

# ---------- cubos (perspetiva isométrica) ----------
def cube(ax, x, y, a, top='#90CAF9', front='#1E88E5', side='#1565C0'):
    """(x, y) = canto de baixo à esquerda da face da frente."""
    d = a * .45
    ax.add_patch(Polygon([(x, y), (x + a, y), (x + a, y - a), (x, y - a)], fc=front, ec='#0D2B57', lw=2.5))
    ax.add_patch(Polygon([(x, y - a), (x + a, y - a), (x + a + d, y - a - d), (x + d, y - a - d)], fc=top, ec='#0D2B57', lw=2.5))
    ax.add_patch(Polygon([(x + a, y), (x + a + d, y - d), (x + a + d, y - a - d), (x + a, y - a)], fc=side, ec='#0D2B57', lw=2.5))
fig, ax = canvas(); a = 13
T(ax, 28, 14, 'Construção A', 28, 'bold'); [cube(ax, 6 + k*a, 62, a) for k in (0, 1, 2)]
T(ax, 78, 14, 'Construção B', 28, 'bold'); [cube(ax, 70, 88 - k*a, a) for k in (0, 1, 2)]
save(fig, 'vistas-03')

fig, ax = canvas(); u = 20; block(ax, 50 - 1.5*u, 50 - u/2, 1, 3, u, BLUE); save(fig, 'quadrado-03-q5')
