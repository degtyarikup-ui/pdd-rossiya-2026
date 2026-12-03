import cv2
import numpy as np
from PIL import Image

y,x=np.mgrid[0:480,0:270].astype('float32')
x/=270
y/=480
def edge(x,width):
    return .5+.5*np.tanh(x/width)
def light(i):
    t=i/30
    breeze=.069*np.sin(.89*t-.55)+.029*np.sin(1.47*t+.5)+.011*np.sin(.41*t)
    u=x+.79*y+breeze*(.75+.35*y)
    band=edge(u-.36,.082)*(1-edge(u-1.10,.09))
    sash=np.exp(-((u-.56)/.049)**2)
    field=.865+.205*band-.16*sash-.105*x-.065*y
    field-=.07*((x-.5)**2+(y-.5)**2)
    # Defocused foliage, with tips moving more than the broad shadow near the sill.
    shade=np.zeros_like(x)
    for cx,cy,sx,sy,angle,phase in ((-.02,.22,.21,.036,-.32,.2),(.18,.26,.12,.034,.27,.68),
        (.35,.20,.14,.05,-.45,1.1),(.1,.38,.26,.046,-.52,.23),
        (.97,.54,.22,.045,-.69,1.97),(.83,.62,.133,.036,.45,2.1),(1.04,.69,.19,.055,-.7,2.52)):
        drift=.066*np.sin(.92*t+phase)+.023*np.sin(1.56*t+.5*phase)
        dx=x-cx-drift
        dy=y-cy-.018*np.sin(.91*t+.62+phase)
        tilt=angle+.13*np.sin(.87*t+phase)
        along=dx*np.cos(tilt)+dy*np.sin(tilt)
        across=dy*np.cos(tilt)-dx*np.sin(tilt)
        shade+=np.exp(-(along/sx)**2-(across/sy)**2)
    field-=.15*(1-np.exp(-1.3*shade))
    # Keep the emissive display steady while the wooden surround and paper catch daylight.
    screen=edge(x-.637,.012)*(1-edge(x-.859,.014))*edge(y-.030,.009)*(1-edge(y-.275,.012))
    field=field*(1-screen)+.81*screen
    return cv2.resize(field,(1080,1920),interpolation=cv2.INTER_LINEAR)
rng=np.random.default_rng(26)
tiles=[np.tile(rng.normal(0,2.7,(256,256)).astype('float32'),(9,6)) for _ in range(6)]
def grade_frame(frame,i):
    a=cv2.cvtColor(np.asarray(frame),cv2.COLOR_RGB2YCrCb)
    lum=a[:,:,0].astype('float32')
    fine=cv2.GaussianBlur(lum,(0,0),1.05)
    local=cv2.GaussianBlur(fine,(0,0),3.1)
    lit=light(i)
    grain=tiles[i%6][(i*7)%180:(i*7)%180+1920,(i*17)%230:(i*17)%230+1080]
    lum=((lum-100)*1.075+100+.78*(lum-fine)+.20*(fine-local))*lit+grain
    a[:,:,0]=np.clip(lum,0,255)
    a[:,:,1]=np.clip(128+(a[:,:,1].astype('float32')-128)*.94+1.6,0,255)
    a[:,:,2]=np.clip(128+(a[:,:,2].astype('float32')-128)*.91-2.1,0,255)
    return Image.fromarray(cv2.cvtColor(a,cv2.COLOR_YCrCb2RGB))
