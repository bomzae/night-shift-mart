"""Single text-free basket & moon UV print. Pillow only."""
from pathlib import Path
from PIL import Image, ImageDraw
navy, ivory, sun = "#193356", "#FFF1CD", "#FFB438"
img = Image.new("RGB", (1024,1024),navy)
d = ImageDraw.Draw(img)
d.ellipse((298,86,755,543),sun)
d.ellipse((451,9,842,400),navy)
d.polygon([(100,360),(267,360),(306,470),(918,470),(851,748),(295,748),(205,430),(100,430)],ivory)
for x in (433,588,743):
    d.rounded_rectangle((x-33,525,x+33,683),27,navy)
for x in (399,750):
    d.ellipse((x-71,784,x+71,926),ivory)
img.save(Path(__file__).with_name("insignia.png"))
