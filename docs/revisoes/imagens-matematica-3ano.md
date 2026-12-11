# Imagens para as fichas — Matemática 3.º ano

Levantamento no **staging** em 2026-12-04; imagens feitas e publicadas entre 2026-12-07 e 2026-12-09.

- **205 fichas** de Matemática do 3.º ano. Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- As perguntas que precisavam de imagem tinham o **desenho feito com emojis ou caracteres** (▇, ⬛🟧⬜🟥, mapas em lista).
- **28 fichas** e **163 perguntas** receberam imagem.

## Estado

| Grupo | Fichas | Perguntas | Imagens | Estado no staging |
|---|---|---|---|---|
| Gráficos e infográficos | 10 | 88 | 10 (8 por código + 2 tuas) | ✅ publicadas |
| Figuras em quadradinhos | 14 | 47 | 47 por código | ✅ publicadas |
| Mapas com quadrículas | 4 | 28 | 4 feitas com IA (verificadas) | ✅ publicadas |

Já não há imagens provisórias em Matemática do 3.º ano. Falta levar as 28 fichas para **produção** (admin › Migração).

### O que foi feito nas fichas publicadas

- A imagem substitui o desenho em emojis: os enunciados ficaram só com a pergunta e o texto das fichas
  de gráficos ficou com uma frase curta (ex.: «Observa o gráfico dos livros lidos num mês.»).
- Reflexão: «eixo 🟥» passou a «eixo vermelho» e a legenda do texto passou a falar em quadradinhos azuis e linha vermelha.
- Análise crítica de gráficos 02 e 03 ficaram com as imagens feitas com IA (estavam certas). As outras foram refeitas por código.
- Mapas: o texto das fichas deixou de listar a posição de cada objeto (dava a resposta); ficou só a explicação
  das colunas e das linhas. As perguntas que dizem uma posição (ex.: «Estás na fonte ⛲ (C3)…») ficaram como estavam.

### Problemas encontrados nas imagens feitas com IA

- **Área por enquadramento 01–03:** a mesma imagem foi colada em todas as perguntas da ficha, mas cada pergunta tem uma
  figura diferente. Mesmo onde a grelha coincidia, o contorno entrava nos quadradinhos brancos (mudava a resposta).
- **Análise crítica de gráficos 04:** a Rita tinha 7 maçãs em vez de 6 (35 kg em vez de 30 — e 35 kg é uma opção errada).
- Regra: **imagens com contagens, grelhas ou posições exatas fazem-se por código**, nunca com IA.

## Gerar as imagens outra vez

