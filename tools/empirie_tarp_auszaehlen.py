# PURPOSE: Zählt die Einzelstimmen von House Roll Call 674 und 681 (Textfassung der Clerk-Seiten) aus und schreibt grammatik/empirie/tarp_abstimmungen.json.
# Aufruf: python3 tools/empirie_tarp_auszaehlen.py rc674.txt rc681.txt ausgabe.json
import sys,json,re
def parse(path):
    L=[l.strip() for l in open(path).read().split('\n')]
    i=L.index('Vote',L.index('Representative'))+1
    out={}
    while i+5<len(L):
        name,_,party,state,abbr,vote=L[i:i+6]
        if vote not in ('Aye','No','Yea','Nay','Not Voting','Present'): break
        out[f"{name}|{abbr}"]={'party':party,'vote':{'Aye':'ja','Yea':'ja','No':'nein','Nay':'nein'}.get(vote,vote)}
        i+=6
    return out
a=parse(sys.argv[1]); b=parse(sys.argv[2])
sw={}
for k in a:
    if k in b:
        t=(a[k]['party'],a[k]['vote'],b[k]['vote']); sw[str(t)]=sw.get(str(t),0)+1
print(len(a),len(b),len(set(a)&set(b)))
for k in sorted(sw): print(k,sw[k])
json.dump({'rc674':a,'rc681':b},open(sys.argv[3],'w'),ensure_ascii=False,indent=0,sort_keys=True)
