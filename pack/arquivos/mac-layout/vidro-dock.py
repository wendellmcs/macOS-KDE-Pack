import sys, gzip, re
src, dst = sys.argv[1], sys.argv[2]
FILL=float(sys.argv[3]); RING=float(sys.argv[4]); INNER=float(sys.argv[5]); K=float(sys.argv[6])
s=gzip.open(src).read().decode()
names=["topleft","top","topright","left","center","right","bottomleft","bottom","bottomright"]
def elem_span(s, ident):
    i=s.index(f'id="{ident}"'); st=s.rfind('<',0,i); tag=re.match(r'<(\w+)',s[st:]).group(1)
    if tag=='rect' or s[st:s.index('>',i)].rstrip().endswith('/'): return st, s.index('>',i)+1, tag
    # g: find matching </g>
    depth=0; pos=st
    for m in re.finditer(r'<(/?)g\b[^>]*?(/?)>', s[st:]):
        if m.group(1): depth-=1
        elif not m.group(2): depth+=1
        if depth==0: return st, st+m.end(), 'g'
for n in names:
    for pre in ("south-","south-mask-"):
        a,b,tag=elem_span(s, pre+n)
        blk=s[a:b]
        head_end=blk.index('>')+1
        head=blk[:head_end]
        if 'transform="' in head:
            head=head.replace('transform="', f'transform="scale({K}) ',1)
        else:
            head=head.replace('<'+tag, f'<{tag} transform="scale({K})"',1)
        body=blk[head_end:]
        if tag=='rect': body=''
        if pre=="south-":
            seg=head+body
            seg=seg.replace('opacity:0.45;fill:#000000', f'opacity:{FILL};fill:#000000')
            seg=seg.replace('opacity:1;fill:#000000', f'opacity:{RING};fill:#ffffff')
            seg=seg.replace('opacity:0.1;fill:#ffffff', f'opacity:{INNER};fill:#ffffff')
            head,body=seg,''
        s=s[:a]+head+body+s[b:]
gzip.open(dst,'wb').write(s.encode())
print("ok")
