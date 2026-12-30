"""Convert the Godot Movie Maker output to a silent H.264 preview at its native size."""
from pathlib import Path
import sys, av
src, dst = map(Path, sys.argv[1:3])
with av.open(str(src)) as inp, av.open(str(dst),'w',options={'movflags':'+faststart'}) as out:
    camera=inp.streams.video[0]
    video=out.add_stream('libx264',rate=camera.average_rate)
    video.cctx.width,video.cctx.height=camera.cctx.width,camera.cctx.height
    video.cctx.pix_fmt='yuv420p'
    video.cctx.options={'crf':'18','preset':'veryfast'}
    n=0
    for i,frame in enumerate(inp.decode(camera)):
        if i < 18: continue   # let the first probes settle
        frame=frame.reformat(format='yuv420p')
        frame.pts=n
        frame.time_base=1/camera.average_rate
        for packet in video.encode(frame): out.mux(packet)
        n+=1
    for packet in video.encode(): out.mux(packet)
    print(n,video.cctx.width,video.cctx.height,camera.average_rate)
with av.open(str(dst)) as check:
    assert check.streams.video[0].frames==n and n>1900
    print(float(check.duration/av.time_base),'s',dst.stat().st_size,'bytes')
