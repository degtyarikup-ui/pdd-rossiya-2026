from functools import lru_cache
from pathlib import Path
import math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageFont
w=Path(__file__).resolve().parent
def cut(file,width):
    im=Image.open(w/'assets'/file).convert('RGBA')
    mask=im.getchannel('A')
    box=mask.point(lambda a:255 if a>112 else 0).getbbox()
    im=im.crop(box)
    return im.resize((width,round(im.height*width/im.width)),Image.Resampling.LANCZOS)
body=cut('phone.png',553).transpose(Image.Transpose.ROTATE_90).resize((259,553),Image.Resampling.LANCZOS)
finger=cut('tap.png',755)
mask=np.asarray(finger.getchannel('A'))
ys,xs=np.where(mask>150)
tip_y=float(np.median(ys[xs<xs.min()+6]))
palm_shadow=Image.new('RGBA',(finger.width+48,finger.height+48),(23,19,17))
sh=Image.new('L',palm_shadow.size)
sh.paste(finger.getchannel('A').point(lambda a:a*.47),(24,24))
palm_shadow.putalpha(sh.filter(ImageFilter.GaussianBlur(6)))
@lru_cache(maxsize=94)
def display(stage):
    left,top=31,26
    device=Image.new('RGBA',(324,610))
    dr=ImageDraw.Draw(device)
    dr.rounded_rectangle((left+6,top+6,left+body.width-6,top+body.height-6),radius=29,fill='#0e0e0f')
    device.alpha_composite(body,(left,top))
    cx=left+body.width//2
    def face(size,light=False):
        try:
            return ImageFont.truetype('/System/Library/Fonts/HelveticaNeue.ttc',size,index=7 if light else 0)
        except OSError:
            return ImageFont.truetype(str(w.parents[1]/'assets/fonts/Onest-Regular.ttf'),size)
    # The focused timer uses its own layout, with a circular dial and one thumb control.
    pre=stage<0
    seconds=3 if pre else max(0,3-stage//30)
    orange='#ffa032'
    dr.text((left+26,top+25),'9:41',font=face(12),fill='#e8e8e9',anchor='lm')
    dr.rounded_rectangle((cx-22,top+15,cx+22,top+27),radius=6,fill='#0d0e10')
    for j in range(4):
        dr.rounded_rectangle((left+194+4*j,top+29-j*2,left+196+4*j,top+30),radius=1,fill='#dededf')
    dr.rounded_rectangle((left+214,top+21,left+232,top+29),radius=2,outline='#c8c8c9',width=1)
    dr.rectangle((left+216,top+23,left+227,top+27),fill='#dededf')
    dr.text((left+24,top+82),'Таймер',font=face(31),fill='#fafafb',anchor='lm')
    cy=top+247
    radius=101
    box=(cx-radius,cy-radius,cx+radius,cy+radius)
    dr.ellipse(box,outline='#28282a',width=3)
    fraction=1 if pre else (90-stage)/90
    if fraction>0:
        dr.arc(box,-90,-90+360*fraction,fill=orange,width=3)
    dr.text((cx,cy),f'00:0{seconds}',font=face(63,True),anchor='mm',fill='#f7f7f8')
    by=top+430
    col='#65da83' if pre else orange
    dr.ellipse((cx-29,by-29,cx+29,by+29),fill='#153421' if pre else '#382416')
    if pre:
        dr.polygon([(cx-6,by-10),(cx-6,by+10),(cx+10,by)],fill=col)
    elif seconds:
        for delta in (-7,3):
            dr.rounded_rectangle((cx+delta,by-9,cx+delta+4,by+9),radius=2,fill=col)
    else:
        dr.line(((cx-10,by),(cx-3,by+7),(cx+11,by-9)),fill=col,width=3)
    dr.rounded_rectangle((cx-33,top+531,cx+33,top+534),radius=2,fill='#c5c5c7')
    device=device.rotate(-2,resample=Image.Resampling.BICUBIC)
    result=Image.new('RGBA',device.size)
    for dx,dy,blur,opacity in [(9,13,9,.48),(2,5,3,.65)]:
        shadow=Image.new('RGBA',device.size,(16,13,12))
        shadow.putalpha(device.getchannel('A').point(lambda a:a*opacity).filter(ImageFilter.GaussianBlur(blur)))
        result.alpha_composite(shadow,(dx,dy))
    result.alpha_composite(device)
    return result
def phone_patch(frame):
    return display(max(-1,min(90,frame-144)))
def smooth(v):
    v=max(0,min(1,v))
    return v*v*(3-2*v)
def tap_hand(frame,t):
    if not 4.44<=t<=5.2: return
    approach=smooth((t-4.44)/.36)
    leave=smooth((t-4.85)/.35)
    x=round(1100-(1100-790)*approach+482*leave)
    y=round(401+67*approach+91*leave-tip_y)
    frame.alpha_composite(palm_shadow,(x-18,y-17))
    frame.alpha_composite(finger,(x,y))
