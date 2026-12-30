"""Vector-drawn platform graphics. Run using Python with Pillow on Windows."""
from pathlib import Path
from functools import lru_cache
from math import sin, pi, cos
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent / "psd"
ROOT.mkdir(exist_ok=True)
WHITE, INK, NAVY, BLUE = "#fcfcfa", "#182128", "#12335a", "#07569d"
GOLD, RED = "#f9b615", "#c73534"
DESC = "C:/Windows/Fonts/malgun"
sheet = Image.new("RGBA", (3072, 2048), WHITE)


@lru_cache(None)
def font(size, bold=True):
    return ImageFont.truetype(DESC + ("bd" if bold else "") + ".ttf", size)


def label(w, h, color=WHITE):
    global im, d
    im = Image.new("RGB", (w, h), color)
    d = ImageDraw.Draw(im)


def text(x, y, s, size, c=INK, bold=True):
    f = font(size, bold)
    a, b, r, t = d.textbbox((0, 0), s, font=f)
    d.text((x-(a+r)*.5, y-(b+t)*.5), s, font=f, fill=c)


def circle(x, y, r, color, outline=None, width=2):
    d.ellipse((x-r, y-r, x+r, y+r), fill=color, outline=outline, width=width)


def arrow(x, y, s, color, sign=1):
    d.polygon([(x+s*dx*sign, y+s*dy) for dx, dy in
               [(-1, -.22), (.18, -.22), (-.32, -.72), (.0, -1), (1, 0),
                (.0, 1), (-.32, .72), (.18, .22), (-1, .22)]], fill=color)


def place(x, y):
    sheet.paste(im, (x, y))


def route(up, mirror=False):
    label(1600, 320, "#edf0ee")
    for x, title, eng, code in ((320, '영 통', 'Yeongtong', 'K240'),
                                (800, '망 포', 'Mangpo', 'K241'),
                                (1280, '매탄권선', 'MaetanGwonseon', 'K242')):
        here = x == 800
        primary = here or (x == 320) == up
        if mirror:
            x = 1600 - x
        color = INK if primary else "#676d70"
        text(x, 113, title, 143 if here else 80, color)
        text(x, 217 if here else 202, eng, 52 if here else 34, color)
        text(x, 282 if here else 257, code, 35 if here else 29, color)
    arrow(1600-(537 if up else 1044) if mirror else (537 if up else 1044),
          135, 50, GOLD, -1 if up != mirror else 1)
    place(10, (1250 if mirror else 10) + (0 if up else 350))


def platform_notice():
    label(768, 1120)
    d.rectangle((0, 0, 768, 97), fill="#b32c38")
    text(384, 48, '비상시 승강장 안전문 이용 안내', 43, WHITE)
    for k, title, captions in (
        (0, '출입문', ('문 중앙의 손잡이를 잡고', '양쪽으로 열어 주세요')),
        (1, '비상문', ('비상문 손잡이를 누르고', '승강장 쪽으로 밀어 주세요'))):
        v = 132+425*k
        d.rounded_rectangle((42, v, 210, v+53), 22, fill="#ed8a32")
        text(126, v+27, title, 33)
        text(450, v+31, "Sliding doors" if not k else "Emergency doors", 28, NAVY)
        for j in (0, 1):
            x, y = 43+j*360, v+74
            d.rectangle((x, y, x+321, y+251), fill="#d0dadc")
            for side in (0, 1):
                x1, x2 = x+48+side*112, x+157+side*112
                d.rectangle((x1, y+12, x2, y+246), fill="#b6c2c6", outline=INK, width=5)
                d.rectangle((x1+9, y+25, x2-9, y+225), fill="#e3ecea", outline=NAVY, width=5)
                d.rectangle((x1+9, y+122, x2-9, y+138), fill=RED if k else BLUE)
            if j == 0:
                circle(x+161, y+130, 46, None, RED, 8)
            elif not k:
                arrow(x+90, y+100, 35, RED, -1)
                arrow(x+230, y+100, 35, RED)
            else:
                d.polygon([(x+159, y+12), (x+226, y+42), (x+226, y+217),
                           (x+159, y+246)], fill="#86a3b2", outline=NAVY, width=5)
                arrow(x+222, y+136, 36, RED)
            text(x+162, y+293, captions[j], 24)
        d.line((42, v+402, 720, v+402), fill="#97a4ab", width=2)
    d.rectangle((0, 996, 768, 1120), fill=BLUE)
    text(384, 1039, '비상시에는 직원의 안내에 따라 주세요', 31, WHITE)
    text(384, 1087, 'Emergency use only', 23, WHITE)
    place(1640, 10)


