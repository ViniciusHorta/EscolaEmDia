# Imagens para as fichas — Matemática 4.º ano

Levantamento no **staging** (última versão de cada ficha) em 2026-11-28.

- **173 fichas** de Matemática do 4.º ano revistas. **Nenhuma tem imagem** ainda.
- O app aceita **uma imagem por pergunta** (enviada no admin, no editor da ficha). A mesma imagem pode ser
  anexada a várias perguntas da mesma ficha. As opções de escolha múltipla não levam imagem.

## Como usar

1. **Gráficos, diagramas e figuras geométricas → gerar por código** (SVG exportado para PNG), não com IA.
   Os geradores de imagem erram números, escalas e medidas. Aqui os valores têm de estar exatos.
2. **Cenas e objetos** (pizas, moedas, tenda, relógio, mapa) → podem ser geradas com IA, com o **estilo base**.
3. Formato: PNG, JPG ou WEBP, **quadrado (1024 × 1024)**, até ~500 KB.
4. No admin, abre a ficha, envia a imagem na(s) pergunta(s) indicada(s) e preenche o **texto alternativo**.
5. Depois de anexar, **retira do texto da ficha o desenho em caracteres** (▇, 🟦, |) que a imagem substitui.
   Deixa só o título (ex.: «Fruta preferida do 4.º A»).
6. **Não dar a resposta na imagem.** Ex.: em «Quantos eixos de simetria tem…», a figura vai **sem** eixos
   desenhados. Em «Rodando 86 meia volta, que número se lê?», mostra-se só o 86.

### Estilo base (para as imagens feitas com IA)

> Ilustração didática para crianças de 9 anos. Desenho simples e limpo, cores suaves, contornos nítidos,
> fundo branco ou muito simples. Elemento principal grande e ao centro. Sem texto, sem letras, sem números,
> sem logótipos nem marcas. Formato quadrado 1:1. Deve ler-se bem num ecrã de telemóvel.

### Estilo dos gráficos (por código)

- Fundo branco, eixo vertical **a começar em 0** (exceto onde se indica o contrário), linhas de grelha suaves.
- Duas séries: azul (🟦) e laranja (🟧), com legenda.
- Nos **pictogramas** (perguntas que falam em «▇»), cada barra é feita de **quadradinhos separados**, e a
  legenda diz quanto vale cada um. As perguntas contam quadradinhos, por isso não podem ser barras lisas.

Legenda: ✅ publicada · 📝 rascunho

---

## Prioridade alta — 17 imagens (+1 opcional)

**Geradas em 2026-11-28** na pasta [imagens-matematica-4ano/](imagens-matematica-4ano/), em PNG 1024 × 1024.
O número no nome do ficheiro é o número do item abaixo (ex.: `07-barras-justapostas-03.png` = item 7).
Para as voltar a gerar: `python3 gerar_imagens.py <pasta>` (cria os SVG) e depois converter para PNG
(ex.: Chrome em modo headless, janela de 1024 × 1024).

Gráficos e diagramas que hoje estão desenhados com caracteres. No telemóvel podem desalinhar e ficar difíceis
de ler.

### Análise crítica de gráficos dos media

**1. Ficha 01 ✅** · perguntas **q1–q5**
- Gráfico de barras «Venda de gelados» com **eixo a começar em 900** (é o objetivo da ficha: o gráfico engana).
  Marcas no eixo: 900, 920, 940, 960, 980, 1 000.
- Junho = 920 · Julho = 1 000. A barra de julho tem de ficar **5 vezes** mais alta do que a de junho (q2).
- Título da notícia por cima: «Venda de gelados explode em julho!»
- **Texto alternativo:** Gráfico de barras com o eixo a começar em 900: junho 920 gelados, julho 1 000.

**2. Ficha 02 ✅** · perguntas **q1–q3, q7, q8**
- Barras: Cães 8 · Gatos 7 · Peixes 5. Título: «Os cães são o animal preferido dos portugueses!»
- Nota por baixo: «Inquérito a 20 pessoas da mesma rua».
- **Texto alternativo:** Gráfico de barras: cães 8 votos, gatos 7, peixes 5, num inquérito a 20 pessoas.

