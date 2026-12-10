# Uso: python3 baixar_emojis.py <pasta_emojis>
# Descarrega os emojis usados pelos scripts desta pasta: PNG 512 px do Noto Emoji (Google, licença Apache 2.0),
# de github.com/googlefonts/noto-emoji, pasta 2D/png/512. Não usar os emojis da Apple (têm direitos de autor).
import os, sys, urllib.request
URL = 'https://raw.githubusercontent.com/googlefonts/noto-emoji/main/2D/png/512/'
NOMES = ['emoji_u1f333.png', 'emoji_u1f34a.png', 'emoji_u1f37c.png', 'emoji_u1f37d.png', 'emoji_u1f3e0.png', 'emoji_u1f3e5.png', 'emoji_u1f3ea.png', 'emoji_u1f3eb.png', 'emoji_u1f476.png', 'emoji_u1f48d.png', 'emoji_u1f4da.png', 'emoji_u1f5e3.png', 'emoji_u1f69a.png', 'emoji_u1f6aa.png', 'emoji_u1f6b2.png', 'emoji_u1f6b6_200d_2640.png', 'emoji_u1f6bb.png', 'emoji_u1f6cf.png', 'emoji_u1f956.png', 'emoji_u1f9c3.png', 'emoji_u1f9f8.png', 'emoji_u1fa9f.png', 'emoji_u267b.png', 'emoji_u26bd.png', 'emoji_u26ea.png', 'emoji_u26f2.png']
os.makedirs(sys.argv[1], exist_ok=True)
for n in NOMES:
    p = os.path.join(sys.argv[1], n)
    if not os.path.exists(p): urllib.request.urlretrieve(URL + n, p)
print(len(NOMES), 'emojis em', sys.argv[1])
