from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
out=Path(__file__).resolve().parents[1]/'surfaces'
def text(p,s,n,c='#f8f9fa'):
    d.text(p,s,font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',n),fill=c,anchor='mm')
for i in range(9):
    im=Image.new('RGB',(1080,296),'#141d26')
    d=ImageDraw.Draw(im)
    d.line((0,289,1080,289),'#edb32c',13)
    if i:
        d.ellipse((61,32,271,242),'#ffc638')
        text((165,121),str(i),150,'#16202a')
        text((587,117),'나가는 곳',110,'#ffca38')
        text((584,217),'Exit',48)
    else:
        text((413,95),'타는 곳',108)
        text((413,210),'Tracks   1 · 2 · 3 · 4',49)
    text((932,125),'↑',169,'#ffca38')
    im.save(out/(('to_exit'+str(i) if i else 'to_hall')+'.png'))

im=Image.new('RGB',(424,928),'#eba625')
d=ImageDraw.Draw(im)
d.rectangle((0,0,424,220),'#263644')
text((212,76),'안전구역',76,'#ffbc38')
text((212,166),'Safety Zone',41)
text((212,296),'망 포 역',48,'#22262a')
text((212,371),'MANGPO',24,'#22262a')
text((212,688),'비상시  누르세요',33,'#962d2a')
text((212,752),'PUSH FOR HELP',23,'#962d2a')
d.rectangle((0,840,424,906),'#242934')
text((212,870),'KORAIL',40)
im.save(out/'to_safe.png')
for name,label in [('4576','←  4 · 5       나가는 곳      6 · 7  →'),('1238','↑  2 · 3       나가는 곳      1 · 8  ↓'),('67','↑  7       나가는 곳      6  ←'),('45','←  4       나가는 곳      5  ↑'),('123','↑  3       나가는 곳      2  →'),('18','←  1       나가는 곳      8  →')]:
    im=Image.new('RGB',(1496,252),'#ffcd25')
    d=ImageDraw.Draw(im)
    text((748,94),label,82,'#15202a')
    text((748,194),'Exit',47,'#15202a')
    im.save(out/('nav_'+name+'.png'))

im=Image.new('RGB',(1080,296),'#172953')
d=ImageDraw.Draw(im)
text((167,127),'←',159)
text((680,95),'타는 곳',112)
text((670,211),'Tracks     1 · 2 · 3 · 4',45)
im.save(out/'to_turn.png')
for i,(label,sub,col,bg) in enumerate([
    ('내리는 사람 먼저','전동차와 승강장 사이를 조심하세요','#bf462f','#fff4da'),
    ('계단은 천천히','오른쪽으로 한 걸음씩 이동해 주세요','#165586','#e1edf5'),
    ('수인분당선','망포역   |   역 이용 안내','#126b72','#def2e6')]):
    im=Image.new('RGB',(930,1336),bg)
    d=ImageDraw.Draw(im)
    d.rectangle((0,0,930,77),col)
    text((464,35),'KORAIL      •      MANGPO        K241',30)
    text((464,229),label,89,col)
    text((464,344),sub,41,'#223146')
    if i==1:
        for j in range(5):d.rectangle((138+j*119,989-j*97,733,1085),col)
        d.ellipse((351,477,434,559),'#223146')
        d.line((382,582,351,756,291,838),'#223146',47)
        d.line((351,733,457,738,472,822),'#223146',47)
        d.line((282,670,369,612,484,647),'#223146',35)
    elif i==0:
        d.rounded_rectangle((165,483,765,1069),88,col)
        d.rounded_rectangle((205,537,725,874),25,'#193453')
        text((465,691),'망   포',82,'#ffcb27')
        for x in (278,654):d.ellipse((x-42,920,x+42,1004),'white')
    else:
        d.line((268,438,268,1158),'#eca822',27)
        for j,n in enumerate(('청명','영통','망포','매탄권선','수원시청','매교')):
            y=490+119*j
            d.ellipse((238,y-30,298,y+30),bg,'#273b4a',7)
            text((541,y-4),n,62,'#cf4537' if j==2 else col)
    text((464,1234),'안전하고 편리한 철도 여행',36,col)
    im.save(out/('to_poster'+str(i)+'.png'))

im=Image.new('RGB',(1620,284),'#152b68')
d=ImageDraw.Draw(im)
text((151,130),'←',191)
text((906,91),'타는 곳      |     화장실',99)
text((906,214),'Platforms                Restrooms',54)
im.save(out/'nav_bend.png')
