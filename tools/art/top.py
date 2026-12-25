from art import *
import glob
TT=[f for f in glob.glob('/usr/share/fonts/truetype/**/*Bold.ttf',recursive=True) if 'Sans' in f]
def courier_top(bike="road",bag="cube",jacket=(250,206,60),bagc=(232,60,46),skin=(198,140,100),frame=(64,206,230),helmet=(248,248,244),rot=0,logo="RUSH"):
  N=128; p=P(N,N); cy=64; ox=42; X=lambda x:x+ox; Y=lambda y:y+cy   # facing right
  tire=(50,44,62); rim=(214,216,226); tw=6.4 if bike=="trail" else 3.4
  if bag=="trailer":
    p.ln([(X(0),cy),(X(-12),cy)],1.8,(150,150,164))
    for s in(-1,1): p.rc(X(-32),cy+s*15-2.5,X(-18),cy+s*15+2.5,tire)
    p.rc(X(-38),cy-13,X(-11),cy+13,(120,124,140)); p.rc(X(-37),cy-12,X(-12),cy+12,(206,154,98)); p.rc(X(-37),cy-1.6,X(-12),cy+1.6,(244,228,176)); p.rc(X(-35),cy-10,X(-25),cy-3,(230,184,126)); p.rc(X(-23),cy+3,X(-14),cy+10,(222,120,150)); p.rc(X(-19.4),cy+3,X(-17.6),cy+10,(250,240,240))
  # wheels
  p.ln([(X(-5),cy),(X(14),cy)],tw,tire); p.ln([(X(49),cy),(X(66),cy)],tw,tire)
  p.ln([(X(-3),cy),(X(14),cy)],1.2,rim); p.ln([(X(49),cy),(X(64),cy)],1.2,rim)
  if bike=="trail":
    for x in list(range(-6,14,4))+list(range(50,68,4)):
      for s in(-1,1): p.rc(X(x),cy+s*3.6-.8,X(x)+2,cy+s*3.6+.8,tire)
  p.ln([(X(12),cy),(X(48),cy)],2.8,frame)
  # pedals, legs
  p.ln([(X(26),cy-7),(X(39),cy-13)],6.4,(64,78,134)); p.ln([(X(39),cy-13),(X(35),cy-9.5)],5,(64,78,134)); p.ln([(X(36),cy-14),(X(43),cy-14)],4,(236,84,70)); p.ln([(X(42),cy-14),(X(43.6),cy-14)],3.6,(248,248,244))
  p.ln([(X(24),cy+7),(X(33),cy+12)],6.4,(50,60,108)); p.ln([(X(25),cy+14.4),(X(32),cy+14.4)],4,(206,64,56)); p.ln([(X(31.4),cy+14.4),(X(32.6),cy+14.4)],3.6,(248,248,244))
  # bars
  if bike=="trail":
    p.ln([(X(47),cy-14),(X(49),cy),(X(47),cy+14)],2.4,(60,56,72)); p.el(X(50),cy-3.4,1.8,1.6,(240,150,50)); p.el(X(50),cy+3.4,1.8,1.6,(240,150,50))
  else:
    p.ln([(X(48),cy-10),(X(48),cy+10)],2.2,(240,240,244))
    for s in(-1,1): p.ln([(X(48),cy+s*10),(X(53),cy+s*11),(X(54),cy+s*9.4)],2.2,(240,240,244))
  p.el(X(51),cy,2,2,(255,240,150))
  # arms
  for s in(-1,1):
    w=14 if bike=="trail" else 11; p.ln([(X(35),cy+s*9.5),(X(41),cy+s*(w+1.4))],5,mul(jacket,.86)); p.ln([(X(41),cy+s*(w+1.4)),(X(47.6),cy+s*(w-.6))],3.8,skin); p.el(X(48.6),cy+s*(w-.8),2.5,2.3,(52,46,64))
  # torso/shoulders
  p.el(X(27),cy,11,8.6,jacket); p.el(X(35),cy,5.6,11.4,jacket)
  for s in(-1,1): p.ln([(X(22),cy+s*5.4),(X(38),cy+s*5.8)],2,(214,64,52) if bag!="none" else jacket)
  # bag
  if bag=="cube":
    p.pg([(X(5),cy-12),(X(30),cy-12),(X(30),cy+12),(X(5),cy+12)],bagc); p.rc(X(5),cy-12,X(30),cy-9.6,mul(bagc,1.3)); p.rc(X(5),cy+9.6,X(30),cy+12,mul(bagc,.7)); p.rc(X(5),cy-12,X(7),cy+12,mul(bagc,.7))
    p.rc(X(5),cy-1,X(6.6),cy+1,(255,240,150))
    if logo:
      f=ImageFont.truetype(TT[0],int(9*S)); l,t,r,b=p.d.textbbox((0,0),logo,font=f); im=Image.new("L",(r-l,b-t),0); ImageDraw.Draw(im).text((-l,-t),logo,font=f,fill=255); im=im.resize((20*S,8*S)); p.im.paste(Image.new("RGBA",im.size,p.c((252,248,236))),(int(X(8)*S),int((cy-4)*S)),im)
    else: p.rc(X(13),cy-5,X(23),cy+5,(252,248,236)); p.rc(X(17),cy-5,X(19),cy+5,bagc)
  else:
    p.el(X(24),cy+1,7.6,8.6,bagc); p.el(X(24),cy-1,6,6,mul(bagc,1.25)); p.ln([(X(28),cy-7),(X(37),cy+8)],2,mul(bagc,.65))
  if bag=="rack":
    p.rc(X(-7),cy-14,X(15),cy+14,(212,160,104)); p.rc(X(-7),cy-1.6,X(15),cy+1.6,(244,228,176)); p.rc(X(-7),cy-14,X(15),cy-12,(236,194,136)); p.rc(X(-3),cy+3,X(8),cy+12,(222,120,150)); p.rc(X(1.6),cy+3,X(3.4),cy+12,(250,240,240))
  # head
  p.el(X(46.6),cy,3,3.2,skin); p.el(X(41),cy,7.6,6.4,helmet)
  for y in(-3.2,0,3.2): p.ln([(X(36.6),cy+y),(X(44.6),cy+y*.85)],1.2,(226,72,56) if y==0 else mul(helmet,.62))
  return p.out(rot)
