"""Generate the six Print-UV cloth panels with Pillow. Coordinates in each 512px tile."""
from math import sin, cos, pi
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
FONT = HERE.parents[1]/"fonts/Cafe24Ssurround-v2.0.ttf"
ivory, lemon, guava, jade, navy = "#fff4d0","#ffda43","#ff5362","#0b8067","#17335a"
atlas = Image.new("RGB",(1536,1024))

def disc(x,y,r,c):
    d.ellipse((x-r,y-r,x+r,y+r),c)

def leaf(x,y,dx,dy,c):
    d.polygon([(x,y),(x+.5*dx+.22*dy,y+.5*dy-.22*dx),(x+dx,y+dy),
               (x+.6*dx-.22*dy,y+.6*dy+.22*dx)],c)

def shine(x,y,r):
    d.polygon([(x-r,y),(x-5,y-5),(x,y-1.4*r),(x+5,y-5),(x+r,y),(x+5,y+5),(x,y+1.4*r),(x-5,y+5)],ivory)

def name(s,x,y,size,color=ivory):
    d.text((x,y),s,color,ImageFont.truetype(str(FONT),size),anchor="mm")

def stripes(colors):
    for i,c in enumerate(colors):
        d.polygon([(0,328+i*32),(512,142+i*32),(512,174+i*32),(0,360+i*32)],c)

def waves(y,c):
    d.polygon([(0,515)]+[(x,y+15*sin((x+y)*pi/129)) for x in range(0,513,4)]+[(512,515)],c)

for i,col in enumerate(["#089a96","#ec485f","#f79833","#3866c2","#733da1","#166659"]):
    tile=Image.new("RGB",(512,512),col)
    d=ImageDraw.Draw(tile)
    if i==0:
        waves(377,navy)
        waves(437,"#24cbbb")
        disc(256,229,99,ivory)
        for dx,dy in [(-69,-55),(58,-52),(-32,-87),(25,-93),(1,-81)]:
            leaf(256,200,dx,dy,jade if dx<0 else "#6cbb39")
        d.rounded_rectangle((200,181,312,313),45,"#ffac13")
        for x,y in [(231,216),(267,216),(247,246),(280,246),(232,276),(264,276)]:
            leaf(x,y,0,22,lemon)
        name("ALOHA",256,379,67)
        shine(127,245,18)
        shine(382,185,16)
    elif i==1:
        stripes(["#f88d4f",lemon,ivory])
        for x,y,r in [(115,186,21),(153,145,10),(366,160,18),(380,300,11),(84,339,13)]:
            d.ellipse((x-r,y-r,x+r,y+r),outline=ivory,width=5)
        disc(257,229,112,jade)
        disc(257,229,97,ivory)
        for j in range(7):
            d.pieslice((172,144,342,314),j*360/7+3,(j+1)*360/7-3,"#a7da30")
        name("FIZZ!",256,393,94)
    elif i==2:
        waves(296,"#e13946")
        waves(357,"#0e7266")
        for x in range(0,550,88):
            leaf(x,453,60,-60,"#44b37b")
        # Leave the right waist clear for the instant camera.
        for r,c in [(135,jade),(118,ivory),(105,guava)]:
            d.pieslice((230-r,153-r,230+r,153+r),-9,171,c)
        for x,y in [(160,184),(211,188),(248,208),(294,170),(194,217),(264,176)]:
            leaf(x,y,3,17,navy)
        name("SLICE",184,311,56)
        shine(85,206,19)
        shine(385,156,23)
    elif i==3:
        disc(256,238,111,lemon)
        for j in range(4): d.rectangle((128,228+24*j,380,235+24*j),col)
        for y,c in [(282,"#56e5dc"),(313,"#0ea4c4"),(352,navy),(450,"#128bb3")]:
            waves(y,c)
        d.polygon([(255,282),(255,149),(191,274)],ivory)
        d.polygon([(263,282),(263,196),(310,274)],guava)
        d.polygon([(177,284),(321,284),(300,302),(194,302)],navy)
        name("SURF",256,393,74)
    elif i==4:
        stripes(["#af5dd5","#f68895",lemon])
        d.rounded_rectangle((129,121,265,283),65,lemon)
        d.rectangle((143,263,251,277),lemon)
        d.rounded_rectangle((185,277,210,318),10,"#ebad60")
        d.rounded_rectangle((151,154,170,225),10,ivory)
        for x,y,r in [(93,183,16),(317,130,13),(352,216,24),(383,279,12)]: shine(x,y,r)
        name("ICE",163,368,72)
    else:
        # Left-centred stamp for a right-hand shoulder bag.
        for y in (180,310,440):
            for x in (0,305):
                leaf(x,y,88,-63,"#278971")
                leaf(x+20,y+15,88,-12,"#299a75")
        disc(202,235,112,"#fa7d46")
        d.line([(207,225),(233,127),(282,112)],ivory,13)
        d.pieslice((107,126,297,316),0,180,"#693840")
        d.ellipse((107,199,297,246),ivory)
        d.ellipse((127,210,277,239),"#84d4bb")
        leaf(181,211,-27,-86,"#7ebc3f")
        leaf(180,214,-71,-50,"#245437")
        name("COCO",201,393,74)
    atlas.paste(tile,(512*(i%3),512*(i//3)))
atlas.save(HERE/"resort_prints.png")
