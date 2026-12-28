"""Utility panels and matte moulding colors, at the same resolution as Market Ink."""
from pathlib import Path
import sys
sys.dont_write_bytecode = True
import print_atlas as ink

COLORS = [
    '#263451','#374d70','#536989','#131d36','#152543','#ff7828','#ffae49','#243654',
    '#ffdfaa','#fff1ce','#dcac80','#513d46','#84efd1','#34bcac','#25717e','#292941',
    '#e33d38','#ff5848','#ff7961','#ac2933','#ffedc6','#f2c284','#1c3044','#364c61',
    '#608097','#26465c','#fb9347','#c0eee2','#fed572','#0e1c32','#526c7d','#674850',
]

def rect(color,x,y,w,h,r=0):
    ink.draw.rounded_rectangle([ink.pt(x,y),ink.pt(x+w,y+h)],r*ink.S,fill=color)

def louvers(x,y,n,w,h,gap,mid,shade):
    for i in range(n):
        rect(mid,x,y,w,h+4,5)
        rect(shade,x,y,w,h,5)
        x+=w+gap

def make():
    # Dark static glass. A broad change in hue follows the upper left bevel.
    ink.tile('#172640')
    ink.shape('#1e3351',[(0,0),(1024,0),(1024,84),(669,512),(0,512)])
    ink.shape('#294463',[(0,0),(388,0),(0,422)])
    ink.finish(0,0)

    ink.tile('#332e45')
    rect('#252438',80,65,864,382,67)
    rect('#40364a',104,90,816,334,46)
    for row in range(7):
        for col in range(16):
            ink.oval('#2a253a',151+col*48,125+row*44,10,12)
    ink.shape('#50465a',[(0,0),(295,0),(0,380)])
    ink.finish(1024,0)

    ink.tile(COLORS[0],1024,416)
    louvers(131,56,18,23,79,20,COLORS[2],COLORS[3])
    rect(COLORS[1],125,232,363,120,16)
    rect(COLORS[3],125,228,363,120,16)
    for x,c in [(190,5),(280,9),(370,24)]:
        ink.oval(COLORS[c],x,288,27,35)
        ink.oval(COLORS[29],x,288,14,19)
    rect(COLORS[3],752,256,140,56,9)
    ink.finish(0,512)

    ink.tile(COLORS[8],1024,416)
    louvers(100,82,9,24,114,21,COLORS[9],COLORS[31])
    louvers(100,212,9,24,114,21,COLORS[9],COLORS[31])
    rect(COLORS[10],712,246,206,82,10)
    rect(COLORS[11],740,263,150,46,11)
    ink.finish(1024,512)

    ink.tile('#182640',2048,96)
    for i,color in enumerate(COLORS):
        rect(color,64*i,0,64,96)
    ink.finish(0,928)
    ink.atlas.resize((2048,1024),ink.Image.Resampling.LANCZOS).save(Path(__file__).with_name('appliances_ink.png'))

if __name__ == '__main__':
    make()
