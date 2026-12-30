"""Bilingual sign panels for concourse and underpass."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
base=Path(__file__).resolve().parents[1]/'surfaces'
for name,ko,en,arrow in [
 ('up','타는 곳    3   4','Platforms    Yeongtong · Wangsimni','↑'),
 ('down','타는 곳    1   2','Platforms    Suwon · Incheon','↑'),
 ('walk','나가는 곳    4 · 5 · 6 · 7','Exit    Taehang Underpass','↑'),
 ('main','나가는 곳   1 · 2 · 3 · 8','Exit    Main concourse','↑'),
 ('platforms','타는 곳     |     화장실','Platforms         Restrooms','↑'),
 ('east','나가는 곳    1 · 8','Exit    1 · 8','↑'),
 ('side','나가는 곳    2 · 3','Exit    2 · 3','↑'),
 ('west','나가는 곳    4 · 5','Exit    4 · 5','↑'),
 ('north','나가는 곳    6 · 7','Exit    6 · 7','↑'),
 ('left','타는 곳    3 · 4     /     화장실','Platforms                 Restrooms','←'),
 ('right','타는 곳    1 · 2','Platforms    Suwon · Incheon','→'),
 ('elevator','엘리베이터','Elevator','↑')]:
    exit_sign=ko.startswith('나가는')
    bg,fg=('#ffcf0f','#1a1d21') if exit_sign else ('#152b68','#ffffff')
    im=Image.new('RGB',(1620,284),bg)
    d=ImageDraw.Draw(im)
    def text(cx,cy,word,pt):
        f=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',pt)
        l,t,r,b=d.textbbox((0,0),word,font=f)
        d.text((cx-(l+r)/2,cy-(t+b)/2),word,font=f,fill=fg)
    text(142,142,arrow,221)
    text(882,99,ko,103)
    text(882,218,en.replace('Taehang','Taejang'),57)
    if name=='left':
        d.rectangle((0,0,1620,284),fill=bg)
        d.rectangle((816,0,1620,284),fill='#fafafa')
        text(119,131,'←',178)
        text(446,92,'타는 곳',111)
        text(494,212,'Platforms  3 · 4',63)
        fg=bg
        text(1377,99,'화장실',92)
        text(1377,209,'Restrooms',51)
        for i in [0,1]:
            x=939+i*194
            d.rounded_rectangle((x-89,45,x+89,238),radius=21,fill=bg)
            fg='#fafafa'
            if i:
                d.ellipse((x-37,64,x-8,93),fill=fg)
                d.arc((x-61,119,x+25,207),start=5,end=266,fill=fg,width=12)
                d.line((x-24,95,x-12,148,x+26,148,x+46,192,x+62,187),fill=fg,width=12,joint='curve')
                d.line((x-17,119,x+18,119),fill=fg,width=11)
            else:
                for xx in [x-40,x+40]:
                    d.ellipse((xx-15,70,xx+15,100),fill=fg)
                    d.rounded_rectangle((xx-16,104,xx+16,163),radius=7,fill=fg)
                    for s in [-1,1]:
                        d.line((xx+s*12,115,xx+s*24,148),fill=fg,width=10)
                        d.line((xx+s*10,148,xx+s*11,207),fill=fg,width=11)
                    if xx<x:d.polygon([(xx,115),(xx-30,171),(xx+30,171)],fill=fg)
            fg=bg
    elif name in ['up','down']:
        d.rectangle((0,0,1620,284),fill=bg)
        text(125,141,'↑',183)
        d.rounded_rectangle((243,51,411,222),radius=28,fill='#ffcc28')
        d.rounded_rectangle((277,71,379,174),radius=15,outline=bg,width=10)
        d.rectangle((292,92,365,129),fill=bg)
        for dx in [-1,1]:
            d.line((328+dx*31,169,328+dx*48,204),width=11,fill=bg)
        text(609,89,'타는 곳',99)
        text(604,213,'Tracks',57)
        for j in [0,1]:
            x=878+j*183
            d.rounded_rectangle((x-83,54,x+83,222),radius=24,outline=fg,width=8)
            text(x,140,str((3 if name=='up' else 1)+j),133)
        text(1373,99,'영통 · 왕십리' if name=='up' else '수원 · 인천',74)
        text(1374,197,'Yeongtong · Wangsimni' if name=='up' else 'Suwon · Incheon',38)
    if name in ('west','north'):
        d.rectangle((0,0,1620,284),fill=bg)
        text(810,119,'←   5    나가는 곳    4   →' if name=='west' else '←   7    나가는 곳    6   →',114)
        text(810,230,'Exit',61)
    im.save(base/('nav_'+name+'.png'))
im=Image.new('RGB',(1400,284),'#ffcc18')
d=ImageDraw.Draw(im)
fg='#15191e'
text(142,141,'↑',171)
text(680,131,'나가는 곳',155)
text(1190,138,'Exit',125)
im.save(base/'nav_exit.png')
im=Image.new('RGB',(1080,1600),'#1e4987')
d=ImageDraw.Draw(im)
fg='#ffffff'
text(540,227,'수원시 도서관',113)
text(540,411,'책나루',174)
text(540,622,'예약한 책을 망포역에서',69)
text(540,725,'만나 보세요',89)
for i in range(10):
    x=83+i*92
    y=866+(7*i)%5*32
    d.rounded_rectangle((x,y,x+81,1320),radius=9,fill=['#f7d06a','#80c0b8','#f2885f','#c6cdec'][i%4])
    d.rectangle((x+18,y+33,x+65,y+114),fill='#ffffea')
text(540,1467,'지하 1층  타는 곳 3 · 4번 입구',59)
im.save(base/'nav_ad.png')

