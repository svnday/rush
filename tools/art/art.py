import random, math
from PIL import Image, ImageDraw, ImageFont
S=8; INK=(26,20,36)
font=ImageFont.load_default_imagefont()
def mul(c,f): return tuple(max(0,min(255,int(v*f))) for v in c)
class P:
  def __init__(s,w,h): s.w,s.h=w,h; s.im=Image.new("RGBA",(w*S,h*S),(0,0,0,0)); s.d=ImageDraw.Draw(s.im); s.cols=set()
  def c(s,c): s.cols.add(tuple(c)); return tuple(c)+(255,)
  def ln(s,pts,w,c):
    q=[(x*S,y*S) for x,y in pts]; s.d.line(q,fill=s.c(c),width=int(w*S),joint="curve")
    for x,y in q: r=w*S/2; s.d.ellipse([x-r,y-r,x+r,y+r],fill=s.c(c))
  def el(s,x,y,rx,ry,c): s.d.ellipse([(x-rx)*S,(y-ry)*S,(x+rx)*S,(y+ry)*S],fill=s.c(c))
  def ring(s,x,y,r,w,c): s.d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],outline=s.c(c),width=int(w*S))
  def pg(s,pts,c): s.d.polygon([(x*S,y*S) for x,y in pts],fill=s.c(c))
  def rc(s,a,b,x,y,c): s.d.rectangle([a*S,b*S,x*S-1,y*S-1],fill=s.c(c))
  def out(s,rot=0,flip=False,outline=True):
    im=s.im.rotate(rot,Image.BICUBIC,expand=False) if rot else s.im
    a=im.getchannel("A"); bg=Image.new("RGB",im.size,INK); bg.paste(im.convert("RGB"),(0,0),a)
    sm=im.resize((s.w,s.h),Image.BOX); pal=list(s.cols); o=Image.new("RGBA",(s.w,s.h),(0,0,0,0))
    pm=im.convert("RGBa").resize((s.w,s.h),Image.BOX).convert("RGBA"); A=sm.getchannel("A").load(); px=pm.load(); op=o.load()
    for y in range(s.h):
      for x in range(s.w):
        if A[x,y]>105:
          r,g,b,_=px[x,y]; op[x,y]=min(pal,key=lambda c:(c[0]-r)**2+(c[1]-g)**2+(c[2]-b)**2)+(255,)
    if outline:
      o2=o.copy(); q=o2.load()
      for y in range(s.h):
        for x in range(s.w):
          if op[x,y][3]==0 and any(0<=x+i<s.w and 0<=y+j<s.h and op[x+i,y+j][3] for i,j in((1,0),(-1,0),(0,1),(0,-1))): q[x,y]=INK+(255,)
      o=o2
    return o.transpose(Image.FLIP_LEFT_RIGHT) if flip else o
