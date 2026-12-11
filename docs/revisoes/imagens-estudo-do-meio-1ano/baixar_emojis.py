# Uso: python3 baixar_emojis.py <pasta_emojis>
# Descarrega os emojis usados pelos scripts desta pasta: PNG 512 px do Noto Emoji (Google, licença Apache 2.0),
# de github.com/googlefonts/noto-emoji, pasta 2D/png/512. Não usar os emojis da Apple (têm direitos de autor).
import os, sys, urllib.request
URL = 'https://raw.githubusercontent.com/googlefonts/noto-emoji/main/2D/png/512/'
NOMES = ['emoji_u1f17f.png', 'emoji_u1f309.png', 'emoji_u1f332.png', 'emoji_u1f333.png', 'emoji_u1f3ca.png', 'emoji_u1f3e0.png', 'emoji_u1f3e5.png', 'emoji_u1f3ea.png', 'emoji_u1f3eb.png', 'emoji_u1f466.png', 'emoji_u1f467.png', 'emoji_u1f468.png', 'emoji_u1f469.png', 'emoji_u1f474.png', 'emoji_u1f475.png', 'emoji_u1f689.png', 'emoji_u1f6bb.png', 'emoji_u1f6e3.png', 'emoji_u26ea.png']
os.makedirs(sys.argv[1], exist_ok=True)
for n in NOMES:
    p = os.path.join(sys.argv[1], n)
    if not os.path.exists(p): urllib.request.urlretrieve(URL + n, p)
print(len(NOMES), 'emojis em', sys.argv[1])