def sticker():
    label(300, 540, BLUE)
    d.rectangle((5, 64, 294, 471), fill=WHITE)
    text(150, 32, '고객 안전을 위해', 29, WHITE)
    text(150, 506, '기대지 마세요', 32, WHITE)
    for y in (167, 369):
        circle(150, y, 88, WHITE, RED, 10)
    d.line((193, 120, 193, 219), fill=INK, width=10)
    circle(158, 119, 16, INK)
    d.line([(164, 143), (135, 174), (135, 219)], width=20, fill=INK)
    d.line([(164, 143), (184, 147), (187, 180)], width=12, fill=INK)
    d.line([(135, 174), (97, 196)], width=14, fill=INK)
    for i in range(4):
        d.rounded_rectangle((110+i*20, 323-10*sin(i), 126+i*20, 375), 7, INK)
    d.rounded_rectangle((110, 364, 186, 414), 12, INK)
    d.line((110, 385, 92, 364), fill=INK, width=14)
    for y in (167, 369):
        d.line((90, y-58, 211, y+60), fill=RED, width=10)
    place(2450, 10)
    label(260, 160, GOLD)
    text(130, 46, '주의', 47)
    text(130, 109, '손 끼임 조심', 37)
    place(2450, 600)
    label(340, 340, BLUE)
    circle(135, 61, 27, WHITE)
    circle(137, 211, 85, None, WHITE, 17)
    d.rectangle((114, 113, 235, 203), fill=BLUE)
    d.line([(137, 106), (152, 190), (224, 190), (261, 261), (288, 247)], fill=WHITE, width=22, joint='curve')
    d.line((142, 138, 210, 138), fill=WHITE, width=18)
    place(2450, 810)
    label(1560, 140, "#22afbe")
    for x in range(0, 1558, 2):
        t = x/1560.
        d.line((x, 13, x, 127), fill=(int(15+65*sin(pi*t)), int(144+47*sin(pi*t)), int(150-103*sin(pi*t))), width=2)
    for x in range(0, 1560, 31):
        for y in (29, 56, 83, 110):
            circle(x+(y%2)*15, y, 7, "#b2dcbc" if x<500 or x>1060 else "#91c56b")
    d.rectangle((426, 13, 1134, 127), fill="#609f30")
    text(780, 70, '수인분당선   SUIN–BUNDANG', 43, WHITE)
    place(10, 720)
    for n, ch in enumerate('0123456789-'):
        label(100, 120, "#161e24")
        text(50, 60, ch, 102, WHITE)
        place(10+116*n, 898)


def led():
    label(1024, 1024, '#151919')
    for i in range(4):
        title = '영 통' if i % 2 == 0 else '매탄권선'
        y = i*256+128
        left = i in (0, 3)
        x = 578 if left else 446
        d.rounded_rectangle((x-402, y-95, x+402, y+95), 34, outline='#8dde45', width=10)
        text(x-122, y, title, 114, '#ff1936')
        text(x+237, y, '방면', 112, '#ff8c21')
        arrow(81 if left else 943, y, 64, '#ef2939', -1 if left else 1)
    for x in range(0, 1024, 8):
        d.line((x,0,x,1024),fill='#101613',width=1)
    for y in range(0, 1024, 8):
        d.line((0,y,1024,y),fill='#101613',width=1)
    im.save(ROOT / "led.png")


def sliding():
    """Observed on 2022 footage thumbnail. Generic type used for the operator name."""
    global im, d
    label(224, 180, "#161e24")
    place(1325, 898)
    im = Image.new("RGBA", (1180, 148))
    d = ImageDraw.Draw(im)
    text(580, 72, 'K O R A I L', 132, '#135bad')
    im = im.transform(im.size, Image.Transform.AFFINE, (1, .18, -15, 0, 1, 0),
                      resample=Image.Resampling.BICUBIC).crop((200, 0, 960, 148))
    place(10, 1060)
    for i, sign in enumerate((-1, 1)):
        im = Image.new("RGBA", (180, 180))
        d = ImageDraw.Draw(im)
        circle(90, 90, 84, None, INK, 7)
        d.polygon(((90-sign*26, 45), (90+sign*38, 90), (90-sign*26, 135)), fill=INK)
        place(815+i*200, 1050)
    im = Image.new("RGBA", (220, 220))
    d = ImageDraw.Draw(im)
    circle(110, 110, 106, '#dc3d83', WHITE, 6)
    circle(91, 54, 18, WHITE)
    circle(108, 104, 27, WHITE)
    d.line([(88, 76), (97, 122), (143, 122), (143, 172)], width=24, fill=WHITE, joint='curve')
    d.line([(58, 83), (70, 146), (121, 146)], width=10, fill=WHITE, joint='curve')
    text(110, 194, '임산부 배려', 16, WHITE)
    place(2810, 10)


route(True)
route(False)
sticker()
platform_notice()
route(True, True)
route(False, True)
label(1100, 86, '#b82a34')
text(550, 43, '비상문     EMERGENCY EXIT DOOR     비상문', 40, WHITE)
place(1640, 1280)
label(404, 640)
d.rectangle((0, 0, 404, 79), fill='#507094')
text(202, 40, '안전문 이용 안내', 36, WHITE)
for i, (title, caption) in enumerate((
    ('내리는 분 먼저', '문 양쪽에서 기다려 주세요'),
    ('무리한 승차 금지', '다음 열차를 이용해 주세요'),
    ('발 빠짐 주의', '열차와 승강장 사이를 살펴 주세요'))):
    y = 150+i*173
    text(202, y, title, 35, NAVY)
    text(202, y+57, caption, 22)
    d.line((26,y+104,378,y+104),fill='#b2bec3',width=1)
place(1650, 1380)
sliding()
sheet.save(ROOT / "labels.png")
led()
