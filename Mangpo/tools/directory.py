"""Original wayfinding map for the modelled passage, viewed from the platform approach."""
from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
folder=Path(__file__).resolve().parents[1]/'surfaces'
img=Image.new('RGB',(1600,1010),'#f1efe8')
d=ImageDraw.Draw(img)
def line(x,y,s,px,c='#18263b'):
    d.text((x,y),s,font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',px),fill=c,anchor='mm')
d.rectangle((0,0,1600,200),fill='#172a52')
line(800,96,'망포역   지하보도 안내     Underpass',76,'white')
d.rectangle((156,410,1444,573),fill='#c4c7c6')
for x,num in [(234,(6,7)),(1366,(5,4))]:
    d.rectangle((x-78,239,x+78,748),fill='#c4c7c6')
    for y,n in zip((280,728),num):
        d.rounded_rectangle((x-86,y-73,x+86,y+73),22,fill='#ffce1c')
        line(x,y,str(n),100)
d.rectangle((714,491,886,863),fill='#c4c7c6')
line(800,322,'나가는 곳    Exits',64)
line(800,498,'←    7  ·  6                            4  ·  5    →',58)
line(797,662,'↓',96)
d.rounded_rectangle((455,782,1145,966),21,fill='#193977')
line(800,872,'타는 곳   Platforms',65,'white')
img.save(folder/'nav_map.png')
img=Image.new('RGB',(540,224),'#ba2230')
d=ImageDraw.Draw(img)
line(270,64,'우 체 통',81,'white')
line(270,166,'P O S T',57,'white')
img.save(folder/'postbox.png')
