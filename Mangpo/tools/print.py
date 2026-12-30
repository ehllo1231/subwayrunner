"""Generate original station lettering and seamless fine surface variation."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from functools import lru_cache
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'surfaces'
@lru_cache(None)
def font(pt, bold=True):
    return ImageFont.truetype('C:/Windows/Fonts/malgun'+('bd' if bold else '')+'.ttf',pt)
def label(x,y,word,pt,fill='#16171b',bold=True,width=4000):
    ft=font(pt,bold)
    while ft.getlength(word)>width:
        pt-=2
        ft=font(pt,bold)
    a,b,c,d=draw.textbbox((0,0),word,font=ft)
    draw.text((round(x-(a+c)/2),round(y-(b+d)/2)),word,fill,font=ft)
def circle(x,y,r,fill='#fffcf6'):
    draw.ellipse((x-r,y-r,x+r,y+r),fill)
def arrow(x,y,rot,r,fill):
    pts=np.array([[-.12,.5],[-.12,-.27],[-.4,.01],[-.54,-.14],[0,-.65],[.54,-.14],[.4,.01],[.12,-.27],[.12,.5]])*r
    if rot==1: pts=pts[:,::-1]*(-1,1)
    if rot==-1: pts=pts[:,::-1]
    draw.polygon([tuple(p) for p in pts+(x,y)],fill)
for side in [-1,1]:
    canvas=Image.new('RGB',(1000,1470),'#ffbf21')
    draw=ImageDraw.Draw(canvas)
    circle(500,206,181)
    label(500,205,'K241',119)
    label(500,546,'망 포',222)
    label(500,753,'Mangpo',102)
    label(500,873,'網 浦',82,bold=False)
    draw.line((0,952,1000,952),fill='#382915',width=4)
    draw.line((500,952,500,1470),fill='#382915',width=4)
    for d in [-1,1]:
        k=d*side
        x=500+249*k
        col='#17171a' if d<0 else '#675a47'
        circle(x,1094,99)
        label(x,1094,'K240' if d<0 else 'K242',61,col)
        if d<0: arrow(x+161*k,1094,k,113,col)
        label(x,1261,'영 통' if d<0 else '매탄권선',108,col,width=436)
        label(x,1372,'Yeongtong' if d<0 else 'MaetanGwonseon',52,col,width=441)
    canvas.save(OUT/('post%d.png'%side))
for n in [3,4,1,2,0]:
    canvas=Image.new('RGB',(2048,432),'#ffda21' if not n else '#063680')
    draw=ImageDraw.Draw(canvas)
    if n==0:
        arrow(196,230,0,224,'#171921')
        label(936,217,'나가는 곳',246)
        label(1690,154,'Exit',161)
        label(1690,317,'출구 1 – 8',75,bold=False)
    else:
        up=n>2
        right=True
        dest=[('왕십리','Wangsimni'),('선릉','Seolleung'),('영통','Yeongtong')] if up else [('인천','Incheon'),('수원','Suwon'),('매탄권선','MaetanGwonseon')]
        offset=0 if right else 721
        for i,(ko,en) in enumerate(dest):
            x=224+i*435+offset
            label(x,142,ko,143,'white',width=365)
            label(x,301,en,58,'white',width=379)
            if i<2:circle(x+219,145,14)
        x=1505 if right else 543
        draw.rounded_rectangle((x-151,63,x+151,369),36,outline='white',width=14)
        label(x,213,str(n),268,'white')
        arrow(1864 if right else 183,216,1 if right else -1,252,'white')
    canvas.save(OUT/('way%d.png'%n))
rng=np.random.default_rng(241)
def noise(w,h=None):
    im=Image.fromarray(rng.normal(128,35,(h or w,w)).clip(0,255).astype('uint8'))
    return np.asarray(im.resize((1024,1024),Image.Resampling.BICUBIC),dtype=float)-128
a=noise(1024)*.72+noise(460)*.45+noise(166)*.25
b=noise(31,1024)*.65+noise(7,550)*.32+noise(1024)*.2
c=noise(11)*.45+noise(44)*.3+noise(200)*.21+noise(520)*.15
Image.fromarray((np.stack((a,b,c),axis=-1)+128).clip(0,255).astype('uint8')).save(OUT/'grain.png')