def ped_top(kind,rng,rot=0):
  N=40; p=P(N,N); c=20; sk=rng.choice(SK); top=rng.choice([(206,74,78),(74,134,196),(96,170,110),(150,96,180),(232,232,226),(226,150,60),(84,90,124)]); hair=rng.choice([(56,40,46),(120,74,44),(222,180,96),(84,72,78),(56,40,46)])
  sh=(60,50,62)
  if kind=="shove": p.ln([(c-7,c-3),(c-2,c-3)],3.4,(56,62,96)); p.ln([(c+2,c+4),(c+7,c+5)],3.4,(56,62,96)); p.el(c+8,c+5,2,1.8,sh); p.el(c-8,c-3,2,1.8,sh)
  else: p.ln([(c,c-3),(c+5,c-3)],3.2,(56,62,96)); p.el(c+6,c-3,2,1.7,sh); p.ln([(c,c+3),(c-5,c+3)],3.2,(56,62,96)); p.el(c-6,c+3,2,1.7,sh)
  if kind=="shove":
    p.ln([(c,c-7),(c+6,c-13)],3.4,top); p.el(c+7,c-14,2,2,sk); p.ln([(c,c+7),(c+6,c+13)],3.4,top); p.el(c+7,c+14,2,2,sk)
  elif kind=="phone": p.ln([(c,c-7),(c+6,c-4),(c+8,c-1)],3.2,mul(top,.85)); p.ln([(c,c+7),(c+6,c+4),(c+8,c+1)],3.2,mul(top,.85)); p.rc(c+7,c-2,c+12,c+2,(130,236,255))
  else: p.ln([(c,c-7),(c-3,c-8.6)],3.2,mul(top,.85)); p.el(c-4,c-8.8,1.8,1.7,sk); p.ln([(c,c+7),(c+4,c+8.6)],3.2,mul(top,.85)); p.el(c+5,c+8.8,1.8,1.7,sk)
  p.el(c,c,4.6,8.2,top); p.el(c-1,c,2.6,5.6,mul(top,1.14))
  if kind=="shop": p.rc(c+2,c+8,c+9,c+12,(230,104,146)); p.rc(c+2,c+9.6,c+9,c+10.6,(250,240,240))
  if kind=="coffee": p.el(c+6.6,c+8.6,2.4,2.4,(248,248,240)); p.el(c+6.6,c+8.6,1.3,1.3,(120,80,56))
  if kind=="pack": p.rc(c-9,c-5,c-3,c+5,(70,140,120)); p.rc(c-8,c-2,c-5,c+2,(120,190,160))
  p.el(c+2.6,c,3.4,3.2,sk); p.el(c+.4,c,4.5,4.6,hair); p.el(c-.6,c-1.2,1.8,1.6,mul(hair,1.4))
  if kind=="tourist": p.el(c+.6,c,6.4,6.4,(240,230,200)); p.el(c+.4,c,3.8,3.8,(206,74,78)); p.el(c+.4,c,3.1,3.1,(248,240,216))
  return p.out(rot)
def rat_top(rot=0):
  p=P(24,24); c=12; p.ln([(c-5,c),(c-8,c+2),(c-10,c)],1,(230,150,150)); p.el(c-1,c,4.8,2.7,(128,108,104)); p.el(c+4,c,2.6,1.9,(146,124,118)); p.el(c+3,c-2,1.2,1,(230,150,150)); p.el(c+3,c+2,1.2,1,(230,150,150)); p.el(c+6.8,c,.7,.7,(240,150,150)); return p.out(rot)
