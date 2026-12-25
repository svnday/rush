"""Everyone on two wheels, seen from straight above and facing right. Geometry follows the approved mockup (top.py)."""
from common import *
N=128; OX=42; CY=64                       # canvas size, x of the saddle line, y of the bike's centre line
HITCH=-28                                 # trailer hitch in bike pixels from the anchor (64,64) at angle 0
X=lambda x:x+OX
RIDERS=[dict(jacket=(250,206,60),helmet=(248,248,244),skin=(198,140,100),frame=(64,206,230)),
        dict(jacket=(72,132,220),helmet=(250,196,60),skin=(134,88,62),frame=(170,220,80)),
        dict(jacket=(172,92,196),helmet=(130,226,190),skin=(240,196,158),frame=(250,150,50)),
        dict(jacket=(104,204,160),helmet=(78,74,104),skin=(224,172,130),frame=(244,130,180))]
RIVALS=dict(rival=dict(jacket=(70,150,120),bagc=(60,180,90),skin=(134,88,62),frame=(230,120,60),helmet=(90,94,120)),
            rivalb=dict(jacket=(232,232,226),bagc=(146,86,196),skin=(224,172,130),frame=(70,200,190),helmet=(250,206,60)),
            rivalc=dict(jacket=(74,90,140),bagc=(244,190,50),skin=(198,140,100),frame=(236,236,240),helmet=(120,206,240)))

def bags(p,bag,bagc,rival):
  c=CY
  if bag=="cube":
    lid(p,X(5),c-12,X(30),c+12,bagc); p.rc(X(5),c-1,X(6.6),c+1,(255,240,150))
    if rival: p.rc(X(13),c-5,X(23),c+5,WHITE); p.rc(X(17),c-5,X(19),c+5,bagc)
    else: logo(p,X(8),c-4)
  elif bag=="big":
    lid(p,X(-7),c-17,X(30),c+17,bagc,3); p.rc(X(-7),c-1.4,X(-5),c+1.4,(255,240,150))
    for s in(-1,1): p.rc(X(-5),c+s*11-.7,X(30),c+s*11+.7,mul(bagc,.7))
    logo(p,X(-3),c-6,30,12)
  elif bag=="hot":
    silver=(208,214,226); orange=(250,150,50)
    lid(p,X(3),c-14,X(30),c+14,silver,2)
    for x in(9.5,23.5): p.rc(X(x)-.5,c-14,X(x)+.5,c+14,(164,172,190))
    for s in(-1,1): p.rc(X(3),c+s*11.4-1.7,X(30),c+s*11.4+1.7,orange)
    p.rc(X(5),c-6.4,X(29),c+6.4,bagc); logo(p,X(7),c-4)
  elif bag=="rack":
    for s in(-1,1): p.rc(X(-12),c+s*10-1,X(20),c+s*10+1,GREY)
    p.rc(X(-12),c-15.5,X(-10),c+15.5,GREY)
    p.el(X(24),c+1,7.6,8.6,bagc); p.el(X(24),c-1,6,6,mul(bagc,1.25)); p.ln([(X(28),c-7),(X(37),c+8)],2,mul(bagc,.65))
    p.rc(X(-9),c-14,X(15),c+14,CARD); p.rc(X(-9),c-1.6,X(15),c+1.6,(244,228,176)); p.rc(X(-9),c-14,X(15),c-12,(236,194,136)); p.rc(X(-9),c+12.6,X(15),c+14,mul(CARD,.75))
    p.rc(X(-5),c+3.4,X(7),c+11.6,(222,120,150)); p.rc(X(0),c+3.4,X(2),c+11.6,(250,240,240))
    p.rc(X(3),c-10.6,X(13),c-3.4,RED); p.rc(X(6),c-7.8,X(10),c-6.2,WHITE)
  elif bag=="ebike":
    lid(p,X(1),c-14,X(29),c+14,bagc,2.4); p.rc(X(7),c-14,X(9),c+14,(214,222,236)); p.rc(X(21),c-14,X(23),c+14,(214,222,236)); p.rc(X(11),c-4,X(19),c+4,WHITE); p.rc(X(13),c-2,X(17),c+2,mul(bagc,.8))

