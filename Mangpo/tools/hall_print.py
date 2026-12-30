"""Original bilingual concourse artwork. Run before hall.py using Pillow.
Regenerates one padded atlas for every hall item and a numbered turnstile sheet.
"""
import json
from pathlib import Path
from functools import cache
from PIL import Image,ImageDraw,ImageFont
from math import cos,sin,pi
out=Path(__file__).resolve().parents[1]/"hall"
out.mkdir(exist_ok=True)
tiles={}
navy='#172e6b'
blue='#16579e'
yellow='#f2b81c'
ink='#111f34'
green='#116b67'
red='#c62236'
paper='#f8f8f5'
grey='#d7dfe7'
gold='#ffd574'

@cache
def font(size,bold=True):
    return ImageFont.truetype('C:/Windows/Fonts/'+('malgunbd.ttf' if bold else 'malgun.ttf'),size)

def start(k,w,h,c=paper):
    global d
    tiles[k]=Image.new('RGB',(w,h),c)
    d=ImageDraw.Draw(tiles[k])

def label(x,y,txt,size,c=ink,w=0,bold=True):
    while w and d.textlength(txt,font=font(size,bold))>w: size-=1
    d.text((x,y),txt,anchor="mm",font=font(size,bold),fill=c)

def circ(x,y,r,c):
    d.ellipse((x-r,y-r,x+r,y+r),fill=c)

