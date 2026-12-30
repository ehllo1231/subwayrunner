"""Vector artwork for our 351x34 interpretation. Korean fonts from local system."""
from pathlib import Path
from functools import lru_cache
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]/'train'
root.mkdir(exist_ok=True)
@lru_cache(None)
def font(n,b=True):
    return ImageFont.truetype('C:/Windows/Fonts/malgun'+('bd' if b else '')+'.ttf',n)
def canvas(w,h,c):
    global im,d
    im=Image.new('RGB',(w,h),c)
    d=ImageDraw.Draw(im)
def text(x,y,s,n,c='#152943',b=True):
    d.text((x,y),s,font=font(n,b),fill=c,anchor='mm')
def save(key):
    im.save(root/(key+'.png'))
gold='#efae15'
navy='#11263f'
white='#fafaf6'
blue='#02579c'
red='#bc3f44'
canvas(2048,256,white)
d.rectangle((0,0,2048,53),navy)
text(204,25,'수인분당선   Suin•Bundang Line',24,white)
text(1799,25,'인천  Incheon    ↔    왕십리  Wangsimni',22,white)
d.line((28,136,2020,136),gold,18)
for i,s in enumerate('인천 오이도 안산 중앙 한대앞 야목 오목천 수원 고색 매교 수원시청 매탄권선 망포 영통 청명 상갈 기흥 구성 죽전 정자 서현 이매 야탑 모란 복정 수서 개포동 선릉 강남구청 서울숲 왕십리'.replace('수원 고색','고색 수원').split()):
    x=47+i*65
    c=red if s=='망포' else navy
    d.ellipse((x-11,125,x+11,147),white,outline=c,width=5)
    text(x,90 if i%2 else 182,s,23,c)
    if s=='망포':text(x,217,'Mangpo',17,red)
text(1760,236,'주요 역 안내   |   Selected stations',15)
save('ribbon')
canvas(1024,224,navy)
d.rectangle((0,0,1024,11),gold)
text(211,56,'이번 역   This station',36,white)
text(218,146,'망 포',98,'#ffcc24')
text(697,108,'Mangpo',77,white)
text(704,183,'영통 방면    Towards Yeongtong',27,white)
d.ellipse((914,73,974,133),gold)
text(944,100,'›',50)
save('next')
canvas(768,94,'#22312e')
text(385,41,'이번 역     망 포      Mangpo',58,'#faca37')
for x in range(0,768,4):d.line((x,0,x,94),'#151c1d',1)
for y in range(0,94,4):d.line((0,y,768,y),'#151c1d',1)
save('dot')
canvas(512,128,'#f6efe2')
d.rectangle((0,0,61,127),red)
text(33,54,'!',53,white)
text(288,36,'출입문에 기대지 마세요',33,red)
text(288,90,'Do not lean against the doors',24)
save('warn')
canvas(512,144,'#e5e7e6')
text(253,64,'KORAIL',116,blue)
save('operator')
canvas(768,160,'#181f26')
text(185,74,'왕십리',85,'#ffa632')
text(538,84,'Wangsimni',65,'#a9df46')
for x in range(0,768,5):d.line((x,0,x,160),'#141c1f',1)
for y in range(0,160,5):d.line((0,y,768,y),'#141c1f',1)
save('destination')
for i in range(6):
    canvas(440,116,'#cdcdca')
    text(218,51,'351'+str([0,1,2,3,4,9][i])+'34',83)
    save('unit'+str(i))
canvas(512,136,'#f8d471')
text(252,43,'교통약자 배려석',46)
text(251,99,'PRIORITY SEATING',25)
save('priority')
canvas(312,400,white)
d.rectangle((0,0,312,78),red)
text(156,33,'비상 시 행동요령',30,white)
for i,s in enumerate(['비상통화장치','출입문 개방','안전하게 대피']):
    d.ellipse((16,102+i*98,77,163+i*98),navy)
    text(47,128+i*98,str(i+1),32,white)
    text(186,118+i*98,s,23)
    for j in range(3):d.line((106,143+i*98+j*8,274-16*j,143+i*98+j*8),'#898e92',3)
save('notice')

for i,(title,sub,c,bg) in enumerate([
    ('수원화성으로 떠나요','SUWON   •   행궁동 골목 산책','#106780','#d7edf3'),
    ('오늘은 책 한 권','망포역   책나루    |    수원시 도서관','#8e413a','#ffe0bc'),
    ('안전한 여행을 위해','이동 중에는 손잡이를 꼭 잡아 주세요','#224788','#eef1f8'),
    ('바다까지, 수인분당선','SUIN  BUNDANG     •     오이도 · 인천','#276490','#ccedeb')]):
    canvas(1024,226,bg)
    d.rectangle((0,0,18,226),c)
    text(411,75,title,69,c)
    text(412,164,sub,35,navy)
    for k in range(4):
        x=800+48*k
        if i%2:
            d.polygon([(x,44),(x+36,39),(x+56,189),(x+22,194)],fill=[c,'#d38052',navy,white][k])
            d.line((x+13,64,x+41,59),white,4)
        else:
            d.ellipse((x-18,120-k*22,x+65,196-k*22),[c,'#3498a2','#f8ab1d',white][k])
    save('placard'+str(i))
