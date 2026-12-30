"""Hand-authored plates and LED matrices, with no external image input."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out=Path(__file__).resolve().parents[1]/'train'
out.mkdir(exist_ok=True)
kr='C:/Windows/Fonts/malgunbd.ttf'
sans='C:/Windows/Fonts/arialbd.ttf'
black='C:/Windows/Fonts/ariblk.ttf'

def words(im,rect,label,col,path=kr,italic=0):
    x,y,w,h=rect
    font=ImageFont.truetype(path,220)
    l,t,r,b=font.getbbox(label)
    mask=Image.new('L',(r-l+2,b-t+2))
    ImageDraw.Draw(mask).text((1-l,1-t),label,255,font=font)
    if italic:
        mask=mask.transform((mask.width+italic,mask.height),Image.Transform.AFFINE,(1,italic/mask.height,-italic,0,1,0),Image.Resampling.BICUBIC)
    mask=mask.resize((w,h),Image.Resampling.LANCZOS)
    im.paste(col,(x,y,x+w,y+h),mask)

for end,num in [('front','351034'),('rear','351934')]:
    im=Image.new('RGBA',(2048,1024))
    d=ImageDraw.Draw(im)
    ink=(240,245,249,255)
    # The letter forms and the arced rail on the globe are drawn locally.
    words(im,(16,57,316,252),'K',ink,black,43)
    words(im,(625,57,817,252),'RAIL',ink,black,43)
    d.ellipse((293,25,655,344),fill=ink)
    for y,h in [(5,21),(66,33)]:
        d.arc((208,57+y,749,406+y),187,350,fill=(0,0,0,0),width=h)
    words(im,(20,398,1402,259),num,(39,46,65,255),sans)
    d.rounded_rectangle((1490,8,2038,417),radius=20,fill=(235,237,236,255),outline=(103,112,114,255),width=7)
    d.rectangle((1502,20,2026,178),fill=(27,64,113,255))
    words(im,(1580,50,362,93),'운 전 실',ink)
    words(im,(1538,214,451,74),'관계자 외 출입금지',(176,40,30,255))
    words(im,(1574,311,380,59),'STAFF ONLY',(50,61,70,255),sans)
    d.rectangle((1488,434,2045,666),fill=(44,61,78,255))
    words(im,(1540,465,446,68),'비상통화장치',ink)
    words(im,(1536,566,454,48),'EMERGENCY INTERCOM',ink,sans)
    words(im,(18,740,885,180),'승무원 전용',(27,51,72,255))
    words(im,(987,745,647,141),num,(34,47,58,255),sans)
    d.rectangle((1680,701,2039,1014),fill=(219,224,230,255))
    words(im,(1798,742,131,222),'1' if end=='front' else '6',(19,49,79,255),sans)
    im.save(out/f'cab_{end}.png')

matrix=Image.new('L',(180,26))
words(matrix,(5,6,60,16),'K6028',255,sans)
for i,char in enumerate('왕십리'):
    words(matrix,(84+i*32,3,24,21),char,255)
im=Image.new('RGB',(matrix.width*8,matrix.height*8),(8,10,11))
d=ImageDraw.Draw(im)
for x in range(matrix.width):
    for y in range(matrix.height):
        a=matrix.getpixel((x,y))/255
        c=(int(14+241*a),int(12+99*a),int(12+23*a))
        d.rounded_rectangle((x*8,y*8,x*8+6,y*8+6),radius=2,fill=c)
im.save(out/'cab_led.png')
