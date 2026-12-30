"""Trim the eight ElevenLabs Sound Effects v3 generations into contact sounds.
Input directory: decoded mono 44.1 kHz / 16-bit .wav files named by generation ID.
Usage: python tools/foley.py <input directory>. The game includes rendered clips.
"""
import sys, wave, json
from pathlib import Path
import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[1]/'sfx'
OUT.mkdir(exist_ok=True)
SRC = Path(sys.argv[1])
# ID, onset and end in milliseconds. Choose clean contacts from each recording.
clips = {
    "walk": [('I5LWwObKbOyKh5E6rYRX',s,e) for s,e in [(124,466),(595,947),(1023,1377),(1475,1842)]],
    "sprint": [('xaKcDnjgyCes6k6jPJtL',s,e) for s,e in [(0,290),(328,633),(689,998)]],
    "land": [('zQXhd0K4dlFyjS5q2O4G',809,1340)],
    "push": [('aMUBuRSSWgyL8QvfJ1Nc',510,893),('GmFi5ccjPGIsbgvzHjTw',641,1000)],
    "metal": [('tTRbFlBvZkEDjT4DhwE9',0,412),('tTRbFlBvZkEDjT4DhwE9',949,1381),
              ('x1FPkboaEzJ8DKY0AN4L',12,478),('x1FPkboaEzJ8DKY0AN4L',1039,1455)],
    "outside": [('wB0W6z1iH2ydwomoyCkB',s,e) for s,e in [(57,320),(405,707),(777,1030),(1072,1350),(1412,1699),(1735,1999)]],
}

def read_cut(gid,s,e):
    with wave.open(str(SRC/(gid+'.wav')),'rb') as f:
        assert (f.getframerate(),f.getsampwidth(),f.getnchannels()) == (RATE,2,1)
        data = np.frombuffer(f.readframes(f.getnframes()),'<i2').astype(np.float64)/32768.
    x = data[round(s*RATE/1000):round(e*RATE/1000)]
    # Leave 5 ms before the first meaningful attack. Fade out the last 55 ms.
    onset = np.flatnonzero(abs(x)>.095*abs(x).max())[0]
    x = x[max(0,onset-round(.005*RATE)):]
    x -= x.mean()
    x[:25] *= np.linspace(0.,1.,25)
    n = int(.055*RATE)
    x[-n:] *= np.cos(np.linspace(0.,np.pi*.5,n))**2
    return x

manifest = {}
for action, sources in clips.items():
    for index,(gid,start,end) in enumerate(sources):
        x = read_cut(gid,start,end)
        # The reflections use only delayed copies of this contact.
        stereo = np.zeros((len(x)+int(.105*RATE),2))
        stereo[:len(x),:] = x[:,None]
        room = {'outside':.06,'metal':.35,'push':.38,'land':.66}.get(action,1.)
        for t,level,width in [(24,.113,3),(39,-.061,-3),(62,.04,5),(86,.031,-6)]:
            for channel in range(2):
                offset=round((t+channel*width)*RATE/1000)
                stereo[offset:offset+len(x),channel]+=level*room*x
        rms = np.sqrt(np.mean(stereo[:RATE//8]**2))
        stereo *= min(.825/abs(stereo).max(),.128/rms)
        for foot in (['C'] if action in ['push','land'] else ['L','R']):
            fname = f'{action}_{index}{foot}.wav'
            leveled = stereo*{'L':[1.,.857],'R':[.857,1.],'C':[1.,1.]}[foot]
            with wave.open(str(OUT/fname),'wb') as f:
                f.setframerate(RATE)
                f.setsampwidth(2)
                f.setnchannels(2)
                f.writeframes(np.rint(leveled*32767.).astype('<i2').tobytes())
            manifest[fname]={'generation_id':gid,'source_ms':[start,end]}
        print(action,index,round(len(x)/44.1),'ms','peak',round(float(abs(stereo).max()),3))
(OUT/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
