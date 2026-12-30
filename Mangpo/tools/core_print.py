"""Draw independent high-resolution sign faces for the B1/B2 connection."""
from pathlib import Path
from PIL import Image, ImageFont, ImageDraw
from functools import lru_cache

out = Path(__file__).resolve().parent.parent / 'core'
board = Image.new('RGB', (2048, 2048), '#dce2e5')
d = ImageDraw.Draw(board)
white='#fffefb'
blue='#153c87'
black='#191c23'
gold='#ffd833'
red='#bc2733'


@lru_cache(None)
def font(size):
    return ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',size)


def t(x,y,text,size,color=white):
    f=font(size)
    a,b,c,e=d.textbbox((0,0),text,font=f)
    d.text((x-(a+c)*.5,y-(b+e)*.5),text,font=f,fill=color)


def r(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),fill=c)


def arrow(x,y,size,c=white,s=1):
    xy=[(-1,-.18),(-.18,-1),(.18,-1),(1,-.18),(.7,.15),(.2,-.39),
        (.2,1),(-.2,1),(-.2,-.39),(-.7,.15)]
    d.polygon([(x+size*a,y+size*b*s) for a,b in xy],fill=c)


for i, (names,eng) in enumerate([
    ('영통 · 선릉 · 왕십리', 'Yeongtong     Seolleung      Wangsimni'),
    ('매탄권선 · 수원 · 인천','MaetanGwonseon    Suwon       Incheon')]):
    y=320*i
    r(0,y,2048,304,blue)
    arrow(154,y+152,102)
    d.rounded_rectangle((318,y+43,530,y+262),32,fill=gold,outline=white,width=7)
    d.rounded_rectangle((364,y+80,484,y+206),20,fill=black)
    r(380,y+91,86,66,gold)
    for x in (391,456):
        d.ellipse((x-10,y+170,x+10,y+190),fill=gold)
        s=1 if x>400 else -1
        d.line((x,y+185,x+s*24,y+237),fill=black,width=12)
    t(745,y+111,'타는 곳',100)
    t(745,y+223,'Tracks  乘車場',51)
    t(1480,y+112,names,88)
    t(1480,y+224,eng,46)
r(0,640,1580,375,blue)
d.rounded_rectangle((52,690,324,964),50,outline=white,width=12)
d.line((52,798,324,798),fill=white,width=13)
for i in range(4):
    d.line((115+24*i,788-14*i,206+24*i,899-6*i),fill=white,width=29)
d.ellipse((103,729,236,838),fill=white)
t(952,775,'손잡이를 꼭 잡으세요',110)
t(952,915,'Hold onto the handrail',63)
r(0,1032,1580,322,blue)
t(910,1143,'엘리베이터',124)
t(910,1281,'Elevator   昇降機',63)
d.rounded_rectangle((33,1065,298,1325),30,outline=white,width=7)
arrow(111,1198,43)
arrow(222,1198,43,white,-1)
for i in (0,1):
    y=1370+334*i
    r(0,y,310,316,'#141614')
    t(155,y+158,'B2',131,'#ff7d2e')
    r(336,y,310,316,black)
    if i==0:
        arrow(491,y+158,105,'#f93839')
    else:
        d.ellipse((369,y+35,612,y+278),fill=red)
        r(398,y+130,183,55,white)
    r(680,y,374,316,blue)
    t(867,y+96,'B1' if i else 'B2',103)
    t(867,y+231,'대합실' if i else '승강장',65)
r(1080,1370,480,662,'#f2f0ed')
r(1080,1370,480,120,blue)
t(1320,1430,'안전한 이용을 위해',43)
for i,s in enumerate(['손잡이를 잡으세요', '걷거나 뛰지 마세요', '노란 선 안에 서세요', '유모차는 엘리베이터로']):
    y=1560+130*i
    d.ellipse((1108,y-32,1172,y+32),fill=gold)
    if i==0:
        d.line((1119,y+7,1161,y-9),fill=black,width=7)
        d.rounded_rectangle((1132,y-11,1149,y+16),radius=5,outline=black,width=5)
    elif i==1:
        d.ellipse((1137,y-23,1148,y-12),fill=black)
        d.line((1140,y-8,1134,y+5,1124,y+19),fill=black,width=5)
        d.line((1134,y+5,1149,y+6,1156,y+17),fill=black,width=5)
        d.line((1122,y-18,1158,y+17),fill=red,width=5)
    elif i==2:
        for x in [1132,1148]: d.rounded_rectangle((x-5,y-15,x+5,y+9),radius=5,fill=black)
        d.line((1118,y+17,1162,y+17),fill=black,width=4)
    else:
        d.arc((1122,y-16,1158,y+10),0,180,black,5)
        for x in [1131,1149]: d.ellipse((x-4,y+12,x+5,y+21),fill=black)
        d.line((1122,y-18,1158,y+17),fill=red,width=5)
    t(1360,y,s,30,black)
    r(1100,y+60,440,2,'#a5b0be')
r(1600,640,420,388,blue)
d.ellipse((1630,654,1989,1013),fill=white)
arrow(1810,830,132,black)
r(1600,1044,420,400,white)
d.ellipse((1611,1049,2008,1438),fill=white,outline=red,width=33)
arrow(1810,1240,125,black)
d.line((1674,1100,1950,1380),fill=red,width=32)
r(1600,1460,448,554,white)
r(1600,1460,448,115,red)
t(1824,1517,'주의',58)
t(1824,1666,'문에 기대지',58,black)
t(1824,1754,'마세요',58,black)
t(1824,1901,'Keep clear of doors',39,red)
board.save(out/'directions.png')
