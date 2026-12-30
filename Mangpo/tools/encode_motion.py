"""Encode the --movement Movie Maker track, preserving in-game sound and timing."""
import sys
from pathlib import Path
from fractions import Fraction
import av
import numpy as np

src, dst = map(Path, sys.argv[1:3])
skip = 18  # frames for reflection warm-up in motion_preview.gd
with av.open(str(src)) as inp, av.open(str(dst), 'w', options={'movflags':'+faststart'}) as out:
    camera = inp.streams.video[0]
    mic = inp.streams.audio[0]
    rate = mic.cctx.sample_rate
    assert camera.average_rate == 30 and rate % 30 == 0
    video = out.add_stream('libx264', rate=30)
    video.cctx.width, video.cctx.height = camera.cctx.width, camera.cctx.height
    video.cctx.pix_fmt = 'yuv420p'
    video.cctx.options = {'crf':'17', 'preset':'veryfast'}
    audio = out.add_stream('aac', rate=rate)
    audio.cctx.layout = 'stereo'
    audio.cctx.bit_rate = 160000
    vcount = samples = 0
    for frame in inp.decode(camera, mic):
        if isinstance(frame, av.VideoFrame):
            vcount += 1
            if vcount <= skip:
                continue
            frame = frame.reformat(format='yuv420p')
            frame.pts = vcount - skip - 1
            frame.time_base = Fraction(1,30)
            for packet in video.encode(frame):
                out.mux(packet)
        else:
            assert frame.format.name == 's16' and len(frame.layout.channels) == 2
            start = max(0, skip * rate//30 - samples)
            samples += frame.samples
            if start >= frame.samples:
                continue
            if start:
                pcm = frame.to_ndarray()[:, 2*start:].copy()
                frame = av.AudioFrame.from_ndarray(pcm, format='s16', layout='stereo')
            frame.sample_rate = rate
            frame.time_base = Fraction(1,rate)
            frame.pts = samples - frame.samples - skip * rate//30
            for packet in audio.encode(frame):
                out.mux(packet)
    for stream in [video, audio]:
        for packet in stream.encode():
            out.mux(packet)

with av.open(str(dst)) as inp:
    v = inp.streams.video[0]
    a = inp.streams.audio[0]
    peak = 0.
    checked = 0
    for frame in inp.decode(v,a):
        if isinstance(frame, av.VideoFrame):
            assert abs(float(frame.time)-checked/30.) < 1e-4
            assert 8 < frame.reformat(width=80,height=45,format='gray').to_ndarray().mean() < 248
            checked += 1
        else:
            peak = max(peak, float(np.max(np.abs(frame.to_ndarray()))))
    assert .005 < peak < 1. and checked == vcount-skip and checked >= 731
    assert abs(float(a.duration * a.time_base) - checked/30.) < .06
    print(checked, v.cctx.width, v.cctx.height, v.average_rate, 'fps', checked/30., 'seconds')
    print(a.cctx.name, rate, 'Hz, peak', round(20*np.log10(peak),1), 'dBFS, bytes', dst.stat().st_size)
