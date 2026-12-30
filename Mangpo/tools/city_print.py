"""Design bilingual storefronts and window finishes with Pillow. No photo lettering."""
import json
from pathlib import Path
from functools import cache
from random import Random
from PIL import Image,ImageDraw,ImageFont

root=Path(__file__).resolve().parent
out=root.parent/'city'
out.mkdir(exist_ok=True)
atlas={}
@cache
def font(size,bold=True):
    return ImageFont.truetype('C:/Windows/Fonts/'+('malgunbd.ttf' if bold else 'malgun.ttf'),size)

def sign(d,x,y,w,h,text,colour,ratio=.71):
    size=int(h*ratio)
    while d.textlength(text,font=font(size))>w*.94: size-=1
    d.text((x+w/2,y+h*.458),text,font=font(size),fill=colour,anchor='mm')

schemes=[
 ['#611f26','#ffefc7'],['#f5ecdb','#137451'],['#2e514f','#faf2dd'],['#ffd447','#432319'],['#892f21','#ffed96'],
 ['#f3f1e9','#152f6d'],['#1f3757','#e9e9ef'],['#f3efdd','#ad2e27'],['#e2e4e4','#0a5589'],['#2e4673','#f9fbff'],
 ['#157989','#e4f9f8'],['#eeeef4','#3d5685'],['#f1e5da','#653c31'],['#252534','#e6dcb5'],['#393441','#d39146']]
tenants=[
 '골목칼국수 이웃약국 봄날커피 망포공인중개사 우리동네빵집 고운미소치과 참빛수학 새봄피아노 동행정형외과 매일영어 수원컴퓨터학원 해든안과 마음한의원 이음법무사 더온필라테스',
 '두부한상 온유약국 느티나무카페 수원부동산 모락만두 바른신경외과 망포독서실 라온미술 새빛내과 영통수학학원 꿈나무아동발달센터 열린치과 나무세무회계 소리성악교실 스튜디오오늘',
 '수원손만두 다정약국 오후의차 한마음부동산 흰쌀떡집 서울가정의학과 매산영어교실 망포탁구장 솔빛안경 여울과학교실 해맑은소아과 온마음치과 한솔회계사무소 이룸건축 한빛요가']
