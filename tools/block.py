import json,struct,glob,re,collections,numpy as np
from scipy.spatial import cKDTree
B={}
for f in glob.glob('game/assets/models/*.glb'):
    b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n])
    for nd in j['nodes']:
        if 'mesh' in nd: a=j['accessors'][j['meshes'][nd['mesh']]['primitives'][0]['attributes']['POSITION']]; B[nd['name']]=(np.array(a['min']),np.array(a['max']))
W=json.load(open('game/assets/world/world.json')); T=np.concatenate([np.array(t) for t in W['trails']]); tr=cKDTree(T)
C=collections.Counter(); 
def over(r):
    lo,hi=B[r[0]]; M=np.array(r[2:14],float).reshape(3,4); q=np.array([[x,y,z] for x in np.linspace(lo[0],hi[0],7) for y in (lo[1],hi[1]) for z in np.linspace(lo[2],hi[2],7)]); w=q@M[:,:3].T+M[:,3]
    return tr.query(w[:,[0,2]])[0].min(), hi[1]*np.linalg.norm(M[:,1])
near=[(r[0],r[1],round(r[5]),round(r[13]),round(float(over(r)[1]),1)) for r in W['solids'] if tr.query([r[5],r[13]])[0]<60 and over(r)[0]<2.0]
for x in near: C[x[0],x[1]]+=1
print(C.most_common(20)); print('overlapping',len(near),'of',len(W['solids']))
L=open('../wk_all.txt').read() if 0 else ''.join(open(f).read() for f in glob.glob('../wk_[0-8].log'))
pts=re.findall(r'\[\((-?[\d.]+), (-?[\d.]+), (-?[\d.]+)\), \(',L); H=collections.Counter()
for x,y,z in pts:
    best=sorted((np.hypot(r[2]-float(x),r[3]-float(z)),r[0],r[1],r[4]) for r in near)[:1]; H[best[0][1]]+=1
print('near the stuck spots',H.most_common())