SK=[(240,196,158),(198,140,100),(134,88,62),(224,172,130)]
def courier(bike="road",bag="cube",jacket=(250,206,60),bagc=(232,72,52),skin=(198,140,100),frame=(64,196,220),helmet=(245,245,240)):
  # bike+rider facing right; origin offset ox gives room for rack/trailer
  ox=46; p=P(118,70); gy=54; R=12
  X=lambda x:x+ox
  tire=(58,52,70); rim=(196,200,212)
  tw=3.6 if bike=="trail" else 2
  if bag=="trailer":
    p.ln([(X(14),gy),(X(-6),gy-2)],1.6,(150,150,164))
    p.rc(4,gy-26,42,gy-4,(196,146,92)); p.rc(4,gy-26,42,gy-22,(222,178,120)); p.rc(21,gy-26,25,gy-4,(240,224,170)); p.rc(8,gy-36,30,gy-26,(212,160,104)); p.rc(17,gy-36,20,gy-26,(240,224,170))
    p.rc(2,gy-4,44,gy-1,(120,124,140)); p.ring(22,gy+4,8,2.4,tire); p.el(22,gy+4,2,2,rim)
  for wx in (15,48):
    p.ring(X(wx),gy,R+ (1 if bike=="trail" else 0),tw,tire); p.ring(X(wx),gy,R-tw+.6,1,rim)
    for a in range(0,180,45): 
      c,s=math.cos(math.radians(a+20)),math.sin(math.radians(a+20)); p.ln([(X(wx)-c*(R-2),gy-s*(R-2)),(X(wx)+c*(R-2),gy+s*(R-2))],.5,(130,130,146))
    p.el(X(wx),gy,1.8,1.8,rim)
    if bike=="trail":
      for a in range(0,360,30): p.el(X(wx)+13.2*math.cos(math.radians(a)),gy+13.2*math.sin(math.radians(a)),1.1,1.1,tire)
  # far leg
  p.ln([(X(24),30),(X(34),36),(X(33),46)],4,(44,50,84)); p.ln([(X(32),47),(X(37),47)],3,(180,60,60))
  # frame
  bb=(X(30),gy); st=(X(25),36); hd=(X(42),37)
  for a,b in((bb,st),(st,hd),(bb,hd),(bb,(X(15),gy)),(st,(X(15),gy))): p.ln([a,b],2,frame)
  if bike=="trail": p.ln([hd,(X(46),46)],3.4,(240,150,50)); p.ln([(X(46),46),(X(48),gy)],2,rim)
  else: p.ln([hd,(X(48),gy)],2,frame)
  p.ln([(X(25),36),(X(24),32)],1.6,rim); p.ln([(X(20),32),(X(28),32)],2.6,(60,40,50))
  if bike=="trail": p.ln([hd,(X(41),32),(X(46),31)],2,(60,56,72))
  else: p.ln([hd,(X(42),33),(X(48),33),(X(50),37),(X(47),40)],1.8,(236,236,240))
  p.ring(X(30),gy,4.4,1.6,(210,210,220))
  if bag=="rack":
    p.ln([(X(4),36),(X(24),36)],1.8,(150,150,164)); p.ln([(X(8),36),(X(15),gy)],1.4,(150,150,164))
    p.rc(X(0),14,X(20),35,(212,160,104)); p.rc(X(0),14,X(20),18,(232,190,130)); p.rc(X(8),14,X(12),35,(240,224,170)); p.rc(X(3),4,X(17),14,(222,120,150)); p.rc(X(9),4,X(11),14,(250,240,240))
  # near leg
  p.ln([(X(24),30),(X(36),37),(X(29),58)],5,(58,68,116)); p.ln([(X(28),59),(X(34),59)],3.4,(230,80,70)); p.ln([(X(29),54),(X(30),51)],4,(245,245,240))
  # torso
  p.ln([(X(24),28),(X(35),17)],10,jacket); p.ln([(X(26),32),(X(35),23)],2.4,mul(jacket,.78))
  p.ln([(X(28),19),(X(34),27)],2,(236,240,244))
  # bag
  if bag=="cube":
    q=[(X(6),10),(X(22),1),(X(33),18),(X(17),28)]
    p.pg(q,bagc); p.pg([(X(6),10),(X(22),1),(X(24),4.4),(X(8),13.5)],mul(bagc,1.25)); p.pg([(X(17),28),(X(33),18),(X(31),14.6),(X(15),24.6)],mul(bagc,.72))
    p.pg([(X(14),13),(X(21),9),(X(25),15.5),(X(18),19.5)],(250,244,230)); p.ln([(X(17.5),11),(X(21.5),17.5)],1.5,bagc)
  elif bag in("sling","rack","trailer"):
    p.el(X(23),22,7,6,bagc); p.pg([(X(17),17),(X(28),13),(X(30),20),(X(18),23)],mul(bagc,1.25)); p.ln([(X(28),14),(X(35),24)],1.8,mul(bagc,.7))
  # arm
  p.ln([(X(36),18),(X(41),27)],4.4,mul(jacket,.88)); p.ln([(X(41),27),(X(47),32)],3.6,skin); p.el(X(47.5),32.4,2.3,2.2,(60,56,72))
  # head
  p.ln([(X(36),15),(X(38),12)],4,skin); p.el(X(40),9.5,5.6,6,skin); p.el(X(45.4),10.6,1.4,1.3,skin); p.ln([(X(42.6),9.4),(X(44.6),9.4)],1.7,INK)
  p.d.pieslice([X(32.6)*S,1.2*S,X(47)*S,14.5*S],180,360,fill=p.c(helmet)); p.ln([(X(34),7.6),(X(46.6),7.6)],1.8,mul(helmet,.75)); p.ln([(X(37),3.6),(X(43.5),3.6)],1.2,(232,72,52)); p.ln([(X(38),9),(X(39.4),14.6)],1,INK)
  return p.out()
