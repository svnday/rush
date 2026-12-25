"""Roof gear, street furniture, park pieces, spills and small animals from straight above.
Every prop is anchored at the middle of its body. `PROPS` maps a sprite name to a function returning (image, ax, ay)."""
from common import *
from top import rat_top, pig_top
PROPS={}
class D:
  """1:1 pixel drawing, as used for the approved mockup's scenery. Origin = centre of the canvas."""
  def __init__(s,n,seed=1): s.n=n; s.im=Image.new("RGBA",(n,n),(0,0,0,0)); s.d=ImageDraw.Draw(s.im); s.r=random.Random(seed); s.o=n//2
  def R(s,a,b,x,y,f,o=None): q=s.o; s.d.rectangle([q+a,q+b,q+x,q+y],fill=f,outline=o)
  def E(s,a,b,x,y,f=None,o=None): q=s.o; s.d.ellipse([q+a,q+b,q+x,q+y],fill=f,outline=o)
  def L(s,pts,f,w=1): s.d.line([(s.o+x,s.o+y) for x,y in pts],fill=f,width=w)
  def G(s,pts,f,o=None): s.d.polygon([(s.o+x,s.o+y) for x,y in pts],fill=f,outline=o)
  def dot(s,x,y,f): s.d.point((s.o+x,s.o+y),fill=f)
  def dark(s,pts,a=90):
    m=Image.new("RGBA",s.im.size,(0,0,0,0)); ImageDraw.Draw(m).polygon([(s.o+x,s.o+y) for x,y in pts],fill=SHADOW+(a,)); s.im.alpha_composite(m); s.d=ImageDraw.Draw(s.im)
  def box(s,a,b,x,y,k,al=95): s.dark([(a,y),(x,y),(x,b),(x+k,b+k),(x+k,y+k),(a+k,y+k)],al)
def pixel(name,n,/,seed=1,**kw):
  """Register a prop drawn 1:1."""
  def reg(fn):
    def make(): g=D(n,seed); fn(g,**kw); return g.im,g.o,g.o
    PROPS[name]=make; return fn
  return reg
def smooth(name,n,/,shadow=None,outline=True,seed=1,**kw):
  """Register a prop drawn on the supersampled canvas; shadow = (dx,dy) or None."""
  def reg(fn):
    def make(): p=P(n,n); fn(p,n/2,random.Random(seed),**kw); im=p.out(outline=outline); return (shad(im,*shadow) if shadow else im),n//2,n//2
    PROPS[name]=make; return fn
  return reg

# ---- roofs -------------------------------------------------------------------------------------------------------
@pixel("tower",60)
def tower(g,q=11):
  g.dark([(0,q),(q,0),(q+9,9),(9,q+9)],110); g.E(-q,-q,q,q,(126,84,60),INK)
  for a in range(0,360,30): g.L([(0,0),(math.cos(math.radians(a))*(q-1),math.sin(math.radians(a))*(q-1))],(100,66,50))
  g.d.pieslice([g.o-q+1,g.o-q+1,g.o+q-1,g.o+q-1],190,260,fill=(164,114,80)); g.E(-2,-2,2,2,(80,56,46))
@pixel("ac",40)
def ac(g): g.box(-8,-6,8,6,3); g.R(-8,-6,8,6,STEEL,INK); g.E(-5,-5,5,5,(86,90,106)); g.L([(-4,0),(4,0)],STEEL); g.L([(0,-4),(0,4)],STEEL)
@pixel("sky",40)
def sky(g):
  g.R(-10,-6,10,6,(118,176,198),INK)
  for x in(-3,3): g.L([(x,-6),(x,6)],INK)
  for x in(-8,5): g.L([(x,3),(x+3,-3)],(206,236,242))
