"""Station and exit panels in a single atlas. Windows Malgun Gothic raster only."""
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
from functools import lru_cache

OUT = Path(__file__).resolve().parent.parent/'entrance'
OUT.mkdir(exist_ok=True)
ink, white, gold, blue = '#151c26', '#f6f8fa', '#ffbf10', '#073c7f'
canvas = Image.new('RGB', (3072,2048),blue)
d = ImageDraw.Draw(canvas)


@lru_cache(None)
def font(n):
    return ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf', n)


def text(x,y,caption,size,color=white):
    f=font(size)
    a,b,c,e=d.textbbox((0,0),caption,font=f)
    d.text((x-(a+c)/2,y-(b+e)/2),caption,font=f,fill=color)


def box(x,y,w,h,c):
    d.rectangle((x,y,x+w-1,y+h-1),fill=c)


def circle(x,y,r,c):
    d.ellipse((x-r,y-r,x+r,y+r),fill=c)


def train(x,y):
    d.rounded_rectangle((x-56,y-54,x+56,y+41),23,fill=ink)
    d.rounded_rectangle((x-44,y-42,x+44,y+5),9,fill=gold)
    for s in (-1,1):
        circle(x+32*s,y+22,9,gold)
        d.line((x+27*s,y+29,x+51*s,y+62),fill=ink,width=10)
    d.line((x-43,y+51,x+43,y+51),fill=ink,width=8)


def fascia(i):
    y=i*244
    circle(128,y+115,89,gold)
    text(128,y+115,'K241',49,ink)
    text(439,y+112,'망 포',148)
    text(804,y+76,'Mangpo',87)
    text(804,y+163,'網 浦    マンポ',43)
    box(1052,y+40,3,150,'#5b82aa')
    text(1248,y+81,'수인분당선',61)
    text(1248,y+160,'Suin–Bundang Line',32)
    d.rounded_rectangle((1478,y+27,1653,y+202),20,outline=gold,width=5)
    text(1566,y+115,str(i+1),134,gold)


def pole(i):
    x=1742+(i%4)*222
    y=(i//4)*985
    box(x,y,208,155,gold)
    train(x+104,y+79)
    circle(x+104,y+239,65,gold)
    text(x+104,y+239,'K241',35,ink)
    text(x+104,y+387,'망',110)
    text(x+104,y+528,'포',110)
    text(x+104,y+637,'Mangpo',40)
    text(x+104,y+701,'網 浦',37)
    box(x,y+768,208,198,gold)
    text(x+104,y+839,str(i+1),120,blue)
    text(x+104,y+937,'출입구  EXIT',25,ink)


for i in range(8):
    fascia(i)
    pole(i)
box(2640,0,420,645,'#fcf1cd')
text(2850,70,'주의',70,ink)
circle(2850,253,136,'#c2282c')
circle(2850,253,114,white)
circle(2823,176,24,ink)
d.line((2822,209,2856,263,2887,199),fill=ink,width=24)
d.line((2822,208,2822,290,2780,343),fill=ink,width=29)
d.line((2822,278,2875,334),fill=ink,width=26)
d.line((2758,164,2944,345),fill='#c2282c',width=22)
box(2640,412,420,233,'#bf2c27')
text(2850,482,'계단에서는',52)
text(2850,568,'휴대전화 주의',51)
box(2640,668,420,548,white)
box(2640,668,420,107,blue)
text(2850,722,'금연구역',59)
circle(2850,937,137,'#c12c28')
circle(2850,937,110,white)
box(2762,940,140,31,ink)
box(2910,940,13,31,ink)
box(2931,940,10,31,ink)
d.line([(2935,920),(2935,901),(2892,878),(2892,854)],fill=ink,width=11)
d.line((2756,846,2944,1032),fill='#c12c28',width=22)
text(2850,1144,'NO SMOKING',44,ink)
box(2640,1240,420,578,gold)
text(2850,1315,'자전거',66,ink)
text(2850,1404,'경사로',66,ink)
for x in (2754,2946):
    circle(x,1635,72,ink)
    circle(x,1635,59,gold)
d.line([(2754,1635),(2811,1542),(2904,1542),(2850,1635),(2754,1635)],fill=ink,width=13)
d.line([(2946,1635),(2894,1514),(2940,1514)],fill=ink,width=13)
d.line([(2850,1635),(2798,1518),(2775,1518)],fill=ink,width=13)
text(2850,1761,'Bicycle ramp',42,ink)
for i in range(8):
    x=i*202
    box(x,1960,194,84,gold)
    text(x+97,2002,f'{i+1}번 출구',39,ink)
canvas.save(OUT/'identity.png')
