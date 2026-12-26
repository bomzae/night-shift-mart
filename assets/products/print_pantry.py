"""Print six independent packages on one atlas. Desktop Python + Pillow."""
from math import sin, cos, radians, pi
from pathlib import Path
import sys
sys.dont_write_bytecode = True
from print_atlas import S, Image, ImageDraw, tile, path, oval, shape, finish, atlas, pt

# Two rows of 672 x 464 labels. Tops, closures, folds and edges use the swatches.
INK = [
    '#253690','#344dcc','#79ceff','#ffcc39','#ffe682','#192663', # glass
    '#ffad10','#ffce42','#228749','#7bc435','#f5861b','#fff0c9', # juice
    '#d0762b','#ee9c42','#ffc05c','#ffe9b2','#148785','#0c585f', # loaf
    '#d72019','#f34317','#ffac0a','#ffe463', # noodles
    '#e6901e','#ffc12f','#ffe15f','#175542','#0e3731', # oil
    '#263476','#fff0cc','#f47c46','#d4b78c','#60c1bb' # rice
]

def panel(base):
    tile(base,672,464)

def leaf(x,y,rx,ry,deg,light,dark):
    a=radians(deg)
    def pos(u,v):
        return x+rx*u*cos(a)-ry*v*sin(a),y+rx*u*sin(a)+ry*v*cos(a)
    path(light,pos(-1,0),(*pos(-.4,-1.3),*pos(.5,-1.3),*pos(1,0)),
          (*pos(.4,1.28),*pos(-.5,1.28),*pos(-1,0)))
    path(dark,pos(-1,0),(*pos(-.36,.12),*pos(.44,.2),*pos(1,0)),
          (*pos(.4,1.28),*pos(-.5,1.28),*pos(-1,0)))

def cherry_soda():
    panel(INK[1])
    for x,y,r in [(70,90,21),(106,184,11),(165,124,29),(500,93,16),(570,36,9),
                  (574,173,33),(530,370,16),(598,332,8),(85,382,30),(264,430,12)]:
        oval('#9ae4ff',x,y,r,r)
        if r>18: oval(INK[1],x,y+2,r*.68,r*.68)
    # Tangled stems, two differently lit cherries and crisp reflections.
    path('#a7d82c',(196,269),(237,224,306,136,366,9),(388,4,390,29,396,59),
         (412,122,449,206,449,300),(424,305,429,182,370,68),
         (344,113,275,237,210,286))
    leaf(290,82,98,43,-20,'#c7ec39','#91d12e')
    for x,y,r in [(218,306,119),(424,337,131)]:
        oval('#be1049',x,y,r,r*.94)
        oval('#ff3754',x-10,y-9,r*.93,r*.81)
        oval('#ffcfb2',x-56,y-49,31,12,-37)
    finish(0,0)

def peach():
    panel(INK[7])
    path('#ff9720',(0,331),(12,331,24,331,36,331),(235,331,415,117,636,331),(648,331,660,331,672,331),(672,384,672,440,672,464),
         (602,464,100,464,0,464))
    leaf(402,79,103,36,-31,'#6fc526','#258340')
    leaf(264,82,70,25,24,'#418f2e','#166a44')
    path('#ff7060',(316,106),(164,16,46,202,174,342),(241,404,355,403,420,306),
         (533,140,431,42,316,106))
    path('#f14844',(314,107),(408,71,533,135,420,306),(406,343,336,402,259,380),
         (351,291,402,148,314,107))
    oval('#ffdeb0',204,161,34,14,-43)
    oval('#fd4151',428,312,132,157,32)
    oval('#fff0ae',438,308,121,145,32)
    oval('#ffb332',432,310,72,100,33)
    oval('#c65823',421,311,47,72,33)
    oval('#964124',430,321,35,58,33)
    finish(672,0)

def bakery():
    panel(INK[16])
    # A cut loaf and a buttered slice, flanked by wheat stalks on the wide face.
    for dx,sign in [(189,1),(502,-1)]:
        shape('#efac29',[(dx-6,461),(dx-23*sign,114),(dx+5,461)])
        for i in range(4):
            x,y=dx-i*6*sign,333-61*i
            for side in (-1,1):
                oval('#ffe699' if side*sign>0 else '#fbb225',x+side*14,y+17*side,11,39,side*27)
        oval('#ffda63',dx-22*sign,86,12,38,4*sign)
    def toast(cx,cy,scale,tilt,color):
        def p(x,y): return (cx+.387*scale*(x-tilt*y),cy+scale*(tilt*x+y))
        path(color,p(-154,-27),(*p(-254,-110),*p(-170,-226),*p(-43,-193)),
             (*p(28,-239),*p(130,-225),*p(166,-161)),
             (*p(235,-139),*p(231,-45),*p(169,-8)),
             (*p(165,57),*p(175,143),*p(158,171)),
             (*p(104,187),*p(-75,195),*p(-149,178)),
             (*p(-169,157),*p(-158,60),*p(-154,-27)))
    for x,y,tilt in [(294,221,-.27),(373,262,.20)]:
        toast(x,y,.875,tilt,'#ae4821')
        toast(x,y-9,.855,tilt,'#ef8a30')
        toast(x,y-12,.748,tilt,'#fff2c7')
        toast(x,y-15,.63,tilt,'#ffda88')
    for y,col in [(18,'#e68322'),(0,'#ffb20b')]:
        shape(col,[(344,191+y),(387,156+y),(398,257+y),(355,293+y)])
    shape('#fff6b0',[(344,191),(387,156),(392,202),(349,238)])
    finish(1344,0)

