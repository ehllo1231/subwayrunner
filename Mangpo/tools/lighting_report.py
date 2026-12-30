"""Compare fixed camera frames in display space. These are not photometric readings."""
from pathlib import Path
from PIL import Image, ImageStat
import csv

qa = Path(__file__).resolve().parents[1]/"qa"
def mean_luma(path):
    with Image.open(path) as im:
        assert im.size == (1920,1080), path
        r,g,b=ImageStat.Stat(im).mean[:3]
        return r*.2126+g*.7152+b*.0722

views=sorted(p.stem for p in (qa/"all6").glob("*.png"))
assert len(views)==29
rows=[]
for view in views:
    old,new=(mean_luma(qa/r/(view+".png")) for r in ("all6","light5"))
    rows.append((view,round(old,2),round(new,2),round(100*(new/old-1),1)))
with (qa/"lighting.csv").open("w",newline="") as file:
    writer=csv.writer(file)
    writer.writerow(["view","all6_Yprime","light5_Yprime","change_percent"])
    writer.writerows(rows)
print(len(rows), "views compared", sum(row[2]<row[1] for row in rows), "darker")
for row in rows:
    if row[0] in {"axis","five","passage","entry","gate","library","concourse_steps","street"}: print(*row)
