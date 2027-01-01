# kit_json.py fit.log.. kit.json : gathers the FIT lines into the game's data file
import json,sys,os
OPEN=('adobe_palm_awning','suakin_market_awning','suakin_pointed_arcade','adobe_rooftop_cupola','fort_watchtower','fort_gun_pit','fort_ammunition_bunker')
def fill(rows,name):
    """nobody goes into a house: a space with wall on three sides is solid"""
    if name=='fort_corner_bastion': rows=rows[:14]+['.'*15]        # the foot of earth at its end runs under the next wall
    if name=='suakin_pointed_arcade': rows=['9'*11]+rows[1:7]+['9....9....9']     # its thin back wall and middle pillar
    if name=='fort_zariba_barrier': rows=['3'*10]*2                         # thorns with gaps: nobody gets through
    if name in OPEN: return rows
    top=sorted(x for r in rows for x in r if x!='.'); mid=top[len(top)//2]; C=[''.join(c) for c in zip(*rows)]
    shut=lambda j,i: sum(bool(p.strip('.')) for p in (rows[j][:i],rows[j][i+1:],C[i][:j],C[i][j+1:]))>2
    return [''.join(mid if c=='.' and shut(j,i) else c for i,c in enumerate(r)) for j,r in enumerate(rows)]
out=sys.argv[-1]; K=json.load(open(out)) if os.path.exists(out) else {"_about":"Pieces of the three building kits, art/kit/*.glb: size [across, deep] and rows (how tall the walls are over each square, 0-9 a-z, . = open) in voxels, back row first, front to the south. Made by tools/assets/fit_kit.py.","pieces":{}}
for f in sys.argv[1:-1]:
    for l in open(f,encoding='utf8',errors='replace'):
        if l.startswith('FIT '):
            p=json.loads(l[4:]); n=p['piece']; mat='coral_house' if n.startswith('suakin') else 'adobe_house'
            if n in('adobe_palm_awning','suakin_market_awning','fort_watchtower'): mat='cabin'
            if n=='fort_zariba_barrier': mat='household'
            K['pieces'][n]={'material':mat,'size':p['size'],'rows':fill(p['rows'],n)}; print(n,p['size'],p['stretch']); print('\n'.join('   '+r for r in fill(p['rows'],n)))
s=json.dumps({**K,'pieces':0},indent=1)[:-3].rstrip().rstrip('0').rstrip()
open(out,'w',newline='\n').write('{\n "_about": '+json.dumps(K['_about'])+',\n "pieces": {\n'+',\n'.join('  '+json.dumps(k)+': '+json.dumps(v) for k,v in sorted(K['pieces'].items()))+'\n }\n}\n'); json.load(open(out))
