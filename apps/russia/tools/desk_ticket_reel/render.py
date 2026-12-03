"""Render one episode, or export a single frame for layout approval."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

import cv2
from audio import mix
from camera import move
from captions import draw_captions
from episode import Episode
from grade import grade_frame
from scene import ASSETS, make_scene

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('episode',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--frame',type=float,help='Export one PNG at this time in the desk scene')
    args=parser.parse_args()
    ep=Episode(args.episode)
    cv2.setNumThreads(3)
    paint=make_scene(ep)
    def frame(i):
        t=i/30
        scene=grade_frame(paint(t),i)
        shot=move(scene,t,ep.oval).convert('RGBA')
        draw_captions(shot,t,ep.captions)
        return shot.convert('RGB')
    args.output.parent.mkdir(exist_ok=True,parents=True)
    if args.frame is not None:
        if not 0<=args.frame<ep.end:
            parser.error('--frame must be inside the main scene')
        frame(round(args.frame*30)).save(args.output,format='PNG')
        return
    frames=round(ep.end*30)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as tmp:
        tmp=Path(tmp)
        mix(ep,frames,tmp/'mix.wav')
        cmd=['ffmpeg','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r','30','-i','-',
             '-i',str(ASSETS/'outro.mp4'),'-i',str(tmp/'mix.wav'),'-filter_complex',
             '[0:v]scale=out_color_matrix=bt709:out_range=tv,format=yuv420p,setsar=1[m];[m][1:v]concat=n=2:v=1:a=0[v]',
             '-map','[v]','-map','2:a','-c:a','aac','-b:a','192k','-c:v','libx264','-preset','fast',
             '-crf','15','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',
             '-movflags','+faststart',str(tmp/'reel.mp4')]
        with subprocess.Popen(cmd,stdin=subprocess.PIPE) as encoder:
            for i in range(frames):
                encoder.stdin.write(frame(i).tobytes())
            encoder.stdin.close()
            if encoder.wait():
                raise RuntimeError('FFmpeg: ошибка сборки ролика')
        os.replace(tmp/'reel.mp4',args.output)

if __name__=='__main__':
    main()
