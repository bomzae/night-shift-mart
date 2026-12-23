"""Distance-sampled KING RAT part rig. Linear metres, Z up, -Y forward.
The independent Hit and Impact controls are additive beneath the pose controls.
"""
from math import cos,sin,tau,pi,atan2,hypot
from mathutils import Vector
import bpy

K=.0022
FRAMES={"Idle":96,"Walk":30,"Telegraph":20,"Charge":18,"Recovery":17,"Defeat":45}
def ease(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)

def sample(r,clip,t):
    idle=float(clip=="Idle")
    run=float(clip=="Charge")
    moving=clip in ("Walk","Charge")
    ready=ease(t*3.5) if clip=="Telegraph" else 0
    down=ease(t*2.7) if clip=="Defeat" else 0
    recovery=1-ease(t) if clip=="Recovery" else 0
    low=ready+.58*run+recovery*.50+down
    w=t*tau
    step=sin(w)*moving
    pant=sin(w)*idle
    hips=sin(w*2.25)*ready*(1-ease((t-.88)*9))
    lift=sin(w*2)*moving
    def ctrl(name,pos=None,angles=(0,0,0),size=(1,1,1)):
        p=r[name]
        if pos is not None: p.location=Vector(pos)*K
        p.rotation_euler=angles
        p.scale=size
    ctrl("Mass",(11*step+21*hips,87*(1-idle)+32*ready,323-77*idle-31*low+8*lift-21*down),
        (.83*(1-idle)+.40*low,.04*step+.055*hips,.047*hips))
    ctrl("Belly",size=(1+.011*pant+.03*down,1+.018*pant-.093*down,1+.01*pant))
    ctrl("Throat",(3*step,-103+71*idle,200+152*idle-77*low),angles=(.08*low,0,0))
    ctrl("Head",(6*step,-256+173*idle-31*low-28*run,287+198*idle-120*low+4*pant+8*lift+4*down),
         (-.09-.055*low+.115*down+.02*lift,.074-.036*ready+.018*step-.03*down,.038*pant))
    ctrl("Basket",angles=(-.045+.035*low-.129*run+.018*sin(w*2-.4)*moving,.107+.02*step+.045*down,-.02))
    ctrl("Handle",angles=(.02*pant+.024*lift,0,0))
    ctrl("Nose",(0,-207,6+3*idle*max(0,cos(w))**6*sin(8*w)))
    ctrl("Jaw",(0,0,2*pant))
    ctrl("Tail",angles=(.035*step,.018*pant,.058*sin(w)*idle+.064*step+.065*hips))
    for s,side in [(-1,"L"),(1,"R")]:
        ctrl("Cheek"+side,(s*128,-143,-57+1.8*lift+1.2*pant))
        ctrl("Ear"+side,angles=(.045*step+.11*run+.09*down+.06*idle*sin(5*w)*max(0,s*sin(w))**8,
            s*(.05+.03*lift+.035*pant+.14*down),s*.30))
        ctrl("Eye"+side,angles=(0,0,s*.38),size=(1,1,1-down*.94))
        ctrl("Pupil"+side,(-s*(1+2*ready),-17,ready*3))
        ctrl("Brow"+side,(s*77,-158,96-5*ready),angles=(0,-s*(.40+.055*ready),s*.36))
        for fore,key in [(True,"Fore"),(False,"Hind")]:
            ph=(t+.5*(s>0)+(.73 if not fore else 0))%1
            if run: ph=(t+.17*(s>0)+(.5 if not fore else 0))%1
            duty=.44-.13*run
            swing=max(0,(ph-duty)/(1-duty))
            sweep=(ph-duty*.5-ease(swing))*(.86+.66*run)/K*moving
            high=(sin(pi*swing)**2)*(48+28*run)*moving
            if fore:
                x=145-79*idle+16*low
                y=-341+70*idle-102*low+sweep
                z=high+282*idle+4*pant
                mount=(s*(146+26*idle),-138-52*idle-75*low,174+134*idle-62*low)
                sc=.89-.15*idle
            else:
                x=173+28*idle+13*hips*s
                y=195-360*idle+12*low+sweep
                z=high
                mount=(s*(161+2*idle)+18*hips,154-236*idle,172-52*idle-20*low)
                sc=1.02+.16*idle
            ctrl(key+"Paw"+side,(s*x,y,z),(.33*idle*fore,-.24*s*idle*fore,.13*s-.57*s*idle*fore),(sc,sc,sc))
            toe=Vector((s*x,y+10,z+50-22*idle*fore))
            axis=Vector(mount)-toe
            ctrl(key+"Leg"+side,toe,(-atan2(axis.y,axis.z),atan2(axis.x,hypot(axis.y,axis.z)),0))
            ctrl(key+"Length"+side,size=
                 (1.02 if fore else 1.25,1.04 if fore else 1.27,axis.length/105))

def bake(r):
    scene=bpy.context.scene
    for name,last in FRAMES.items():
        for frame in range(last+1):
            sample(r,name,frame/last)
            for obj in r.values():
                if obj.parent is None: continue
                for prop in ("location","scale","rotation_euler"):
                    obj.keyframe_insert(data_path=prop,frame=frame)
        for key,obj in r.items():
            if obj.parent is None: continue
            anim=obj.animation_data
            act,slot=anim.action,anim.action_slot
            act.name=name+" | "+key
            track=anim.nla_tracks.new()
            track.name=name
            strip=track.strips.new(name,0,act)
            strip.action_slot=slot
            strip.extrapolation="NOTHING"
            track.mute=True
            anim.action=None
    scene.frame_start=0
    scene.frame_end=96