for variant,names in enumerate(tenants):
    canvas=Image.new('RGB',(2048,2048),'#827c74')
    d=ImageDraw.Draw(canvas)
    for i,name in enumerate(names.split()):
        x=12+1024*(i%2)
        y=12+250*(i//2)
        w,h=1000,226
        bg,fc=schemes[i]
        d.rectangle((x-10,y-10,x+w+10,y+h+10),fill=bg)
        if i%3==1:
            d.rectangle((x,y+h-14,x+w,y+h),fill=fc)
        if i in [1,5,8,11]:
            d.rounded_rectangle((x+44,y+37,x+190,y+181),27,fill=fc)
            d.rectangle((x+102,y+61,x+132,y+157),fill=bg)
            d.rectangle((x+69,y+94,x+165,y+124),fill=bg)
            sign(d,x+206,y,w-235,h,name,fc,.64)
        else:
            sign(d,x+10,y,w-20,h,name,fc,.64)
        atlas['shop'+str(i)]=[x/2048,1-(y+h)/2048,w/2048,h/2048]
    sign(d,1040,1760,962,236,['영통프라자','망포빌딩','태장타워'][variant],'#f1dcaf',.72)
    atlas['roofname']=[1040/2048,1-1996/2048,962/2048,236/2048]
    canvas.save(out/('shops'+str(variant)+'.png'))

def window(i,origin,size,palette):
    x,y=origin
    w,h=size
    rng=Random(820+i)
    glass0,glass1,frame,border=palette
    rect=lambda x0,y0,x1,y1,c: d.rectangle((x+x0,y+y0,x+x1,y+y1),fill=c)
    rect(-8,-8,w+8,h+8,border)
    rect(6,6,w-6,h-6,frame)
    for ix in range(4):
        a=13+ix*(w-18)//4
        b=5+(ix+1)*(w-18)//4
        top=15
        bottom=h-16
        fade=rng.uniform(.85,1.14)
        for line in range(top,bottom):
            t=(line-top)/(bottom-top)
            rgb=tuple(int((start*(1-t)+end*t)*fade) for start,end in zip(glass0,glass1))
            rect(a,line,b,line,rgb)
        if rng.random()<.47:
            # Partial roller blinds.
            end=rng.randint(top+27,bottom-28)
            roller=rng.choice([(175,177,164),(138,159,164),(159,157,141)])
            rect(a,top,b,end,roller)
            for k in range(top+8,end,7): rect(a,k,b,k,tuple(c-19 for c in roller))
            rect(a,end,b,end+5,'#dee0d8')
        if i>=4:
            rect(a,129,b,134,frame)
            rect(a,top,b,top+2,'#bacbcd')
        else:
            rect(a,h-97,b,h-93,frame)
    if i in [0,3,5]:
        for j in range(8):
            x0=66+j*48
            rect(x0,280,x0+4,356,'#94a0a0')
        rect(12,273,w-12,281,'#9fa7a7')
    atlas['win'+str(i)]=[x/2048,1-(y+h)/2048,w/2048,h/2048]

canvas=Image.new('RGB',(2048,2048),'#43505a')
d=ImageDraw.Draw(canvas)
for i in range(8):
    window(i,(10+(i%4)*512,10+(i//4)*390),(492,364),
           [(129,161,176),(52,69,77),'#d6dbd9','#50565b'] if i<4 else
           [(100,143,169),(24,64,87),'#34516c','#192f45'])
for i in range(4):
    x=10+i*512
    d.rectangle((x,790,x+492,1282),fill='#c8c6be',outline='#6a6a67',width=13)
    for j in range(61):
        d.line((x+52+6*j,810,x+52+6*j,1260),fill='#818382',width=3)
    for rad in range(20,186,7):
        d.ellipse((x+233-rad,1036-rad,x+233+rad,1036+rad),outline='#41484c',width=4)
    d.ellipse((x+183,986,x+283,1086),fill='#92999b')
    for k in [0,1]:
        d.line((x+33+k*360,861,x+402-k*360,1206),fill='#565a58',width=5)
    atlas['ac'+str(i)]=[x/2048,1-1282/2048,492/2048,492/2048]
for i in range(6):
    rng=Random(102+i)
    x,y=10+340*i,1312
    d.rectangle((x,y,x+320,y+640),fill='#252d30')
    for row in range(5):
        for j in range(11):
            bx=x+j*28+8
            by=y+row*126+112
            height=rng.randint(39,90)
            c=rng.choice(['#a89978','#715535','#614c37','#926642','#395467','#5d7773','#dad3c7'])
            d.rounded_rectangle((bx,by-height,bx+21,by),radius=3,fill=c)
            d.rectangle((bx,by-24,bx+21,by-15),fill='#bdab88')
        d.rectangle((x+3,by,x+317,by+9),fill='#bdbdb0')
    atlas['stock'+str(i)]=[x/2048,1-(y+640)/2048,320/2048,640/2048]
canvas.save(out/'windows.png')
def interior(c,x,y):
    rng=Random(45+c)
    stone=['#3b3027','#aeb4a8','#44332a','#b6b4a0','#62513a'][c]
    def rect(x0,y0,x1,y1,col):
        d.rectangle((x+x0,y+y0,x+x1,y+y1),fill=col)
    rect(0,0,709,634,stone)
    if c==1:
        for j in range(5):
            for i in range(18):
                left=12+38*i
                by=124+121*j
                top=by-rng.randrange(44,99)
                rect(left,top,left+31,by,'#d9d9cc')
                rect(left,top+12,left+31,top+23,rng.choice(['#498479','#347493','#a86352','#ab8854']))
            rect(0,121*j+124,709,121*j+134,'#546360')
        rect(13,215,700,427,'#f3f4ef')
        sign(d,x+60,y+214,598,213,'약  국','#147951')
    elif c==3:
        for i in range(4):
            for j in range(4):
                left=22+169*i
                top=35+147*j
                rect(left,top,left+150,top+120,'#f0ead4')
                rect(left,top,left+150,top+31,'#365b71' if i%2 else '#7b543f')
                sign(d,x+left,y+top,150,31,['매매','전세','월세','임대'][j],'#faf1cd')
                sign(d,x+left,y+top+37,150,35,['아파트','오피스텔','상가','주택'][i],'#20374a',.7)
                sign(d,x+left,y+top+79,150,28,'상담 문의','#45504f',.71)
    elif c==4:
        for j in range(4):
            y0=99+j*135
            for i in range(7):
                x0=16+99*i
                d.ellipse((x+x0,y+y0,x+x0+77,y+y0+44),fill=rng.choice(['#ba7f3b','#d8a952','#e4c17b']))
                d.arc((x+x0+5,y+y0+5,x+x0+40,y+y0+56),240,320,fill='#fae7c3',width=4)
            rect(0,y0+43,709,y0+60,'#433629')
            rect(0,y0+62,709,y0+67,'#f8df99')
    else:
        for j in range(0,700,37): rect(j,0,j+6,634,'#31281e')
        for j in range(2):
            shade=91+384*j
            rect(shade+68,0,shade+74,112,'#181c20')
            d.polygon([(x+shade+58,y+112),(x+shade+86,y+112),(x+shade+142,y+182),(x+shade,y+182)],fill='#b8996c')
            d.ellipse((x+shade+5,y+172,x+shade+137,y+193),fill='#fff3ba')
        rect(80,236,632,418,'#252424')
        sign(d,x+88,y+241,536,88,'식사 · 포장' if c==0 else 'COFFEE','#f2e6c7')
        sign(d,x+88,y+340,536,55,'어서 오세요' if c==0 else '테이크아웃','#dec79c')
        rect(0,498,709,539,'#342918')
        for j in [111,602]: rect(j,539,j+18,634,'#241d17')
    atlas['windowshop'+str(c)]=[x/2048,1-(y+635)/2048,710/2048,635/2048]

# Store backgrounds use a third atlas. A complete glazed bay has one themed insert.
canvas=Image.new('RGB',(2048,2048),'#303234')
d=ImageDraw.Draw(canvas)
for c in range(5): interior(c,14+1004*(c%2),12+(c//2)*675)
for i,(text,c) in enumerate([('약','#066945'),('부동산','#775100'),('커피','#293929')]):
    x=1060+i*300
    d.rectangle((x,1380,x+252,1986),fill=['#f5f3e9','#f2ce48','#e9d6b7'][i])
    for j,ch in enumerate(text):
        sign(d,x,1380+j*606//len(text),252,606//len(text),ch,c)
    atlas['vertical'+str(i)]=[x/2048,1-1986/2048,252/2048,606/2048]
canvas.save(out/'store.png')
(root/'city_uv.json').write_text(json.dumps(atlas,indent=1))
# Paint the continuous grain of the bark and its tangent-space relief.
# Offset noise by a smoothly varying phase so the grooves bend with the surface.
import numpy as np
rng=np.random.default_rng(1541)
n=768
def noise(w,h):
    field=rng.normal(size=(h,w)).astype(np.float32)
    tile=np.pad(field,2,mode='wrap')
    uv=Image.fromarray(tile)
    return np.array(uv.resize((n,n),Image.Resampling.BICUBIC,box=(2,2,w+2,h+2)))
offset=noise(10,7)*8+noise(20,11)*3+noise(81,52)*1.2
ix=(np.arange(n)[None,:]+offset.round().astype(int))%n
iy=np.arange(n)[:,None]
ridges=noise(69,10)[iy,ix]*.4+noise(31,8)[iy,ix]*.66+noise(115,33)[iy,ix]*.21
fissures=np.clip((-.28-ridges)*1.3,0.,1.)
height=.32*ridges-.45*fissures+noise(220,46)*.113+noise(550,390)*.066
tint=noise(n,n)*7+height*29+noise(12,10)*5.6
Image.fromarray(np.uint8(np.clip(np.stack([107+tint,97+tint,84+tint],axis=-1),0,255))).save(out/'bark.jpg',quality=94)
dx=np.roll(height,-1,axis=1)-np.roll(height,1,axis=1)
dy=np.roll(height,-1,axis=0)-np.roll(height,1,axis=0)
vec=np.stack([-dx,dy,np.ones_like(dx)],axis=-1)
vec/=np.linalg.norm(vec,axis=-1,keepdims=True)
Image.fromarray(np.uint8(127.5*(vec+1))).save(out/'bark_normal.png')