**3. Ficha 03 ✅** · perguntas **q1, q3–q6, q10**
- Pictograma do museu, cada ■ = 1 000 visitantes: 2021 = 4 ■ · 2022 = 6 ■ · 2023 = 9 ■ · 2024 = 7 ■.
- Título: «Museu bate recorde em 2024!»
- **Texto alternativo:** Visitantes do museu: 4 000 em 2021, 6 000 em 2022, 9 000 em 2023 e 7 000 em 2024.

**4. Ficha 04 ✅** · perguntas **q1–q6**
- Dois pictogramas lado a lado, **com escalas diferentes** (é o objetivo da ficha):
  - Gráfico A (cada ■ = 1 livro): Turma A = 6 ■
  - Gráfico B (cada ■ = 2 livros): Turma B = 5 ■
- **Texto alternativo:** Dois gráficos: Turma A com 6 quadrados de 1 livro; Turma B com 5 quadrados de 2 livros.

### Gráficos de barras justapostas

Barras lado a lado, 🟦 e 🟧, cada ■ = 1 (exceto a ficha 04).

**5. Ficha 01 ✅** · perguntas **q1–q6** · 🟦 Rapazes · 🟧 Raparigas

| Fruta | Rapazes | Raparigas |
|---|---|---|
| Maçã | 5 | 3 |
| Banana | 2 | 4 |
| Laranja | 4 | 4 |
| Morango | 3 | 6 |

- **Texto alternativo:** Gráfico de barras justapostas com frutas (maçã, banana, laranja, morango) e preferências de rapazes (azul) e raparigas (laranja).

**6. Ficha 02 ✅** · perguntas **q1–q10** · 🟦 4.º A · 🟧 4.º B · «Livros lidos por turma»

| Mês | 4.º A | 4.º B |
|---|---|---|
| Janeiro | 7 | 5 |
| Fevereiro | 4 | 6 |
| Março | 8 | 8 |
| Abril | 6 | 9 |

- **Texto alternativo:** Gráfico de barras justapostas: livros lidos pela turma 4.º A (azul) e 4.º B (laranja) de janeiro a abril.

**7. Ficha 03 ✅** · perguntas **q1–q11** · 🟦 2025 · 🟧 2026 · «Como vêm os alunos do 4.º D para a escola?»

| Transporte | 2025 | 2026 |
|---|---|---|
| A pé | 6 | 9 |
| Carro | 12 | 8 |
| Autocarro | 5 | 4 |
| Bicicleta | 2 | 4 |

- **Texto alternativo:** Gráfico de barras justapostas: transportes usados (a pé, carro, autocarro, bicicleta) em 2025 (azul) e 2026 (laranja).

**8. Ficha 04 ✅** · perguntas **q1–q12** · 🟦 4.º A · 🟧 4.º B · **cada ■ = 2 garrafas** (pictograma: q6 e q10 contam ■)

| Semana | 4.º A (■) | 4.º B (■) |
|---|---|---|
| Semana 1 | 6 | 4 |
| Semana 2 | 8 | 9 |
| Semana 3 | 5 | 7 |
| Semana 4 | 10 | 8 |

- **Texto alternativo:** Pictograma de barras justapostas: garrafas recolhidas em 4 semanas pela turma 4.º A (azul) e 4.º B (laranja), cada quadrado vale 2 garrafas.

### Interpretação de dados e conclusões

A ficha 03 é uma tabela e fica bem em texto.

**9. Ficha 01 ✅** · perguntas **q1–q5** · «Fruta preferida no 4.º B»: Maçã 6 · Banana 4 · Laranja 8 · Pera 2
- **Texto alternativo:** Gráfico de barras: preferência de frutas no 4.º B (maçã 6 votos, banana 4, laranja 8, pera 2).

**10. Ficha 02 ✅** · perguntas **q1–q10** · «Minutos de leitura do Tomás», cada ■ = 5 minutos:
Seg 15 (3 ■) · Ter 25 (5 ■) · Qua 15 (3 ■) · Qui 30 (6 ■) · Sex 10 (2 ■)
- **Texto alternativo:** Pictograma: minutos de leitura do Tomás de segunda a sexta, cada quadrado vale 5 minutos.

