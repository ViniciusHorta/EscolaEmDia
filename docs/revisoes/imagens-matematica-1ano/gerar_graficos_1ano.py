# Uso: python3 gerar_graficos_1ano.py <pasta_saida> <pasta_emojis>   (precisa de matplotlib)
# Gráficos de pontos e pictogramas do 1.º ano, desenhados por código (valores exatos).
# Os emojis são os PNG do Noto Emoji (Apache 2.0), de github.com/googlefonts/noto-emoji, pasta 2D/png/512,
# com o nome emoji_u<código>.png (ex.: 🌸 -> emoji_u1f338.png; o seletor FE0F não entra no nome).
import sys
import matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt, matplotlib.image as mpimg
from matplotlib.patches import FancyBboxPatch
OUT, EMO = sys.argv[1], sys.argv[2]
INK, MUTED = '#1E2233', '#5A6072'
_cache = {}

def canvas():
    fig = plt.figure(figsize=(10.24, 10.24), dpi=100); ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, 100); ax.set_ylim(100, 0); ax.set_aspect('equal'); ax.axis('off'); return fig, ax
def T(ax, x, y, s, size=26, w='normal', c=INK, ha='left'):
    ax.text(x, y, s, fontsize=size, fontweight=w, color=c, ha=ha, va='center')
def E(ax, e, x, y, s):
    """Desenha o emoji e com centro (x, y) e lado s."""
    n = 'emoji_u' + '_'.join(f'{ord(c):04x}' for c in e if ord(c) != 0xFE0F) + '.png'
    if n not in _cache: _cache[n] = mpimg.imread(f'{EMO}/{n}')
    ax.imshow(_cache[n], extent=(x - s / 2, x + s / 2, y + s / 2, y - s / 2), interpolation='antialiased', zorder=3)

def chart(name, title, rows, sym, legend):
    """rows: [(emoji ou '', rótulo, quantidade)]. Uma linha por categoria; símbolos iguais, alinhados e fáceis de contar."""
    n = max(v for _, _, v in rows); x0 = 43
    step = min(7.4, (94 - x0) / n); s = step * .84
    fig, ax = canvas()
    ax.add_patch(FancyBboxPatch((3, 4), 94, 92, boxstyle='round,pad=0,rounding_size=3', fc='#F6F7FB', ec='#DADDE6', lw=2))
    for i, line in enumerate(title): T(ax, 50, 12 + i * 6.5, line, 30, 'bold', ha='center')
    top = 12 + len(title) * 6.5 + 4; gap = min(15, (84 - top) / len(rows))
    top += (84 - top - gap * len(rows)) / 2   # linhas ao centro
    for i, (e, lab, v) in enumerate(rows):
        y = top + gap * (i + .5)
        if i: ax.plot([7, 95], [y - gap / 2] * 2, color='#E3E6EE', lw=1.5)
        x = 7
        if e: E(ax, e, x + 3.2, y, 6.4); x += 8
        T(ax, x, y, lab, 25)
        for k in range(v): E(ax, sym, x0 + step / 2 + k * step, y, s)
    yl = 90; T(ax, 8, yl, 'cada', 26, c=MUTED); E(ax, sym, 20.5, yl, 5.6); T(ax, 24.5, yl, f'= {legend}', 26, c=MUTED)
    fig.savefig(f'{OUT}/{name}.png', dpi=100, facecolor='white'); plt.close(fig)

chart('pontos-01', ['Estação do ano preferida'],
      [('🌸', 'Primavera', 4), ('☀️', 'Verão', 7), ('🍂', 'Outono', 2), ('❄️', 'Inverno', 3)], '⚫', '1 criança')
chart('pontos-02', ['Brinquedo preferido'],
      [('⚽', 'Bola', 5), ('🧸', 'Peluche', 3), ('🧩', 'Puzzle', 6), ('🪁', 'Papagaio', 2)], '⚫', '1 criança')
chart('pontos-04', ['Sabor de gelado preferido'],
      [('🍓', 'Morango', 8), ('🍫', 'Chocolate', 9), ('🍋', 'Limão', 3), ('🍦', 'Baunilha', 5)], '⚫', '1 criança')
chart('leitura-graficos-01', ['Cores dos carros no parque'],
      [('⚪', 'Branco', 6), ('⚫', 'Preto', 4), ('🔴', 'Vermelho', 2), ('🔵', 'Azul', 3)], '🚗', '1 carro')
chart('leitura-graficos-02', ['Desporto preferido da turma'],
      [('⚽', 'Futebol', 7), ('🏊', 'Natação', 5), ('🤸', 'Ginástica', 5), ('🏀', 'Basquetebol', 2), ('🥋', 'Judo', 3)], '🟩', '1 criança')
chart('leitura-graficos-04', ['Lugar preferido para passear'],
      [('🏖️', 'Praia', 9), ('🌳', 'Parque', 6), ('🏔️', 'Serra', 4), ('🎡', 'Feira', 6), ('🏛️', 'Museu', 1)], '⚫', '1 criança')
chart('pictogramas-01', ['Animais de estimação da turma'],
      [('🐶', 'Cão', 5), ('🐱', 'Gato', 3), ('🐟', 'Peixe', 2)], '🙂', '1 menino')
chart('pictogramas-02', ['Como vens para a escola?'],
      [('🚗', 'Carro', 6), ('🚌', 'Autocarro', 4), ('🚶', 'A pé', 7), ('🚲', 'Bicicleta', 1)], '🧒', '1 criança')
chart('pictogramas-03', ['Cor preferida da turma'],
      [('🔵', 'Azul', 5), ('🔴', 'Vermelho', 8), ('🟢', 'Verde', 3), ('🟡', 'Amarelo', 4)], '❤️', '1 voto')
chart('pictogramas-04', ['Fruta comida ao lanche', 'esta semana'],
      [('', 'Segunda', 4), ('', 'Terça', 6), ('', 'Quarta', 2), ('', 'Quinta', 6), ('', 'Sexta', 5)], '🍎', '1 peça')
chart('conclusoes-01', ['Qual é o teu animal preferido?'],
      [('🐶', 'Cão', 8), ('🐱', 'Gato', 5), ('🐰', 'Coelho', 2)], '🙂', '1 criança')
chart('conclusoes-02', ['Qual é o teu legume preferido?'],
      [('🥕', 'Cenoura', 6), ('🥦', 'Brócolos', 2), ('🍅', 'Tomate', 9), ('🥒', 'Pepino', 3)], '⚫', '1 criança')
chart('conclusoes-03', ['Que jogo preferes no recreio?'],
      [('🏃', 'Apanhada', 7), ('🙈', 'Escondidas', 7), ('🪢', 'Saltar à corda', 4), ('⚽', 'Futebol', 5)], '🙂', '1 criança')
chart('conclusoes-04', ['Que bebida preferes ao lanche?'],
      [('🥛', 'Leite', 6), ('🧃', 'Sumo', 10), ('💧', 'Água', 8), ('🍵', 'Chá', 1)], '⚫', '1 criança')
chart('representacoes-02', ['Animal preferido da turma'],
      [('🐶', 'Cão', 6), ('🐱', 'Gato', 4), ('🐰', 'Coelho', 2), ('🐟', 'Peixe', 3)], '🙂', '1 menino')
