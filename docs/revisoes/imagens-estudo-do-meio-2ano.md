# Imagens para as fichas — Estudo do Meio 2.º ano

Levantamento, imagens e publicação no **staging** em 2026-12-10.

- **143 fichas** de Estudo do Meio do 2.º ano (1051 perguntas). Nenhuma tinha imagem, nenhuma pergunta era só «Observa a imagem»
  e não há desenhos em emojis.
- Receberam imagem as **8 fichas** cujo enunciado manda **ler uma planta, uma linha do tempo ou um rótulo** que só existia
  escrito no texto. As **8 imagens** foram feitas **por código** e estão **publicadas** no staging.
- As respostas das 8 fichas foram verificadas antes de gerar: estavam todas certas.

## Estado

| Grupo | Fichas | Perguntas com imagem | Estado no staging |
|---|---|---|---|
| 1. Plantas e itinerários | 4 | 25 | ✅ publicadas |
| 2. Linhas do tempo | 3 | 22 | ✅ publicadas |
| 3. Rótulo | 1 | 8 | ✅ publicada |

Falta levar as 8 fichas para **produção** (admin › Migração).

### Fichas de cada grupo

1. Itinerários em plantas simplificadas 01 (bairro da Ana), 02 (aldeia de Vale Verde) e 03 (escola do Diogo) ·
   Representar lugares próximos 02 (quarto da Clara)
2. Linha do tempo da minha vida 02 (Joana, por idades) e 04 (Rafael, por anos) ·
   Datas e factos da minha história e da minha família 04 (família do Kiko)
3. Símbolos para o consumidor: rótulos e embalagens 04 (rótulo do pacote de sumo)

### O que foi feito nas fichas publicadas

- **Plantas:** o texto da ficha ficou como estava. É um relato do caminho («vira à direita…») que faz parte do exercício,
  por isso a imagem acompanha-o em vez de o substituir. As plantas de Ana e Rui têm uma linha vermelha com o caminho.
  Ficaram sem imagem as perguntas gerais (ex.: «O que é uma planta?»).
- **Quarto da Clara:** as perguntas q5 a q7 ficaram sem imagem; a q5 pergunta como se representa a cama e a imagem
  já a desenha como retângulo.
- **Linhas do tempo e rótulo:** o texto da ficha, que trazia os dados em emojis, ficou com uma frase curta
  (ex.: «Observa a linha do tempo da Joana.»). Os acontecimentos aparecem por ordem e à mesma distância, não à escala.
  Ficaram sem imagem as perguntas gerais (Datas e factos do Kiko q6 e q7).
- Os textos alternativos das imagens têm de ter **no máximo ~200 caracteres**; um texto mais longo é recusado pelo servidor
  (`INVALID_CONTENT`).

### Ficaram como estavam (de propósito)

As restantes 135 fichas: são perguntas gerais sobre plantas, animais, água, estações do ano, tecnologia e outros temas,
respondidas sem imagem.

## Gerar as imagens outra vez

Scripts na pasta [imagens-estudo-do-meio-2ano/](imagens-estudo-do-meio-2ano/). Precisam de Python com `matplotlib` e dos
emojis do **Noto Emoji** (Google, licença Apache 2.0); não usar os da Apple (têm direitos de autor).

```bash
python3 -m venv /tmp/venv && /tmp/venv/bin/pip install matplotlib
python3 docs/revisoes/imagens-estudo-do-meio-2ano/baixar_emojis.py /tmp/emojis    # 26 PNG de 512 px
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-2ano/gerar_plantas_estudo_2ano.py <pasta> /tmp/emojis   # 4 imagens
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-2ano/gerar_linhas_tempo_2ano.py <pasta> /tmp/emojis    # 3 imagens
/tmp/venv/bin/python docs/revisoes/imagens-estudo-do-meio-2ano/gerar_rotulo_2ano.py <pasta> /tmp/emojis          # 1 imagem
```

As imagens saem em PNG 1024 × 1024, iguais (byte a byte) às que estão no staging, em
`question-images/estudo-do-meio/2/<grupo>/<nome>-20261210-codigo.png`, com `<grupo>` = `plantas`
(`itinerario-01`, `itinerario-02`, `itinerario-03`, `quarto-clara`), `linhas-tempo`
(`linha-tempo-joana`, `linha-tempo-rafael`, `linha-tempo-kiko`) ou `rotulos` (`rotulo-sumo`).