**11. Ficha 04 ✅** · perguntas **q1–q10** · «Garrafas recolhidas para reciclar», cada ■ = 10 garrafas:
Jan 40 · Fev 60 · Mar 50 · Abr 80 · Mai 90
- **Texto alternativo:** Pictograma: garrafas recolhidas para reciclar de janeiro a maio, cada quadrado vale 10 garrafas.

### Diagramas de caule-e-folhas duplos

Desenhar como tabela de 3 colunas, com o caule ao centro e uma linha vertical de cada lado. As folhas da
esquerda leem-se **da direita para a esquerda**. Incluir a chave «Lê-se: …» por baixo.

**12. Ficha 01 ✅** · perguntas **q1–q6** · «Pontos num jogo de cestos»
```
Equipa Azul | Caule | Equipa Verde
      8 5 2 |   1   | 0 4
      3 3 1 |   2   | 2 5 7
        4 0 |   3   | 1 3 6
Lê-se: 3 | 2 | 2 → 23 na Equipa Azul e 22 na Equipa Verde.
```
- **Texto alternativo:** Diagrama de caule-e-folhas duplo: pontos de duas equipas (Azul e Verde) num jogo de cestos.

**13. Ficha 02 ✅** · perguntas **q1–q10** · «Pontos num jogo de tabuada (0 a 50)»
```
   4.º A | Caule | 4.º B
       8 |   1   | —
   7 5 3 |   2   | 1 6 9
 8 4 1 1 |   3   | 3 6 6 6
   7 5 2 |   4   | 0 1 4 8
       — |   5   | 0
Lê-se: 2 | 4 | 1 → 42 no 4.º A e 41 no 4.º B.
```
- **Texto alternativo:** Diagrama de caule-e-folhas duplo: pontos de tabuada de duas turmas (4.º A e 4.º B).

**14. Ficha 03 ✅** · perguntas **q1–q10** · «Alturas dos alunos do 4.º C, em cm»
```
  Rapazes | Caule | Raparigas
      8 4 |  12   | 2 6 7
9 5 5 3 1 |  13   | 0 2 6 8 8
    7 5 2 |  14   | 1
        — |  15   | 0
Lê-se: 8 | 12 | 2 → 128 cm (rapaz) e 122 cm (rapariga).
```
- **Texto alternativo:** Diagrama de caule-e-folhas duplo: alturas dos alunos do 4.º C em cm, comparando rapazes e raparigas.

**15. Ficha 04 ✅** · perguntas **q1–q11** · «Temperaturas máximas em 12 dias de maio, em °C»
```
                   Faro | Caule | Bragança
                      — |   0   | 8 9
                      9 |   1   | 1 2 2 4 5 5 5 7 9
8 7 6 5 4 4 4 3 2 2 1   |   2   | 1
Lê-se: 9 | 1 | 1 → 19 °C em Faro e 11 °C em Bragança. No caule 0, a folha 8 lê-se 8 °C.
```
- **Texto alternativo:** Diagrama de caule-e-folhas duplo: temperaturas máximas em dois locais (Faro e Bragança) durante 12 dias de maio.

### Outros

**16. Prever termos de sequências pictóricas - 03 ✅** · perguntas **q1–q4, q7, q9**
- Três figuras, de cima para baixo: mesas quadradas em fila com cadeiras à volta.
  - Figura 1: 1 mesa, 4 cadeiras (1 em cima, 1 em baixo, 1 de cada ponta)
  - Figura 2: 2 mesas, 6 cadeiras · Figura 3: 3 mesas, 8 cadeiras
- Rótulos «Figura 1», «Figura 2», «Figura 3».
- **Texto alternativo:** Mesas em fila: 1 mesa com 4 cadeiras, 2 mesas com 6 cadeiras, 3 mesas com 8 cadeiras.

**17. Retas paralelas e perpendiculares - 03 ✅** · perguntas **q1–q3, q9, q10** (pode ser com IA)
- Mapa simples visto de cima: duas ruas paralelas na horizontal (uma **azul**, uma **verde**) e uma rua
  **amarela** na vertical, a cruzar as duas em ângulo reto. Casas e árvores pequenas nos quarteirões.
