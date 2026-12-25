# Compares what was read of a WinStitch/MacStitch or Pattern Maker PDF with
# the thread list that is printed in it.
import re,sys
got={int(a,16):int(b) for a,b in (l.split() for l in open(sys.argv[1]) if re.match(r'^[0-9a-f]+ \d+$',l))}
t=open(sys.argv[2],encoding='utf-8').read()
i=t.index('Quarter Stitches:')
sym=[]
for l in t[:i].splitlines():
    m=re.match(r'^\s+(\S)\s+(\d)\s+DMC\s+(\S+)',l)
    if m: sym.append((m[1],m[3],m[2]))
rows=[]
for l in t[i:].splitlines():
    m=re.match(r'^\s+DMC\s+(\S+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+([\d.]+)',l)
    if m and (int(m[2]) or int(m[4])): rows.append((m[1],int(m[2]),int(m[4])))
print(len(sym),'symbols,',len(rows),'counted rows, printed total',sum(r[1] for r in rows),'+',sum(r[2] for r in rows),'quarters; read',sum(got.values()))
for (s,c,n),r in zip(sym,rows):
    g=got.get(ord(s),0)
    if g!=r[1]+r[2] or c!=r[0]: print(' ',s,hex(ord(s)),c,'strands',n,'printed',r,'read',g)
if len(sys.argv)>3:
    th={int(a,16):b for a,b in (l.split() for l in open(sys.argv[3]) if re.match(r'^[0-9a-f]+ \S+$',l))}
    ok=sum(th.get(ord(s))==c for s,c,n in sym)
    print('threads:',ok,'right; others:',[(s,c,th.get(ord(s))) for s,c,n in sym if th.get(ord(s))!=c])
