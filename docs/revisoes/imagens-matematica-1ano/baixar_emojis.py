# Uso: python3 baixar_emojis.py <pasta_emojis>
# Descarrega os emojis usados pelos scripts do 1.º ano: PNG 512 px do Noto Emoji (Google, licença Apache 2.0),
# de github.com/googlefonts/noto-emoji, pasta 2D/png/512. Não usar os emojis da Apple (têm direitos de autor).
import os, sys, urllib.request
URL = 'https://raw.githubusercontent.com/googlefonts/noto-emoji/main/2D/png/512/'
NOMES = ['emoji_u1f333.png', 'emoji_u1f338.png', 'emoji_u1f342.png', 'emoji_u1f345.png', 'emoji_u1f34b.png', 'emoji_u1f34e.png', 'emoji_u1f353.png', 'emoji_u1f366.png', 'emoji_u1f36b.png', 'emoji_u1f375.png', 'emoji_u1f3a1.png', 'emoji_u1f3a8.png', 'emoji_u1f3b2.png', 'emoji_u1f3c0.png', 'emoji_u1f3c3.png', 'emoji_u1f3ca.png', 'emoji_u1f3d4.png', 'emoji_u1f3d6.png', 'emoji_u1f3db.png', 'emoji_u1f3e0.png', 'emoji_u1f404.png', 'emoji_u1f409.png', 'emoji_u1f411.png', 'emoji_u1f414.png', 'emoji_u1f41f.png', 'emoji_u1f430.png', 'emoji_u1f431.png', 'emoji_u1f436.png', 'emoji_u1f437.png', 'emoji_u1f4a7.png', 'emoji_u1f4d5.png', 'emoji_u1f534.png', 'emoji_u1f535.png', 'emoji_u1f642.png', 'emoji_u1f648.png', 'emoji_u1f680.png', 'emoji_u1f68c.png', 'emoji_u1f697.png', 'emoji_u1f6b2.png', 'emoji_u1f6b6.png', 'emoji_u1f7e1.png', 'emoji_u1f7e2.png', 'emoji_u1f7e9.png', 'emoji_u1f938.png', 'emoji_u1f941.png', 'emoji_u1f94b.png', 'emoji_u1f952.png', 'emoji_u1f955.png', 'emoji_u1f95b.png', 'emoji_u1f966.png', 'emoji_u1f96a.png', 'emoji_u1f98a.png', 'emoji_u1f9c3.png', 'emoji_u1f9d2.png', 'emoji_u1f9da.png', 'emoji_u1f9e9.png', 'emoji_u1f9f8.png', 'emoji_u1fa80.png', 'emoji_u1fa81.png', 'emoji_u1faa2.png', 'emoji_u2600.png', 'emoji_u26aa.png', 'emoji_u26ab.png', 'emoji_u26bd.png', 'emoji_u2744.png', 'emoji_u2764.png']
os.makedirs(sys.argv[1], exist_ok=True)
for n in NOMES:
    p = os.path.join(sys.argv[1], n)
    if not os.path.exists(p): urllib.request.urlretrieve(URL + n, p)
print(len(NOMES), 'emojis em', sys.argv[1])
