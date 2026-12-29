"""Encode synchronized Main frames. Set FFMPEG to the path of an ffmpeg executable."""
import os,re,subprocess,csv
from pathlib import Path
import cv2
out=Path(__file__).resolve().parents[1]
raw=out.parents[1]/'.godot/grip181'
with (out/'qa/videos.csv').open('w',newline='') as stream:
    w=csv.writer(stream)
    w.writerow(['name','width','height','fps','frames','seconds'])
    for key,n in re.findall(r'^MOVIE (\w+) (\d+)',(out/'qa/window.txt').read_text(),re.M):
        name=out/'animation'/(key+'.mp4')
        cmd=[os.getenv('FFMPEG','ffmpeg'),'-loglevel','error','-y']
        for suffix in ['_player','']:
            cmd+=['-framerate','30','-i',str(raw/(key+'_%04d'+suffix+'.png'))]
        subprocess.run(cmd+['-filter_complex','hstack=inputs=2','-frames:v',n,'-c:v','libx264',
                            '-preset','veryfast','-crf','16','-threads','4','-pix_fmt','yuv420p',
                            '-movflags','+faststart',str(name)],check=True)
        video=cv2.VideoCapture(str(name))
        frames=0
        while True:
            ok,im=video.read()
            if not ok: break
            assert im.shape[:2]==(720,2560)
            frames+=1
        assert frames==int(n) and video.get(5)==30
        w.writerow([key,2560,720,30,frames,round(frames/30,3)])
        stream.flush()
        video.release()
        print(name,frames,flush=True)