def ped(kind,rng,rot=0,flip=False):
  p=P(30,38); sk=rng.choice(SK); top=rng.choice([(206,74,78),(74,134,196),(96,170,110),(150,96,180),(232,232,226),(226,150,60),(70,74,100)]); leg=rng.choice([(56,62,96),(70,64,74),(150,128,98)])
  hair=rng.choice([(46,34,40),(110,66,40),(214,170,90),(70,60,66)]); st=2.4
  p.ln([(13,24),(12-st*.4,33)],3.6,leg); p.ln([(17,24),(18+st*.4,33)],3.6,mul(leg,.82)); p.ln([(11,34),(13,34)],2.4,(46,40,54)); p.ln([(18,34),(20,34)],2.4,(46,40,54))
  p.ln([(15,16),(15,22)],8.6,top)
  if kind=="tourist": p.rc(12.4,17,17.6,20,(46,46,58)); p.el(15,18.5,1.3,1.3,(170,210,230)); p.rc(11,14,12,20,(46,46,58))
  if kind=="shove": p.ln([(11,14),(5,9)],3,top); p.el(4,8,1.7,1.7,sk); p.ln([(19,14),(25,10)],3,top); p.el(26,9,1.7,1.7,sk)
  elif kind=="phone": p.ln([(19,15),(22,19),(19,18)],3,mul(top,.86)); p.rc(17,14,20,19,(120,230,250)); p.ln([(11,15),(9.6,22)],3,mul(top,.86))
  else: p.ln([(10.6,15),(9,22)],3,mul(top,.86)); p.ln([(19.4,15),(21,22)],3,mul(top,.86)); p.el(9,23.4,1.6,1.6,sk); p.el(21,23.4,1.6,1.6,sk)
  if kind=="coffee": p.rc(20,19,23,24,(245,245,240)); p.rc(20,19,23,20.4,(120,80,56))
  if kind=="shop": p.rc(20,22,26,31,(226,100,140)); p.ln([(21,22),(23,19),(25,22)],.9,(245,240,230))
  p.el(15,7.6,5.2,5.4,sk); p.d.pieslice([9.2*S,1.2*S,20.8*S,13*S],175,365,fill=p.c(hair))
  if kind=="tourist": p.rc(8.6,5,21.4,6.6,(240,236,220)); p.rc(11,1.6,19,5.2,(240,236,220)); p.rc(11,4,19,5.2,(206,74,78))
  if kind=="shove": p.el(15,11,1.4,1.7,(90,30,40))
  p.el(13,8.6,.8,.9,INK); p.el(17,8.6,.8,.9,INK)
  return p.out(rot,flip)
def pigeon(fly=False,flip=False):
  p=P(16,13)
  p.el(7,8,4.6,2.8,(140,148,172)); p.el(11,5,2,2,(92,120,130)); p.ln([(13,5.4),(14,5.6)],1,(240,170,60)); p.pg([(3,7),(0.6,9.6),(5,10)],(104,110,134))
  if fly: p.pg([(5,7),(3,1),(9,6)],(196,202,218))
  else: p.ln([(5,8),(8,8)],1.4,(100,106,130)); p.ln([(7,10.6),(7,12)],.8,(230,110,90))
  return p.out(0,flip)
def rat(flip=False):
  p=P(20,11); p.el(9,7,5.4,3,(128,108,104)); p.el(14.4,6.6,2.6,2.2,(142,120,114)); p.el(13.4,4.2,1.4,1.4,(224,150,150)); p.el(17,7,.8,.8,(236,150,150)); p.ln([(4,8),(1.4,6.4)],1,(224,150,150)); return p.out(0,flip)
def car(col,taxi=False,flip=False):
  p=P(84,48); d=mul(col,.72)
  p.pg([(5,20),(12,15),(72,15),(79,20),(80,38),(4,38)],col); p.rc(4,28,80,38,d)
  p.pg([(18,18),(24,8),(56,8),(66,18),(66,27),(18,27)],(60,76,104)); p.pg([(22,17),(26,6),(54,6),(60,17)],mul(col,1.12)); p.rc(40,18,43,27,col); p.pg([(20,19),(24,19),(22,26),(18,26)],(120,150,176)); p.pg([(47,19),(52,19),(50,26),(45,26)],(120,150,176))
  for x in(18,65): p.el(x,38,6.6,6.6,(44,40,54)); p.el(x,38,2.8,2.8,(180,184,196))
  p.rc(77,24,80,29,(255,244,180)); p.rc(4,24,7,30,(214,60,60)); p.rc(3,34,81,36,(170,174,188))
  if taxi:
    for i in range(0,48,8): p.rc(20+i,29,24+i,32,(40,36,46)); p.rc(24+i,32,28+i,35,(40,36,46))
    p.rc(35,2,46,6.4,(255,250,220))
  return p.out(0,flip)
def shadow(im,x,y,rx,ry,a=95):
  o=Image.new("RGBA",im.size,(0,0,0,0)); ImageDraw.Draw(o).ellipse([x-rx,y-ry,x+rx,y+ry],fill=(16,12,28,a)); im.alpha_composite(o)
def text(d,x,y,s,c=(255,250,236),bg=None):
  l,t,r,b=d.textbbox((x,y),s,font=font)
  if bg: d.rectangle([l-3,t-1,r+2,b+1],fill=bg)
  d.text((x,y),s,font=font,fill=c)