def strip(key,ko,en,w=832,h=164,bg=navy,fg=paper):
    start(key,w,h,bg)
    label(w//2,h*.32,ko,int(h*.47),fg,w*.92)
    label(w//2,h*.78,en,int(h*.26),fg,w*.9,False)

def one(key,txt,w,h,bg,fg):
    start(key,w,h,bg)
    label(w*.5,h*.46,txt,int(h*.72),fg,w*.92)

def interface(key,title,en,a,b,accent):
    start(key,640,480,grey)
    d.rectangle((0,0,640,77),fill=navy)
    label(311,34,title,37,paper)
    label(320,127,en,29,navy)
    for i,(ko,sub) in enumerate((a,b)):
        x=32+296*i
        d.rounded_rectangle((x,190,x+278,387),13,fill=accent if not i else blue)
        label(x+139,258,ko,39,paper,250)
        label(x+139,324,sub,22,paper,250)
    label(316,436,'한국어      English       中文      日本語',24,ink)

def signs():
    start('arrow',240,272,'#07140d')
    for j in range(17):
        for i in range(15):
            go=(i+j in range(12,17) and (1<=i<=12) and (2<=j<=14)) or (1<=i<=3 and 6<=j<=14) or (1<=i<=9 and 12<=j<=14)
            circ(8+i*16,8+j*16,7,'#90ff23' if go else '#0c2518')
    start('reader',464,712,'#212931')
    label(111,61,'○',72,'#99eddc')
    label(352,61,'×',90,'#ffaf83')
    for i,(txt,pos) in enumerate((('요금',132),('잔액',214))):
        d.rectangle((55,pos,337,pos+67),fill='#717f76')
        for j in range(6): d.rectangle((80+j*41,pos+29,109+j*41,pos+35),fill='#3e5045')
        label(392,pos+33,txt,30,paper)
    d.rounded_rectangle((18,316,446,697),22,fill='#f1f0ec')
    label(232,388,'카드를 대 주세요',47,ink,399)
    label(232,449,'Place your card here',31,ink)
    d.rounded_rectangle((168,515,296,602),12,outline=navy,width=8)
    d.line((169,543,296,543),fill=navy,width=11)
    label(232,645,'교통카드',34,blue)
    one('library','수원시 책나루 스마트도서관',1792,193,'#23252e',gold)
    strip('return','도서 반납','Book Return',380,170,'#b4cf44',ink)
    strip('parcel','예약도서 대출','Reserved Books',360,132,'#eba924',ink)
    strip('tickets','승차권 발매 · 교통카드 충전','Tickets & Card Reload',864,182)
    strip('cash','지폐 투입구','Banknotes',282,89,paper,ink)
    strip('coin','동전','Coins',164,90,paper,ink)
    strip('collect','승차권 · 거스름돈','Tickets & Change',504,100,paper,ink)
    strip('locker','물품보관함','Lockers',900,170,navy,paper)
    strip('booth','고객안내실','Information',1256,216,blue,paper)
    strip('help','도움이 필요하신가요?','May I help you?',538,188,paper,navy)
    strip('counter','안내 창구','Information',402,123,navy,paper)
    for j in range(1,65):
        one('n'+str(j), '%02d'%j,108,74,navy,paper)
    interface('ticketui','승차권 발매 · 교통카드 충전','Choose a service',
              ('승차권 발매','Single Journey'),('카드 충전','Card Reload'),green)
    interface('libraryui','책나루 스마트도서관','Smart Library',
              ('도서 대출','Borrow'),('도서 반납','Return'),'#517e28')
    interface('lockerui','물품보관함','Lockers',('물품 보관','Store'),('물품 찾기','Collect'),green)
    start('hose',680,562,red)
    d.rounded_rectangle((181,39,498,347),27,outline=paper,width=10)
    d.polygon([(337,67),(382,139),(390,188),(419,157),(449,210),(443,261),(420,292),(387,310),(364,311),(380,277),(350,213),(341,259),(303,224),(294,266),(308,312),(268,294),(237,255),(238,217),(259,163),(280,200),(319,151)],fill=paper)
    label(340,402,'소화전',78,paper)
    label(340,497,'FIRE HYDRANT',44,paper)
    strip('alarm','발신기','Fire Alarm',240,128,red,paper)
    strip('toilet','화장실','Restrooms',956,204)
    for i,txt in enumerate(['남자','여자','장애인']):
        bg=['#125bb0','#bb405b','#163376'][i]
        start('wc'+str(i),360,486,bg)
        if i<2:
            circ(180,80,34,paper)
            d.rounded_rectangle((129,133,231,256),22,fill=paper)
            for s in (-1,1):
                x=180+s*64
                d.line((180+46*s,153,x+24*s,244),fill=paper,width=26)
                x=180+s*26
                d.rounded_rectangle((x-17,232,x+17,350),10,fill=paper)
            if i:d.polygon([(135,170),(225,170),(253,292),(107,292)],fill=paper)
        else:
            d.arc((54,161,230,334),-4,284,fill=paper,width=22)
            circ(125,73,28,paper)
            d.line((125,110,145,212,238,212,273,294,308,280),fill=paper,width=23,joint='curve')
            d.line((137,156,225,156),fill=paper,width=19)
        label(180,409,txt,52,paper)
    start('store',1932,220,'#08766d')
    d.rectangle((0,190,1932,220),fill='#f29722')
    label(415,90,'한결 편의점',122,paper)
    label(1330,108,'CONVENIENCE STORE',65,'#ccf5ec')
    strip('open','출입문','Entrance',340,125,green,paper)
    strip('cafe','따뜻한 커피','Fresh Coffee',520,201,'#533727',paper)
    strip('ice','시원한 음료','Cold Drinks',522,201,blue,paper)
    for i,(ko,en,c) in enumerate([('우유','MILK','#205f99'),('감자칩','CHIPS','#cf4112'),('보리차','BARLEY TEA','#7b532e'),('비타민','VITAMIN','#eb9623'),('생수','WATER','#2a8eb2'),('초코','CHOCO','#5d2b1c'),('녹차','GREEN TEA','#4c7b22'),('커피','COFFEE','#803b32')]):
        start('pkg'+str(i),164,224,c)
        d.rectangle((0,19,164,25),fill='#f2c769')
        label(82,79,ko,43,paper,154)
        label(82,123,en,21,paper,150)
        if i==0:
            d.polygon([(0,164),(49,147),(79,168),(130,152),(164,175),(164,224),(0,224)],fill=paper)
            d.line((0,189,164,189),fill=c,width=7)
        elif i==1:
            for off in (-25,0,25):
                d.ellipse((51+off,145,93+off,206),fill='#ffba4e',outline='#efd592',width=3)
        elif i in (2,6):
            for u in (0,1):
                d.ellipse((26+u*55,146+u*18,85+u*55,181+u*18),fill='#c6ca62')
            d.line((49,159,112,184),fill=paper,width=3)
        elif i in (3,4):
            circ(82,176,35,paper)
            circ(82,176,31,'#ffbe37' if i==3 else '#82c5d3')
            if i==3:
                for j in range(8):
                    a=j*pi/4
                    d.line((82,176,82+31*cos(a),176+31*sin(a)),fill=paper,width=2)
            else: d.arc((60,150,104,199),0,90,paper,width=4)
        else:
            d.ellipse((48,170,110,206),fill='#b88448')
            d.ellipse((33,146,96,181),fill='#dca868')
            d.arc((56,139,78,189),-70,78,fill='#443122',width=4)
            d.arc((70,159,96,206),-70,78,fill='#443122',width=4)
    for i in range(4): one('price'+str(i),['1,200원','1,500원','2,000원','2,500원'][i],123,55,paper,ink)
    # An original tourism print with a stylised fortress and warm lightbox palette.
    start('print',1050,1500,'#ed4e22')
    d.rectangle((0,1090,1050,1500),fill=paper)
    label(525,119,'수원에서 만나요',63,gold)
    label(525,346,'수원화성',208,paper)
    d.line((83,496,965,496),fill=gold,width=7)
    label(525,575,'성곽을 따라 걷는 하루',65,paper)
    circ(525,897,217,'#ffaf3c')
    d.rectangle((0,966,1050,1090),fill='#2a3552')
    for i in range(14): d.rectangle((12+i*77,927,68+i*77,968),fill='#2a3552')
    for i in range(5):
        x=344+90*i
        d.rectangle((x,787,x+19,1013),fill='#382436')
    d.polygon([(185,733),(317,758),(418,709),(632,709),(731,758),(865,733),(802,806),(248,806)],fill='#172b46')
    d.rectangle((267,810,785,828),fill='#953433')
    d.rounded_rectangle((439,971,612,1186),86,fill=paper)
    label(525,1250,'SUWON HWASEONG',80,navy,963)
    label(525,1396,'역사와 일상이 만나는 길',59,ink)

def atlas():
    pixels=4096
    sheet=Image.new('RGB',(pixels,pixels),'#292b2c')
    coord={}
    pad=12
    xx=yy=hi=0
    for key,im in sorted(tiles.items(),key=lambda it:-it[1].height):
        w,h=im.size
        if xx+w+2*pad>pixels:
            xx=0
            yy+=hi+pad*2
            hi=0
        assert yy+h+pad*2<=pixels,(key,yy,h)
        x=xx+pad
        y=yy+pad
        sheet.paste(im,(x,y))
        for (left,top,right,bot),p,size in [
            ((0,0,1,h),(x-pad,y),(pad,h)),((w-1,0,w,h),(x+w,y),(pad,h)),
            ((0,0,w,1),(x,y-pad),(w,pad)),((0,h-1,w,h),(x,y+h),(w,pad))]:
            sheet.paste(im.crop((left,top,right,bot)).resize(size),p)
        coord[key]=[x/pixels,1-(y+h)/pixels,w/pixels,h/pixels]
        hi=max(hi,h)
        xx+=w+2*pad
    global d
    strip('tap','교통카드 충전','Place your card here',472,215,paper,navy)
    sheet.paste(tiles['tap'],(512,3400))
    coord['tap']=[512/4096,1-(3400+215)/4096,472/4096,215/4096]
    start('manual',560,620,paper)
    d.rectangle((0,0,560,119),fill=green)
    label(280,53,'예약도서 이용안내',46,paper)
    for j,(a,b) in enumerate([('원하는 책을 예약하세요.','Reserve a book.'),
                              ('회원증을 인식해 주세요.','Scan your library card.'),
                              ('보관함에서 책을 꺼내세요.','Collect your book.')]):
        y=198+j*144
        circ(60,y,32,green)
        label(60,y-2,str(j+1),34,paper)
        label(306,y-15,a,32,ink,398)
        label(306,y+31,b,27,navy,395,False)
    for v in range(2):
        start('promo'+str(v),512,784,[green,'#9f361f'][v])
        label(256,105,['시원한 여름','오늘의 커피'][v],69,paper)
        label(256,208,['과일 한 컵','깊은 향 한 잔'][v],62,gold)
        circ(256,444,160,['#eee2b4','#efc08a'][v])
        if v==0:
            for j,c in enumerate(['#eb9543','#ed6f23','#e75235']):
                x=185+(j%2)*145
                y=401+(j//2)*112
                circ(x,y,67,paper)
                circ(x,y,63,c)
                for k in range(8):
                    a=k*pi/4
                    d.line((x,y,x+63*cos(a),y+63*sin(a)),fill=paper,width=4)
            d.ellipse((235,481,355,523),fill='#2f8236')
        else:
            d.rectangle((325,397,408,505),fill=paper)
            d.rectangle((346,417,393,488),fill='#efc08a')
            circ(238,446,126,paper)
            circ(238,446,112,'#522918')
            circ(238,446,95,'#84472e')
            for j in range(4):
                d.arc((180+j*8,387+j*8,296-j*8,503-j*8),20,230,fill='#f3d4ae',width=8)
        label(256,684,'한결 편의점',44,paper)
    for key,x,y in [('manual',1080,3150),('promo0',1750,3170),('promo1',2300,3170)]:
        w,h=tiles[key].size
        sheet.paste(tiles[key],(x,y))
        coord[key]=[x/4096,1-(y+h)/4096,w/4096,h/4096]
    sheet.save(out/'artwork.png')
    (out.parent/'tools'/'hall_uv.json').write_text(json.dumps(coord,indent=1))
    print('Atlas rows',yy+hi+pad*2)
    start('serial',2048,1024,navy)
    for i in range(64): label(i%8*256+128,i//8*128+57,str(101+i),99,paper)
    tiles['serial'].save(out/'serial.png')

signs()
atlas()

