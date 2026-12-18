"""Make the two UV patches on the apron. Uses the existing licensed title font."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
font = HERE.parents[1] / "fonts/Cafe24Ssurround-v2.0.ttf"
indigo, ivory, sun = "#193356", "#FFF0CE", "#FF952A"
img = Image.new("RGB", (1024, 512), indigo)
d = ImageDraw.Draw(img)
def title(x,y,size,label,color):
    d.text((x,y),label,color,font=ImageFont.truetype(str(font),size),anchor="mm")

# A moon tucked in a wheeled market basket, with a split arched handle.
d.ellipse((138,20,329,211),sun)
d.ellipse((200,-4,341,148),indigo)
d.polygon([(303,42),(312,72),(342,82),(312,91),(303,121),(294,91),(264,82),(294,72)],ivory)
d.polygon([(89,103),(145,103),(163,166),(387,166),(361,254),(166,254),(129,125),(89,125)],ivory)
for x in (206,267,328):
    d.rounded_rectangle((x-12,185,x+10,233),10,indigo)
for x in (202,332):
    d.ellipse((x-22,265,x+22,309),ivory)
title(256,385,72,"NIGHT SHIFT",ivory)
title(256,466,78,"MART",sun)
for x in (38,383): d.rounded_rectangle((x,453,x+91,467),6,ivory)
# Badge in the right atlas cell.
d.rectangle((512,0,1024,512),ivory)
d.rectangle((512,0,1024,119),sun)
title(768,298,151,"STAFF",indigo)
d.rounded_rectangle((592,415,944,441),12,indigo)
img.save(HERE / "insignia.png")