def courier(bike="road",bag="cube",k=1,rot=0,jacket=0,helmet=0,skin=0,frame=0,bagc=RED,rival=False):
  """k=1/-1 swaps the leg that is down (the two pedal steps)."""
  p=P(N,N); c=CY; trail=bike=="trail"; e=bike=="ebike"
  tire=(50,44,62); rim=(214,216,226); tw=6.4 if trail else 6 if e else 3.4; accent=bagc if rival else (214,64,52); shoe=bagc if rival else (236,84,70)
  p.ln([(X(-5),c),(X(14),c)],tw,tire); p.ln([(X(49),c),(X(66),c)],tw,tire)
  p.ln([(X(-3),c),(X(14),c)],1.2,rim); p.ln([(X(49),c),(X(64),c)],1.2,rim)
  if trail:
    for x in list(range(-6,14,4))+list(range(50,68,4)):
      for s in(-1,1): p.rc(X(x),c+s*3.6-.8,X(x)+2,c+s*3.6+.8,tire)
  p.ln([(X(12),c),(X(48),c)],5 if e else 2.8,frame)
  # pedals and legs: one knee forward, the other down
  p.ln([(X(26),c-7*k),(X(39),c-13*k),(X(35),c-9.5*k)],5.8,(64,78,134)); p.ln([(X(36),c-14*k),(X(43),c-14*k)],4,shoe); p.el(X(42.8),c-14*k,2,1.8,(248,248,244))
  p.ln([(X(24),c+7*k),(X(33),c+12*k)],6.4,(50,60,108)); p.ln([(X(25),c+14.4*k),(X(32),c+14.4*k)],4,mul(shoe,.87)); p.el(X(32),c+14.4*k,2,1.8,(248,248,244))
  # bars
  if trail or e:
    p.ln([(X(47),c-14),(X(49),c),(X(47),c+14)],2.4,(60,56,72))
    for s in(-1,1): p.el(X(50),c+s*3.4,1.8,1.6,(240,150,50) if trail else (90,94,112))
  else:
    p.ln([(X(48),c-10),(X(48),c+10)],2.2,(240,240,244))
    for s in(-1,1): p.ln([(X(48),c+s*10),(X(53),c+s*11),(X(54),c+s*9.4)],2.2,(240,240,244))
  p.el(X(51),c,2,2,(255,240,150))
  # arms; the e-bike rider's hands are inside winter bar mitts
  for s in(-1,1):
    w=14 if trail or e else 11; p.ln([(X(35),c+s*9.5),(X(41),c+s*(w+1.4))],5,mul(jacket,.86)); p.ln([(X(41),c+s*(w+1.4)),(X(47.6),c+s*(w-.6))],3.8,mul(jacket,.86) if e else skin)
    if e: p.ln([(X(46),c+s*(w-.8)),(X(50),c+s*(w-1.6))],6.4,(64,58,80)); p.ln([(X(47),c+s*(w-1.8)),(X(50),c+s*(w-2.4))],2,(100,94,120))
    else: p.el(X(48.6),c+s*(w-.8),2.5,2.3,(52,46,64))
  p.el(X(27),c,11,8.6,jacket); p.el(X(35),c,5.6,11.4,jacket)
  for s in(-1,1): p.ln([(X(22),c+s*5.4),(X(38),c+s*5.8)],2,accent)
  bags(p,"ebike" if e else bag,bagc,rival)
  p.el(X(46.6),c,3,3.2,skin); p.el(X(41),c,7.6,6.4,helmet)
  for y in(-3.2,0,3.2): p.ln([(X(36.6),c+y),(X(44.6),c+y*.85)],1.2,(accent if rival else (226,72,56)) if y==0 else mul(helmet,.62) if sum(helmet)>330 else mul(helmet,1.5))
  return shad(p.out(rot),4,5),64,64

def ebike(k=1,rot=0): return courier("ebike",k=k,rot=rot,jacket=(74,80,112),helmet=(232,232,228),skin=(198,140,100),frame=(120,124,146),bagc=(52,136,226),rival=True)

def trailer(rot=0):
  """Two-wheeled cargo trailer. Anchor = hitch in the canvas centre; the box runs 14 to 44 px behind it."""
  p=P(108,108); c=54; b=c-44; f=c-14; tire=(50,44,62)
  p.ln([(c,c),(f,c)],1.8,GREY); p.el(c-.6,c,1.8,1.8,(214,216,226))
  for s in(-1,1): p.rc(b+8,c+s*17-3,b+22,c+s*17+3,tire); p.rc(b+10,c+s*17-.7,b+20,c+s*17+.7,(98,92,114))
  p.rc(b,c-15,f,c+15,(120,124,140)); p.rc(b+1.4,c-13.6,f-1.4,c+13.6,(206,154,98)); p.rc(b+1.4,c-13.6,f-1.4,c-12,(236,194,136)); p.rc(b+1.4,c-1.5,f-1.4,c+1.5,(244,228,176))
  p.rc(b+3,c-11,b+14,c-3.6,(230,184,126)); p.rc(b+16,c+3.6,b+26,c+11.4,(222,120,150)); p.rc(b+20,c+3.6,b+22,c+11.4,(250,240,240))
  p.rc(b+16,c-10.6,b+26,c-3.6,RED); p.rc(b+19,c-7.9,b+23,c-6.3,WHITE); p.rc(b+4,c+4.6,b+13,c+11,(120,176,206)); p.rc(b+8,c+4.6,b+9.4,c+11,(230,240,244))
  return shad(p.out(rot),4,5),54,54
