import math
import numpy as np

def background(n,sr,tap):
    bed=np.zeros((n,2))
    beat=.625
    rng=np.random.default_rng(26)
    def note(midi,at,beats,gain,pan=0,bass=False):
        at=max(0,at*beat+.074+rng.uniform(-.012,.012))
        start=round(at*sr)
        if start>=n: return
        dur=beat*beats
        t=np.arange(min(n-start,round((dur+.75)*sr)))/sr
        phase=2*np.pi*440*(2**((midi-69)/12))*t
        if bass:
            source=np.sin(phase)+.23*np.sin(2*phase)
        else:
            mod=(.18+.86*np.exp(-6*t))*np.sin(2*phase)
            source=np.sin(phase+mod)+.19*np.sin(2.003*phase+.3*mod)+.08*np.sin(3.008*phase)
        env=(1-np.exp(-t/(.021 if bass else .012)))*np.exp(-t/(1.6 if bass else 1.12))*np.exp(-np.maximum(t-dur,0)/.17)
        bed[start:start+len(t)]+=gain*(env*source)[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])
    # Eight short bars: Dmaj9, Bm7, Gmaj7, A6, then a soft return to D.
    chords=[(38,[54,57,61]),(35,[54,57,62]),(43,[54,59,62]),(45,[52,57,61]),
            (38,[54,57,61]),(35,[54,57,62]),(43,[54,59,62]),(38,[54,57,61])]
    melody=[(.75,69,.65),(1.65,66,.75),(3.25,64,.55),(4.65,62,1.3),
            (8.55,66,.6),(9.5,69,.55),(10.35,71,.7),(12.3,69,1.12),
            (14.5,64,.62),(16.65,66,.75),(17.65,69,.7),(19.25,64,.55),
            (20.65,62,1.1),(24.65,67,.85),(26.2,66,.7),(28.7,62,2.4)]
    for bar in range(0,math.ceil(n/sr/beat),32):
        for k,(root,voicing) in enumerate(chords):
            note(root,bar+4*k,2.9,.26,-.04,True)
            for j,key in enumerate(voicing): note(key,bar+4*k+.41+.045*j,1.8,.119,j*.18-.25)
        for at,key,dur in melody: note(key,bar+at,dur,.44,.12)
    wet=bed.copy()
    for delay,vol in ((.058,.09),(.112,.07),(.183,.065),(.249,.037),(.337,.023)):
        k=round(delay*sr)
        wet[k:]+=vol*bed[:-k,::-1]
    t=np.arange(n)/sr
    def smooth(x):
        x=np.clip(x,0,1)
        return x*x*(3-2*x)
    boost=smooth((t-(tap-.7))/.55)*(1-smooth((t-(tap+2.95))/.48))
    gain=.098+.057*boost
    fade=smooth(t/.23)*(1-smooth((t-(n/sr-1.28))/1.20))
    return wet*(gain*fade*10**(-10/20))[:,None]