@pixel("garden",80)
def garden(g,w=28,h=15):
  g.R(-w,-h,w,h,(122,92,66),INK)
  for i in range(w*h*4//22): a,b=g.r.randint(-w+2,w-2),g.r.randint(-h+2,h-2); g.E(a-2,b-2,a+1,b+1,g.r.choice([(74,140,84),(104,170,98),(58,112,74),(220,96,110)]))
@pixel("hatch",30)
def hatch(g): g.box(-5,-5,6,6,2,80); g.R(-5,-5,6,6,(92,84,100),INK); g.L([(-3,0),(4,0)],(140,132,148))
@pixel("solar",70)
def solar(g):
  g.box(-24,-15,24,15,4)
  for i in range(3):
    for j in range(2):
      x,y=-24+i*16,-15+j*15; g.R(x,y,x+16,y+15,(44,74,140),INK); g.L([(x+1,y+1),(x+15,y+1)],(150,176,214))
      for k in(5,10): g.L([(x+k,y+2),(x+k,y+14)],(70,106,180))
      g.L([(x+1,y+8),(x+15,y+8)],(70,106,180)); g.L([(x+2,y+6),(x+5,y+3)],(170,206,240))
@pixel("pool",110,3)
def pool(g):
  g.box(-38,-23,38,23,3,70); g.R(-38,-23,38,23,(214,202,184),INK)
  for x in range(-32,38,7): g.L([(x,-22),(x,22)],(198,184,166))
  for y in range(-16,23,7): g.L([(-37,y),(37,y)],(198,184,166))
  g.R(-32,-17,18,17,(238,244,246),(120,130,150)); g.R(-30,-15,16,15,(70,180,214)); g.R(-30,-15,16,-13,(44,140,182)); g.R(-30,-15,-28,15,(44,140,182))
  for i in range(15): x,y=g.r.randint(-26,8),g.r.randint(-10,13); g.L([(x,y),(x+2,y-1),(x+4,y),(x+6,y-1)],(150,222,238))
  g.R(14,-6,20,-5,STEEL); g.R(14,-2,20,-1,STEEL)                                                     # ladder
  g.E(-22,2,-10,14,(236,90,120),INK); g.E(-18,6,-14,10,(70,180,214),INK); g.dot(-20,5,WHITE); g.dot(-12,11,WHITE)   # swim ring
  for y in(-17,3): g.box(24,y,33,y+14,1,80); g.R(24,y,33,y+14,(250,250,246),INK); g.R(25,y+1,32,y+4,(90,190,170)); [g.L([(25,y+k),(32,y+k)],(90,190,170)) for k in(7,10,13)]
@smooth("crane",196,(12,16))
def crane(p,c,r):
  """Tower crane: long lattice jib to the right, counterweights to the left. Anchor = mast."""
  y1,y2=(250,190,50),(196,136,36)
  p.rc(c-34,c-6,c+88,c-4,y1); p.rc(c-34,c+4,c+88,c+6,y2)
  for i in range(-32,80,14): p.ln([(c+i,c-5),(c+i+7,c+5),(c+i+14,c-5)],1.5,y1)
  p.rc(c+86,c-6,c+89,c+6,(214,70,60)); p.rc(c-38,c-8,c-24,c+8,(150,146,154)); p.rc(c-31.6,c-8,c-30.4,c+8,(104,100,114)); p.rc(c-38,c-8,c-24,c-6.4,(186,182,190))
  p.rc(c-8,c-8,c+8,c+8,y1); p.rc(c-5.6,c-5.6,c+5.6,c+5.6,(70,62,76)); p.ln([(c-6,c-6),(c+6,c+6)],1.6,y1); p.ln([(c+6,c-6),(c-6,c+6)],1.6,y1)
  p.rc(c+4,c+6,c+16,c+15,(236,238,240)); p.rc(c+12,c+7,c+15.4,c+14,(90,130,170)); p.rc(c+51,c-8,c+61,c+8,(214,70,60)); p.el(c+56,c,2,2,DARK)
# ---- park --------------------------------------------------------------------------------------------------------
def tree(g,q=15,cols=((50,102,70),(62,122,80),(88,154,94),(112,180,104),(74,138,86)),pit=True):
  g.dark([(q*math.cos(a/8*6.28)+7,q*math.sin(a/8*6.28)+8) for a in range(8)],95)
  if pit: g.R(-6,-6,6,6,(92,66,52),INK)
  for f,k,o in((.55,cols[0],INK),(.5,cols[1],None)):
    for i in range(9): x,y=math.cos(i/9*6.28)*q*f,math.sin(i/9*6.28)*q*f; g.E(x-q*f,y-q*f,x+q*f,y+q*f,k,o)
  for i in range(q*q//14):
    a=g.r.random()*6.28; k=g.r.random()*q*.8; x,y=math.cos(a)*k-1,math.sin(a)*k-2; g.E(x-2,y-2,x+2,y+2,g.r.choice(cols[2:]))
for i,q in enumerate((15,13,17)): pixel(f"tree{i}",80,i+3,q=q)(tree)
pixel("tree3",90,9,q=20,cols=((76,104,58),(98,134,70),(134,170,84),(168,196,100),(112,150,74)))(tree)
@pixel("bush",44,6)
def bush(g):
  g.dark([(-11,4),(9,-7),(15,-1),(16,8),(8,13),(-6,12)],90)
  B=((-7,1,6),(6,-1,7),(0,3,7),(-1,-3,6))
  for x,y,q in B: g.E(x-q,y-q,x+q,y+q,(50,102,70),INK)
  for x,y,q in B: g.E(x-q+1,y-q+1,x+q-1,y+q-1,(66,128,80))
  for i in range(22): x,y=g.r.randint(-10,9),g.r.randint(-6,6); g.E(x-1,y-1,x+1,y,g.r.choice([(96,162,98),(118,186,108)]))
  for x,y in((-7,-1),(4,-4),(7,2),(-1,5)): g.R(x,y,x+1,y+1,(244,150,180)); g.dot(x,y,(255,220,230))
def rock(p,c,r,q,n):
  pts=[(math.cos(i/n*6.283)*q*r.uniform(.82,1.08),math.sin(i/n*6.283)*q*.8*r.uniform(.82,1.08)) for i in range(n)]
  for k,dx,col in((1,0,(110,106,120)),(.8,-.07,(140,136,148)),(.5,-.18,(170,166,174))): p.pg([(c+x*k+q*dx,c+y*k+q*dx) for x,y in pts],col)
  p.ln([(c-q*.1,c-q*.3),(c+q*.2,c+q*.1),(c+q*.1,c+q*.5)],1,(88,84,98)); p.ln([(c+q*.2,c+q*.1),(c+q*.65,c)],.9,(88,84,98)); p.el(c-q*.5,c+q*.3,q*.16,q*.12,(104,140,90))
for i,(q,n) in enumerate(((10,8),(15,10),(23,12))): smooth(f"rock{i}",70,(3+i,4+i),seed=i+2,q=q,n=n)(rock)
@smooth("fountain",100,(3,4))
def fountain(p,c,r):
  st=(196,190,184); w=(92,184,214)
  p.el(c,c,36,36,mul(st,.8)); p.el(c-.6,c-.6,34.6,34.6,st); p.el(c,c,30.6,30.6,mul(w,.72)); p.el(c+.8,c+.8,29.4,29.4,w)
  for a in range(0,360,30): p.ln([(c+math.cos(math.radians(a))*31.5,c+math.sin(math.radians(a))*31.5),(c+math.cos(math.radians(a))*35,c+math.sin(math.radians(a))*35)],.9,mul(st,.74))
  for q in(27,22.5):     # broken ripples
    for a in range(0,360,40): t=a+q*9; p.d.arc([(c-q)*S,(c-q)*S,(c+q)*S,(c+q)*S],t,t+22,fill=p.c((150,220,238)),width=int(1.1*S))
  for i in range(26): t=i/26*6.283; q=r.uniform(12,16); p.el(c+math.cos(t)*q,c+math.sin(t)*q,r.uniform(1.2,2.6),r.uniform(1.2,2.4),(226,246,250))   # foam where the bowl spills over
  p.el(c,c,12,12,mul(st,.8)); p.el(c-.5,c-.5,11,11,st); p.el(c,c,8.6,8.6,w); p.ring(c,c,6.8,.9,(150,220,238)); star(p,c,c,6,(226,246,250),.55,7); p.el(c,c,2.4,2.4,WHITE)
  for i in range(8): x,y=r.uniform(-20,20),r.uniform(-20,20); p.el(c+x,c+y,.9,.9,GOLD)
@smooth("statue",64,(6,8))
def statue(p,c,r):
  st=(186,180,178); b=(96,164,144); d=(66,126,112); l=(136,200,178)
  p.rc(c-17,c-17,c+17,c+17,mul(st,.8)); p.rc(c-17,c-17,c+16,c+16,st); p.rc(c-13,c-13,c+13,c+13,mul(st,.86)); p.rc(c-13,c-13,c+12,c+12,mul(st,1.08))
  # rider on horseback, green with age, horse facing right; legs are hidden under the body
  for e,h,m in((1.1,INK,INK),(0,b,d)):
    p.ln([(c-9,c),(c-15,c+3)],2.4+2*e,m); p.el(c-2,c,10+e,5+e,h); p.ln([(c+6,c),(c+13,c)],4.2+2*e,h); p.el(c+15,c,3.4+e,2+e,h)
  for s in(-1,1): p.ln([(c+12,c+s*2.4),(c+11,c+s*3.2)],1.3,l)
  p.ln([(c+5,c),(c+12,c)],1.5,d); p.el(c-8,c-1.4,2.4,1.8,l)
  for e,h,m in((1.1,INK,INK),(0,d,l)):
    p.ln([(c-1,c-6),(c+5,c-9),(c+11,c-9)],2.8+2*e,m); p.ln([(c-1,c+5),(c+5,c+3)],2.6+2*e,m); p.el(c-1,c,3.6+e,7.4+e,h)
  p.el(c-.4,c,4,4,INK); p.el(c-.4,c,3.2,3.2,l); p.el(c-9,c+2,1.4,1.1,WHITE); p.el(c-.6,c-.8,1.2,1,WHITE)
@smooth("bench",50,(2,3))
def bench(p,c,r):
  for x in(-15,0,15): p.rc(c+x-1.2,c-7.4,c+x+1.2,c+7.4,(70,72,88))
  for y in(-4,0,4): p.rc(c-18,c+y-1.5,c+18,c+y+1.5,(176,116,68)); p.rc(c-18,c+y-1.5,c+18,c+y-.6,(206,146,92))
  p.rc(c-18,c-7.6,c+18,c-6.2,(138,88,54))
@smooth("planter",50,(3,4),seed=3)
def planter(p,c,r):
  p.rc(c-17,c-10,c+17,c+10,(170,164,166)); p.rc(c-17,c-10,c+17,c-8,(204,198,196)); p.rc(c-17,c+8,c+17,c+10,(130,124,130)); p.rc(c-14,c-7,c+14,c+7,(92,66,52))
  for i in range(30): p.el(c+r.uniform(-12,12),c+r.uniform(-5.4,5.4),2,1.8,r.choice([(66,128,80),(96,162,98)]))
  for i in range(12): x,y=r.uniform(-12,12),r.uniform(-5,5); p.el(c+x,c+y,1.7,1.7,r.choice([(244,110,140),(250,206,80),WHITE])); p.el(c+x,c+y,.6,.6,(230,140,40))
# ---- street ------------------------------------------------------------------------------------------------------
@pixel("hyd",30)
def hyd(g): g.dark([(-3,4),(4,-3),(7,0),(7,4),(3,7),(0,7)],90); g.E(-4,-4,4,4,(220,70,60),INK); g.R(-6,-1,6,1,(220,70,60)); g.E(-1,-1,1,1,(255,150,130))
@pixel("trash",44)
def trash(g):
  g.dark([(-8,8),(10,-6),(14,4),(6,14),(-4,13)],90)
  for a,b in((-9,-9),(0,-6),(-7,-1)): g.E(a,b,a+10,b+10,(50,48,64),INK); g.dot(a+4,b+4,(150,150,170)); g.L([(a+3,b+3),(a+5,b+5)],(96,94,114)); g.R(a+5,b+5,a+6,b+6,(210,60,60))
@pixel("cart",84)
def cart(g,q=17):
  """Hot dog cart: the anchor is the middle of the umbrella."""
  g.R(6,-9,30,9,(204,208,216),INK); g.R(20,-6,27,6,(206,154,98)); g.box(6,-9,30,9,3,80); g.dark([(-q+6,6),(0,q+6),(q+6,8),(q,0)],80)
  for y in(-4,0,4): g.L([(21,y),(26,y)],(190,70,50),2)
  for i in range(8): g.d.pieslice([g.o-q,g.o-q,g.o+q,g.o+q],i*45,i*45+45,fill=(232,82,66) if i%2 else (252,224,96),outline=INK)
  g.E(-2,-2,2,2,(250,246,230),INK)
@smooth("halal",90,(4,6))
def halal(p,c,r):
  L,W=32,16
  for x in(-22,22): p.rc(c+x-5,c+W-1,c+x+5,c+W+2,DARK); p.rc(c+x-5,c-W-2,c+x+5,c-W+1,DARK)
  p.rc(c+L,c-1.5,c+L+8,c+1.5,GREY); p.rc(c-L,c-W,c+L,c+W,(206,210,218)); p.rc(c-L,c-W,c+L,c-W+2,(240,242,246)); p.rc(c-L,c+W-2,c+L,c+W,(150,154,168))
  p.rc(c-29,c-9.6,c+15,c+4.6,(36,134,84)); p.rc(c-29,c-9.6,c+15,c-8.4,(70,170,110)); letters(p,"HALAL",c-7,c-2.4,1.36,(255,226,90))
  p.rc(c+18,c-11,c+29,c+4,(150,154,168)); p.el(c+23.5,c-3.5,4.6,4.6,(70,68,84)); p.ln([(c+20,c-3.5),(c+27,c-3.5)],1,(180,184,196)); p.ln([(c+23.5,c-7),(c+23.5,c)],1,(180,184,196))
  for i in range(16): p.rc(c-L+i*4,c+8,c-L+4+i*4,c+22,(230,70,56) if i%2 else (252,214,80))
  p.rc(c-L,c+20.6,c+L,c+22,(196,140,60))
@smooth("dumpster",60,(5,7))
def dumpster(p,c,r):
  g=(52,116,92); p.rc(c-24,c-13,c+24,c+13,mul(g,.72))
  for x in(-26,24): p.rc(c+x,c-5,c+x+2,c+5,GREY)
  for a in(-22,1): p.rc(c+a,c-11,c+a+21,c+11,g); p.rc(c+a,c-11,c+a+21,c-9,mul(g,1.4)); [p.rc(c+a+x,c-8,c+a+x+1.4,c+9,mul(g,.84)) for x in(5,10,15)]
  p.el(c+13,c+8,7,5.4,(50,48,64)); p.el(c+11,c+6.4,2,1.4,(110,108,130)); p.rc(c-19,c+7,c-8,c+14,CARD); p.rc(c-14.4,c+7,c-13,c+14,(244,228,176))
@smooth("newsbox",50,(3,4))
def newsbox(p,c,r):
  for i,col in enumerate(((232,82,66),(250,200,60),(70,130,210))):
    x=c-18+i*12.4; p.rc(x,c-6.5,x+11.2,c+6.5,col); p.rc(x,c-6.5,x+11.2,c-5,mul(col,1.3)); p.rc(x,c+4.6,x+11.2,c+6.5,mul(col,.7)); p.rc(x+2,c-3.6,x+9.2,c+3,(244,240,228)); p.rc(x+3,c-2.6,x+8.2,c-1.2,(70,64,80)); p.rc(x+3,c-.2,x+8.2,c+.6,GREY); p.rc(x+3,c+1.4,x+7,c+2.2,GREY); p.rc(x+3.6,c+6,x+7.6,c+7.4,DARK)
@smooth("subway",84,(2,3))
def subway(p,c,r):
  """Stair opening in the pavement: walk in from the right, steps sink into the dark on the left."""
  g=(44,132,90); p.rc(c-33,c-15,c+33,c+15,(176,170,168)); n=11
  for i in range(n): k=(i+1)/n; p.rc(c-30+i*5.6,c-11.6,c-30+i*5.6+5.7,c+11.6,tuple(int(24+(v-24)*k) for v in(206,200,192))); p.rc(c-30+i*5.6,c-11.6,c-30+i*5.6+1.3,c+11.6,tuple(int(18+(v-18)*k) for v in(250,206,80)))
  p.rc(c-33,c-15,c+30,c-12,g); p.rc(c-33,c+12,c+30,c+15,g); p.rc(c-33,c-15,c-30,c+15,g)
  for x in range(-31,31,6): p.rc(c+x,c-15,c+x+1.4,c-12,mul(g,1.4)); p.rc(c+x,c+12,c+x+1.4,c+15,mul(g,.7))
  p.ln([(c-24,c),(c+30,c)],1.3,(150,154,168))
  for s in(-1,1): p.el(c+31,c+s*13.5,5,5,(30,96,66)); p.el(c+31,c+s*13.5,3.8,3.8,(120,230,150)); p.el(c+30,c+s*13.5-1.2,1.3,1.3,WHITE)
@smooth("bikedock",90,(3,4))
def bikedock(p,c,r):
  """Four share bikes nosed into a dock rail."""
  b=(40,112,214)
  p.rc(c-34,c-22,c+34,c-15,(130,134,150)); p.rc(c-34,c-22,c+34,c-20.4,(176,180,194))
  for i in range(4):
    x=c-25.5+i*17; p.rc(x-3,c-20,x+3,c-13,(70,72,90)); p.rc(x-1,c-18.6,x+1,c-17,(110,240,130)); p.ln([(x,c-13),(x,c-2)],3.4,(50,44,62)); p.ln([(x,c+7),(x,c+20)],3.4,(50,44,62)); p.ln([(x,c-7),(x,c+12)],4,b)
    p.ln([(x-6.4,c-3),(x,c-5),(x+6.4,c-3)],2,(70,68,84)); p.rc(x-3.6,c-12.6,x+3.6,c-6.4,mul(b,.8)); p.rc(x-2.6,c-11.6,x+2.6,c-7.4,(120,170,236)); p.el(x,c+8,2.6,3.8,(44,38,54)); p.rc(x-1.8,c+13,x+1.8,c+20,b); p.ln([(x-4.6,c+4),(x+4.6,c+2.4)],1.7,(70,68,84))
@smooth("cone",24,(3,4))
def cone(p,c,r): p.rc(c-6,c-6,c+6,c+6,(206,90,36)); p.el(c,c,5,5,(250,130,50)); p.el(c,c,3.8,3.8,WHITE); p.el(c,c,2.7,2.7,(250,130,50)); p.el(c-.2,c-.2,1.2,1.2,(120,60,40))
@smooth("barrel",30,(4,5))
def barrel(p,c,r): p.el(c,c,8.4,8.4,(60,54,70)); p.el(c,c,7.4,7.4,(246,120,40)); p.ring(c,c,6.2,1.7,WHITE); p.el(c,c,3.6,3.6,(226,100,30)); p.rc(c-2.6,c-.8,c+2.6,c+.8,(130,60,36)); p.el(c-5.6,c-5.6,2.2,2.2,(255,210,90))
@smooth("sawhorse",60,(3,5))
def sawhorse(p,c,r):
  for x in(-16,16): p.rc(c+x-1.4,c-7,c+x+1.4,c+7,(150,112,76))
  p.rc(c-23,c-3.2,c+23,c+3.2,WHITE)
  for i in range(-2,3): x=c+i*10; p.pg([(x-4.6,c+3.2),(x-.4,c+3.2),(x+4.6,c-3.2),(x+.4,c-3.2)],(246,120,40))
  for x in(-16,16): p.el(c+x,c,2.4,2.4,(255,220,90)); p.el(c+x-.4,c-.4,.9,.9,WHITE)
@smooth("crate",34,(3,4))
def crate(p,c,r):
  w=(190,134,80); p.rc(c-10,c-10,c+10,c+10,mul(w,.62)); 
  for i in range(5): p.rc(c-10+i*4.1,c-10,c-10+i*4.1+3.4,c+10,w)
  for y in(-8.4,8.4): p.rc(c-10,c+y-1.6,c+10,c+y+1.6,mul(w,1.2)); [p.el(c+x,c+y,.7,.7,(90,62,46)) for x in(-7,7)]
  p.ln([(c-7.6,c+6),(c+7.6,c-6)],2.6,mul(w,.84))
def rubble(p,c,r,n):
  for i in range(n): x,y=r.gauss(0,8),r.gauss(0,5); q=r.uniform(1.1,1.8); p.el(c+x*1.3,c+y*1.3,q,q,(116,110,120))
  for i in range(n):
    x,y=r.uniform(-12,12),r.uniform(-8,8); q=r.uniform(3,6.4); col=r.choice([(158,152,154),(134,128,136),(176,96,78),(182,176,174)]); t=r.random()*6; m=r.choice((4,5))
    pts=[(math.cos(t+k/m*6.283)*q*r.uniform(.8,1.1),math.sin(t+k/m*6.283)*q*r.uniform(.7,1)) for k in range(m)]; p.pg([(c+x+a,c+y+b) for a,b in pts],mul(col,.68)); p.pg([(c+x+a*.8-.6,c+y+b*.8-.7) for a,b in pts],col)
  p.ln([(c-10,c+5),(c-2,c+1),(c+13,c-7)],1.2,(150,84,54))
smooth("rubble0",54,(3,4),seed=5,n=9)(rubble); smooth("rubble1",64,(3,4),seed=12,n=14)(rubble)
# ---- flat on the ground: no shadows ------------------------------------------------------------------------------
def pothole(p,c,r,q,e):
  n=11; pts=[(math.cos(i/n*6.283)*q*r.uniform(.8,1.1),math.sin(i/n*6.283)*q*e*r.uniform(.8,1.1)) for i in range(n)]
  for k,d,col in((1,0,(100,94,108)),(.84,.6,(42,38,52)),(.55,1,(28,24,38))): p.pg([(c+x*k+d,c+y*k+d) for x,y in pts],col)
  for a in(.4,2.6,4.4): x,y=math.cos(a)*q,math.sin(a)*q*e; p.ln([(c+x*.9,c+y*.9),(c+x*1.2,c+y*1.3),(c+x*1.5,c+y*1.3)],.9,(46,42,56))
smooth("pothole0",50,outline=False,seed=4,q=11,e=.68)(pothole); smooth("pothole1",60,outline=False,seed=8,q=17,e=.62)(pothole)
@pixel("manhole",30)
def manhole(g):
  g.E(-8,-8,8,8,(98,94,110),INK); g.E(-5,-5,5,5,None,(70,66,82))
  for y in(-2,0,2): g.L([(-3,y),(3,y)],(70,66,82))
  for x,y in((-6,-2),(6,2),(-2,6),(2,-6)): g.dot(x,y,(140,136,152))
@smooth("drain",34)
def drain(p,c,r):
  p.rc(c-11,c-6,c+11,c+6,(112,108,122)); p.rc(c-9.6,c-4.6,c+9.6,c+4.6,(28,24,36))
  for i in range(6): p.rc(c-8+i*3,c-4.6,c-6.6+i*3,c+4.6,(112,108,122))
def steam(g,i):
  """Four-frame puff; soft on purpose, so no ink edge."""
  m=Image.new("RGBA",g.im.size,(0,0,0,0)); q=ImageDraw.Draw(m); o=g.o; grow=5+i*2.6; al=(150,120,84,46)[i]
  for a in range(6): t=a/6*6.283+i*.5; k=grow*(.5+.18*i); x,y=o+math.cos(t)*k+i*1.4,o+math.sin(t)*k-i*1.4; s=grow*(.86-.1*(a%2)); q.ellipse([x-s,y-s,x+s,y+s],fill=(226,228,238,al))
  for a in range(3+i): t=a*2.1+i; x,y=o+math.cos(t)*grow*.5+i,o+math.sin(t)*grow*.5-i*1.6; s=grow*.42; q.ellipse([x-s,y-s,x+s,y+s],fill=(250,250,252,min(255,al+44)))
  g.im.alpha_composite(m)
for i in range(4): pixel(f"steam{i}",70,i=i)(steam)
def spill(p,c,r,cup):
  n=16; b=(110,70,48); pts=[(math.cos(i/n*6.283)*14*r.uniform(.72,1.15),math.sin(i/n*6.283)*10*r.uniform(.72,1.15)) for i in range(n)]
  p.pg([(c+x,c+y) for x,y in pts],b); p.pg([(c+x*.8,c+y*.8) for x,y in pts],(134,90,62)); p.ln([(c-7,c-4),(c-2,c-6)],1.4,(190,146,112))
  for i in range(7): t=r.random()*6.28; p.el(c+math.cos(t)*r.uniform(16,20),c+math.sin(t)*r.uniform(12,15),r.uniform(.9,1.9),r.uniform(.9,1.6),b)
  if cup: p.pg([(c-1,c-3.4),(c+10,c-4.8),(c+10,c+3.8),(c-1,c+2.4)],WHITE); p.rc(c+3,c-3.6,c+7,c+2.8,(190,140,96)); p.el(c+10,c-.5,1.6,4.6,(214,210,200))
  else: p.el(c+5,c+2,4.6,4.6,WHITE); p.el(c+5,c+2,3.6,3.6,(214,210,200)); p.el(c+6.4,c+1,.9,.9,DARK)
smooth("coffee_spill0",50,outline=False,seed=2,cup=True)(spill); smooth("coffee_spill1",50,outline=False,seed=9,cup=False)(spill)
# ---- thrown ------------------------------------------------------------------------------------------------------
@smooth("bagel",22,(2,3))
def bagel(p,c,r):
  p.el(c,c,6.4,6.4,(180,114,58)); p.el(c-.5,c-.6,5.4,5.4,(226,166,94)); p.el(c,c,2,2,(70,50,50))
  for a in range(0,360,45): p.el(c+math.cos(math.radians(a))*4,c+math.sin(math.radians(a))*4,.75,.75,WHITE)
@smooth("paper",26,(2,3))
def paper(p,c,r):
  p.rc(c-8,c-6,c+8,c+6,(240,236,222)); p.rc(c-8,c+4.8,c+8,c+6,(190,184,174)); p.rc(c+6.8,c-6,c+8,c+6,(206,200,188)); p.rc(c-6.4,c-4.4,c+5.4,c-2.4,(60,54,70)); p.rc(c-6.4,c-1,c-1,c+3.4,(120,140,170))
  for y in(-1,1,3): p.rc(c+.6,c+y,c+5.4,c+y+.9,(150,146,150))
# ---- animals (prototype drawings, unchanged) ---------------------------------------------------------------------
def rat(rot=0): return shad(rat_top(rot),1,1),12,12
def pigeon(fly,rot=0): return shad(pig_top(rot,fly),*((4,6) if fly else (1,2))),13,13
