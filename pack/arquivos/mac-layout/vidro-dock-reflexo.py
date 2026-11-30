# Vidro do Dock com reflexo contínuo: brilho no topo que desce suavemente pelos cantos e some nas laterais/embaixo.
# Uso: vidro-dock-reflexo.py <panel-background.svgz.orig> <destino> <tom 0-1> <escala-cantos>
import sys, gzip, re
src, dst = sys.argv[1], sys.argv[2]; FILL=float(sys.argv[3]); K=float(sys.argv[4])
TOP, SIDE, BOT = 0.42, 0.10, 0.05   # opacidade do filete
INNER = 0.35                          # filete interno = fração do externo
s=gzip.open(src).read().decode()
names=["topleft","top","topright","left","center","right","bottomleft","bottom","bottomright"]
grads=[]
def grad(gid, a, b):
    grads.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="{a}"/><stop offset="1" stop-color="#ffffff" stop-opacity="{b}"/></linearGradient>')
    return f'fill:url(#{gid})'
def elem_span(s, ident):
    i=s.index(f'id="{ident}"'); st=s.rfind('<',0,i); tag=re.match(r'<(\w+)',s[st:]).group(1)
    if tag=='rect' or s[st:s.index('>',i)].rstrip().endswith('/'): return st, s.index('>',i)+1, tag
    depth=0
    for m in re.finditer(r'<(/?)g\b[^>]*?(/?)>', s[st:]):
        if m.group(1): depth-=1
        elif not m.group(2): depth+=1
        if depth==0: return st, st+m.end(), 'g'
def ring(n):
    # (topo local, base local) — cantos de baixo são espelhados verticalmente no svg original
    return {"topleft":(TOP,SIDE),"topright":(TOP,SIDE),"top":(TOP,TOP),"left":(SIDE,SIDE),"right":(SIDE,SIDE),
            "bottomleft":(BOT,SIDE),"bottomright":(BOT,SIDE),"bottom":(BOT,BOT),"center":(0,0)}[n]
for n in names:
    for pre in ("south-","south-mask-"):
        a,b,tag=elem_span(s, pre+n); blk=s[a:b]; he=blk.index('>')+1; head=blk[:he]
        head=head.replace('transform="', f'transform="scale({K}) ',1) if 'transform="' in head else head.replace('<'+tag, f'<{tag} transform="scale({K})"',1)
        body='' if tag=='rect' else blk[he:]
        seg=head+body
        if pre=="south-":
            t,u=ring(n)
            seg=seg.replace('opacity:0.45;fill:#000000', f'opacity:{FILL};fill:#000000')
            seg=seg.replace('opacity:1;fill:#000000', grad(f"r_{n}", t, u))
            seg=seg.replace('opacity:0.1;fill:#ffffff', grad(f"i_{n}", round(t*INNER,3), round(u*INNER,3)))
        s=s[:a]+seg+s[b:]
s=s.replace('</defs>', "".join(grads)+'</defs>',1)
gzip.open(dst,'wb').write(s.encode()); print("ok")
