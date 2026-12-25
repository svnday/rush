from top import *
r=random.Random(8); W,H=640,360
im=Image.new("RGBA",(W,H),(68,64,78,255)); d=ImageDraw.Draw(im)
A0,A1=436,540; T,B=100,266
R=lambda a,b,c,e,f,o=None: d.rectangle([a,b,c,e],fill=f,outline=o)
def dark(poly,a=90):
  global im,d
  o=Image.new("RGBA",im.size,(0,0,0,0)); ImageDraw.Draw(o).polygon(poly,fill=(16,12,30,a)); im.alpha_composite(o); d=ImageDraw.Draw(im)
for i in range(1700): d.point((r.randrange(W),r.randrange(H)),fill=r.choice([(76,72,87),(61,57,71)]))
for i in range(9):
  x,y=r.randrange(W),r.randrange(T,B); pts=[(x,y)]
  for k in range(5): x+=r.randint(3,8); y+=r.randint(-3,3); pts.append((x,y))
  d.line(pts,fill=(54,50,64))
def walk(x0,x1,y0,y1):
  R(x0,y0,x1,y1,(156,150,152))
  for x in range(x0+8,x1,14): d.line([x,y0,x,y1],fill=(140,134,138))
  for y in range(y0+6,y1,14): d.line([x0,y,x1,y],fill=(140,134,138))
  for i in range((x1-x0)*(y1-y0)//130): d.point((r.randint(x0,x1),r.randint(y0,y1)),fill=(126,120,126))
for x0,x1 in((0,A0-1),(A1+1,W)):
  walk(x0,x1,56,T-1); walk(x0,x1,B+1,H)
  R(x0,T-3,x1,T-2,(204,198,192)); R(x0,B+1,x1,B+2,(204,198,192)); d.line([x0,T-1,x1,T-1],fill=(40,36,50)); d.line([x0,B,x1,B],fill=(40,36,50))
for y0,y1 in((0,T-2),(B+1,H)):
  for x in(A0-3,A1+1): R(x,y0,x+2,y1,(204,198,192))
G=(56,122,88)
for x0,x1 in((0,A0-24),(A1+24,W)):
  R(x0,T+3,x1,T+44,G); R(x0,T+45,x1,T+46,(232,228,216))
  for i in range((x1-x0)//4): d.point((r.randint(x0,x1),r.randint(T+3,T+44)),fill=(48,108,78))
  for x in range(x0+4,x1-10,28): R(x,T+104,x+13,T+105,(236,198,80))
for y in list(range(4,T-26,24))+list(range(B+30,H,24)): R(487,y,488,y+11,(236,198,80))
for y in range(T+4,B-6,11):
  for x in(A0-20,A1+4): R(x,y,x+15,y+5,(224,220,210))
for x in range(A0+4,A1-6,11):
  for y in(T-20,B+5): R(x,y,x+5,y+15,(224,220,210))
def lane(x,y,c=(206,228,212)):
  d.ellipse([x,y-4,x+8,y+4],outline=c); d.ellipse([x+14,y-4,x+22,y+4],outline=c); d.line([(x+4,y),(x+8,y-6),(x+15,y-6),(x+18,y)],fill=c); d.line([(x+8,y-6),(x+11,y),(x+15,y-6)],fill=c)
lane(20,T+24); lane(330,T+24)
f=ImageFont.truetype(TT[0],13)
def road(s,x,y,rot=0):
  m=Image.new("L",(120,18),0); ImageDraw.Draw(m).text((0,0),s,font=f,fill=255); m=m.point(lambda v:255 if v>120 else 0); m=m.crop(m.getbbox()).rotate(rot,expand=True); im.paste((150,146,154,255),(x,y),m)
road("E 47 ST",176,T+66); road("3 AVE",505,14,90)
for x,y in((392,T+84),(52,T+136)):
  d.ellipse([x,y,x+15,y+15],fill=(98,94,110),outline=INK); d.ellipse([x+3,y+3,x+12,y+12],outline=(70,66,82)); d.line([x+4,y+7,x+11,y+7],fill=(70,66,82))
for x,y in((250,T+128),(560,T+80)): d.polygon([(x,y+5),(x+6,y),(x+16,y+2),(x+20,y+8),(x+11,y+13),(x+2,y+11)],fill=(42,38,52),outline=(92,86,100))
# ---- roofs, all from above
pal=[(156,96,84),(178,138,106),(124,108,138),(100,122,142),(186,158,118),(140,88,106),(112,132,112)]
def roof(a,b,c,e,col,h,down=True):
  k=4+h*4
  dark([(a,e),(c,e),(c,b),(c+k*.7,b+k*.7),(c+k*.7,e+k),(a+k*.7,e+k)],105)
  R(a,b,c,e,col,INK); R(a+1,b+1,c-1,e-1,mul(col,1.25)); R(a+3,b+3,c-3,e-3,mul(col,.84),mul(col,.62))
  for i in range(1,h+1):
    q=3+i*6
    if c-a>2*q+10 and e-b>2*q+6: R(a+q,b+q,c-q,e-q,mul(col,.84+.08*i),mul(col,1.04+.1*i))
def tower(x,y,q=11):
  dark([(x,y+q),(x+q,y),(x+q+9,y+9),(x+9,y+q+9)],110); d.ellipse([x-q,y-q,x+q,y+q],fill=(126,84,60),outline=INK)
  for a in range(0,360,30):
    ca,sa=math.cos(math.radians(a)),math.sin(math.radians(a)); d.line([x,y,x+ca*(q-1),y+sa*(q-1)],fill=(100,66,50))
  d.pieslice([x-q+1,y-q+1,x+q-1,y+q-1],190,260,fill=(164,114,80)); d.ellipse([x-2,y-2,x+2,y+2],fill=(80,56,46))
def ac(x,y): dark([(x,y+12),(x+16,y+12),(x+16,y),(x+19,y+3),(x+19,y+15),(x+3,y+15)]); R(x,y,x+16,y+12,(190,194,202),INK); d.ellipse([x+3,y+1,x+13,y+11],fill=(86,90,106)); d.line([x+4,y+6,x+12,y+6],fill=(190,194,202)); d.line([x+8,y+2,x+8,y+10],fill=(190,194,202))
def sky(x,y): R(x,y,x+20,y+12,(118,176,198),INK); d.line([x+7,y,x+7,y+12],fill=INK); d.line([x+13,y,x+13,y+12],fill=INK); d.line([x+2,y+9,x+5,y+3],fill=(206,236,242)); d.line([x+15,y+9,x+18,y+3],fill=(206,236,242))
def garden(x,y,w,h):
  R(x,y,x+w,y+h,(122,92,66),INK); 
  for i in range(w*h//22): a,b=r.randint(x+2,x+w-2),r.randint(y+2,y+h-2); d.ellipse([a-2,b-2,a+1,b+1],fill=r.choice([(74,140,84),(104,170,98),(58,112,74),(220,96,110)]))
def hatch(x,y): R(x,y,x+11,y+11,(92,84,100),INK); d.line([x+2,y+5,x+9,y+5],fill=(140,132,148))
def awn(x0,x1,y,col,down=True,dep=11):
  a,b=(y,y+dep) if down else (y-dep,y); dark([(x0+3,b),(x1+3,b),(x1+3,b+4),(x0+3,b+4)],100)
  for i,x in enumerate(range(x0,x1,5)): R(x,a,min(x+4,x1),b,col if i%2==0 else (248,242,228))
  d.rectangle([x0,a,x1,b],outline=INK)
xs=[(-8,82,0,3),(83,168,3,1),(169,262,4,2),(263,352,5,4),(353,431,1,2),(545,602,2,2),(603,650,0,3)]
for a,c,p_,h in xs: roof(a,-30,c,58,pal[p_],h)
ys=[(-8,66,3,2),(67,178,6,1),(179,268,0,4),(269,360,1,2),(361,431,2,3),(545,650,4,3)]
for a,c,p_,h in ys: roof(a,304,c,410,pal[p_],h)
for x in(436,540): pass
tower(150,22);tower(308,20,12);tower(622,26,10);ac(190,20);ac(212,20);sky(100,12);hatch(388,30);ac(400,14);garden(552,18,34,26);sky(228,34)
garden(84,322,56,30);tower(222,330,12);ac(290,326);ac(312,326);sky(384,332);tower(600,330);ac(560,334);hatch(20,334)
awn(92,140,59,(206,74,66));awn(180,250,59,(60,140,90));awn(276,340,59,(226,150,60));awn(362,420,59,(70,120,186));awn(608,640,59,(110,86,176))
awn(80,160,303,(150,60,110),False);awn(280,346,303,(206,74,66),False);awn(556,620,303,(60,140,90),False)
# street furniture from above
def tree(x,y,q=15):
  dark([(x+q*math.cos(a/8*6.28)+7,y+q*math.sin(a/8*6.28)+8) for a in range(8)],95)
  R(x-6,y-6,x+6,y+6,(92,66,52),INK)
  for i in range(9): a=i/9*6.28; d.ellipse([x+math.cos(a)*q*.55-q*.55,y+math.sin(a)*q*.55-q*.55,x+math.cos(a)*q*.55+q*.55,y+math.sin(a)*q*.55+q*.55],fill=(50,102,70),outline=INK)
  for i in range(9): a=i/9*6.28; d.ellipse([x+math.cos(a)*q*.5-q*.5,y+math.sin(a)*q*.5-q*.5,x+math.cos(a)*q*.5+q*.5,y+math.sin(a)*q*.5+q*.5],fill=(62,122,80))
  for i in range(16): a=r.random()*6.28; k=r.random()*q*.8; X,Y=x+math.cos(a)*k-1,y+math.sin(a)*k-2; d.ellipse([X-2,Y-2,X+2,Y+2],fill=r.choice([(88,154,94),(112,180,104),(74,138,86)]))
def hyd(x,y): d.ellipse([x-4,y-4,x+4,y+4],fill=(220,70,60),outline=INK); R(x-6,y-1,x+6,y+1,(220,70,60)); d.ellipse([x-1,y-1,x+1,y+1],fill=(255,150,130))
def trash(x,y):
  for a,b in((0,0),(9,3),(2,8)): d.ellipse([x+a,y+b,x+a+10,y+b+10],fill=(50,48,64),outline=INK); d.point((x+a+4,y+b+4),fill=(150,150,170)); d.line([x+a+3,y+b+3,x+a+5,y+b+5],fill=(96,94,114))
def brolly(x,y,q=17):
  R(x+6,y-9,x+30,y+9,(204,208,216),INK); R(x+20,y-6,x+27,y+6,(206,154,98)); dark([(x-q+6,y+6),(x,y+q+6),(x+q+6,y+8),(x+q,y)],80)
  for i in range(8): d.pieslice([x-q,y-q,x+q,y+q],i*45,i*45+45,fill=(232,82,66) if i%2 else (252,224,96),outline=INK)
  d.ellipse([x-2,y-2,x+2,y+2],fill=(250,246,230),outline=INK)
tree(40,84);tree(262,84);tree(576,84,13);tree(26,290);tree(238,288);tree(410,290);hyd(158,92);trash(340,78);trash(182,276);brolly(332,286);hyd(546,278)
# drop-off ring
for q,a in((24,70),(17,90)):
  o=Image.new("RGBA",im.size,(0,0,0,0)); ImageDraw.Draw(o).ellipse([622-q,84-q,622+q,84+q],fill=(255,220,90,a),outline=(255,236,140,255)); im.alpha_composite(o)
d=ImageDraw.Draw(im)
ry=T+24; rx=226
for x in range(300,612,10):
  if not (A0-22<x<A0-3 or A1+3<x<A1+21): d.polygon([(x,ry-3),(x+5,ry),(x,ry+3)],fill=(255,220,90))
for y in(T+13,T+3): d.polygon([(619,y+3),(622,y-2),(625,y+3)],fill=(255,220,90))
it=[]
def put(s,x,y,sh=2): it.append((s,x,y,sh))
def person(k,x,y,rot): put(ped_top(k,r,rot),x,y)
cars=[(car_top((240,190,50),True),86,T+72,46,22),(car_top((92,138,204),rot=180),318,T+134,46,22),(car_top((232,232,228),van=True,rot=180),150,T+136,52,22),(car_top((240,190,50),True,rot=90),512,44-22,22,46),(car_top((196,72,72),rot=270),464,338,22,46),(car_top((108,164,128),True*0),602,T+76,46,22)]
for s,x,y,a,b in cars:
  dark([(x-a+5,y+b+5),(x+a+5,y+b+5),(x+a+5,y-b+5),(x-a+5,y-b+5)],100); im.alpha_composite(s.crop((max(0,56-x),max(0,56-y),min(112,56+W-x),min(112,56+H-y))),(max(0,x-56),max(0,y-56)))
def free(x,y,g=12): return not any(abs(x-c[1])<c[3]+9 and abs(y-c[2])<c[4]+9 for c in cars) and not any(abs(x-i[1])<g and abs(y-i[2])<g for i in it)
for x,y,q in((292,T+6,60),(316,T+14,40),(294,T+46,-55),(320,T+38,-30),(268,T+56,-80),(342,T+2,30)): person("shove",x,y,q)
person("shove",622,84,-100)
kinds=["walk","walk","tourist","phone","coffee","shop","pack"]; n=0; tries=0
while n<92 and tries<6000:
  tries+=1; z=r.random()
  if z<.34: x,y=r.randrange(8,W-8),r.randrange(74,97); q=r.choice([0,180])+r.randint(-15,15)
  elif z<.6: x,y=r.randrange(8,W-8),r.randrange(270,288); q=r.choice([0,180])+r.randint(-15,15)
  elif z<.82: x,y=r.randrange(A0-20,A1+20),r.choice([r.randrange(T-20,T),r.randrange(T+4,B-4),r.randrange(B+4,B+20)]); q=r.randrange(360)
  else: x,y=r.randrange(350,W-8),r.randrange(T+6,B-6); q=r.randrange(360)
  if 596<x and y<112 or 130<x<352 and 78<y<T+66 or not free(x,y): continue
  if any((x-a)**2+(y-b)**2<230 for a,b in((40,84),(262,84),(576,84),(26,290),(238,288),(410,290),(332,286),(346,286))): continue
  person(r.choice(kinds),x,y,q); n+=1
for i in range(34):
  x,y=r.randrange(8,W-8),r.randrange(T+4,B-4)
  if x<300 and y<T+58 or 170<x<250 and y<T+90 or not free(x,y,9): continue
  put(rat_top(r.randrange(360)) if r.random()<.5 else pig_top(r.randrange(360),r.random()<.4),x,y,1)
for s,x,y,sh in it:
  w=s.width//2; a=6 if sh==2 else 3
  o=Image.new("RGBA",im.size,(0,0,0,0)); ImageDraw.Draw(o).ellipse([x-a+3,y-a+4,x+a+4,y+a+4],fill=(16,12,30,100)); im.alpha_composite(o)
  sx,sy=max(0,w-x),max(0,w-y); im.alpha_composite(s.crop((sx,sy,min(s.width,w+W-x),min(s.height,w+H-y))),(max(0,x-w),max(0,y-w)))
def bike(s,x,y):
  m=Image.new("RGBA",s.size,(16,12,30,0)); m.putalpha(s.getchannel("A").point(lambda v:110 if v else 0)); im.alpha_composite(m,(x-64+5,y-64+6)); im.alpha_composite(s,(x-64,y-64))
bike(courier_top(jacket=(70,150,120),bagc=(60,180,90),skin=(134,88,62),frame=(230,120,60),helmet=(90,94,120),logo=None,rot=-3),66,ry+2)
bike(courier_top(rot=4),rx,ry)
o=Image.new("RGBA",im.size,(0,0,0,0)); q=ImageDraw.Draw(o)
for k,a in((52,240),(68,180),(84,120)):
  for z in(0,1): q.arc([rx+18-k-z,ry-k-z,rx+18+k+z,ry+k+z],-52,52,fill=(255,234,140,a))
im.alpha_composite(o); d=ImageDraw.Draw(im)
for dy,l in((-15,16),(-9,24),(9,22),(15,14)): d.line([rx-54-l,ry+dy,rx-54,ry+dy],fill=(250,246,232))
text(d,264,ry-5-0,"DING!",(255,232,130),INK) if 0 else None
def bubble(x,y,s,tx):
  w=len(s)*6+6; R(x,y,x+w,y+12,(250,246,234),INK); d.polygon([(tx-3,y+12),(tx+3,y+12),(tx,y+17)],fill=(250,246,234)); text(d,x+4,y,s,INK)
bubble(322,72,"HEY!",342); bubble(552,54,"MY PAD THAI!",614)
# HUD
R(0,0,W,11,(22,18,32)); R(2,2,452,9,(56,50,72)); R(2,2,330,9,(92,170,240)); R(2,2,330,4,(150,206,250)); text(d,6,0,"FLOW"); text(d,602,0,"LV 9")
panel=lambda a,b,c,e: R(a,b,c,e,(32,27,46),(206,170,96))
panel(6,16,176,72); R(12,22,38,50,(232,60,46),INK); R(12,22,38,26,(255,96,80)); R(19,31,31,43,(252,248,236)); R(24,31,26,43,(232,60,46)); text(d,44,19,"HOT FOOD",(255,220,90)); text(d,44,30,"214 E 47TH ST"); text(d,44,41,"0:38 LEFT",(140,226,150)); text(d,122,41,"TIP $18",(140,226,150))
for i in range(5):
  x=10+i*14; y=58; d.polygon([(x,y+3),(x+3,y),(x+5,y+2),(x+7,y),(x+10,y+3),(x+10,y+5),(x+5,y+10),(x,y+5)],fill=(232,70,80) if i<4 else (76,66,84),outline=INK)
text(d,88,57,"SORE WRIST",(255,160,140)); panel(286,14,352,30); text(d,303,16,"11:42")
for i in range(8): x,y=8+i%4*22,312+i//4*22; R(x,y,x+20,y+20,(32,27,46),(206,170,96))
gx,gy=8,312
d.pieslice([gx+4,gy+4,gx+16,gy+20],180,360,fill=(240,200,80)); R(gx+3,gy+12,gx+17,gy+14,(240,200,80)); R(gx+9,gy+15,gx+11,gy+16,(240,200,80)); gx+=22
R(gx+5,gy+7,gx+15,gy+16,(245,245,240)); R(gx+5,gy+4,gx+15,gy+8,(120,80,56)); gx+=22
d.ellipse([gx+3,gy+3,gx+17,gy+17],fill=(214,156,88)); d.ellipse([gx+8,gy+8,gx+12,gy+12],fill=(32,27,46)); gx+=22
R(gx+4,gy+5,gx+16,gy+16,(236,232,220)); [d.line([gx+6,gy+k,gx+14,gy+k],fill=INK if k==7 else (130,126,130)) for k in(7,10,12,14)]
gx,gy=8,334; d.ellipse([gx+3,gy+3,gx+17,gy+17],outline=(210,210,220),width=2); d.line([gx+10,gy+4,gx+10,gy+16],fill=(210,210,220)); d.line([gx+4,gy+10,gx+16,gy+10],fill=(210,210,220)); gx+=22
R(gx+4,gy+5,gx+16,gy+16,(232,60,46)); R(gx+8,gy+8,gx+12,gy+13,(250,244,230)); gx+=22; d.pieslice([gx+3,gy+4,gx+17,gy+20],180,360,fill=(245,245,240))
text(d,102,315,"GEAR",(255,220,90),INK); text(d,102,337,"BIKE + BAG",(255,220,90),INK)
im.convert("RGB").resize((W*3,H*3),0).save("look-mockup-v4.png")
