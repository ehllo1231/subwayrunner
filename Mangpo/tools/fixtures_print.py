"""Source artwork for the platform furniture, Python + Pillow + NumPy.
Draw on clean sheets from coordinates. No reference image pixels enter the build.
"""
from pathlib import Path
from functools import cache
import numpy as np
from PIL import Image, ImageFont, ImageDraw

out=Path(__file__).resolve().parents[1]/'fixtures'
out.mkdir(exist_ok=True)
navy='#102d68'
ink='#162137'
gray='#51637a'
yellow='#f6b81a'
white='#fcfdfa'
teal='#066852'
red='#bb2238'

@cache
def font(size,bold):
    return ImageFont.truetype('C:/Windows/Fonts/'+('malgunbd.ttf' if bold else 'malgun.ttf'),size)

def label(x,y,value,size,colour=ink,align='mm',bold=True,limit=0):
    f=font(size,bold)
    while limit and d.textlength(value,font=f)>limit:
        size-=1
        f=font(size,bold)
    d.text((x,y),value,font=f,fill=colour,anchor=align)

def disk(x,y,r,fill,stroke=None,weight=1):
    d.ellipse((x-r,y-r,x+r,y+r),fill=fill,outline=stroke,width=weight)

def sign():
    global d
    top=Image.new('RGB',(4096,362),navy)
    d=ImageDraw.Draw(top)
    d.rectangle((0,338,4096,362),fill=yellow)
    disk(188,170,114,yellow)
    label(188,166,'K241',75)
    label(380,159,'망포역 종합안내',148,white,'lm')
    label(1600,186,'Mangpo Station Information',90,white,'lm',False)
    top.save(out/'header.png')

def route():
    global d
    im=Image.new('RGB',(4096,2304),white)
    d=ImageDraw.Draw(im)
    # Official station numbers skip K268. Rows turn in alternating directions.
    names=('청량리 왕십리 서울숲 압구정로데오 강남구청 선정릉 선릉 한티 도곡 구룡 개포동 대모산입구 수서 '
           '복정 가천대 태평 모란 야탑 이매 서현 수내 정자 미금 오리 죽전 보정 '
           '구성 신갈 기흥 상갈 청명 영통 망포 매탄권선 수원시청 매교 수원 고색 오목천 '
           '어천 야목 사리 한대앞 중앙 고잔 초지 안산 신길온천 정왕 오이도 달월 월곶 '
           '소래포구 인천논현 호구포 남동인더스파크 원인재 연수 송도 인하대 숭의 신포 인천').split()
    nums=[n for n in range(209,273) if n!=268]
    assert len(nums)==len(names)==63 and names[nums.index(241)]=='망포'
    d.rectangle((0,0,4096,270),fill='#ebeff5')
    d.rectangle((95,66,120,201),fill=yellow)
    label(180,122,'수인분당선 노선도',103,navy,'lm')
    label(1110,148,'Suin–Bundang Line',64,gray,'lm',False)
    disk(3062,135,48,white,red,12)
    label(3150,128,'현재 위치',56,red,'lm')
    label(3440,136,'You are here',47,gray,'lm',False)
    l,r=222,3874
    step=(r-l)/12
    for row in range(5):
        y=462+285*row
        end=r if row!=4 else l+step*10
        d.line((l,y,end,y),fill=yellow,width=32)
        if row<4:
            x=r if row%2==0 else l
            start=-90 if row%2==0 else 90
            d.arc((x-145,y-16,x+145,y+301),start,start+180,yellow,32)
    for i,(num,name) in enumerate(zip(nums,names)):
        row,col=divmod(i,13)
        if row%2: col=12-col
        x=round(l+step*col)
        y=462+285*row
        focus=num==241
        colour=red if focus else ink
        if focus:
            d.rounded_rectangle((x-135,y-161,x+135,y-65),20,red)
            label(x,y-118,'망포',58,white)
        else:
            label(x+(42 if num==261 else 0),y-92,name,55,colour,limit=266)
        disk(x,y,49 if focus else 37,white,red if focus else '#875b11',12 if focus else 7)
        if focus: disk(x,y,25,red)
        label(x,y+77,'K'+str(num),39,red if focus else gray)
    d.line((96,1796,4000,1796),fill='#8f9db5',width=4)
    for col,(floor,ko,en) in enumerate([('B2','타는 곳','Tracks'),('B1','대합실 · 화장실 · 발매기','Concourse · Restrooms · Tickets'),('1F','나가는 곳  1 – 8','Exits 1 – 8')]):
        x=(105,1170,2830)[col]
        d.rounded_rectangle((x,1880,x+190,2070),22,navy)
        label(x+95,1967,floor,87,white)
        label(x+251,1914,ko,70,ink,'lm')
        label(x+251,2014,en,57,gray,'lm',False)
    d.rectangle((0,2150,4096,2304),fill=navy)
    label(110,2223,'이용하실 열차의 행선지를 확인해 주십시오.',53,white,'lm')
    label(3990,2226,'Please check the destination before boarding.',48,white,'rm',False)
    im.save(out/'route.png')

