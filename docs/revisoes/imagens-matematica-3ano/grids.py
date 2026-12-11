import json,re
def parse(prompt):
    """Devolve (enunciado, figura_principal, {A:..,B:..,C:..}) a partir dos desenhos em emoji."""
    parts=prompt.split('\n\n'); head=parts[0]; main=None; labeled={}
    for p in parts[1:]:
        lines=p.split('\n')
        if lines[0].strip() in ('A','B','C','D'): labeled[lines[0].strip()]=[l for l in lines[1:] if l.strip()]
        else: main=[l for l in lines if l.strip()]
    return head,main,labeled
CELL={'⬛':'K','⬜':'W','🟧':'O','🟥':'R'}
def grid(lines): return [[CELL[c] for c in l if c in CELL] for l in lines]