def ramen():
    panel('#d92025')
    # Continuous vermilion side wrap. A separate foiled top shows an egg.
    for j in range(3):
        def point(i,dy):
            a=2*pi*(i-16)/640
            return (i,320+39*j+24*sin(3*a+.2)+13*cos(5*a+.3)+dy)
        for col,dy in [('#fa8815',6),('#ffe23c',0)]:
            shape(col,[point(i,dy-12) for i in range(673)]+
                  [point(i,dy+12) for i in range(672,-1,-1)])
    for x,y,theta in [(228,314,24),(447,381,26),(407,419,-28),(590,302,60)]:
        oval('#248244',x,y,24,12,theta)
        oval('#aada35',x,y,14,6,theta)
    # Distinct wide upper panel. Keep 12 px between UV islands.
    shape('#fb3b22',[(0,0),(672,0),(672,256),(0,256)])
    for i in range(3):
        y=41+i*60
        path('#ffcf14',(0,y),(110,y+81,110,y-61,240,y),(300,y+26,355,y+29,401,y),
             (520,y-68,533,y+50,672,y),(672,y+19,672,y+28,672,y+38),
             (545,y+77,525,y-36,412,y+35),(343,y+73,279,y+63,226,y+38),
             (109,y-33,130,y+117,0,y+40))
    oval('#ff9d16',414,139,155,102,-8)
    oval('#fff5cd',422,124,159,99,-7)
    oval('#ff9315',442,122,76,54)
    oval('#ffc014',445,116,72,50)
    oval('#fff18a',475,92,26,8,19)
    for x,y,theta in [(229,92,39),(182,147,-27),(549,216,27)]:
        oval('#157a46',x,y,39,15,theta)
        oval('#bfe632',x,y,24,8,theta)
    # Edge crimp texture uses the unused margin left of the lid.
    for i in range(10):
        shape('#f98222' if i%2 else '#b91b25',[(0,i*24),(57,i*24),(57,i*24+24),(0,i*24+24)])
    finish(0,464)

def sunflower():
    panel('#ffefbc')
    path('#75b82c',(0,259),(12,259,24,259,36,259),(210,112,444,409,636,259),(648,259,660,259,672,259),(672,370,672,441,672,464),
         (521,464,210,464,0,464))
    leaf(497,309,120,58,-36,'#a5cd2c','#458d32')
    leaf(163,364,123,46,31,'#39994f','#237846')
    for i in range(12):
        a=i*pi/6
        x,y=308+111*cos(a),198+159*sin(a)
        oval('#f6a214',x+4,y+8,84,37,i*30)
        oval('#ffcd14',x,y,83,33,i*30)
    oval('#913e20',308,198,86,120)
    oval('#632d28',303,191,76,104)
    for x,y in [(252,140),(263,215),(306,173),(337,118),(338,235)]:
        oval('#b35d2f',x,y,12,13)
    finish(672,464)

def rice():
    panel('#fff0cc')
    oval('#ff8a42',448,123,64,108)
    path('#51b6b8',(0,282),(12,282,24,282,36,282),(67,282,113,97,274,206),(404,277,510,282,636,282),(648,282,660,282,672,282),
         (672,361,672,435,672,464),(512,464,135,464,0,464))
    path('#15748c',(0,344),(12,344,24,344,36,344),(192,344,229,345,407,265),(570,194,607,344,636,344),(648,344,660,344,672,344),
         (672,379,672,452,672,464),(511,464,98,464,0,464))
    shape(INK[27],[(0,402),(672,402),(672,464),(0,464)])
    def u(x): return 308+(x-308)*.66
    for x,y,angle in [(232,149,-46),(302,118,19),(372,127,58),(414,170,36),(193,203,-10)]:
        oval('#dbb788',u(x),y+6,34,71,angle)
        oval('#fffdf3',u(x),y,34,71,angle)
    oval('#fffdf3',305,211,101,74)
    for x,y in [(255,159),(296,101),(361,155),(320,204)]:
        oval('#f3d391',u(x),y,6,18,36)
    shape('#ea5432',[(256,359),(367,359),(379,407),(242,407)])
    path(INK[27],(195,221),(208,443,404,460,425,221))
    shape('#ff7447',[(195,212),(425,212),(421,246),(199,246)])
    path('#ffc13e',(422,407),(430,282,499,138,547,79),(494,183,457,283,433,407))
    for i in range(4):
        x,y=496-18*i,131+59*i
        for sign in [-1,1]:
            leaf(x+sign*30,y+12*sign,17,38,sign*35,'#ffc547','#eb8925')
    finish(1344,464)

if __name__=='__main__':
    cherry_soda()
    peach()
    bakery()
    ramen()
    sunflower()
    rice()
    draw=ImageDraw.Draw(atlas)
    for i,col in enumerate(INK):
        draw.rectangle((pt(i*64,928),pt((i+1)*64,1024)),col)
    result=atlas.resize((2048,1024),Image.Resampling.LANCZOS)
    for i in range(6):
        u,v=i%3*672,i//3*464
        for y in range(274 if i==3 else 12,451):
            a=result.getpixel((u+16,v+y))
            b=result.getpixel((u+656,v+y))
            assert max(abs(p-q) for p,q in zip(a,b))<32, (i,y,a,b)
    result.save(Path(__file__).with_name('pantry_ink.png'))
