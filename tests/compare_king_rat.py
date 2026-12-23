"""Compare the approved single-view drawing against the unwarped Blender plates."""
from pathlib import Path
import json
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

root=Path(__file__).resolve().parents[1]/"artifacts/prompt14_13"
out=root/"comparison"
src=Image.open(out/"approved.png").convert("RGB")
# Manually traced subject, excluding the floor shadow and the stray generated whiskers.
contours={
"idle":[(82,784),(87,752),(127,719),(98,658),(104,593),(139,502),(181,450),(155,426),(140,390),(144,338),(174,302),(210,282),(230,283),(247,254),(201,244),(174,207),(174,156),(208,113),(261,102),(301,127),(335,80),(347,55),(384,47),(543,74),(582,85),(592,97),(596,166),(634,149),(684,170),(707,225),(686,276),(636,304),(642,345),(599,335),(655,420),(701,519),(718,583),(786,609),(833,653),(848,710),(812,775),(750,801),(668,825),(553,845),(553,833),(738,775),(772,725),(771,694),(709,671),(678,742),(640,777),(607,784),(602,800),(521,807),(463,796),(283,791),(228,781),(167,797),(114,795)],
"telegraph":[(910,781),(914,759),(964,728),(921,706),(897,670),(898,609),(920,574),(959,554),(979,554),(999,522),(952,510),(922,471),(922,420),(956,377),(1007,368),(1048,400),(1075,354),(1086,326),(1123,313),(1183,322),(1240,282),(1311,266),(1373,264),(1441,284),(1484,311),(1529,356),(1567,418),(1592,493),(1653,519),(1710,570),(1740,658),(1736,707),(1700,756),(1648,790),(1570,817),(1418,844),(1418,833),(1550,784),(1631,742),(1670,692),(1675,654),(1653,615),(1603,589),(1587,685),(1603,716),(1603,747),(1532,754),(1477,748),(1383,781),(1280,803),(1247,816),(1169,807),(1165,787),(1024,785),(983,794)]
}
# Coordinates measured at the crown and sole, excluding the tip in perspective.
floor={"idle":805,"telegraph":813}
bg=(32,45,66)
font=ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf",23)
def card(parts,labels):
    w,h=parts[0].size
    im=Image.new("RGB",(2*w+12,h+64),bg)
    for i,part in enumerate(parts):
        x=i*(w+12)
        im.paste(part,(x,60))
        ImageDraw.Draw(im).text((x+23,18),labels[i],font=font,fill="#ffe7c6")
    return im
def fit(im,mask,foot):
    x,y,w,h=cv2.boundingRect(mask)
    scale=676/(foot-y)
    # Register the midpoint of the ear-to-ear or head-to-back span. Single isotropic scale.
    extent=np.nonzero(mask[y:y+int(.49*(foot-y))])[1]
    mid=(int(extent.min())+int(extent.max()))*.5
    shift=(430 if mode=="idle" else 540)-mid*scale
    size=(1000 if mode=="idle" else 1230,770)
    mat=np.array([[scale,0,shift],[0,scale,28-y*scale]])
    return cv2.warpAffine(np.array(im)[:,:,:3],mat,size,borderValue=bg),cv2.warpAffine(mask,mat,size)>127
results={}
for mode,line in contours.items():
    base=np.zeros((src.height,src.width),np.uint8)
    cv2.fillPoly(base,[np.array(line,np.int32)],255)
    orig,a=fit(src,base,floor[mode])
    orig[~a]=bg
    render=Image.open(root/"blender"/(mode+"_ref.png")).convert("RGBA")
    alpha=np.array(render)[:,:,3]
    alpha=np.uint8(alpha>127)*255
    # Toe baseline under the head; the tail can extend lower in the frame.
    limit=int(.52*render.width) if mode=="telegraph" else int(.55*render.width)
    foot=int(np.max(np.nonzero(alpha[:,:limit])[0]))
    rgb,b=fit(render,alpha,foot)
    rgb[~b]=bg
    overlay=np.full_like(orig,bg)
    overlay[a]=(49,194,207)
    overlay[b]=(255,123,63)
    overlay[a & b]=(230,222,208)
    def dims(m):
        x,y,w,h=cv2.boundingRect(m.astype(np.uint8))
        return dict(width_per_height=round(w/676,3),width=w,full_height=h)
    # Widest connected span in a narrow band at each height; avoid counting
    # the detached tail in a horizontal scan. Fractions start at the crown.
    def spans(mask):
        values={}
        for f in [.17,.29,.43,.58,.69,.80,.90]:
            y=28+round(f*676)
            edges=np.flatnonzero(np.diff(np.r_[False,mask[y],False])).reshape((-1,2))
            values[str(f)]=round(float(max(r-l for l,r in edges)/676),3)
        return values
    results[mode]=dict(reference_span=spans(a),model_span=spans(b),iou=round(float((a & b).sum()/(a | b).sum()),4),reference=dims(a),model=dims(b))
    one,two=Image.fromarray(orig),Image.fromarray(rgb)
    card([one,two],["DIRECTION B    /    "+mode.upper(),"BLENDER    /    "+mode.upper()]).save(out/(mode+"_comparison.png"))
    card([two,Image.fromarray(overlay)],["MODEL    /    "+mode.upper(),"CYAN   Concept       ORANGE   Model       IVORY   Both"]).save(out/(mode+"_overlay.png"))
    if mode=="idle":
        crops=[im.crop((154,157,651,444)) for im in (one,two)]
        card(crops,["APPROVED EXPRESSION","SCULPTED MUZZLE"]).save(out/"face_comparison.png")
(out/"silhouette.json").write_text(json.dumps(results,indent=2))
print(results)
