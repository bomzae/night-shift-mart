"""Paired QA contact sheets and movies from unmodified Main viewport captures.
Run from the project root with the old audit directory, the new motion183
directory, and ffmpeg executable as arguments. 60 Hz, original frame order.
"""
import csv
from pathlib import Path
import subprocess
import sys
import cv2
from PIL import Image,ImageDraw,ImageFont
import numpy as np

root = Path(__file__).resolve().parents[1]
old,new,encoder = map(Path, sys.argv[1:4])
keys = ['frying_pan','tv','bread','rice_bag']
products = dict(zip(keys,['프라이팬','TV','빵','쌀']))
labels = dict(zip(['normal_turn','fast90','fast135','alternate','move_turn','jump','crouch_jump','stop_land','pitch'],
                  ['일반 회전 90°','급회전 90°','급회전 135°','좌우 반복','이동 중 회전','점프','웅크리기 → 점프','이동 · 점프 · 급정지','상하 조준']))
qa = root/'qa'
def read_rows(name):
    with open(qa/(name+'.csv'),encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))

def readings(prefix):
    out = {}
    for r in read_rows(prefix+'_ticks'):
        out[r['product'],r['phase'],int(r['tick'])] = [
            max(float(r[hand+'_'+metric+'_mm']) for hand in ['left','right']) for metric in ['gap','inside']]
    return out

values = [readings('before'),readings('after')]
def font(size):
    return ImageFont.truetype(str(Path('assets/fonts/Pretendard-SemiBold.otf')),size)
