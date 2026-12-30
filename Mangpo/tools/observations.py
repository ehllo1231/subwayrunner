"""Extract orientation-correct review frames from the owner's local MP4, outside exports."""
import av
from PIL import Image
from pathlib import Path
import sys
out = Path(__file__).resolve().parents[1]/'research'
out.mkdir(exist_ok=True)
times = iter(range(89))
t = next(times)
with av.open(sys.argv[1]) as c:
    c.streams.video[0].thread_type='AUTO'
    for f in c.decode(video=0):
        if f.time<t: continue
        im=f.to_image()
        if im.width>im.height: im=im.transpose(Image.Transpose.ROTATE_270)
        if 51<=t<=56: im=im.transpose(Image.Transpose.ROTATE_90)
        if 59<=t<=64 or 73<=t<=86: im=im.transpose(Image.Transpose.ROTATE_270)
        im.thumbnail((1450,1450))
        im.save(out/f'v{t:02}.jpg',quality=95)
        t=next(times,None)
        if t is None: break