- Sem nomes escritos: as ruas distinguem-se pela cor.
- **Texto alternativo:** Mapa com a Rua Azul e a Rua Verde paralelas, cruzadas em ângulo reto pela Rua Amarela.

**18. Decimais e percentagens de referência - 04 ✅** · q1–q2 — *opcional*: barra de 10 partes, 5 pintadas
(hoje em 🟩⬜, já se lê bem).

---

## Prioridade média — geometria

A criança tem de imaginar a figura. Desenhar por código, **sem nomes nem medidas que deem a resposta**.

**Geradas em 2026-12-03** na pasta [imagens-matematica-4ano-media/](imagens-matematica-4ano-media/) (41 imagens,
PNG 1024 × 1024). O nome diz o tema, a ficha e a pergunta: `20-rotacao-04-q10-relogio-12-ao-9.png` = Simetria de
rotação - 04, pergunta q10. Para as voltar a gerar: `python3 gerar_imagens_media.py <pasta_svg>`.

- As que estavam marcadas «(IA)» (estrela-do-mar, tenda, compasso, moedas) também foram feitas por código.
- **Quadriláteros 01 · q7:** o paralelogramo vai **sem** setas nos lados paralelos. As setas davam a resposta.
- **Rotação 04 · q10:** a seta vai do 12 ao 9 **no sentido dos ponteiros** (três quartos de volta), como diz o enunciado.
- **Compasso (Círculo 02 · q8):** mostra o compasso a desenhar uma circunferência, sem régua, para não mostrar a abertura de 4 cm.

### Simetria de reflexão: eixos de simetria (figuras sem eixos desenhados)
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 01 | 01 | q1 | Quadrado | Um quadrado. |
| 02 | 01 | q3 | Letras H, F e T | As letras H, F e T. |
| 03 | 01 | q5 | Triângulo equilátero | Um triângulo com os três lados iguais. |
| 04 | 02 | q3 | Letras L, M e N | As letras L, M e N. |
| 05 | 02 | q8 | Losango (não quadrado) | Um losango mais alto do que largo. |
| 06 | 02 | q9 | Hexágono regular | Um hexágono com os seis lados iguais. |
| 07 | 03 | q8 | Pentágono regular | Um pentágono com os cinco lados iguais. |
| 08 | 03 | q10 | Dois quadrados iguais lado a lado | Dois quadrados iguais encostados, a formar um retângulo. |
| 09 | 04 | q2 | Sinal + com 4 braços iguais | Um sinal de mais com os quatro braços iguais. |
| 10 | 04 | q6 | Octógono regular (sinal STOP sem texto) | Um octógono vermelho com os oito lados iguais, como um sinal STOP. |
| 11 | 04 | q7 | Paralelogramo sem ângulos retos | Um paralelogramo inclinado, com lados de comprimentos diferentes. |
| 12 | 04 | q10 | Estrela-do-mar de 5 braços | Uma estrela-do-mar cor de laranja com cinco braços iguais. |

### Simetria de rotação (90º e 180º)
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 13 | 01 | q1 | Retângulo 6×3, quadrado e triângulo isósceles, lado a lado | Um retângulo comprido, um quadrado e um triângulo, lado a lado. |
| 14 | 02 | q6 | Relógio com seta curva do 12 ao 6 | Relógio com o ponteiro dos minutos no 12 e uma seta curva do 12 até ao 6. |
| 15 | 03 | q2 | Letras A, S e L | As letras A, S e L. |
| 16 | 03 | q5 | Losango (não quadrado) | Um losango mais alto do que largo. |
| 17 | 03 | q8 | Número 86 com seta de meia volta (**não** mostrar o resultado) | O número 86 com uma seta curva de meia volta. |
| 18 | 04 | q4 | Porta retangular, cata-vento de 4 pás e seta ➡️ | Uma porta, um cata-vento com quatro pás iguais e uma seta. |
| 19 | 04 | q6 | Paralelogramo | Um paralelogramo inclinado. |
| 20 | 04 | q10 | Relógio com seta curva do 12 ao 9 | Relógio com o ponteiro das horas no 12 e uma seta curva, no sentido dos ponteiros, do 12 até ao 9. |

