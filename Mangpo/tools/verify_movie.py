"""Decode the complete Godot tour, check timing and identify frames worth inspecting."""
import av, sys
import numpy as np
from pathlib import Path
folder=Path(__file__).resolve().parents[1]/'research'
with av.open(sys.argv[1]) as movie:
    track=movie.streams.video[0]
    assert len(movie.streams.audio)==0
    track.cctx.thread_type='AUTO'
    prior=None
    diffs=[]
    times=[]
    means=[]
    for i,frame in enumerate(movie.decode(track)):
        if i in {0,185,381,570,704,866,953,1068,1194,1320,1461,1595,1698,1824,1930,1994}:
            preview=frame.to_image()
            preview.thumbnail((650,400))
            preview.save(folder/f'proof{i}.jpg',quality=92)
        small=frame.reformat(width=144,height=81,format='gray').to_ndarray().astype(np.float32)
        means.append(float(np.mean(small)))
        times.append(frame.time)
        if prior is not None:
            diffs.append((float(np.abs(small-prior).mean()),i))
        prior=small
    dt=np.diff(times)
    assert len(times)==track.frames and np.max(np.abs(dt-1/24))<.0001 and min(means)>15
    print('Frames',track.frames,'time',times[-1],'dimensions',track.cctx.width,track.cctx.height)
    print('Frame luminance range',min(means),max(means))
    print('Largest mean pixel changes',sorted(diffs,reverse=True)[:6])
