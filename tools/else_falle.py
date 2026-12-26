import re,glob,sys
def split_top(s,ch):
    d=0;q=None;o=[];c=''
    for i,x in enumerate(s):
        if q:
            c+=x
            if x==q and s[i-1]!='\\': q=None
            continue
        if x in '"\'': q=x
        if x in '([{': d+=1
        if x in ')]}': d-=1
        if x==ch and d==0: o.append(c); c=''; continue
        c+=x
    o.append(c); return o
n=0
for f in sorted(glob.glob('scripts/*.gd')+glob.glob('tools/*.gd')):
    L=open(f).read().split('\n'); out=[]; i=0; ch=False
    for i,l in enumerate(L):
        m=re.match(r'^(\t*)(if|elif) ',l); nx=L[i+1] if i+1<len(L) else ''
        if m and re.match(r'^'+m[1]+r'(else|elif)\b',nx):
            p=split_top(l,':')
            body=':'.join(p[1:])
            if body.strip():
                inner=[s.strip() for s in split_top(body,';')]
                if any(re.match(r'^(if|for|while|match) ',s) and len(split_top(s,':'))>1 for s in inner):
                    n+=1; print(f,i+1,l.strip()[:120])
                    # in Block umschreiben: ab dem ersten if in einer Zeile alles zusammenlassen
                    k=next(j for j,s in enumerate(inner) if re.match(r'^(if|for|while|match) ',s) and len(split_top(s,':'))>1)
                    if '-w' in sys.argv:
                        out.append(p[0]+':')
                        if k: out.append(m[1]+'\t'+'; '.join(inner[:k]))
                        out.append(m[1]+'\t'+'; '.join(inner[k:])); ch=True; continue
        out.append(l)
    if ch: open(f,'w').write('\n'.join(out))
print(n)
