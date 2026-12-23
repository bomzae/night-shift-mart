"""Real-time capture from prompt14_13_film.gd. One saved frame per two physics ticks."""
from pathlib import Path
import subprocess
from imageio_ffmpeg import get_ffmpeg_exe

root=Path(__file__).resolve().parents[1]
out=root/"artifacts/prompt14_13/animation"
out.mkdir(parents=True,exist_ok=True)
for key,frames in {"idle":102,"walk":115,"charge":101,"cart":77,"wall":69,"combat":94,"defeat":82}.items():
    directory=root/".godot/ratFilm"
    for index in range(frames):
        assert (directory/f"{key}_{index:04}.png").exists(),(key,index)
    subprocess.run([get_ffmpeg_exe(),"-loglevel","error","-y","-framerate","30",
        "-i",str(directory/(key+"_%04d.png")),"-frames:v",str(frames),"-c:v","libx264",
        "-crf","16","-pix_fmt","yuv420p","-movflags","+faststart",str(out/f"king_rat_{key}.mp4")],check=True)
    print(key,frames)
