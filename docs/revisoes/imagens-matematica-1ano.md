# Imagens para as fichas — Matemática 1.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-09.

- **184 fichas** de Matemática do 1.º ano. Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- No 1.º ano os emojis nos enunciados são de propósito (ajudam a ler). Só receberam imagem as fichas em que o
  desenho em emojis era uma **tabela, um gráfico ou uma grelha**.
- **23 fichas** e **193 perguntas** receberam imagem. As **24 imagens** foram todas feitas **por código** (nenhuma com IA).

## Estado

| Grupo | Fichas | Perguntas | Imagens | Estado no staging |
|---|---|---|---|---|
| 1. Gráficos de pontos e pictogramas | 15 | 119 | 15 | ✅ publicadas |
| 2. Tabelas de contagem | 4 | 35 | 5 | ✅ publicadas |
| 3. Grelhas e figuras | 4 | 39 | 4 | ✅ publicadas |

Não há imagens provisórias em Matemática do 1.º ano. Falta levar as 23 fichas para **produção** (admin › Migração).

### Fichas de cada grupo

1. Gráficos de pontos 01, 02 e 04 · Leitura de gráficos: o que mais e menos se repete 01, 02 e 04 ·
   Pictogramas (correspondência um para um) 01–04 · Conclusões e apresentação oral de um estudo 01–04 ·
   Representações múltiplas (desenhos, esquemas, tabelas) 02
2. Tabelas de contagem 01, 02 e 04 · Representações múltiplas (desenhos, esquemas, tabelas) 04
3. Posição e localização (à frente, atrás, entre…) 03 e 04 · Figuras congruentes 03 ·
   Composição e decomposição de figuras planas 04

### O que foi feito nas fichas publicadas

- As respostas de todas as perguntas com imagem foram verificadas antes de gerar: estavam todas certas.
- A imagem substitui a tabela em emojis do texto da ficha, que ficou com uma frase curta
  (ex.: «Observa o gráfico da estação do ano preferida (cada ⚫ = 1 criança).»). Os enunciados e os emojis
  das perguntas ficaram como estavam.
- Só as perguntas que usam os dados receberam imagem. As perguntas gerais (ex.: «Num estudo, o que se faz primeiro?»)
  ficaram sem imagem.
- Tabelas de contagem 02 (q3, «Que registo mostra o número 6?»): as opções eram tracinhos escritos; passaram a
  «Registo A», «Registo B» e «Registo C», que estão numa imagem própria (a resposta certa continua a ser a).
- Posição e localização 03: o texto deixou de dizer onde está cada objeto (dava a resposta); a estante está na imagem.
- Figuras congruentes 03: as figuras A–E só estavam descritas por palavras; agora estão desenhadas no papel quadriculado,
  **todas da mesma cor** (a q7 tem «tem outra cor» como opção errada).

### Ficaram em emojis (de propósito)

Fitas para comparar comprimentos (as opções são as próprias fitas), sequências e regularidades, filas numa só linha
(Posição e localização 01 e 02), 🟦 = 10 e 🟨 = 1, calendário, Gráficos de pontos 03 e Leitura de gráficos 03
(a criança faz a contagem a partir da lista) e os tracinhos nas opções de Tabelas de contagem 03 e Representações múltiplas 02.

## Gerar as imagens outra vez

Scripts na pasta [imagens-matematica-1ano/](imagens-matematica-1ano/). Precisam de Python com `matplotlib` e dos
emojis do **Noto Emoji** (Google, licença Apache 2.0). Não usar os emojis da Apple (têm direitos de autor) nem a
fonte Noto que vem com o Flutter (é antiga e não tem 🧸 🧩 🪁 🧒 🟢 🟡 🪢 🧃).

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
python3 docs/revisoes/imagens-matematica-1ano/baixar_emojis.py /tmp/emojis      # 66 PNG de 512 px
/tmp/venv/bin/python docs/revisoes/imagens-matematica-1ano/gerar_graficos_1ano.py <pasta> /tmp/emojis   # 15 imagens
/tmp/venv/bin/python docs/revisoes/imagens-matematica-1ano/gerar_tracinhos_1ano.py <pasta> /tmp/emojis  # 5 imagens
/tmp/venv/bin/python docs/revisoes/imagens-matematica-1ano/gerar_figuras_1ano.py <pasta> /tmp/emojis    # 4 imagens
```

As imagens saem em PNG 1024 × 1024, iguais (byte a byte) às que estão no staging.

- `baixar_emojis.py`: descarrega os emojis usados de github.com/googlefonts/noto-emoji (pasta `2D/png/512`).
- `gerar_graficos_1ano.py`: gráficos de pontos e pictogramas; cada linha tem o emoji e o nome da categoria,
  os símbolos alinhados e a legenda «cada ⚫ = 1 criança».
- `gerar_tracinhos_1ano.py`: tabelas de contagem (Resposta / Contagem; o 5.º tracinho corta os 4 anteriores)
  e os registos A, B e C de Tabelas de contagem 02.
- `gerar_figuras_1ano.py`: estante, mapa do recreio, figuras no papel quadriculado e a figura do Leo (2 filas de 3).
- `png/`: as 24 imagens geradas (não vão para o git). No staging estão em
  `question-images/matematica/1/<grupo>/<nome>-20261209-codigo.png`, com `<grupo>` = `graficos`, `tracinhos` ou `figuras`.
