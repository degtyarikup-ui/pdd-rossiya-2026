import cv2
import numpy as np
from PIL import Image

def move(im, t, oval):
    # Begin on the marker's approach and settle as the ellipse closes.
    start, finish = oval[0] - .58, oval[1] + .03
    if t <= start:
        return im
    u=min(1., (t-start)/(finish-start))
    eased=u**3*(10+u*(-15+6*u))
    # Fractional crop coordinates eliminate single-pixel jumps on the printed type.
    width,height=im.size
    scale=1+.25*eased
    shift_x=(scale-1)*482
    shift_y=(scale-1)*1910
    matrix=np.array([[scale,0,-shift_x],[0,scale,-shift_y]],dtype=np.float64)
    return Image.fromarray(cv2.warpAffine(np.asarray(im),matrix,(width,height),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE))
