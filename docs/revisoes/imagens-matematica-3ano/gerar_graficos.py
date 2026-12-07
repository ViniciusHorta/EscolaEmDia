# Uso: python3 gerar_graficos.py <pasta_saida>   (precisa de matplotlib)
# Gráficos e infográficos do 3.º ano, desenhados por código (valores exatos).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Ellipse, Polygon, Rectangle
OUT = sys.argv[1]
BLUE, INK, MUTED, CARD = '#26408B', '#1E2233', '#5A6072', '#F4F6FB'

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax

def save(fig, name): fig.savefig(f'{OUT}/{name}', dpi=100, facecolor='white'); plt.close(fig)
def box(ax, x, y, w, h, fc=CARD, ec='#D8DCE6', r=2.0):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle=f'round,pad=0,rounding_size={r}', fc=fc, ec=ec, lw=2))
def T(ax, x, y, s, size=22, w='normal', c=INK, ha='left', va='center'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va=va)

# ---------- símbolos ----------
def sq(ax, x, y, s, c=BLUE): ax.add_patch(Rectangle((x - s / 2, y - s / 2), s, s, fc=c, ec='white', lw=1.5))
def apple(ax, x, y, s):
    ax.add_patch(Circle((x - s * .17, y + s * .05), s * .34, fc='#D93A33', ec='none'))
    ax.add_patch(Circle((x + s * .17, y + s * .05), s * .34, fc='#D93A33', ec='none'))
    ax.plot([x, x + s * .05], [y - s * .25, y - s * .48], color='#6B4423', lw=3)
    ax.add_patch(Ellipse((x + s * .2, y - s * .42), s * .3, s * .14, angle=-25, fc='#4C9A2A'))
def pear(ax, x, y, s):
    ax.add_patch(Circle((x, y + s * .15), s * .33, fc='#9BC53D', ec='none'))
    ax.add_patch(Circle((x, y - s * .16), s * .2, fc='#9BC53D', ec='none'))
    ax.plot([x, x + s * .04], [y - s * .33, y - s * .5], color='#6B4423', lw=3)
def star(ax, x, y, s): ax.plot(x, y, marker='*', ms=s * 6.2, color='#F2B705', mec='#C99500', mew=1)

def pictogram(ax, x0, y0, rows, symbol, s, step, label_w, legend, y_leg=None, rg=None):
    y = y0
    for lab, n in rows:
        T(ax, x0, y, lab, 24)
        for i in range(n): symbol(ax, x0 + label_w + s / 2 + i * step, y, s)
        y += rg or step * 1.35
    if legend:
        yl = y_leg or y + 1
        T(ax, x0, yl, 'cada', 24, c=MUTED); symbol(ax, x0 + 11.5, yl, s * .8); T(ax, x0 + 15.5, yl, f'= {legend}', 24, c=MUTED)

# 1. Análise crítica de gráficos - 01
fig, ax = canvas(); box(ax, 8, 12, 84, 76)
T(ax, 50, 21, 'Animal preferido', 34, 'bold', ha='center')
pictogram(ax, 16, 36, [('Cão', 4), ('Gato', 3), ('Coelho', 1), ('Peixe', 2)], sq, 7.5, 9.5, 20, '2 alunos', 81, rg=11)
save(fig, 'analise-01.png')

# 4. Análise crítica de gráficos - 04
fig, ax = canvas()
box(ax, 6, 5, 88, 42); T(ax, 50, 12, 'Gráfico A — Maçãs colhidas', 28, 'bold', ha='center')
pictogram(ax, 12, 21, [('João', 4), ('Rita', 6)], apple, 6.5, 8.5, 14, '5 kg', 41, rg=9.5)
box(ax, 6, 53, 88, 42); T(ax, 50, 60, 'Gráfico B — Peras colhidas', 28, 'bold', ha='center')
pictogram(ax, 12, 69, [('João', 3), ('Rita', 2)], pear, 6.5, 8.5, 14, '10 kg', 89, rg=9.5)
save(fig, 'analise-04.png')

# 5. Moda, mínimo e máximo - 03 (barras verticais de quadradinhos)
fig, ax = canvas(); T(ax, 50, 9, 'Livros lidos num mês', 32, 'bold', ha='center')
base, s = 80, 8.4; vals = [1, 3, 6, 4, 2, 0]
ax.plot([10, 92], [base + .6, base + .6], color=INK, lw=3)
for k, v in enumerate(vals):
    x = 17 + k * 13.5
    for i in range(v): sq(ax, x, base - s / 2 - i * s, s - .8)
    T(ax, x, base + 5, str(k), 26, 'bold', ha='center')
T(ax, 51, base + 11, 'número de livros', 22, c=MUTED, ha='center')
T(ax, 70, 22, 'cada', 22, c=MUTED); sq(ax, 80, 22, 5.5); T(ax, 84, 22, '= 1 aluno', 22, c=MUTED)
save(fig, 'moda-03.png')

