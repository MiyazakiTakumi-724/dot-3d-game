"""見る：python3 look.py <名前> <動き> [向きの番号,...] [倍率] → /tmp/look_<名前>_<動き>.png（横がコマ、縦が向き）"""
import os, sys, math, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import export
from game_cast import CAST
from multiprocessing import Pool
def main():
    n, clips = sys.argv[1], sys.argv[2].split(',')
    dirs=[int(x) for x in (sys.argv[3] if len(sys.argv)>3 else '1,5,9').split(',')]
    z=int(sys.argv[4]) if len(sys.argv)>4 else 2
    c=CAST[n]; rows=[]
    with Pool(4) as pool:
        for cl in clips:
            fr=c['clips'][cl]()
            for d in dirs:
                ims=pool.map(export._job,[(c['mod'],c['fn'],it,d/16*math.tau,c['w'],c['h'],c['cy'],c['zoom'],c['foe'],list(c.get('keys',()))) for it in fr])
                rows.append(ims)
    boxes=[i[0] for r in rows for i in r if i[0]]
    L=min(b[1] for b in boxes); T=min(b[2] for b in boxes); R=max(b[1]+b[0].shape[1] for b in boxes); B=max(b[2]+b[0].shape[0] for b in boxes)
    W,H=R-L+4,B-T+4
    sheet=np.zeros((H*len(rows),W*max(len(r) for r in rows),4),np.uint8); sheet[...]=(96,120,84,255)
    for y,r in enumerate(rows):
        for x,i in enumerate(r):
            if not i[0]: continue
            a,ox,oy=i[0][:3]; q=sheet[y*H+oy-T+2:y*H+oy-T+2+a.shape[0], x*W+ox-L+2:x*W+ox-L+2+a.shape[1]]
            m=a[...,3]>0; q[m]=a[m]
            if i[1]: print('CUT',n,y,x)
    im=Image.fromarray(sheet); im=im.resize((im.width*z,im.height*z),0); p=f"/tmp/look_{n}_{clips[0]}.png"; im.save(p); print(p,im.size)
main()
