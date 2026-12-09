from functools import lru_cache
import math
import numpy as np
from PIL import Image, ImageChops, ImageFilter

def look(r,g,b):
    # Deeper shadows and brighter mid-highs with a soft highlight shoulder.
    y=.2126*r+.7152*g+.0722*b
    levels=(0,.065,.19,.36,.57,.78,.94,1)
    target=(.010,.052,.156,.315,.605,.838,.953,.988)
    v=np.interp(y,levels,target)
    chroma=max(r,g,b)-min(r,g,b)
    warmth=max(0,r-b)
    greens=max(0,g-max(r,b))
    sat=1.02+.07*warmth-.14*greens-.07*max(0,(y-.72)*2)
    # Color crossover tapers at the white point so lamps stay bright.
    shade=math.exp(-((y-.25)/.24)**2)
    sunlight=math.exp(-((y-.69)/.25)**2)
    hue=1-.35*chroma
    r2=v+sat*(r-y)+hue*(-.010*shade+.023*sunlight)
    g2=v+sat*(g-y)+hue*(.005*shade+.006*sunlight)
    b2=v+sat*(b-y)+hue*(.019*shade-.020*sunlight)
    # Constrain the grade to display RGB.
    return tuple(max(0,min(1,t)) for t in (r2,g2,b2))
LUT=ImageFilter.Color3DLUT.generate(25,look)

@lru_cache(maxsize=22)
def grain(index,w,h):
    rng=np.random.default_rng(49517+index*271)
    fine=rng.normal(0,1.25,(h,w)).astype(np.float32)
    coarse=np.uint8(np.rint(128+rng.normal(0,2.15,(h//2,w//2))).clip(0,255))
    mids=np.asarray(Image.fromarray(coarse).resize((w,h),Image.Resampling.BILINEAR),dtype=np.float32)-128
    fleck=np.rint(128+fine+mids).clip(0,255).astype(np.uint8)
    return Image.fromarray(fleck)

def apply(image,frame,textured=True):
    p=image.filter(LUT)
    if textured:
        noise=grain(frame%22,*p.size).convert('RGB')
        p=ImageChops.add(p,noise,offset=-128)
    return p
