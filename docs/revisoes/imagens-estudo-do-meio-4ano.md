# Imagens para as fichas — Estudo do Meio 4.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-10.

- **171 fichas** de Estudo do Meio do 4.º ano (1250 perguntas). Nenhuma tinha imagem e nenhuma pergunta era só «Observa a imagem».
- Não há desenhos em emojis, ao contrário da Matemática. Circuitos, orientação (rosa dos ventos), sistemas do corpo,
  mapas e outros temas são perguntados só por palavras e respondem-se sem imagem.
- Só **2 fichas** receberam imagem: as que traziam uma **linha do tempo** escrita numa linha de texto.
  As **2 imagens** foram feitas **por código** e estão **publicadas** no staging.

## Estado

| Ficha | Perguntas com imagem | Estado no staging |
|---|---|---|
| Friso cronológico da História de Portugal - 03 | 7 (q1–q7) | ✅ publicada |
| Evolução tecnológica: transportes e telecomunicações - 04 | 6 (q2, q3, q4, q5, q7, q8) | ✅ publicada |

Falta levar as 2 fichas para **produção** (admin › Migração).

### O que foi feito nas fichas publicadas

- O texto da ficha, que trazia a linha do tempo em emojis, ficou com uma frase curta
  («Observa o friso da turma do 4.º B.» e «Observa a linha do tempo das invenções.»).
- Ficaram sem imagem as perguntas que não usam a linha do tempo (Friso 03 q8; Evolução 04 q1 e q6).
- Os acontecimentos aparecem **por ordem e à mesma distância**, não à escala: as perguntas pedem para calcular a
  diferença entre anos e, à escala, o 1974 e o 1986 ficariam colados.

## Gerar as imagens outra vez

Script na pasta [imagens-estudo-do-meio-4ano/](imagens-estudo-do-meio-4ano/). Precisa de Python com `matplotlib` e dos
emojis do **Noto Emoji** (Google, licença Apache 2.0); não usar os da Apple (têm direitos de autor).

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
python3 docs/revisoes/imagens-estudo-do-meio-4ano/baixar_emojis.py /tmp/emojis    # 4 PNG de 512 px
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-4ano/gerar_frisos_4ano.py <pasta> /tmp/emojis   # 2 imagens
```

As imagens saem em PNG 1024 × 1024, iguais (byte a byte) às que estão no staging, em
`question-images/estudo-do-meio/4/frisos/<nome>-20261210-codigo.png` (`friso-03` e `evolucao-04`).
