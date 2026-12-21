"""Optional regeneration using kokoro-onnx 1.0 model files (not distributed)."""
import os, re, pathlib, sys
os.environ['OMP_NUM_THREADS']='3'
from kokoro_onnx import Kokoro
import soundfile as sf
import numpy as np
root=pathlib.Path(__file__).resolve().parent/'game'
tts=Kokoro(sys.argv[1],sys.argv[2])
words=re.findall(r'([a-z]+)[\u4e00-\u9fff]',(root/'words.gd').read_text(encoding='utf8').split('const BOOKS')[0])
words.extend(['Excellent!','Great job!','adventure'])
for word in words:
    for locale,voice in [('en-US','af_heart'),('en-GB','bf_emma')]:
        filename=root/'voice'/(locale+'_'+word.lower().replace('!','').replace(' ','_')+'.ogg')
        if filename.exists():continue
        samples,rate=tts.create(word.capitalize()+('.' if word.islower() else ''),voice=voice,speed=0.92,lang=locale.lower())
        assert len(samples)>0.2*rate and np.max(np.abs(samples))>0.01,word
        sf.write(filename,samples,rate,format='OGG',subtype='VORBIS')
    print(word,flush=True)
