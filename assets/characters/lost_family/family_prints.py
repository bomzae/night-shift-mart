"""Family UV atlas. Run with Python and Pillow before importing the GLBs."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FONT = HERE.parents[1] / "fonts/Cafe24Ssurround-v2.0.ttf"
cream = "#FFF2CE"
atlas = Image.new("RGB", (1536, 1024))
for i, (base, contrast, ink, name) in enumerate([
    ("#EB6787", "#993954", "#CB2347", "BERRY"),
    ("#127987", "#12475D", "#FF8518", "SUNNY"),
    ("#7555AE", "#392659", "#4A469D", "BLOOM"),
]):
    for kid in range(2):
        accent = "#FFCA46" if i else "#FFBA86"
        tile = Image.new("RGB",(512,512),accent if kid else base)
        d = ImageDraw.Draw(tile)
        if kid:
            # Overalls with stitched straps, brass studs and a fruit pocket.
            for x in (125,387):
                d.rectangle((x-27,0,x+27,204), base)
                d.line((x-19,0,x-19,180),cream,4)
            d.polygon([(0,330),(75,295),(88,166),(424,166),(437,295),(512,330),(512,512),(0,512)],base)
            for x in (125,387):
                d.ellipse((x-17,180,x+17,214),contrast)
                d.ellipse((x-13,180,x+13,206),cream)
            d.polygon([(127,251),(385,251),(371,403),(256,448),(141,403)],contrast)
            d.line([(147,270),(159,392),(256,430),(353,392),(365,270)],cream,5)
            d.rectangle((0,466,512,512),contrast)
        else:
            d.polygon([(0,345),(512,143),(512,212),(0,414)],accent)
            d.polygon([(0,423),(512,221),(512,512),(0,512)],contrast)
            for x,y in [(112,172),(410,249),(389,141),(128,312)]:
                d.polygon([(x-15,y),(x-4,y-4),(x,y-21),(x+4,y-4),(x+15,y),(x+4,y+4),(x,y+21),(x-4,y+4)],cream)
            d.text((256,398),name,cream,ImageFont.truetype(str(FONT),71),anchor="mm")
        logo = Image.new("RGBA",(256,256))
        p = ImageDraw.Draw(logo)
        p.ellipse((3,3,253,253),cream)
        if i==0:
            p.polygon([(45,105),(73,73),(178,73),(211,106),(200,151),(142,213),(117,213),(58,153)],ink)
            for x,y in [(85,115),(125,124),(167,115),(106,158),(149,158),(128,187)]:
                p.ellipse((x-5,y-7,x+5,y+7),cream)
        elif i==1:
            p.ellipse((51,66,205,220),ink)
            for j in range(6):
                p.pieslice((69,84,187,202),j*60+4,j*60+56,"#FFCE47")
        else:
            for x,y in [(88,118),(163,122),(119,170)]:
                p.ellipse((x-48,y-48,x+48,y+48),ink,outline="#A89AFF",width=6)
                p.regular_polygon((x+5,y-5,21),5,fill=contrast)
                p.ellipse((x-28,y-29,x-14,y-15),cream)
        p.polygon([(132,87),(92,77),(73,46),(117,50),(129,69),(145,43),(192,34),(171,70)],"#53954D")
        w = 174 if kid else 223
        tile.paste(logo.resize((w,w),Image.Resampling.LANCZOS),(256-w//2, (302 if kid else 223)-w//2),logo.resize((w,w),Image.Resampling.LANCZOS))
        atlas.paste(tile,(512*i,512*kid))
atlas.save(HERE/"prints.png")
