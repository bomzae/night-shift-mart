"""Run from the project root after prompt14_13_1_ground.gd, 60 physics ticks/s."""
from pathlib import Path
from subprocess import Popen, PIPE
from PIL import Image, ImageFont, ImageDraw
from imageio_ffmpeg import get_ffmpeg_exe

raw = Path('.godot/ratHits')
out = Path(__file__).resolve().parents[1] / 'animation'
log = Path('.godot/n_131film.log').read_text(encoding='utf8').splitlines()
font = {n: ImageFont.truetype('assets/fonts/Pretendard-SemiBold.otf', n) for n in (23, 26, 31)}
white, dim, accent = '#fafbff', '#abc1d9', '#ffb050'
titles = {'can':'캔 한 번 투척', 'tv':'TV 투척', 'series':'캔 세 번 연속 투척', 'finish':'마지막 캔 투척과 처치'}
for num, (key, title) in enumerate(titles.items(), 1):
    stats = {int(row[2]):row for row in (line.split(',') for line in log if line.startswith('TRACE,'+key+','))}
    total = 82 if key == 'finish' else 100
    cmd = [get_ffmpeg_exe(), '-loglevel', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x720',
           '-r', '30', '-i', '-', '-an', '-threads', '3', '-c:v', 'libx264', '-crf', '16',
           '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(out / f'king_rat_{key}.mp4')]
    with Popen(cmd, stdin=PIPE) as enc:
        for i in range(total):
            canvas = Image.new('RGB', (1920,720), '#131e30')
            draw = ImageDraw.Draw(canvas)
            def text(x,y,t,size=26,color=white):
                draw.text((x,y),t,font=font[size],fill=color,anchor='lm')
            text(36,43, f'KING RAT   /   0{num}', 26, accent)
            text(280,43,title,31)
            text(798,43,'플레이어 시점',23,dim)
            text(995,43,'외부 고정 시점',23,dim)
            text(1665,43, f'{i/30:04.2f} s     •     30 FPS',23,dim)
            for col, view in enumerate(['player','side']):
                with Image.open(raw / f'{key}_{view}_{i:04d}.png') as frame:
                    assert frame.size == (1280,720)
                    canvas.paste(frame.convert('RGB').resize((960,540), Image.Resampling.LANCZOS), (col*960,84))
            row = stats.get(2*i)
            if row:
                text(36,669,row[10],26,accent)
                text(385,669,f'HP   {float(row[9]):.1f} / 300')
                text(727,669,f'물리 Y   {float(row[3])*1000:+.2f} mm')
                text(1080,669,f'수직 속도   {float(row[5]):+.3f} m/s')
                text(1510,669,'접지' if int(row[7]) else '접지 해제',26,'#90edc5' if int(row[7]) else accent)
            else:
                text(36,669,'보스 제거 완료' if i>4 else ('처치 검증용 잔여 HP 2' if key=='finish' else '전투 시작'),26,accent)
            text(1710,669,f'TICK   {i*2:03}',23,dim)
            draw.rectangle([0,714,int((i+1)/total*1920),719],fill=accent)
            enc.stdin.write(canvas.tobytes())
        enc.stdin.close()
        assert enc.wait() == 0
    print(key,total)