### Sólidos – planificações de prismas e pirâmides
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 21 | 01 | q1 | Planificação: 1 quadrado + 4 triângulos | Planificação com um quadrado ao centro e um triângulo em cada lado. |
| 22 | 01 | q3 | Planificação: 2 triângulos + 3 retângulos | Planificação com três retângulos em fila e um triângulo em cima e outro em baixo. |
| 23 | 01 | q8 | 6 quadrados em fila (planificação que **não** fecha um cubo) | Seis quadrados iguais, todos em fila. |
| 24 | 01 | q10 | Planificação: 1 hexágono + 6 triângulos | Planificação com um hexágono ao centro e um triângulo em cada lado. |
| 25 | 02 | q3 | Planificação: 2 pentágonos + 5 retângulos | Planificação com cinco retângulos em fila e um pentágono em cima e outro em baixo. |
| 26 | 02 | q10 | Planificação: 4 triângulos iguais | Um triângulo grande dividido em quatro triângulos iguais. |
| 27 | 03 | q1 | Tenda com forma de prisma triangular | Uma tenda de campismo cor de laranja, com a frente em triângulo. |

### Círculo e circunferência: raio e diâmetro
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 28 | 01 | q1 | Circunferência com o centro marcado (ponto sem nome) | Uma circunferência com um ponto marcado no meio. |
| 29 | 02 | q1 | Uma circunferência (só a linha) ao lado de um círculo (pintado) | À esquerda, só a linha redonda; à direita, uma figura redonda toda pintada de azul. |
| 30 | 02 | q8 | Compasso a desenhar uma circunferência | Um compasso aberto, com o bico espetado no papel, a desenhar uma linha curva. |
| 31 | 03 | q10 | Duas moedas iguais encostadas em linha | Duas moedas iguais encostadas uma à outra, lado a lado. |
| 32 | 04 | q2 | Circunferência com um raio e um diâmetro traçados (sem nomes) | Uma circunferência com dois segmentos: um azul que a atravessa pelo centro e um laranja que vai do centro até à linha. |
| 33 | 04 | q10 | Prato redondo dentro de uma caixa quadrada, a tocar nos lados | Um prato redondo dentro de uma caixa quadrada, a tocar nos quatro lados. |

### Quadriláteros: classificação hierárquica
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 34 | 01 | q7 | Paralelogramo (sem setas: davam a resposta) | Um paralelogramo inclinado. |
| 35 | 01 | q8 | Trapézio | Um trapézio, mais largo em baixo do que em cima. |
| 36 | 03 | q2 | Losango, triângulo e trapézio | Um losango, um triângulo e um trapézio, lado a lado. |

### Retas paralelas e perpendiculares
| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 37 | 02 | q1 | Letra T | A letra T. |
| 38 | 02 | q5 | Letras V, E e L | As letras V, E e L. |
| 39 | 04 | q6 | Relógio às 3 h | Relógio a marcar 3 horas. |
| 40 | 04 | q7 | Relógio às 6 h | Relógio a marcar 6 horas. |
| 41 | 04 | q9 | Relógio às 9 h | Relógio a marcar 9 horas. |

---

## Prioridade baixa — perguntas soltas

**Geradas em 2026-12-04** na pasta [imagens-matematica-4ano-baixa/](imagens-matematica-4ano-baixa/) (17 imagens,
PNG 1024 × 1024). O número no nome do ficheiro é a coluna «#». Para as voltar a gerar:
`python3 gerar_imagens_baixa.py <pasta_svg>`.