def pig_top(rot=0,fly=False):
  p=P(26,26); c=13
  if fly: p.pg([(c-2,c-1),(c+3,c-2),(c+1,c-10),(c-4,c-8)],(196,202,218)); p.pg([(c-2,c+1),(c+3,c+2),(c+1,c+10),(c-4,c+8)],(196,202,218))
  p.pg([(c-3,c-1.6),(c-8,c-3),(c-8,c+3),(c-3,c+1.6)],(100,108,134)); p.el(c,c,4.4,3,(150,158,184)); 
  if not fly: p.ln([(c-3,c-1.6),(c+1,c-2)],1,(94,100,126)); p.ln([(c-3,c+1.6),(c+1,c+2)],1,(94,100,126))
  p.el(c+4.6,c,2,1.8,(88,140,130)); p.el(c+7,c,.9,.7,(244,170,60)); return p.out(rot)
def car_top(col,taxi=False,rot=0,door=False,van=False):
  p=P(112,112); c=56; L=42 if not van else 48; Wd=18; d=mul(col,.8); l=mul(col,1.14); g=(56,72,102)
  for x in(-27,26):
    for s in(-1,1): p.rc(c+x-7,c+s*Wd-2,c+x+7,c+s*Wd+2,(40,36,50))
  if door: p.pg([(c+4,c-Wd),(c+8,c-Wd),(c-4,c-Wd-16),(c-7,c-Wd-14)],d)
  p.pg([(c-L+3,c-Wd+1),(c-L,c-Wd+5),(c-L,c+Wd-5),(c-L+3,c+Wd-1),(c+L-6,c+Wd-1),(c+L,c+Wd-7),(c+L,c-Wd+7),(c+L-6,c-Wd+1)],col)
  p.rc(c-L+4,c-Wd+1,c+L-6,c-Wd+3,l); p.rc(c-L+4,c+Wd-3,c+L-6,c+Wd-1,d)
  if van: p.rc(c-L+2,c-Wd+3,c+20,c+Wd-3,l); p.rc(c-L+6,c-1,c+16,c+1,d); p.pg([(c+22,c-Wd+4),(c+31,c-Wd+6),(c+31,c+Wd-6),(c+22,c+Wd-4)],g)
  else:
    p.pg([(c+10,c-Wd+5),(c+20,c-Wd+3),(c+20,c+Wd-3),(c+10,c+Wd-5)],g); p.pg([(c-22,c-Wd+5),(c-30,c-Wd+4),(c-30,c+Wd-4),(c-22,c+Wd-5)],g)
    p.rc(c-20,c-Wd+3,c+9,c-Wd+5.4,g); p.rc(c-20,c+Wd-5.4,c+9,c+Wd-3,g); p.rc(c-21,c-Wd+6.4,c+9,c+Wd-6.4,l); p.pg([(c+13,c-9),(c+16,c-10),(c+16,c-2),(c+13,c-1)],(128,160,190))
    for s in(-1,1): p.ln([(c+24,c+s*8),(c+38,c+s*6)],.9,d)
  for s in(-1,1): p.rc(c+L-4,c+s*12-2.6,c+L,c+s*12+2.6,(255,246,190)); p.rc(c-L,c+s*12-2.6,c-L+2.4,c+s*12+2.6,(224,60,60)); p.rc(c+9,c+s*(Wd+2)-1.4,c+13,c+s*(Wd+2)+1.4,d)
  if taxi:
    p.rc(c-9,c-7,c-2,c+7,(255,250,224)); p.rc(c-7,c-4,c-4,c+4,(40,36,46))
    for i in range(6):
      for s in(-1,1): p.rc(c-20+i*5,c+s*(Wd-2)-(1 if i%2 else 0)-.6,c-17.6+i*5,c+s*(Wd-2)-(1 if i%2 else 0)+.6,(40,36,46))
  return p.out(rot)
if __name__=="__main__":
  im=Image.new("RGBA",(560,260),(70,66,80,255)); r=random.Random(4)
  for i,(b,g,q) in enumerate((("road","sling",0),("road","cube",0),("trail","cube",0),("road","rack",0),("road","cube",20))): im.alpha_composite(courier_top(b,g,rot=q),(i*104-14,-24))
  im.alpha_composite(courier_top("road","trailer"),(0,50)); im.alpha_composite(courier_top("road","cube",(70,150,120),(60,180,90),(134,88,62),(230,120,60),(90,94,120),logo=None),(100,50))
  for i,k in enumerate(("walk","tourist","phone","coffee","shop","pack","shove")): im.alpha_composite(ped_top(k,r,i*20),(230+i*34,100))
  im.alpha_composite(rat_top(),(480,100));im.alpha_composite(pig_top(),(500,100));im.alpha_composite(pig_top(0,True),(525,100))
  im.alpha_composite(car_top((240,190,50),True),(0,148));im.alpha_composite(car_top((90,136,200),door=True),(110,148));im.alpha_composite(car_top((230,230,226),van=True),(220,148));im.alpha_composite(car_top((190,70,70),rot=90),(330,140))
  im.resize((1680,780),0).save("t2.png")