Scripts e imagens na pasta [imagens-matematica-3ano/](imagens-matematica-3ano/). Precisam de Python com
`matplotlib` (e `numpy` + `scipy` para as áreas). Cada um recebe a pasta de saída e gera PNG 1024 × 1024:

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install numpy scipy matplotlib
/tmp/venv/bin/python docs/revisoes/imagens-matematica-3ano/gerar_area.py <pasta>      # 10 imagens
/tmp/venv/bin/python docs/revisoes/imagens-matematica-3ano/gerar_figuras.py <pasta>   # 37 imagens
/tmp/venv/bin/python docs/revisoes/imagens-matematica-3ano/gerar_graficos.py <pasta>  # 8 imagens
```

- `grelhas.json`: os enunciados originais com o desenho em emojis (já não estão nas fichas); é daqui que saem as figuras.
- `grids.py`: lê os desenhos em emojis (⬛ pintado, ⬜ vazio, 🟧 em parte, 🟥 eixo; figuras A/B/C).
- `gerar_area.py`: desenha a grelha e um contorno curvo e **verifica cada quadradinho**: ⬛ todo dentro, 🟧 só em parte,
  ⬜ fora. Quando um ⬛ e um ⬜ se tocam na diagonal, a curva passa pelo canto (só toca num ponto).
- `gerar_figuras.py`: figuras equivalentes, reflexão e rotação. Todos os quadradinhos da imagem têm o mesmo tamanho;
  as opções ficam lado a lado ou umas por baixo das outras, conforme der quadradinhos maiores.
- `gerar_graficos.py`: pictogramas, gráfico de barras e infográficos. **O total (23) e a conclusão do Infográfico 04
  estão errados de propósito** — as perguntas pedem para os encontrar.
- `png/`: as 55 imagens geradas. No staging estão em `question-images/matematica/3/<ficha>/<pergunta>-20261207-codigo.png`
  (figuras) e `question-images/matematica/3/graficos/<nome>-20261207-codigo.png` (gráficos).

Antes de gerar, as respostas das 47 perguntas com figuras em quadradinhos foram **verificadas por código**: estavam todas certas.

---

## Mapas com quadrículas — 4 imagens

Feitas com IA (a mesma imagem em todas as perguntas da ficha) e **verificadas** em 2026-12-09: cada objeto está na quadrícula certa.

| Ficha | Posições na imagem |
|---|---|
| Coordenadas no plano e mapas - 01 (sala) | livros A1 · planta C2 · mochila B3 · computador D4 |
| Coordenadas no plano e mapas - 02 (parque) | lago A2 · escorrega B4 · fonte C3 · casas de banho D5 · gelados E1 |
| Coordenadas no plano e mapas - 03 (aldeia) | casa da Rita B1 · escola B5 · mercado D2 · igreja D5 · centro de saúde F2 · seta do norte |
| Coordenadas no plano e mapas - 04 (tesouro) | barco A1 · palmeira C2 · caranguejo B4 · tesouro D5 · rocha E3 |

No mapa 04 faltam as linhas da borda esquerda e de cima da grelha; lê-se bem na mesma.

Prompts usados (para refazer algum mapa):

### 1. Coordenadas no plano e mapas - 01

- **Perguntas:** todas (q1, q2, q3, q4, q5)
- **Prompt:** Mapa visto de cima, desenhado sobre uma quadrícula de 4 colunas por 4 linhas, com linhas da grelha bem visíveis. Letras A, B, C, D por baixo das colunas, da esquerda para a direita; números 1 a 4 à esquerda das linhas, de baixo para cima (o 1 é a linha de baixo). Chão de uma sala de aula em tons suaves. Cada objeto ocupa uma só quadrícula, bem ao centro: uma pilha de livros em A1; uma planta num vaso em C2; uma mochila em B3; um computador em D4. As outras quadrículas ficam vazias (só o fundo). Não escrever as coordenadas nos objetos.
- **Texto na imagem:** «A  B  C  D  1  2  3  4»
- **Texto alternativo:** Mapa em quadrícula, colunas A a D e linhas 1 a 4: uma pilha de livros em A1, uma planta num vaso em C2, uma mochila em B3, um computador em D4.

### 2. Coordenadas no plano e mapas - 02

- **Perguntas:** todas (q1, q2, q3, q4, q5, q6, q7, q8, q9)
- **Prompt:** Mapa visto de cima, desenhado sobre uma quadrícula de 5 colunas por 5 linhas, com linhas da grelha bem visíveis. Letras A, B, C, D, E por baixo das colunas, da esquerda para a direita; números 1 a 5 à esquerda das linhas, de baixo para cima (o 1 é a linha de baixo). Um parque com relva verde. Cada objeto ocupa uma só quadrícula, bem ao centro: um escorrega em B4; uma fonte em C3; uma banca de gelados em E1; um lago pequeno com um pato em A2; casas de banho em D5. As outras quadrículas ficam vazias (só o fundo). Não escrever as coordenadas nos objetos.
- **Texto na imagem:** «A  B  C  D  E  1  2  3  4  5»
- **Texto alternativo:** Mapa em quadrícula, colunas A a E e linhas 1 a 5: um escorrega em B4, uma fonte em C3, uma banca de gelados em E1, um lago pequeno com um pato em A2, casas de banho em D5.

### 3. Coordenadas no plano e mapas - 03

- **Perguntas:** todas (q1, q2, q3, q4, q5, q6, q7, q8, q9)
- **Prompt:** Mapa visto de cima, desenhado sobre uma quadrícula de 6 colunas por 6 linhas, com linhas da grelha bem visíveis. Letras A, B, C, D, E, F por baixo das colunas, da esquerda para a direita; números 1 a 6 à esquerda das linhas, de baixo para cima (o 1 é a linha de baixo). Uma aldeia com ruas e relva. Cada objeto ocupa uma só quadrícula, bem ao centro: a escola em B5; a igreja em D5; o centro de saúde (cruz vermelha) em F2; a casa da Rita em B1; o mercado (banca com toldo) em D2. As outras quadrículas ficam vazias (só o fundo). Não escrever as coordenadas nos objetos. No canto de cima, à direita, fora da grelha, uma seta a apontar para cima com a letra N (norte); não mostrar os outros pontos cardeais.
- **Texto na imagem:** «A  B  C  D  E  F  1  2  3  4  5  6 N»
- **Texto alternativo:** Mapa em quadrícula, colunas A a F e linhas 1 a 6: a escola em B5, a igreja em D5, o centro de saúde (cruz vermelha) em F2, a casa da Rita em B1, o mercado (banca com toldo) em D2.

### 4. Coordenadas no plano e mapas - 04

- **Perguntas:** todas (q1, q2, q3, q4, q5, q6, q7, q8, q9, q10)
- **Prompt:** Mapa visto de cima, desenhado sobre uma quadrícula de 5 colunas por 5 linhas, com linhas da grelha bem visíveis. Letras A, B, C, D, E por baixo das colunas, da esquerda para a direita; números 1 a 5 à esquerda das linhas, de baixo para cima (o 1 é a linha de baixo). Uma ilha do tesouro com areia e mar à volta. Cada objeto ocupa uma só quadrícula, bem ao centro: um barco à vela em A1; uma palmeira em C2; uma rocha em E3; um caranguejo em B4; um baú do tesouro com um diamante em D5. As outras quadrículas ficam vazias (só o fundo). Não escrever as coordenadas nos objetos.
- **Texto na imagem:** «A  B  C  D  E  1  2  3  4  5»
- **Texto alternativo:** Mapa em quadrícula, colunas A a E e linhas 1 a 5: um barco à vela em A1, uma palmeira em C2, uma rocha em E3, um caranguejo em B4, um baú do tesouro com um diamante em D5.

## Fora deste levantamento

- Diagrama de caule e folhas 01–03: em texto já se lê bem (opcional).
- Tabelas de frequências e de variação, padrões e sequências em emojis, relógios descritos por palavras: funcionam sem imagem.
