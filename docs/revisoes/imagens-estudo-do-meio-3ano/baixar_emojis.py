# Uso: python3 baixar_emojis.py <pasta_emojis>
# Descarrega os emojis usados por gerar_linhas_tempo_3ano.py: PNG 512 px do Noto Emoji (Google, licença Apache 2.0),
# de github.com/googlefonts/noto-emoji, pasta 2D/png/512. Não usar os emojis da Apple (têm direitos de autor).
import os, sys, urllib.request
URL = 'https://raw.githubusercontent.com/googlefonts/noto-emoji/main/2D/png/512/'
NOMES = ['emoji_u1f309.png', 'emoji_u1f32c.png', 'emoji_u1f3f0.png', 'emoji_u1f469_200d_2695.png',
         'emoji_u2699.png', 'emoji_u26ea.png', 'emoji_u270d.png']
os.makedirs(sys.argv[1], exist_ok=True)
for n in NOMES:
    p = os.path.join(sys.argv[1], n)
    if not os.path.exists(p): urllib.request.urlretrieve(URL + n, p)
print(len(NOMES), 'emojis em', sys.argv[1])
