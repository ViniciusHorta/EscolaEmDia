# Imagens para as fichas — Estudo do Meio 3.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-10.

- **166 fichas** de Estudo do Meio do 3.º ano (1248 perguntas). Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- Não há desenhos em emojis, ao contrário da Matemática. As perguntas respondem-se sem imagem; 31 fichas têm um texto curto,
  sempre completo em palavras (os emojis das listas são só ícones).
- Só **3 fichas** receberam imagem, a pedido, onde uma imagem ajuda a perceber a pergunta.
  As **3 imagens** foram feitas **por código** e estão **publicadas** no staging.

## Estado

| Ficha | Imagem | Perguntas com imagem | Estado no staging |
|---|---|---|---|
| Antes de Cristo (a.C.) e depois de Cristo (d.C.) - 03 | linha do tempo a.C. / d.C. | q1, q7 | ✅ publicada |
| Vestígios do passado: construções e instrumentos antigos - 03 | 4 cartões (castelo, igreja, moinho, ponte romana) | q1–q4, q7 | ✅ publicada |
| Personalidades históricas locais - 04 | 3 cartões (Tomás Neves, Luísa Pires, Carlos Mota) | q1–q4, q7, q8 | ✅ publicada |

Falta levar as 3 fichas para **produção** (admin › Migração).

### O que foi feito nas fichas publicadas

- **Só duas são cartões, não linhas do tempo, de propósito:** em Vestígios 03 e Personalidades 04 as perguntas pedem para
  ordenar por data (a mais antiga, a mais recente, quem nasceu primeiro). Uma linha do tempo traria essa ordem e daria as
  respostas. Os cartões estão na **mesma ordem do texto da ficha**, não por data.
- Os textos dessas duas fichas, que traziam a lista com emojis, ficaram com uma frase curta
  («Observa as construções antigas de Monte Verde.» e «Observa as personalidades de Ribeira Clara.»).
- Antes de Cristo 03 não tinha texto. A imagem mostra o ano 1 d.C. ao meio, os anos a.C. à esquerda e os d.C. à direita,
  sem nenhuma data das perguntas. Confirma a q1, que já diz que as datas a.C. ficam à esquerda.
- Ficaram sem imagem as perguntas gerais (ex.: «Para que servia um castelo?»).
- Ficaram como estavam: Países da Europa no mapa e as fichas do planisfério e do relevo. As perguntas respondem-se sem mapa
  e um mapa da Europa por código teria fronteiras difíceis de acertar.

## Gerar as imagens outra vez

Script na pasta [imagens-estudo-do-meio-3ano/](imagens-estudo-do-meio-3ano/). Precisa de Python com `matplotlib` e dos
emojis do **Noto Emoji** (Google, licença Apache 2.0); não usar os da Apple (têm direitos de autor).

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
python3 docs/revisoes/imagens-estudo-do-meio-3ano/baixar_emojis.py /tmp/emojis    # 7 PNG de 512 px
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-3ano/gerar_linhas_tempo_3ano.py <pasta> /tmp/emojis   # 3 imagens
```

As imagens saem em PNG 1024 × 1024, iguais (byte a byte) às que estão no staging, em
`question-images/estudo-do-meio/3/linhas-tempo/<nome>-20261210-codigo.png`
(`ac-dc-03`, `vestigios-03` e `personalidades-04`).
