# Imagens para as fichas — Estudo do Meio 1.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-10.

- **156 fichas** de Estudo do Meio do 1.º ano (1153 perguntas). Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- No 1.º ano os emojis nos enunciados são de propósito (ajudam a ler); a maioria das fichas fica como está.
- Receberam imagem as **5 fichas** em que o desenho é um **mapa ou uma árvore genealógica** que só existia como emojis soltos
  no texto, ou que as perguntas referiam («neste mapa») sem existir. As **5 imagens** foram feitas **por código** e estão
  **publicadas** no staging.
- As respostas das 5 fichas foram verificadas antes de gerar: estavam todas certas.

## Estado

| Grupo | Fichas | Perguntas com imagem | Estado no staging |
|---|---|---|---|
| 1. Mapas | 3 | 18 | ✅ publicadas |
| 2. Árvores genealógicas | 2 | 9 | ✅ publicadas |

Falta levar as 5 fichas para **produção** (admin › Migração).

### Fichas de cada grupo

1. Mapas e itinerários simples 04 (mapa do bairro, grelha 3×3) · Símbolos, cores e legendas num mapa 03 (mapa do parque)
   e 04 (mapa da aldeia)
2. Árvore genealógica até aos avós 03 (família da Rita) e 04 (família do Duarte)

### O que foi feito nas fichas publicadas

- O texto da ficha, que trazia o mapa ou a árvore em emojis, ficou com uma frase curta
  (ex.: «Observa o mapa do parque e a legenda.»). Os enunciados e os emojis das perguntas ficaram como estavam.
- Símbolos, cores e legendas num mapa 03 e 04: as perguntas falavam de «este mapa» mas só existia a legenda. O mapa do parque
  tem relva, lago, 3 baloiços, casas de banho e um caminho preto que vai das casas de banho aos baloiços e ao lago; o da aldeia
  tem floresta, rio com ponte, igreja e estação. As duas imagens trazem a legenda.
- Árvores genealógicas: os cartões dizem «a Rita» e «o Rui» (sem «irmão») para a pergunta «O Rui é o quê da Rita?»
  continuar a ser uma pergunta. No Duarte, o avô Zé e a avó Ana estão ligados entre si e à mãe Marta.
- Só receberam imagem as perguntas que usam o mapa ou a árvore. As gerais (ex.: «Para que serve a legenda?»,
  «O pai do meu pai é meu tio») ficaram sem imagem.
- Os textos alternativos das imagens têm de ter **no máximo ~200 caracteres**; um texto mais longo é recusado pelo servidor.

### Ficaram em emojis (de propósito)

As filas e prateleiras de Posição, as listas de famílias e profissões, as fichas da Linha do tempo (perguntas gerais
sobre antes e depois) e todas as perguntas gerais sobre plantas, materiais, tempo e segurança.

## Gerar as imagens outra vez

Scripts na pasta [imagens-estudo-do-meio-1ano/](imagens-estudo-do-meio-1ano/). Precisam de Python com `matplotlib` e dos
emojis do **Noto Emoji** (Google, licença Apache 2.0); não usar os da Apple (têm direitos de autor).

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
python3 docs/revisoes/imagens-estudo-do-meio-1ano/baixar_emojis.py /tmp/emojis    # 19 PNG de 512 px
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-1ano/gerar_mapas_1ano.py <pasta> /tmp/emojis     # 3 imagens
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-1ano/gerar_arvores_1ano.py <pasta> /tmp/emojis   # 2 imagens
```

As imagens saem em PNG 1024 × 1024, iguais (byte a byte) às que estão no staging, em
`question-images/estudo-do-meio/1/<grupo>/<nome>-20261210-codigo.png`, com `<grupo>` = `mapas`
(`mapa-bairro`, `mapa-parque`, `mapa-aldeia`) ou `arvores` (`arvore-rita`, `arvore-duarte`).