# 6. Representações múltiplas - 02
fig, ax = canvas(); box(ax, 8, 12, 84, 76)
T(ax, 50, 21, 'Fruta preferida da turma', 32, 'bold', ha='center')
pictogram(ax, 16, 36, [('Maçã', 4), ('Banana', 2), ('Uva', 5), ('Pera', 1)], star, 7.5, 9.5, 20, '2 alunos', 81, rg=11)
save(fig, 'representacoes-02.png')

def hbars(ax, x0, y0, rows, maxv, width, h=5.5, gap=9, num=True):
    for i, (lab, v) in enumerate(rows):
        y = y0 + i * gap; T(ax, x0, y, lab, 22)
        ax.add_patch(FancyBboxPatch((x0 + 27, y - h / 2), width * v / maxv, h, boxstyle='round,pad=0,rounding_size=1', fc=BLUE, ec='none'))
        if num: T(ax, x0 + 27 + width * v / maxv + 2, y, str(v), 24, 'bold')

# 7. Infográfico - 01
fig, ax = canvas(); box(ax, 5, 4, 90, 92, fc='#FFFFFF', ec='#26408B', r=3)
T(ax, 50, 12, 'COMO VIMOS PARA A ESCOLA?', 30, 'bold', c=BLUE, ha='center')
box(ax, 12, 19, 76, 9, fc='#EAF0FF', ec='none'); T(ax, 50, 23.5, 'Pergunta: «Como vens para a escola?»', 22, ha='center')
T(ax, 50, 34, 'Responderam 20 alunos do 3.º A.', 22, c=MUTED, ha='center')
hbars(ax, 12, 45, [('A pé', 8), ('De carro', 7), ('De autocarro', 3), ('De bicicleta', 2)], 8, 42)
box(ax, 10, 78, 80, 12, fc='#FFF6DA', ec='#F2C94C'); T(ax, 50, 84, 'Conclusão: vir a pé é a forma mais escolhida.', 21, 'bold', ha='center')
save(fig, 'infografico-01.png')

# 8. Infográfico - 02
fig, ax = canvas(); box(ax, 5, 3, 90, 94, fc='#FFFFFF', ec='#26408B', r=3)
T(ax, 50, 10, 'FRUTA AO LANCHE NO 3.º B', 30, 'bold', c=BLUE, ha='center')
box(ax, 12, 15.5, 76, 8, fc='#EAF0FF', ec='none'); T(ax, 50, 19.5, 'Pergunta: «Que fruta trouxeste hoje?»', 21, ha='center')
T(ax, 50, 28, 'Quando: segunda-feira, 10 de março', 20, c=MUTED, ha='center'); T(ax, 50, 33, 'Quem: 24 alunos', 20, c=MUTED, ha='center')
pictogram(ax, 14, 41, [('Maçã', 5), ('Banana', 3), ('Pera', 2), ('Sem fruta', 2)], sq, 6.2, 8, 22, None, rg=8.5)
T(ax, 14, 76.5, 'cada', 20, c=MUTED); sq(ax, 24, 76.5, 4.8); T(ax, 27.5, 76.5, '= 2 alunos', 20, c=MUTED)
box(ax, 10, 83, 80, 7, fc='#FFF6DA', ec='#F2C94C'); T(ax, 50, 86.5, 'Conclusão: 20 alunos trouxeram fruta.', 20, 'bold', ha='center')
T(ax, 50, 93, 'Fonte: inquérito feito pela turma.', 16, c=MUTED, ha='center')
save(fig, 'infografico-02.png')

# 9. Infográfico - 03 (sem título: uma pergunta pede para o escolher)
fig, ax = canvas()
hbars(ax, 10, 30, [('8 horas', 4), ('9 horas', 9), ('10 horas', 5)], 9, 50, h=10, gap=20)
T(ax, 50, 88, 'número de alunos', 22, c=MUTED, ha='center')
save(fig, 'infografico-03.png')

# 10. Infográfico - 04 (o total e a conclusão estão ERRADOS de propósito)
fig, ax = canvas(); box(ax, 5, 4, 90, 92, fc='#FFFFFF', ec='#2E7D32', r=3)
T(ax, 50, 13, 'ÁRVORES DO NOSSO BAIRRO', 30, 'bold', c='#2E7D32', ha='center')
T(ax, 50, 23, 'Contámos as árvores de 3 ruas.', 22, c=MUTED, ha='center')
for i, (lab, v) in enumerate([('Rua do Sol', 12), ('Rua da Fonte', 8), ('Rua Nova', 5)]):
    y = 36 + i * 11; box(ax, 14, y - 4.5, 72, 9, fc='#EEF7EE', ec='none'); T(ax, 18, y, lab, 24); T(ax, 82, y, str(v), 28, 'bold', ha='right')
box(ax, 14, 69, 72, 8, fc='#EAF0FF', ec='none'); T(ax, 50, 73, 'Total: 23 árvores', 24, 'bold', ha='center')
box(ax, 10, 81, 80, 10, fc='#FFF6DA', ec='#F2C94C'); T(ax, 50, 86, 'Conclusão: a Rua da Fonte tem mais árvores.', 20, 'bold', ha='center')
save(fig, 'infografico-04.png')
