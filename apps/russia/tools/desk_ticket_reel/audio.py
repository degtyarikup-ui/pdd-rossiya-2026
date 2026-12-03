import subprocess
import wave
from pathlib import Path

import numpy as np
from music import background

RATE = 48000
ASSETS = Path(__file__).parent / 'assets'

def decode(path):
    raw = subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-vn',
                                  '-ac','2','-ar',str(RATE),'-f','f32le','-'])
    return np.frombuffer(raw,'<f4').reshape(-1,2)

def mix(episode, frames, path):
    main_samples = frames * (RATE // 30)
    total = main_samples + 5 * RATE
    sound = background(total, RATE, episode.tap)
    def place(clip, sec, limit, gain=1):
        start = round(sec*RATE)
        if start+len(clip) > round(limit*RATE):
            raise ValueError(f'Дорожка в {sec:.2f} с длиннее своего интервала до {limit:.2f} с')
        sound[start:start+len(clip)] += clip*gain

    place(decode(ASSETS/'paper.wav'), 0, episode.tap, .91*10**(-5/20))
    place(decode(episode.dir/episode.data['question_voice']), 1, episode.tap, .82)
    place(decode(episode.dir/episode.data['reply_voice']), episode.reply_start, frames/30, .82)
    rng = np.random.default_rng(41)
    window = np.hanning(12)
    for a,b in [line[1:] for line in episode.lines]+[episode.oval]:
        n=round((b-a)*RATE)
        t=np.arange(n)/RATE
        friction=np.convolve(rng.normal(0,1,n+11),window/window.sum(),mode='valid')
        envelope=np.minimum(t/.085,1)*np.minimum((t[-1]-t)/.16,1)
        place((friction*envelope)[:,None],a,episode.end,.023*10**(-6/20)/2**.5)
    for i in range(4):
        hz,level,decay=(1397,.069,.083) if i==3 else (950,.042,.032)
        t=np.arange(round(RATE*decay*5))/RATE
        tick=level*np.sin(2*np.pi*hz*t)*np.exp(-t/decay)*np.minimum(1,t/.004)
        place(tick[:,None]*[.83,1],episode.tap+i,episode.end)
    outro=decode(ASSETS/'outro.mp4')[:RATE*5]
    place(outro,frames/30,total/RATE)
    if np.max(np.abs(sound))>=1:
        raise ValueError('Перегрузка аудио: уменьшите уровень исходной озвучки')
    with wave.open(str(path),'wb') as f:
        f.setparams((2,2,RATE,0,'NONE',''))
        f.writeframes(np.rint(sound*32767).astype('<i2').tobytes())
