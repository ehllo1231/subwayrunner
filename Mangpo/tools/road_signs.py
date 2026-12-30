"""Original Korean street lettering and signal lens artwork for the junction."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

out = Path(__file__).resolve().parents[1] / 'road'


def lettering(draw, center, label, size, fill='white'):
    f = ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf', size)
    x, y = center
    a, b, c, d = draw.textbbox((0, 0), label, font=f)
    draw.text((x-(a+c)/2, y-(b+d)/2), label, fill, f)


for name, ko, en in [
    ('deogyeong', '덕영대로', 'Deogyeong-daero'),
    ('yeongtong', '영통로', 'Yeongtong-ro'),
    ('junction', '망포역사거리', 'Mangpo Station Junction'),
]:
    img = Image.new('RGB', (1024, 320), '#124585' if name != 'junction' else '#11634f')
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((7, 7, 1016, 312), 28, outline='#f4f6ff', width=7)
    if name != 'junction':
        for p in [1,-1]:
            d.polygon([(512+p*x, y) for x,y in [(451,157),(380,90),(353,90),(401,143),(311,143),
                (311,171),(401,171),(353,224),(380,224)]], fill='white')
    lettering(d, (512,110), ko, 140)
    lettering(d, (512,244), en, 62 if name == 'junction' else 66)
    img.save(out / (name + '.png'))

# Draw a grid of discrete LEDs inside the pedestrian signal mask.
img = Image.new('RGB',(256,256),'#091011')
mask = Image.new('L',(256,256),0)
d = ImageDraw.Draw(mask)
d.ellipse((129,19,163,53),255)
d.line([(71,116),(95,77),(133,68),(165,109),(194,111)],255,15,joint='curve')
d.line([(131,73),(118,131)],255,31)
d.line([(115,126),(147,159),(162,213)],255,20,joint='curve')
d.line([(117,125),(101,169),(62,204)],255,22,joint='curve')
d.line([(163,214),(182,214)],255,14)
d.line([(63,205),(75,219)],255,13)
d = ImageDraw.Draw(img)
for y in range(4,256,6):
    for x in range(4,256,6):
        d.ellipse((x-2,y-2,x+2,y+2),'#53fca3' if mask.getpixel((x,y)) else '#172122')
img.save(out / 'walk.png')

for i in (1, 7):
    img = Image.new('RGB', (1536, 216), '#17605d')
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((13,12,203,203),24,fill='#f0ebda')
    d.rounded_rectangle((45,37,172,158),18,fill='#175757')
    d.rounded_rectangle((56,56,161,110),8,fill='#f0ebda')
    for x in [60,140]:
        d.rectangle((x,148,x+17,176),fill='#175757')
        d.ellipse((x,120,x+17,137),fill='white')
    lettering(d,(547,103),f'망포역 {i}번출구',88)
    lettering(d,(1195,109),f'Mangpo Station Exit {i}',53,fill='#ddecd5')
    img.save(out/f'stop{i}.png')
