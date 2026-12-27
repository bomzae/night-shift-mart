"""Opaque household print sheet. Run with desktop Python and Pillow."""
from pathlib import Path
from math import sin, cos, pi, radians
import sys
sys.dont_write_bytecode = True
from print_atlas import atlas, Image, ImageDraw, tile, finish, pt, shape, path, oval

# Solid parts use the same print surface as the wrap. 64 x 80 px swatches.
INK = [
    '#189bdf','#59d1ff','#a5ebff','#143b9c','#2354d2','#28aeec',  # 0 detergent
    '#9460da','#cda7ff','#e6ceff','#562480','#7333a4','#ffedc5',  # 6 shampoo
    '#fffdf5','#e3eceb','#ffedcf','#c1875c','#925634','#15c5a6',  # 12 rolls
    '#283046','#454e64','#69768a','#abb9c5','#383e50',             # 18 skillet
    '#ff7831','#ffb746','#c34622','#232836','#fff6dc',             # 23 handle
]

def star(x,y,s):
    shape('#fffcf2', [(x+cos(i*pi/4)*s*r,y+sin(i*pi/4)*s*r*1.38)
                       for i,r in enumerate([1,.32]*4)])

def laundry():
    tile(INK[1],1024,510)
    for x in [-992,0,992]:
        path('#1598e5',(x,355),(x+196,124,x+320,507,x+615,308),
             (x+722,229,x+904,402,x+992,355),(x+992,600,x+992,610,x+992,620),(x+992,620,x,620,x,620))
        path('#d0f9ff',(x,404),(x+230,290,x+372,529,x+677,353),
             (x+826,268,x+898,455,x+992,404),(x+992,600,x+992,610,x+992,620),(x+992,620,x,620,x,620))
        path('#2476da',(x,442),(x+126,388,x+317,510,x+554,446),
             (x+760,393,x+829,480,x+992,442),(x+992,600,x+992,610,x+992,620),(x+992,620,x,620,x,620))
    # Repeated lobes meet at the two sides. Keep full colour behind the cut.
    for x in (12,1004):
        oval('#5bd5ff',x,259,103,113)
        oval('#e7ffff',x,251,95,103)
        oval('#73ddff',x,254,78,83)
        oval('#fcffff',x-28,198,24,10,-26)
    # A white edge and two internal colour planes make the water legible at distance.
    path('#edffff',(487,27),(527,141,679,202,662,316),
         (646,479,319,500,304,304),(294,202,423,114,487,27))
    path('#1471d1',(483,64),(525,154,650,231,633,310),
         (593,457,334,440,333,302),(327,227,434,146,483,64))
    path('#04b8f7',(483,64),(526,156,629,205,628,292),
         (568,247,430,429,341,336),(292,250,437,139,483,64))
    oval('#e3fdff',403,225,22,56,36)
    oval('#c2faff',373,294,13,14)
    for x,y,r in [(254,138,56),(719,225,49),(636,79,23),(180,330,33),(865,83,40)]:
        oval('#eaffff',x,y,r,r*1.08)
        oval('#8be7ff',x,y+3,r*.80,r*.81)
        oval('#ffffff',x-.29*r,y-.38*r,r*.26,r*.16,-33)
    star(690,136,22)
    star(260,245,33)
    finish(0,0)

def botanical():
    tile(INK[7],1024,510)
    for x in [-992,0,992]:
        path('#a96add',(x,302),(x+181,392,x+265,525,x+588,385),
             (x+775,290,x+838,224,x+992,302),(x+992,600,x+992,610,x+992,620),(x+992,620,x,620,x,620))
        path('#672a95',(x,475),(x+192,424,x+427,524,x+719,461),
             (x+861,435,x+890,501,x+992,475),(x+992,600,x+992,610,x+992,620),(x+992,620,x,620,x,620))
    # Broad hibiscus petals radiate off centre, with a dark folded base.
    for x,y,rx,ry,rot in [(696,373,139,48,-29),(267,378,139,47,35),
                          (759,195,78,34,-52),(102,211,79,28,-38)]:
        oval('#457673',x,y,rx,ry,rot)
        oval('#6ddbaf',x-6,y-13,rx*.96,ry*.66,rot)
    for i in range(5):
        t=radians(-104+i*72)
        def p(u,v):
            return (449+u*cos(t)-v*sin(t),261+(u*sin(t)+v*cos(t))*.91)
        def arc(*pairs):
            return tuple(k for uv in pairs for k in p(*uv))
        path('#fff3dc',p(0,0),arc((42,-81),(230,-155),(246,-24)),
             arc((256,121),(105,101),(0,0)))
        path('#ff8ca6',p(0,0),arc((33,-49),(117,-56),(168,-14)),
             arc((90,-8),(68,68),(0,0)))
    oval('#ffae30',449,261,60,55)
    oval('#ffe058',445,247,53,41)
    for x,y,r in [(681,77,36),(853,350,24),(236,81,22)]:
        oval('#ffe7ea',x,y,r*.54,r,-136)
    finish(1024,0)

def paper():
    tile('#40dabe',1536,420)
    for x in [-1504,0,1504]:
        path('#049e99',(x,300),(x+348,15,x+717,582,x+1087,274),
             (x+1328,108,x+1429,360,x+1504,300),(x+1504,600,x+1504,610,x+1504,620),(x+1504,620,x,620,x,620))
    for x,y,s in [(174,135,1),(1214,110,.84),(1058,268,.6)]:
        for u,v,r in [(0,0,47),(46,-10,57),(96,6,42)]:
            oval('#c4ffeb',x+s*u,y+s*v,r*s,r*s)
    # A single soft white plume following the long packet, with two notches.
    path('#fffef3',(491,325),(580,224,534,58,961,29),
         (905,62,912,113,851,171),(890,162,906,145,924,132),
         (901,174,870,214,769,259),(799,259,836,253,854,240),
         (799,305,630,354,491,325))
    path('#c0f4e5',(491,325),(634,235,763,201,872,98),
         (766,212,589,344,491,325))
    path('#007d85',(419,363),(512,258,677,212,752,178),
         (650,241,538,263,450,373))
    star(978,241,24)
    star(473,106,33)
    star(353,199,18)
    for y in (10,386):
        shape('#d7ffed',[(0,y),(1536,y),(1536,y+20),(0,y+20)])
    finish(0,510)

if __name__=='__main__':
    laundry()
    botanical()
    paper()
    draw=ImageDraw.Draw(atlas)
    for i,col in enumerate(INK):
        draw.rectangle([pt(i*64,940),pt((i+1)*64,1024)],col)
    image=atlas.resize((2048,1024),Image.Resampling.LANCZOS)
    # Use matching gutters along the repeating ends to avoid a thin side seam.
    for x,y,w,h in [(0,0,1024,510),(1024,0,1024,510),(0,510,1536,420)]:
        for j in range(y,y+h):
            for i in range(32):
                a=image.getpixel((x+i,j))
                b=image.getpixel((x+w-32+i,j))
                col=tuple(round((u*i+v*(31-i))/31) for u,v in zip(a,b))
                image.putpixel((x+i,j),col)
                image.putpixel((x+w-32+i,j),col)
    image.save(Path(__file__).with_name('household_ink.png'))