def lcd(up):
    global d
    # The 2026 footage shows large warm-white and amber words over a black screen.
    frame=Image.new('RGB',(1920,1080),'#101319')
    d=ImageDraw.Draw(frame)
    gold='#ffb538'
    frost='#ffece3'
    label(50,62,'수인분당선',62,'#64bce3','lm')
    label(1866,66,'망포    K241',57,'#64bce3','rm')
    label(960,270,'안전한 승차를 위해',134,gold)
    label(960,454,'한 걸음 물러서 주세요',135,frost)
    label(960,650,'Please stand back from the doors.',86,gold)
    stops=['매교','수원시청','매탄권선','망포'] if up else ['상갈','청명','영통','망포']
    d.line((0,887,1920,887),fill=gold,width=21)
    for i,station in enumerate(stops):
        x=220+490*i
        disk(x,887,41,gold)
        d.rounded_rectangle((x-181,913,x+181,1039),63,fill=frost if i==3 else '#ffc675',outline=gold,width=9)
        label(x,969,station,68,'#412512')
    frame.save(out/('up.png' if up else 'down.png'))

def air():
    global d
    sticker=Image.new('RGB',(1040,332),'#e7e8e6')
    d=ImageDraw.Draw(sticker)
    label(520,90,'한국철도',76,navy)
    label(520,178,'승강장 공기청정기',53,ink)
    label(520,255,'Platform Air Purifier',44,gray)
    sticker.save(out/'airlabel.png')
    vent=Image.new('RGB',(1592,484),'#c6c7c3')
    d=ImageDraw.Draw(vent)
    for j in range(14):
        for i in range(23):
            x=13+68*i+(j%2)*32
            y=12+j*33
            d.rounded_rectangle((x,y,x+56,y+23),8,'#f0f1e8')
            d.rounded_rectangle((x,y,x+56,y+20),8,'#232523')
    vent.save(out/'outlet.png')
    grill=Image.new('RGB',(1318,1556),'#d2d0c9')
    d=ImageDraw.Draw(grill)
    for j in range(58):
        for i in range(52):
            x=8+i*25
            y=10+j*26
            d.rounded_rectangle((x,y,x+20,y+21),5,'#efeee8')
            d.rounded_rectangle((x,y,x+19,y+19),4,'#6b6a69')
            d.rounded_rectangle((x,y,x+17,y+15),4,'#323331')
    grill.save(out/'filter.png')

def escape():
    global d
    green='#00a678'
    ivory='#f2fff5'
    fg=Image.new('RGB',(1024,960),green)
    d=ImageDraw.Draw(fg)
    d.rectangle((130,141,556,800),fill=ivory)
    def path(pts,col,w):
        d.line(pts,fill=col,width=w,joint='curve')
        for x,y in pts: disk(x,y,w*.5,col)
    disk(416,223,47,green)
    path([(181,420),(233,325),(373,317),(464,409),(554,409)],green,56)
    path([(373,336),(306,496)],green,99)
    path([(301,485),(260,620),(145,620)],green,64)
    path([(320,465),(443,624),(500,736)],green,63)
    d.polygon([(645,449),(823,449),(744,372),(844,372),(973,504),(844,635),(744,635),(823,553),(645,553)],fill=ivory)
    fg.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(out/'egress.png')
    rev=Image.new('RGB',(1024,960),ivory)
    d=ImageDraw.Draw(rev)
    d.polygon([(850,378),(417,378),(648,142),(434,142),(94,480),(434,818),(648,818),(417,580),(850,580)],fill=green)
    rev.paste(fg.resize((219,207),Image.Resampling.LANCZOS).transpose(Image.Transpose.FLIP_LEFT_RIGHT),(752,691))
    rev.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(out/'reverse.png')

def timber():
    W,H=2048,448
    rng=np.random.default_rng(241)
    xx,yy=np.meshgrid(np.linspace(0,1,W),np.linspace(0,1,H))
    def noise(w,h):
        v=rng.normal(size=(h,w)).astype(np.float32)
        return np.array(Image.fromarray(v).resize((W,H),Image.Resampling.BICUBIC))
    bends=yy+noise(6,12)*.009+noise(11,36)*.002
    for x,y in [(.12,.28),(.74,.85),(.68,.49),(.31,.65)]:
        bends+=(yy-y)*np.exp(-((xx-x)**2/.00084+(yy-y)**2/.00095))
    grain=np.sin(bends*141*np.pi+noise(7,22))
    fibres=grain*3.9+grain**3*3.8+noise(17,431)*4.7+noise(60,383)*4
    stain=noise(6,31)*4+noise(2,9)*5+noise(10,129)*3+noise(W,H)*3+fibres
    arr=np.zeros((H,W,3))
    for i,col in enumerate([155,107,75]):
        arr[:,:,i]=col+stain*(1-.1*i)+np.repeat(rng.normal(0,4,8),H//8)[:,None]
    Image.fromarray(np.uint8(arr.clip(0,255))).save(out/'wood.jpg',quality=96)
    dy,dx=np.gradient(fibres)
    vec=np.dstack((-dx*.017,dy*.013,np.ones_like(dx)))
    vec/=np.linalg.norm(vec,axis=2,keepdims=True)
    Image.fromarray(np.uint8(127.5*(vec+1))).save(out/'wood_normal.png')
    Image.fromarray(np.uint8((99+noise(20,40)*9+stain*.7).clip(0,255))).save(out/'wood_rough.png')

def speaker():
    global d
    mesh=Image.new('RGB',(460,1120),'#e0ded4')
    d=ImageDraw.Draw(mesh)
    for j in range(99):
        for i in range(33):
            x=17+i*13+(j%2)*6
            y=17+j*11
            disk(x,y,5,'#a2a097')
            disk(x,y,4,'#484a4d')
    mesh.save(out/'grille.png')

sign()
route()
air()
escape()
lcd(True)
lcd(False)
speaker()
timber()