colors = ['#ffbe75','#6fe0c9']
navy = '#111d30'
light = '#eef5ff'
def plaque(text, size, color, width, height):
    im=Image.new("RGB",(width,height),navy)
    ImageDraw.Draw(im).text((13,height//2),text,font=font(size),anchor='lm',fill=color)
    return np.ascontiguousarray(np.asarray(im)[:,:,::-1])

def numbers_panel(color):
    im=Image.new("RGB",(340,39),navy)
    draw=ImageDraw.Draw(im)
    for x,tag in [(11,'분리'),(180,'관통')]:
        draw.text((x,19),tag,font=font(20),anchor='lm',fill=color)
        draw.text((x+106,19),'mm',font=font(18),anchor='lm',fill=color)
    return np.ascontiguousarray(np.asarray(im)[:,:,::-1])

def pair(key,phase,tick):
    name = f'{key}_{phase}_{tick:03d}.png'
    a,b = (cv2.imread(str(p/'frames'/name)) for p in [old,new])
    assert a is not None and b is not None and a.shape==b.shape==(540,1920,3), name
    return a,b

def movie(key):
    out = root/'animation'/f'{key}.mp4'
    cmd = [str(encoder),'-loglevel','error','-f','rawvideo','-pix_fmt','bgr24','-s','1920x1080','-r','60','-i','pipe:0',
           '-an','-c:v','libx264','-threads','4','-preset','veryfast','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart','-y',str(out)]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as pipe:
        for phase,title in labels.items():
            chips = [plaque(f'{version}    {products[key]}   /   {title}',21,colors[i],385,39) for i,version in enumerate(['수정 전','수정 후'])]
            numbers = [numbers_panel(c) for c in colors]
            for t in range(90):
                frame = np.vstack(pair(key,phase,t))
                for i in range(2):
                    y = 540*i
                    frame[y:y+39,:385]=chips[i]
                    frame[y:y+39,-340:]=numbers[i]
                    g,d = values[i][key,phase,t]
                    for x,v in [(1688,g),(1857,d)]:
                        # Right align tabular decimals in the pair of readouts.
                        txt = f'{v:.1f}'
                        w = cv2.getTextSize(txt,cv2.FONT_HERSHEY_SIMPLEX,.56,1)[0][0]
                        cv2.putText(frame,txt,(x-w,y+26),cv2.FONT_HERSHEY_SIMPLEX,.56,(240,244,255) if v<=25 else (139,149,255),1,cv2.LINE_AA)
                    cv2.line(frame,(0,y+539),(1919,y+539),(62,80,99),2)
                pipe.stdin.write(frame.tobytes())
        pipe.stdin.close()
        assert pipe.wait() == 0
    stream=cv2.VideoCapture(str(out))
    assert int(stream.get(cv2.CAP_PROP_FRAME_COUNT)) == 810 and round(stream.get(cv2.CAP_PROP_FPS))==60
    stream.release()
    print(out,flush=True)

def board(key):
    # Preserve the same position within each observer camera and a common zoom.
    shots=[]
    for i in range(2):
        for metric in range(2):
            samples = [k for k in values[i] if k[0]==key and k[1] in labels]
            best = max(samples,key=lambda k:values[i][k][metric])
            if values[i][best][metric] and best not in [s[0] for s in shots]:
                shots.append((best, ['수정 전','수정 후'][i]+' '+['최대 분리','최대 관통'][metric]))
    if key=='tv': shots.append(((key,'stop_land',27),'급정지 · 착지'))
    w,h = 1440, 107+len(shots)*484
    im=Image.new('RGB',(w,h),navy)
    draw=ImageDraw.Draw(im)
    draw.text((24,14),f'{products[key]}    /    동작 중 양손과 상품 표면',fill=light,font=font(30))
    for j,tag in enumerate(['수정 전    14.18.2','수정 후    14.18.3']):
        draw.text((25+710*j,64),tag,font=font(24),fill=colors[j])
    for row,(k,reason) in enumerate(shots):
        offset=107+484*row
        draw.text((26,offset),f'{reason}     /     {labels[k[1]]}    ·    {k[2]:02d} / 89 틱',font=font(21),fill='#becfe8')
        for j,frame in enumerate(pair(*k)):
            a,b=values[j][k]
            tile = Image.fromarray(frame[52:388,1100:1690,::-1]).resize((690,393),Image.Resampling.LANCZOS)
            im.paste(tile,(24+710*j,offset+33))
            draw.text((26+710*j,offset+431),f'분리  {a:.3f} mm       관통  {b:.3f} mm',font=font(22),fill=colors[j])
    im.save(root/'comparison'/(key+'_peaks.png'))

def overview():
    # Match the initial QA peaks exactly. Both columns use the same crop.
    samples = [('tv','alternate',13,'gap'),('frying_pan','crouch_jump',8,'gap'),
               ('bread','alternate',29,'inside'),('rice_bag','alternate',24,'inside')]
    im=Image.new("RGB",(1420,1668),navy)
    d=ImageDraw.Draw(im)
    d.text((32,22),'상품 파지   /   같은 입력, 같은 시점',font=font(38),fill=light)
    d.text((1380,33),'QA-14182-GRIP-001     ·     60 Hz',font=font(22),anchor='ra',fill='#becfe8')
    for j,text in enumerate(['수정 전     14.18.2','수정 후     14.18.3']):
        d.text((32+688*j,92),text,font=font(25),fill=colors[j])
    for i,(key,phase,t,kind) in enumerate(samples):
        y=137+380*i
        k=(key,phase,t)
        for j,bgr in enumerate(pair(*k)):
            x=32+688*j
            tag = '분리' if kind=='gap' else '관통'
            value=values[j][k][0 if kind=='gap' else 1]
            d.text((x,y),f'{products[key]}    ·    {labels[phase]}    ·    {t}틱',font=font(22),fill=light)
            d.text((x+663,y),f'{tag}   {value:.1f} mm',font=font(23),anchor='ra',fill=colors[j])
            crop=bgr[60:380,1070:1738,::-1]
            im.paste(Image.fromarray(crop),(x,y+37))
    im.save(root/'comparison'/'peaks.png')

cv2.setNumThreads(1)
overview()
for k in sys.argv[4:] or keys:
    board(k)
    movie(k)
