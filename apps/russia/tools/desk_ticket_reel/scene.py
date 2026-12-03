"""Top-down desk, animated hands and printed ticket."""
import math
from pathlib import Path

import numpy as np
from PIL import Image,ImageChops,ImageDraw,ImageFilter,ImageFont,ImageOps

from drawing import (W,H,progress,ease,between,marker_height,make_ink,place_stroke,
                     load_hand,paint_hand,on_table,lay_paper,placement_grip)
from timer import phone_patch,tap_hand

ASSETS=Path(__file__).parent/'assets'
APP=ASSETS.parents[2]
P_W,P_H=911,1223
TITLE_X,ROW_TEXT_X=74,151
INK='#242929'

def font(size,weight):
    return ImageFont.truetype(str(APP/f'assets/fonts/Onest-{weight}.ttf'),size)

def fitted_font(lines,size,limit,weight):
    for pt in range(size,25,-1):
        f=font(pt,weight)
        if all(f.getlength(line)<=limit for line in lines):
            return f
    raise ValueError(f'Текст не помещается на листе: {max(lines,key=len)}')

def make_scene(episode):
    headline=[line[0] for line in episode.lines]
    windows=[line[1:] for line in episode.lines]
    correct=episode.correct
    answers=[a['text'] for a in episode.question['answers']]
    title_font=fitted_font(headline,50,763,'Bold')
    answer_font=fitted_font(answers,44,690,'Medium')
    num_font=font(35,'Medium')
    TITLE_Y=[248-70*(len(headline)-1-i) for i in range(len(headline))]
    ROW_Y=[750+i*min(135,345/max(1,len(answers)-1)) for i in range(len(answers))]
    paper=Image.open(ASSETS/'clean-sheet.png').convert('RGBA').resize((P_W,P_H),Image.Resampling.LANCZOS)
    backdrop=ImageOps.fit(Image.open(ASSETS/'desk.png').convert('RGBA'),(W,H),method=Image.Resampling.LANCZOS)
    alpha=paper.getchannel('A')
    with Image.open(episode.image) as pic:
        width=min(763,round(355*pic.width/pic.height))
        size=width,round(width*pic.height/pic.width)
        diagram=pic.convert('RGB').resize(size,Image.Resampling.LANCZOS)
    px,py=(P_W-width)//2,338
    under=paper.crop((px,py,px+size[0],py+size[1])).convert('RGB')
    paper.paste(ImageChops.multiply(diagram,under),(px,py))
    draw=ImageDraw.Draw(paper)
    for i,(text,y) in enumerate(zip(answers,ROW_Y),1):
        draw.text((TITLE_X,y),f'{i}.',font=num_font,fill='#36526a',anchor='lm')
        draw.text((ROW_TEXT_X,y),text,font=answer_font,fill=INK,anchor='lm')
    ink_left=TITLE_X-6
    ink_right=[TITLE_X+title_font.getlength(line)+8 for line in headline]
    blue_inks=[make_ink(round(end-ink_left),69,(54,162,247),i+12) for i,end in enumerate(ink_right)]
    width=answer_font.getlength(answers[correct])
    oval_cx,oval_cy=ROW_TEXT_X+width/2+5,ROW_Y[correct]
    oval_rx,oval_ry=width/2+25,41
    blue_hand,green_hand=(load_hand(ASSETS/f'{color}.png') for color in ('blue','green'))
    palm=placement_grip(Image.open(ASSETS/'palm.png').convert('RGBA').resize((1536,1024),Image.Resampling.LANCZOS))
    def sheet_matrix(t):
        # The paper stays on the table and slides toward the viewer in one continuous pass.
        p = progress(t,0,.83)
        p = ease(p)
        cx = between(550,522,p)
        cy = between(2530,1164,p)
        angle = math.radians(between(2.6,-1.7,p))
        co,si = math.cos(angle),math.sin(angle)
        mat = np.array(((co,-si,cx-co*P_W/2+si*P_H/2),
                        (si,co,cy-si*P_W/2-co*P_H/2),(0,0,1.0)))
        quad = [on_table(mat,pt) for pt in ((0,0),(P_W,0),(P_W,P_H),(0,P_H))]
        return mat,quad

    def sheet_shadow(mat,quad):
        frame = Image.new('RGBA',(W,H))
        for dx,dy,blur,opacity in ((13,21,12,.49),(3,5,2,.61)):
            source = Image.new('RGBA',paper.size,(28,21,19))
            source.putalpha(alpha.point(lambda v: round(v*opacity)))
            layer = Image.new('RGBA',(W,H))
            m=np.array(((1,0,dx),(0,1,dy),(0,0,1))) @ mat
            lay_paper(layer,source,m,[(x+dx,y+dy) for x,y in quad])
            frame.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur)))
        return frame

    def attach_note():
        raw = Image.open(episode.dir/episode.data['sticker']).convert('RGBA')
        mask = raw.getchannel('A')
        box = mask.point(lambda v: 255 if v>70 else 0).getbbox()
        note = raw.crop(box)
        note = note.resize((356,round(356*note.height/note.width)),Image.Resampling.LANCZOS)
        note = note.rotate(2.4,resample=Image.Resampling.BICUBIC,expand=True)
        x,y = 86,197
        surface = backdrop.copy()
        penumbra = Image.new('RGBA',(note.width+20,note.height+20),(55,39,23))
        falloff = Image.new('L',penumbra.size)
        falloff.paste(note.getchannel('A').point(lambda a: round(a*.36)),(10,10))
        penumbra.putalpha(falloff.filter(ImageFilter.GaussianBlur(2.2)))
        surface.alpha_composite(penumbra,(x-8,y-7))
        surface.alpha_composite(note,(x,y))
        return surface

    still, corners = sheet_matrix(.84)
    settled_shadow = sheet_shadow(still,corners)
    desk=attach_note()
    def oval_p(fraction):
        a = .48 + fraction * (2 * math.pi + .11)
        return (oval_cx + (oval_rx + 3.2*math.sin(3*a+.1))*math.cos(a),
                oval_cy + (oval_ry + 2.8*math.sin(4*a+.8))*math.sin(a))

    def oval_image(fraction):
        x0, y0 = round(oval_cx-oval_rx-13), round(oval_cy-oval_ry-12)
        sample = Image.new('RGBA', (round(oval_rx*2+26),round(oval_ry*2+24)))
        d = ImageDraw.Draw(sample)
        points = [oval_p(p) for p in np.linspace(0, fraction, max(2, round(165*fraction)))]
        points = [(x-x0,y-y0) for x,y in points]
        color = (37,155,69,166)
        d.line(points, fill=color, width=9, joint='curve')
        for x,y in (points[0],points[-1]):
            d.ellipse((x-3,y-3,x+3,y+3),fill=color)
        return sample,(x0,y0)

    def print_frame(t, blue_amount, green_amount):
        tex = paper.copy()
        d = ImageDraw.Draw(tex)
        for i,(text,y) in enumerate(zip(headline, TITLE_Y)):
            place_stroke(tex, blue_inks[i],blue_amount[i],ink_left,y)
            d.text((TITLE_X,y),text,fill=INK,font=title_font,anchor='lm')
        if green_amount > 0:
            tex.alpha_composite(*oval_image(green_amount))
        return tex
    def draw_palm(frame,hand,t,mat):
        px,py = on_table(mat,(414,735))
        # Finger pads stay fixed relative to the print throughout the push.
        leave = ease(progress(t,.82,1.13))
        paint_hand(frame,hand,px+735*leave,py+164*leave,1.0-2*leave,.61)
    def mark_green(frame,hand,t,done):
        e,p,b = ease,progress,between
        a,z = episode.oval
        scale = .68
        if a-.59 <= t < a:
            x,y = on_table(still,oval_p(0))
            k = e(p(t,a-.59,a))
            paint_hand(frame,hand,b(1134,x,k),y+280*(1-k),2,scale)
        elif a <= t <= z:
            x,y = on_table(still,oval_p(done))
            paint_hand(frame,hand,x,y,2+4*math.sin(done*2*math.pi),scale)
        elif z < t < z+.44:
            x,y = on_table(still,oval_p(1))
            k = e(p(t,z,z+.44))
            paint_hand(frame,hand,b(x,1134,k),y+155*k,2+7*k,scale)
    def mark_question(frame,t):
        first=windows[0][0]
        last=windows[-1][1]
        if t<first-.2 or t>=last+.45:
            return
        if t<first:
            x,y=on_table(still,(ink_left,TITLE_Y[0]))
            k=ease(progress(t,first-.2,first))
            paint_hand(frame,blue_hand,between(1128,x,k),between(y+354,y,k),between(-1,2,k),.68)
            return
        for i,(a,b) in enumerate(windows):
            if a<=t<=b:
                k=progress(t,a,b)
                lx=between(ink_left,ink_right[i],k)
                x,y=on_table(still,(lx,TITLE_Y[i]+marker_height(lx-ink_left)))
                paint_hand(frame,blue_hand,x,y,between(1,4+i,k),.68)
                return
            if i+1<len(windows) and b<t<windows[i+1][0]:
                k=ease(progress(t,b,windows[i+1][0]))
                x,y=on_table(still,(between(ink_right[i],ink_left,k),between(TITLE_Y[i],TITLE_Y[i+1],k)-30*math.sin(math.pi*k)))
                paint_hand(frame,blue_hand,x,y,2+6*math.sin(math.pi*k),.68)
                return
        x,y=on_table(still,(ink_right[-1],TITLE_Y[-1]))
        k=ease(progress(t,last,last+.45))
        paint_hand(frame,blue_hand,between(x,1129,k),y+145*k,5+7*k,.68)

    def frame_at(t):
        if t<.84:
            mat,quad=sheet_matrix(t)
            shadow=sheet_shadow(mat,quad)
        else:
            mat,quad=still,corners
            shadow=settled_shadow
        frame=desk.copy()
        phone_t=t-episode.tap+4.8
        frame.alpha_composite(phone_patch(round(phone_t*30)),(644,12))
        frame.alpha_composite(shadow)
        blue_amount=[progress(t,*window) for window in windows]
        green=progress(t,*episode.oval)
        lay_paper(frame,print_frame(t,blue_amount,green),mat,quad)
        if t<1.13:
            draw_palm(frame,palm,t,mat)
        mark_question(frame,t)
        mark_green(frame,green_hand,t,green)
        tap_hand(frame,phone_t)
        return frame.convert('RGB')

    def exposed(t):
        frame=frame_at(t)
        if .84<=t<1.3 or any(a<=t<=b for a,b in episode.motion_blur):
            for i,v in enumerate((-.007,-.0035,.0035,.007),2):
                frame=Image.blend(frame,frame_at(max(0,t+v)),1/i)
        return frame
    return exposed
