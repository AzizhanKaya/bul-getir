"""Higgsfield (Recraft V4.1 vector) çıktısı SVG illüstrasyonları kimlik paletine uyarlar.

Recraft şeffaf zemin vermediği için görseller düz magenta zeminde üretildi.
Bu betik: 1) zemin dikdörtgenini siler, 2) her dolguyu tonuna göre en yakın
palet ailesine, açıklığına göre o ailenin ana ya da gölge tonuna eşler,
3) çividi yalnızca eşleşme görsellerinde bırakır (Indigo Is Earned),
4) yıldız (sparkles) motiflerini ve onboarding_match'te yüz gibi okunan üç noktayı siler;
   yapay zekâ özelliği çağrışımı yapan yıldız kullanılmaz.

Kullanım: python3 tool/illustration_palette.py <svg klasörü> <çıktı klasörü>
Sonra: rsvg-convert ile PNG (tanıtım 840 px yükseklik, boş durumlar 480 px).
"""
import re, sys, math, colorsys
def hx(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))
FAM = {  # family: (base, shade)
 'blue':   ('#2563EB','#1D4FC4'),
 'indigo': ('#4F46E5','#3A33B8'),
 'orange': ('#F28C38','#C96A1E'),
 'teal':   ('#1FA2C4','#16809B'),
 'green':  ('#34C759','#24A148'),
}
GRAYS = ['#1C1C1E','#3A3A3C','#6E6E73','#8E8E93','#BDBDC2','#D1D1D6','#E5E5EA','#F2F2F7','#FFFFFF']
def lab(c):
    r,g,b=[x/255 for x in c]
    f=lambda u: ((u+0.055)/1.055)**2.4 if u>0.04045 else u/12.92
    r,g,b=f(r),f(g),f(b)
    X=(0.4124*r+0.3576*g+0.1805*b)/0.95047; Y=0.2126*r+0.7152*g+0.0722*b; Z=(0.0193*r+0.1192*g+0.9505*b)/1.08883
    t=lambda v: v**(1/3) if v>0.008856 else 7.787*v+16/116
    L=116*t(Y)-16; a=500*(t(X)-t(Y)); bb=200*(t(Y)-t(Z)); return L,a,bb
def hue(c):
    h,l,s=colorsys.rgb_to_hls(*[x/255 for x in c]); return h*360
FAMHUE={k:hue(hx(v[0])) for k,v in FAM.items()}
def hd(a,b): d=abs(a-b)%360; return min(d,360-d)
def nearest(c, override=None):
    L,a,b=lab(c); C=math.hypot(a,b)
    if C<18:
        return min(GRAYS,key=lambda g: abs(lab(hx(g))[0]-L))
    h=hue(c)
    fams = override or FAM.keys()
    fam=min(fams,key=lambda k: hd(h,FAMHUE[k]))
    base,shade=FAM[fam]
    return min((base,shade),key=lambda t: abs(lab(hx(t))[0]-L))
FAM['gray']=('#8E8E93','#6E6E73'); FAM['ink']=('#3A3A3C','#1C1C1E'); FAM['white']=('#FFFFFF','#E5E5EA')
def run(src,out,cfg):
    s=open(src).read()
    famremap=cfg.get('fam',{}); drop=set(cfg.get('drop',[])); add=cfg.get('add','')
    paths=list(re.finditer(r'<path[^>]*/>',s))
    res=[]; last=0
    for i,m in enumerate(paths):
        res.append(s[last:m.start()]); last=m.end()
        p=m.group(0)
        if i==0 and re.search(r'd="M 0 0 L \d+ 0 L \d+ \d+ L 0 \d+ L 0 0 z"',p): continue
        if i in drop: continue
        mm=re.search(r'fill="rgb\((\d+,\d+,\d+)\)"',p)
        if mm:
            c=tuple(int(x) for x in mm.group(1).split(','))
            L,a,b=lab(c); C=math.hypot(a,b)
            if C<18: new=min(GRAYS,key=lambda g: abs(lab(hx(g))[0]-L))
            else:
                h=hue(c); fam=min(FAM_BASE,key=lambda k: hd(h,FAMHUE[k])); fam=famremap.get(fam,fam)
                base,shade=FAM[fam]; new=min((base,shade),key=lambda t: abs(lab(hx(t))[0]-L))
            p=p.replace(mm.group(0),f'fill="{new}"')
        res.append(p)
    res.append(s[last:])
    out_s=''.join(res)
    if add: out_s=out_s.replace('</svg>',add+'</svg>')
    open(out,'w').write(out_s)
FAM_BASE=['blue','indigo','orange','teal','green']
def star(cx,cy,r,col='#4F46E5'):
    q=r*0.18
    return (f'<path fill="{col}" d="M {cx} {cy-r} C {cx+q} {cy-q} {cx+q} {cy-q} {cx+r} {cy} C {cx+q} {cy+q} {cx+q} {cy+q} {cx} {cy+r} '
            f'C {cx-q} {cy+q} {cx-q} {cy+q} {cx-r} {cy} C {cx-q} {cy-q} {cx-q} {cy-q} {cx} {cy-r} z"/>')
NO_INDIGO={'indigo':'blue'}
CFG={
 'onboarding_match':{'drop':[9,10,11]},  # yüz gibi okunan üç nokta; yıldız eklenmez
 'onboarding_lost':{'fam':{'indigo':'blue','green':'blue'}},
 'onboarding_found':{'fam':{'indigo':'blue','green':'teal'}},
 'match':{'drop':[15,17,18]},  # yıldızlar (sparkles) çıkarıldı
 'empty_lost':{'fam':{'indigo':'orange','teal':'orange','green':'ink'}},
 'empty_found':{'fam':{'green':'blue','teal':'blue','indigo':'blue'}},
 'empty_search':{'fam':NO_INDIGO},
 'empty_messages':{'fam':NO_INDIGO},
 'empty_notifications':{'fam':{'indigo':'blue','green':'blue','orange':'blue','teal':'blue'}},
 'empty_tags':{'fam':{'orange':'gray','blue':'gray','indigo':'gray'}},
 'empty_favorites':{'fam':{'indigo':'white','green':'blue','orange':'blue','teal':'blue'}},
 'tag_found':{'fam':{'green':'teal','orange':'teal'},'drop':[30,31,35,41,47]},  # yıldızlar çıkarıldı
}
if __name__ == '__main__':
    src, out = sys.argv[1], sys.argv[2]  # Higgsfield SVG klasörü, çıktı klasörü
    for n, c in CFG.items():
        run(f'{src}/{n}.svg', f'{out}/{n}.svg', c)