- **Retas de 0 a 1:** só têm os rótulos 0 e 1. Na #02 não se marca o 0,7; na #05 a 7.ª marca vai assinalada, como diz o enunciado.
- **#03 Leo e Mia:** só as barras (4 partes e 2 partes), **sem** a chaveta «mais 30»: mostrava logo que a diferença são 2 partes.
- **#17 Bolo:** as 8 fatias sem nenhuma pintada, para não mostrar o que sobrou.
- **Sequências (#08–#11):** só as figuras que o enunciado dá, nunca a que se pede.

| # | Ficha | Pergunta | Imagem | Texto alternativo |
|---|---|---|---|---|
| 01 | Representações múltiplas - 02 | q3 | Modelo de barras: Rui 3 partes, Ana 1 parte, total 48 | Esquema de barras: o Rui tem 3 partes iguais e a Ana 1 parte; juntos são 48. |
| 02 | Representações múltiplas - 02 | q7 | Reta de 0 a 1 com 10 partes (sem marcar o 0,7) | Reta numérica de 0 a 1 dividida em 10 partes iguais. |
| 03 | Representações múltiplas - 04 | q5 | Modelo de barras: Leo 4 partes, Mia 2 partes | Esquema de barras: o Leo tem 4 partes iguais e a Mia 2 partes. |
| 04 | Representações múltiplas - 04 | q7 | Grelha 10×10 com 35 quadrados pintados | Grelha de 10 por 10 quadrados, com 3 filas e mais 5 quadrados pintados de azul. |
| 05 | Ler, comparar e ordenar decimais - 04 | q3 | Reta de 0 a 1 com 10 partes, 7.ª marca assinalada | Reta numérica de 0 a 1 dividida em 10 partes, com a 7.ª marca assinalada. |
| 06 | Comparação de frações com o mesmo numerador - 01 | q3 | Duas pizas iguais: uma em 6 fatias, outra em 3 | Duas pizas do mesmo tamanho: a da esquerda cortada em 6 fatias e a da direita em 3. |
| 07 | Comparação de frações com o mesmo numerador - 03 | q1 | Duas fitas iguais: uma em 8 partes, outra em 5 | Duas fitas do mesmo comprimento: a azul dividida em 8 partes e a laranja em 5. |
| 08 | Conjeturar, generalizar e justificar - 02 | q3 | Figuras de palitos: 3, 6 e 9 palitos | Figura 1: um triângulo de palitos; figura 2: dois triângulos; figura 3: três triângulos. |
| 09 | Conjeturar, generalizar e justificar - 02 | q9 | Mesas em fila: 2 mesas/6 lugares, 3 mesas/8 lugares | Mesas em fila com cadeiras à volta: 2 mesas com 6 cadeiras e 3 mesas com 8 cadeiras. |
| 10 | Conjeturar, generalizar e justificar - 02 | q10 | Quadrados: 1, 4 e 9 (1×1, 2×2, 3×3) | Figura 1: um quadrado; figura 2: quadrado de 2 por 2; figura 3: quadrado de 3 por 3. |
| 11 | Conjeturar, generalizar e justificar - 04 | q11 | Azulejos: figuras 1, 2 e 3 (3, 5 e 7 azulejos) | Figura 1 com 3 azulejos, figura 2 com 5 e figura 3 com 7. |
| 12 | Unidades de área: cm² e m² - 02 | q3 | Grelha de 3 filas de 4 quadrados | Uma figura com 3 filas de 4 quadrados iguais. |
| 13 | Área do retângulo e do quadrado - 03 | q9 | Parede 4 m × 3 m com uma janela | Parede de 4 m por 3 m com uma janela de 2 m² ao meio. |
| 14 | Impossível, improvável… - 01 | q10 | Roleta de 4 partes: 3 azuis, 1 amarela | Roleta com 4 partes iguais: 3 azuis e 1 amarela. |
| 15 | Impossível, improvável… - 02 | q7 | Roleta de 2 partes: azul e amarela | Roleta com 2 partes iguais: uma azul e uma amarela. |
| 16 | Frações, decimais e ângulos - 01 | q2 | Ângulo reto | Um ângulo formado por uma linha na horizontal e outra na vertical, com um pequeno quadrado no canto. |
| 17 | Frações, decimais e ângulos - 01 | q6 | Bolo em 8 fatias iguais | Um bolo redondo cortado em 8 fatias iguais. |

---

## Não precisam de imagem

Algoritmos (adição, subtração, multiplicação, divisão), arredondamentos, cálculo mental, capacidade,
valores de referência de capacidade, comparação de expressões, completar igualdades, composição e
decomposição, comunicação matemática, divisão por 10, 100 e 1000, expressões equivalentes, igualdades
aritméticas, leitura por extenso, ler e ordenar decimais (01–03), números decimais, orçamentos, pensamento
computacional, propriedades das operações, características qualitativas e quantitativas, recolha de dados,
resolução de problemas, resto da divisão, sequências numéricas, uso de letras, valor posicional.
