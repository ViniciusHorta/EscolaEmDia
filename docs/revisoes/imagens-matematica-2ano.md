# Imagens para as fichas — Matemática 2.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-09.

- **217 fichas** de Matemática do 2.º ano. Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- As perguntas que precisavam de imagem tinham o **desenho feito com emojis ou caracteres** (barras em 🟩, tracinhos
  «|||||», plantas em lista, tiras de frações, blocos de centenas/dezenas/unidades).
- **37 fichas** e **204 perguntas** receberam imagem. As **45 imagens** foram todas feitas **por código** (nenhuma com IA).

## Estado

| Grupo | Fichas | Perguntas | Imagens | Estado no staging |
|---|---|---|---|---|
| 1. Gráficos de barras e pictogramas | 10 | 81 | 10 | ✅ publicadas |
| 2. Plantas, itinerário e diagramas de Carroll | 6 | 48 | 6 | ✅ publicadas |
| 3. Tracinhos e tabelas de frequências | 8 | 37 | 16 | ✅ publicadas |
| 4. Áreas, perímetro, frações, blocos e cubos | 13 | 38 | 13 | ✅ publicadas |

Não há imagens provisórias em Matemática do 2.º ano. Falta levar as 37 fichas para **produção** (admin › Migração).

### Fichas de cada grupo

1. Gráficos de barras 01–04 · Interpretação de dados e conclusões 02 · Pictogramas (correspondência um para vários) 01–04 ·
   Poster para comunicar um estudo 03
2. Diagramas de Carroll 01 e 03 · Itinerários: quarto de volta, meia volta, volta completa 02 · Plantas de espaços conhecidos 02–04
3. Tabela de frequências absolutas 01–04 · Recolha de dados: fontes primárias e métodos 01–04
4. Área com unidades não convencionais 01 e 03 · Perímetro 04 · Comparação de frações unitárias 03 ·
   Frações: metade e quartos da unidade 03 · Numerador e denominador 02–04 · Leitura e representação de números até 1000 01–03 ·
   Quadrado e retângulo 03 · Vistas de sólidos (cima, frente e lado) 03

### O que foi feito nas fichas publicadas

- As respostas de todas as perguntas com imagem foram verificadas antes de gerar: estavam todas certas.
- A imagem substitui o desenho em emojis. O texto das fichas ficou com uma frase curta
  (ex.: «Observa a tira dividida em 4 partes iguais.») e os enunciados ficaram só com a pergunta
  (ex.: «🟨🟨🟨🟨🟨⬜ A parte pintada é 1/6.» passou a «A parte pintada da tira é 1/6.»).
- Só as perguntas sobre a figura da ficha receberam imagem. As que descrevem outra figura por palavras
  (ex.: «Qual é o perímetro de uma fila de 5 🟩?») ficaram como estavam.
- Plantas de espaços conhecidos 03: saiu do texto a frase «A porta de entrada 🚪 fica na sala» (dava a resposta).
- Recolha de dados 02 (q10) e 03 (q5): as opções eram os registos desenhados em tracinhos; passaram a
  «Registo A», «Registo B» e «Registo C», que estão na imagem (a resposta certa é a mesma letra).
- Vistas de sólidos 03: a imagem mostra as duas construções em perspetiva, **sem as vistas** (é isso que as perguntas pedem).

### Ficaram em emojis (de propósito)

Sequências, números ordinais, disposições retangulares da multiplicação, dobros, tabelas de regularidades,
listas para a moda e Poster para comunicar um estudo 02 e 04: o desenho em emojis faz parte da pergunta e lê-se bem.

## Gerar as imagens outra vez

Scripts na pasta [imagens-matematica-2ano/](imagens-matematica-2ano/). Precisam de Python com `matplotlib`.
Cada um recebe a pasta de saída e gera PNG 1024 × 1024 (iguais, byte a byte, aos que estão no staging):

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
/tmp/venv/bin/python docs/revisoes/imagens-matematica-2ano/gerar_graficos_2ano.py <pasta>   # 10 imagens (grupo 1)
/tmp/venv/bin/python docs/revisoes/imagens-matematica-2ano/gerar_plantas_2ano.py <pasta>    # 6 imagens (grupo 2)
/tmp/venv/bin/python docs/revisoes/imagens-matematica-2ano/gerar_tracinhos_2ano.py <pasta>  # 16 imagens (grupo 3)
/tmp/venv/bin/python docs/revisoes/imagens-matematica-2ano/gerar_figuras_2ano.py <pasta>    # 13 imagens (grupo 4)
```

- `gerar_graficos_2ano.py`: gráficos de barras e pictogramas com os valores exatos dos enunciados; os símbolos imitam
  os emojis usados nas perguntas.
- `gerar_plantas_2ano.py`: plantas (casa, escola, sala, quarto…) em quadrícula com legenda, o itinerário e os diagramas de Carroll.
- `gerar_tracinhos_2ano.py`: registos com tracinhos (o 5.º tracinho corta os 4 anteriores) e tabelas com as colunas
  Resposta / Contagem / Frequência; o valor que a pergunta pede aparece como «?» a vermelho.
- `gerar_figuras_2ano.py`: figuras em quadradinhos (área e perímetro), tiras de frações, blocos (placas de centenas,
  barras de dezenas, cubinhos de unidades), a fila de 3 quadrados e as construções com cubos.
- `png/`: as 45 imagens geradas (não vão para o git). No staging estão em
  `question-images/matematica/2/<grupo>/<nome>-20261209-codigo.png`, com `<grupo>` = `graficos`, `plantas`,
  `tracinhos` ou `figuras`.
