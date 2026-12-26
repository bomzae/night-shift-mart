"""Make the package inks at 3x sampling. Run in desktop Python with Pillow."""
from math import cos, sin, radians, pi
from pathlib import Path
from PIL import Image, ImageDraw

# Printable areas repeat front-to-back. The 16 px gutters extend under mipmaps.
S = 3
INK = ['#068791','#bdb8b9','#e1dcd9','#888187','#ff94ac','#d93c55',
       '#fff0d7','#ffdfad','#ffcf48','#9c4a30','#d12634','#ff5558',
       '#7ca528','#254323','#56760f','#65921a']
atlas = Image.new("RGB", (2048*S,1024*S))
def tile(color, width=1024, height=512):
    global img, draw
    img = Image.new('RGB',(width*S,height*S),color)
    draw = ImageDraw.Draw(img)

def pt(x,y):
    return (round(x*S),round(y*S))

def shape(col, pts):
    draw.polygon([pt(*p) for p in pts],col)

def oval(col,x,y,w,h,theta=0):
    a = radians(theta)
    pts=[]
    for n in range(144):
        t=n*pi/72
        u,v=w*cos(t),h*sin(t)
        pts.append((x+u*cos(a)-v*sin(a),y+u*sin(a)+v*cos(a)))
    shape(col,pts)

def path(col,start,*curves):
    pts=[start]
    for ax,ay,bx,by,cx,cy in curves:
        x,y=pts[-1]
        for k in range(1,49):
            t=k/48
            u=1-t
            pts.append((u**3*x+3*u*u*t*ax+3*u*t*t*bx+t**3*cx,
                        u**3*y+3*u*u*t*ay+3*u*t*t*by+t**3*cy))
    shape(col,pts)

def finish(x,y):
    atlas.paste(img,pt(x,y))

def citrus():
    tile('#057886')
    for off in [-512,0,512]:
        x,y=off+608,516
        oval('#ff9905',x,y,226,395)
        oval('#ffdc89',x,y,214,375)
        # Negative space between segments is the pith, including at the curved edge.
        for n in range(9):
            a = radians(9+n*40)
            b = a+radians(35)
            pts=[(x+23*cos(a),y+31*sin(a))]
            for i in range(26):
                t=a+(b-a)*i/25
                pts.append((x+189*cos(t), y+334*sin(t)))
            pts += [(x+23*cos(b),y+31*sin(b))]
            for _ in range(3):
                pts=[(p[0]*u+q[0]*(1-u),p[1]*u+q[1]*(1-u)) for p,q in zip(pts,pts[1:]+pts[:1]) for u in [.76,.24]]
            shape('#ff8500',pts)
        x=off+14
        path('#a8d634',(x+449,141),(x+465,24,x+519,-9,x+623,33),(x+600,105,x+530,173,x+449,141))
        path('#92bc27',(x+449,141),(x+503,100,x+554,61,x+623,33),(x+600,105,x+530,173,x+449,141))
    for i,c in enumerate(INK):
        draw.rectangle((pt(i*64,474),pt((i+1)*64,512)),c)
    finish(0,0)

def berry():
    tile('#ff92a8')
    for x in (0,512):
        path('#e52440',(x+130,242),(x+146,150,x+188,150,x+246,151),
             (x+376,24,x+456,126,x+422,313),(x+396,425,x+357,488,x+295,536),
             (x+214,489,x+110,388,x+130,242))
        path('#639d29',(x+155,94),(x+189,67,x+234,80,x+265,126),
             (x+280,61,x+315,41,x+351,39),(x+357,112,x+275,214,x+216,189),
             (x+185,178,x+166,145,x+155,94))
        for u,v in [(209,316),(278,272),(344,225),(265,398),(334,350),(391,300),(330,457),(380,410)]:
            oval('#ffe2ac',x+u,v,10,25,-18)
    finish(1024,0)

def cereal():
    tile('#9c482b')
    for x in (0,512):
        for cx,cy,r in [(357,52,87),(162,182,97),(376,287,113)]:
            cx+=x
            oval('#ffa20a',cx+15,cy+24,r,r*.79,-43)
            oval('#ffca14',cx,cy,r,r*.79,-43)
            oval('#f79905',cx,cy,r*.5,r*.39,-43)
            oval('#9c482b',cx+5,cy+7,r*.452,r*.32,-43)
        oval('#ffe6bd',x+218,332,15,24,38)
        for col,d in [('#fff0d4',0),('#ffe1ac',17)]:
            path(col,(x,423+d),(x+118,490+d,x+147,334+d,x+189,375+d),
                 (x+208,395+d,x+165,408+d,x+193,420+d),
                 (x+222,434+d,x+242,354+d,x+300,399+d),
                 (x+426,481+d,x+377,312+d,x+512,423+d),
                 (x+512,470,x+512,502,x+512,514),(x+480,514,x+10,514,x,514))
    finish(0,512)

def crisps():
    tile('#ea2835')
    for x in (0,512):
        for delta in (0,454):
            shape('#fd414b',[(x,delta),(x+512,delta),(x+512,delta+58),(x,delta+58)])
            for i in range(0,512,32):
                shape('#df2230',[(x+i,delta),(x+i+13,delta),(x+i+10,delta+58),(x+i-3,delta+58)])
        def chip(u,v,s):
            for col,dx,dy in [('#ffaa04',25,17),('#ffcd13',0,0)]:
                a,b=x+u+dx*s,v+dy*s
                path(col,(a,b),(a+101*s,b-12*s,a+105*s,b-142*s,a+194*s,b-146*s),
                     (a+257*s,b-149*s,a+252*s,b+34*s,a+138*s,b+84*s),
                     (a+27*s,b+140*s,a-49*s,b+27*s,a,b))
            for px,py in [(28,24),(52,50),(87,12),(116,46),(132,-22),(164,-74),(181,-24)]:
                oval('#ffc323',x+u+px*s,v+py*s,s*6,s*7)
        chip(204,341,.60)
        chip(109,237,.84)
    finish(1024,512)

if __name__=='__main__':
    citrus()
    berry()
    cereal()
    crisps()
    atlas.resize((2048,1024),Image.Resampling.LANCZOS).save(Path(__file__).with_name('market_ink.png'))
