"""Everyone on foot, seen from straight above and facing right: hair, hats, shoulders, whatever they carry. No faces.
Frames: 0 and 1 are the two walking (or gesturing) steps, 2 is shoved off balance."""
from common import *
TOPS=[(206,74,78),(74,134,196),(96,170,110),(150,96,180),(232,232,226),(226,150,60),(84,90,124)]
HAIR=[(56,40,46),(120,74,44),(222,180,96),(84,72,78),(56,40,46)]
SHOE=(60,50,62); JEANS=(56,62,96)
WALK_BACK=[(-3,8.6)]; WALK_FWD=[(4,8.6)]; FLUNG=[(6,13)]

def look(seed):
  """Same three random picks as the prototype, so the first twelve pedestrians stay who they were."""
  r=random.Random(seed); return dict(sk=r.choice(SK),top=r.choice(TOPS),hair=r.choice(HAIR))
class Fig:
  """A person centred on a canvas of n pixels. Offsets are from the centre: +x ahead, +y to their right."""
  def __init__(s,n,sk,top,hair,pants=JEANS,shoe=SHOE,dx=0):
    s.p=P(n,n); s.n=n; s.y=n/2; s.x=n/2+dx; s.sk,s.top,s.hair,s.pants,s.shoe=sk,top,hair,pants,shoe; s.sleeve=mul(top,.85)
  def el(s,x,y,rx,ry,c): s.p.el(s.x+x,s.y+y,rx,ry,c)
  def rc(s,a,b,x,y,c): s.p.rc(s.x+a,s.y+b,s.x+x,s.y+y,c)
  def ln(s,pts,w,c): s.p.ln([(s.x+x,s.y+y) for x,y in pts],w,c)
  def pg(s,pts,c): s.p.pg([(s.x+x,s.y+y) for x,y in pts],c)
  def legs(s,f,step=5):
    if f==2:
      s.ln([(-7,-3),(-2,-3)],3.4,s.pants); s.ln([(2,4),(7,5)],3.4,s.pants); s.el(8,5,2,1.8,s.shoe); s.el(-8,-3,2,1.8,s.shoe)
    else:
      for side,a in((-1,step),(1,-step)):
        if f: a=-a
        s.ln([(0,3*side),(a,3*side)],3.2,s.pants); s.el(a+math.copysign(1,a),3*side,2,1.7,s.shoe)
  def arm(s,side,pts,col=None,hand=None,w=3.2,start=(0,7)):
    q=[start]+list(pts); s.ln([(x,y*side) for x,y in q],w,col or s.sleeve)
    (a,b),(x,y)=q[-2:]; d=math.hypot(x-a,y-b) or 1; s.el(x+(x-a)/d*1.2,(y+(y-b)/d*1.2)*side,1.9,1.8,hand or s.sk)
  def arms(s,f,left=None,right=None):
    """Swing opposite the legs unless a hand is busy; fly out when shoved."""
    if f==2: s.arm(-1,FLUNG,s.top); s.arm(1,FLUNG,s.top); return
    s.arm(-1,left or (WALK_FWD if f else WALK_BACK)); s.arm(1,right or (WALK_BACK if f else WALK_FWD))
  def torso(s,rx=4.6,ry=8.2,shine=1.14): s.el(0,0,rx,ry,s.top); s.el(-1,0,rx-2,ry-2.6,mul(s.top,shine))
  def head(s,shine=1.4): s.el(2.6,0,3.4,3.2,s.sk); s.el(.4,0,4.5,4.6,s.hair); s.el(-.6,-1.2,1.8,1.6,mul(s.hair,shine))
  def done(s,rot,sh=(2,3)): return shad(s.p.out(rot),*sh),s.n//2,s.n//2

# ---- pedestrians -------------------------------------------------------------------------------------------------
KINDS=["walk","tourist","phone","coffee","shop","pack","walk","tourist","phone","walk","shop","coffee",
       "suit","suit2","zombie","headphones","cane","stroller","beats","zombie2"]
SUITS=dict(suit=dict(sk=SK[0],top=(62,70,108),hair=(120,74,44),pants=(48,54,88),shoe=(40,34,40)),
  suit2=dict(sk=SK[2],top=(128,130,146),hair=(56,40,46),pants=(100,102,120),shoe=(70,46,36)),
  zombie=dict(sk=SK[1],top=(244,130,160),hair=(56,40,46)), zombie2=dict(sk=SK[3],top=(120,206,190),hair=(222,180,96)),
  headphones=dict(sk=SK[1],top=(244,190,70),hair=(56,40,46)), beats=dict(sk=SK[0],top=(96,100,130),hair=(190,90,60)),
  cane=dict(sk=SK[0],top=(150,130,170),hair=(236,234,232),pants=(130,116,98)), stroller=dict(sk=SK[3],top=(96,170,160),hair=(120,74,44),dx=-7))
def ped(i,f=0,rot=0):
  kind=KINDS[i]; g=Fig(40,**(SUITS.get(kind) or look(i*7+2))); up=f!=2; g.legs(f,3.4 if kind in("cane","zombie","zombie2") else 5)
  if kind=="stroller":
    # hooded pram ahead of the parent; it keeps rolling when they stumble
    for x in(9,19):
      for s in(-1,1): g.rc(x-2,s*6.4-1.2,x+2,s*6.4+1.2,DARK)
    g.rc(6,-5.6,21,5.6,(226,96,120)); g.rc(15,-4.2,20,4.2,(250,226,200)); g.el(10,0,5,5.8,(196,70,100)); g.ln([(10,-5.4),(10,5.4)],.9,(240,150,170)); g.ln([(7,-4.6),(7,4.6)],.9,(240,150,170)); g.ln([(3.4,-5.6),(3.4,5.6)],1.4,(90,86,104))
    g.arms(f,[(3,6)],[(3,6)])
  elif kind=="phone": 
    g.arms(f,[(6,4),(8,1)],[(6,4),(8,1)])
    if up: g.rc(7,-2,12,2,(130,236,255))
  elif kind in("zombie","zombie2"):
    # phone in both hands, screen glow, the rest of the world gone
    g.arms(f,[(5,6),(9,2.6)],[(5,6),(9,2.6)])
    if up: g.rc(8,-3,14.4,3,DARK); g.rc(9,-2.2,13.6,2.2,(130,236,255)); g.rc(10,-1.2,12.6,-.4,(230,252,255))
    if kind=="zombie2": g.rc(-9,-10.6,-1,-7,(250,206,60)); g.rc(-9,-9.4,-1,-8.2,WHITE)
  elif kind=="cane":
    g.arms(f,None,[(5,8.4)])
    if up: g.ln([(5,8.6),(13,9.6)],1.5,(150,96,56)); g.ln([(6,6.6),(6,10.6)],1.8,(110,66,40)); g.el(13.4,9.6,1.2,1.2,DARK)
  elif kind in("coffee","beats"): g.arms(f,None,[(4,8.6)])
  elif kind in("shop","suit"): g.arms(f,None,[(3,8.6)])
  elif kind=="suit2": g.arms(f,[(4,8.6)],[(3,10),(1,5.6)])
  else: g.arms(f)
  g.torso()
  if kind in("suit","suit2"):
    g.pg([(2,-4.4),(5,0),(2,4.4)],WHITE); g.ln([(4,0),(6.6,0)],1.5,(214,70,70) if kind=="suit" else (70,130,210)); g.ln([(-4,0),(0,0)],.9,mul(g.top,.7))
  if kind=="suit" and up: g.rc(-3,9,9,13,(150,92,54)); g.rc(-3,9,9,10.2,(190,126,80)); g.rc(2,10.4,4,12,GOLD)
  if kind=="shop": g.rc(2,8,9,12,(230,104,146)); g.rc(2,9.6,9,10.6,(250,240,240))
  if kind in("coffee","beats") and up: g.el(6.6,8.6,2.4,2.4,(248,248,240)); g.el(6.6,8.6,1.3,1.3,BROWN)
  if kind=="pack": g.rc(-9,-5,-3,5,(70,140,120)); g.rc(-8,-2,-5,2,(120,190,160))
  g.head(1.4 if kind!="cane" else 1.06)
  if kind=="cane": g.el(-.4,0,2.2,2.4,g.sk)
  if kind=="tourist": g.el(.6,0,6.4,6.4,(240,230,200)); g.el(.4,0,3.8,3.8,(206,74,78)); g.el(.4,0,3.1,3.1,(248,240,216))
  if kind in("headphones","beats"):
    c=(236,72,96) if kind=="headphones" else (240,240,244); g.ln([(.6,-4.6),(.6,4.6)],1.9,c)
    for s in(-1,1): g.rc(-1.4,s*5.4-1.4,2.8,s*5.4+1.4,c); g.rc(-1.4,s*6.4-.5,2.8,s*6.4+.5,mul(c,.65))
  return g.done(rot)
def reader(rot=0):
  """Standing still behind a wide-open newspaper."""
  g=Fig(40,SK[1],(84,150,150),(84,72,78),dx=-4); g.legs(0,2); paper=(240,236,222)
  g.arm(-1,[(5,10),(8,9.4)]); g.arm(1,[(5,10),(8,9.4)]); g.torso(); g.head()
  g.pg([(7,-11),(17,-12.4),(18,0),(8,0)],paper); g.pg([(8,0),(18,0),(17,12.4),(7,11)],mul(paper,.9)); g.ln([(8,0),(18,0)],1,(170,164,160))
  for s in(-1,1):
    g.rc(9,min(s*2,s*10),11,max(s*2,s*10),(90,86,96) if s<0 else (150,146,150))
    for x in(12.4,14.6): g.rc(x,min(s*2,s*10),x+.9,max(s*2,s*10),(150,146,150))
    g.el(8,s*10,1.8,1.6,g.sk)
  g.rc(12,3,16,8,(120,130,150)); return g.done(rot)

# ---- crowds ------------------------------------------------------------------------------------------------------
def cheer(v,f=0,rot=0):
  g=Fig(48,SK[v],[(74,134,196),(226,150,60),(96,170,110),(206,74,120)][v],HAIR[(v+1)%4]); g.legs(f,2 if f<2 else 5)
  a,b=([(3,11),(7,14)],[(5,9),(11,9)]) if f==0 else ([(5,9),(11,9)],[(3,11),(7,14)]) if f==1 else (FLUNG,FLUNG)
  g.arm(-1,a,g.top); g.arm(1,b,g.top); (x,y)=b[-1]; g.torso()
  if v==0: g.ln([(x,y),(x+1.6,y)],4,(250,206,60)); g.ln([(x+1,y),(x+6,y+1)],2,(250,206,60))              # foam finger
  if v==1: g.pg([(x+1,y-1),(x+8,y+1.6),(x+1,y+4)],(236,72,96)); g.ln([(x,y-2),(x+1,y+5)],1.1,CREAM)        # pennant
  if v==2:
    for s,(q,w) in((-1,a[-1]),(1,b[-1])): star(g.p,g.x+q+2,g.y+s*w,4.6,(250,206,60),.62,7); g.el(q+2,s*w,1.6,1.6,WHITE)  # pom-poms
  g.head()
  if v==3: g.el(.6,0,5,5,(70,110,190)); g.el(5,0,2.2,3.6,(50,84,150)); g.el(.4,0,1,1,WHITE)                # ball cap
  return g.done(rot)
def march(v,f=0,rot=0):
  """Parade band in blue and gold: 0 bass drum, 1 sousaphone, 2 drum major with baton, 3 colour guard."""
  g=Fig(72,SK[v],(226,232,240) if v==2 else (58,92,180),HAIR[0],pants=(236,236,240),shoe=(240,240,244)); g.legs(f); s=1 if f==0 else -1; gold=(246,200,70)
  if f==2: g.arms(2)
  elif v==0:
    g.arm(-1,[(6,11.6)]); g.arm(1,[(6,11.6)]); g.rc(5,-9,16,9,(214,60,70)); g.rc(5,-10,16,-7.6,CREAM); g.rc(5,7.6,16,10,CREAM)
    for y in(-4.4,0,4.4): g.rc(5,y-.7,16,y+.7,gold)
    for q in(-1,1): t=13 if q==s else 11; g.ln([(7,q*13),(11,q*t)],1.3,(150,96,56)); g.el(11.6,q*t,2,2,WHITE)
  elif v==1: g.arm(-1,[(5,8),(6,4)]); g.arm(1,[(5,8),(6,4)])
  elif v==2:
    g.arm(-1,[(-1,9),(1,12)]); g.arm(1,[(5,9),(9,8)]); a=s*.5; dx,dy=math.cos(a)*11,math.sin(a)*11; g.ln([(11-dx,8-dy),(11+dx,8+dy)],1.6,(214,216,226)); g.el(11+dx,8+dy,2.6,2.6,gold); g.el(11-dx,8-dy,1.6,1.6,gold); g.el(10.4,8,1.9,1.8,WHITE)
  else: g.arm(-1,[(6,5),(8,2)]); g.arm(1,[(6,5),(8,2)])
  g.torso()
  for y in(-6.4,6.4): g.ln([(-1.6,y),(1.6,y)],2.2,gold)
  g.ln([(-3,-5),(3,5)],1.3,WHITE if v!=2 else (206,60,70))
  if v==1:   # the bell opens forward over the player's head
    if f<2: g.p.ring(g.x-1,g.y,8.2,2.4,(206,150,50)); g.ln([(5,-5),(10,-6)],3,(206,150,50)); g.el(13,-6,6.6,7.4,gold); g.el(14,-6,4.8,5.6,(206,150,50)); g.el(14.6,-6,2.6,3.2,(130,84,40)); g.el(11,-9.6,1.2,1.2,(255,240,170))
  # shako from above: peak, crown, plume
  h=(226,232,240) if v!=2 else (206,60,70); g.el(4,0,2.8,4,DARK); g.el(.4,0,4.9,4.9,h); g.el(.4,0,3.4,3.4,mul(h,.86)); g.ln([(-1.6,0),(3,0)],2.4,(236,72,96) if v!=2 else WHITE)
  if v==3:
    g.ln([(8,3),(9,-2),(10,-24)],1.6,(214,184,120)); w=1.4*s; y=-23
    for i,c in enumerate([(70,120,200),WHITE,(250,150,50)]): g.pg([(9-i*7,y+(w if i%2 else 0)),(9-i*7-7,y+(0 if i%2 else w)),(9-i*7-7,y+14+(0 if i%2 else w)),(9-i*7,y+14+(w if i%2 else 0))],c)
    g.el(10,-24.6,1.8,1.8,gold)
  return g.done(rot)
def protest(v,f=0,rot=0):
  """Placards tipped back, so the slogan side faces the sky."""
  g=Fig(64,SK[(v+1)%4],TOPS[(v*2+1)%7],HAIR[v],dx=-5); g.legs(f,3); t=0 if f==0 else 2 if f==1 else 5; board=[WHITE,(250,206,60),(250,170,190),(150,214,240)][v]
  if f==2: g.arm(-1,FLUNG,g.top)
  else: g.arm(-1,[(5,8.6),(8,4)] if v%2 else ([(4,11),(8,12)] if f else [(6,10),(11,9)]),g.top)
  g.arm(1,[(5,6),(8,1.6)],g.top); g.torso(); g.head(); g.ln([(5,.6),(13+t,.6)],1.7,(176,124,76)); g.el(8.6,1,1.9,1.8,g.sk)
  x0=11+t; g.rc(x0,-11,x0+12,11,board); g.rc(x0,-11,x0+1.4,11,mul(board,.8)); cx=x0+6.6
  if v==0: [g.rc(x0+3+i*3,-8+(i==2)*3,x0+4.6+i*3,8-(i==2)*3,(206,60,60) if i==0 else (70,64,84)) for i in range(3)]
  if v==1: letters(g.p,"BOO",g.x+cx,g.y,1.12,(60,50,62),3)
  if v==2: g.el(cx+1.4,-2.4,3,3,(214,50,70)); g.el(cx+1.4,2.4,3,3,(214,50,70)); g.pg([(cx+.4,-5.2),(cx+.4,5.2),(cx-4.4,0)],(214,50,70))
  if v==3: letters(g.p,"HEY",g.x+cx,g.y,1.12,(196,50,60),3)
  return g.done(rot)
def riot(v,f=0,rot=0):
  """Hoods up, moving fast, arms everywhere. Props are silly rather than dangerous."""
  g=Fig(60,SK[v],[(74,70,98),(120,52,66),(66,96,84),(96,84,130)][v],(0,0,0),pants=(46,46,66)); g.legs(f,6); hood=mul(g.top,1.4)
  a,b=([(6,11),(12,10)],[(-2,12),(-6,14)]) if f==0 else ([(-2,12),(-6,14)],[(6,11),(12,10)]) if f==1 else (FLUNG,FLUNG)
  g.arm(-1,a,g.top,w=3.8); g.arm(1,b,g.top,w=3.8); g.torso(5,8.8,1.1); x,y=b[-1]
  if v==1: x+=2; g.rc(x-4,y-4,x+4,y+4,(214,96,40)); g.el(x,y,3.4,3.4,(250,130,50)); g.el(x,y,2.2,2.2,WHITE); g.el(x,y,1.1,1.1,(250,130,50))   # traffic cone
  if v==2: x,y=a[-1]; g.el(x+1,-y,6,6,(150,156,170)); g.p.ring(g.x+x+1,g.y-y,4.4,.9,(110,114,130)); g.el(x+1,-y,1.6,1.6,(90,94,110))      # bin lid
  if v==3: g.ln([(x-2,y),(x+5,y+1)],2,(176,124,76)); g.rc(x+3,y-3.6,x+8,y+4,WHITE); g.rc(x+4.4,y-2,x+6,y+2.4,(206,60,60))                 # snapped placard
  g.el(-.2,0,6,6,INK); g.el(3.4,0,2.8,3.2,(36,30,44)); g.pg([(5,-3.4),(5,3.4),(-1,5.4),(-7,0),(-1,-5.4)],hood); g.el(.2,0,4.9,5,hood); g.ln([(-5.4,0),(3.6,0)],1,mul(g.top,.7)); g.ln([(3.8,-3),(4.6,0),(3.8,3)],1.3,mul(g.top,.7))
  if v in(0,2): g.el(6,0,1.4,2.2,(226,80,70) if v==0 else (240,200,80))
  return g.done(rot)
def cop(f=0,rot=0):
  """Traffic cop: navy uniform, lime vest, white gloves, peaked cap."""
  g=Fig(48,SK[3],(58,70,124),HAIR[0],pants=(44,52,92),shoe=DARK); g.legs(f,2 if f<2 else 5); W=(250,250,250); lime=(206,240,70)
  a,b=([(7,8),(13,7)],[(1,13),(2,16)]) if f==0 else ([(1,13),(2,16)],[(7,8),(13,7)]) if f==1 else (FLUNG,FLUNG)
  for s,q in((-1,a),(1,b)): g.arm(s,q,g.top,W,3.6); x,y=q[-1]; g.el(x+1,s*(y+.4),2.8,2.6,W)
  g.el(0,0,5.4,9.6,lime)
  for y in(-7,7): g.ln([(-3,y),(3,y)],1.5,(150,156,172))
  g.el(4.2,0,2.7,4,(34,32,46)); g.el(.2,0,4.9,5.1,(64,82,150)); g.el(-.2,0,3.4,3.6,(92,114,190)); g.el(4,0,1.4,1.4,GOLD); return g.done(rot)

# ---- street characters -------------------------------------------------------------------------------------------
def sprinter(f=0,rot=0):
  """Late for everything: full stride, singlet, race bib, headband."""
  g=Fig(44,SK[2],(240,80,140),HAIR[0],pants=SK[2],shoe=(130,240,120)); g.legs(f,9 if f<2 else 5); g.ln([(-2.4,-3),(2.4,-3)],4,(60,70,120)); g.ln([(-2.4,3),(2.4,3)],4,(60,70,120))
  g.sleeve=g.sk; fwd,back=[(3,9.6),(9,7)],[(-5,9.6),(-8,7)]
  if f==2: g.arm(-1,FLUNG,g.sk); g.arm(1,FLUNG,g.sk)
  else: g.arm(-1,fwd if f else back); g.arm(1,back if f else fwd)
  g.torso(4.4,7); g.rc(-4,-3.4,-.6,3.4,WHITE); g.head(); g.ln([(2.4,-3.6),(3.4,0),(2.4,3.6)],1.6,(250,240,120)); g.ln([(-3.4,-1),(-6.4,-2.4)],1.8,g.hair); return g.done(rot)
def king(f=0,rot=0):
  """The cart king: a person leaning into a shopping cart stacked with bags of cans."""
  g=Fig(84,SK[1],(126,104,74),(84,72,78),pants=(80,72,70),dx=-20); g.legs(f,4); g.arm(-1,[(6,8)] if f<2 else FLUNG); g.arm(1,[(6,8)] if f<2 else FLUNG); wire=(186,190,204)
  g.ln([(9,-9),(9,9)],2.2,(224,70,60))
  for x in(14,38):
    for s in(-1,1): g.rc(x-2,s*11-1.4,x+2,s*11+1.4,DARK)
  g.rc(10,-10,42,10,wire); g.rc(11.4,-8.6,40.6,8.6,(120,124,140))
  for x in range(14,41,4): g.rc(x,-8.6,x+.8,8.6,wire)
  j=.8 if f==1 else 0
  # overflowing bags, a rolled carpet and a pigeon-proof blue tarp
  for x,y,r,c in((17.4,-6,5,(70,66,92)),(18,5.4,5.4,(84,150,214)),(35,-5.4,5.2,(84,150,214)),(34.6,5.6,5.2,(232,232,228)),(26.6,0,6.4,(74,172,150))):
    g.el(x+j,y,r,r*.92,mul(c,.78)); g.el(x+j-.7,y-.9,r-1.4,r*.92-1.4,c); g.ln([(x+j-2.4,y-2.4),(x+j+.8,y-3.2)],1.2,mul(c,1.35)); g.el(x+j+.4,y+.4,1.3,1.3,mul(c,.6))
  for x,y,c in((33,4,(226,80,70)),(36,7,(250,200,70)),(33,8,(96,170,110)),(16,8,(226,80,70)),(20,5,(250,200,70)),(36,-7,(240,240,244)),(33,-4,(226,80,70))): g.ln([(x+j,y),(x+j+1.6,y+.6)],1.8,c)
  g.torso(5.4,9); g.head(); g.el(.4,0,5,5,(196,80,60)); g.el(.4,0,3.4,3.4,(220,110,80)); g.el(.4,0,1.7,1.7,CREAM); return g.done(rot,(3,4))
def squeegee(f=0,rot=0):
  g=Fig(60,SK[2],(80,150,170),HAIR[0],pants=(90,84,80)); g.legs(f,3 if f<2 else 5); y=5 if f==0 else 9
  if f==2: g.arm(-1,FLUNG); g.arm(1,FLUNG); g.ln([(6,13),(16,10)],1.6,(250,200,70)); g.ln([(15,4),(17.6,15)],2.6,DARK)
  else:
    g.arm(1,[(6,y),(9,y)]); g.ln([(8,y),(16,y)],1.7,(250,200,70)); g.rc(16,y-7,19,y+7,(60,56,72)); g.rc(18.4,y-7,20.4,y+7,(150,220,244)); g.arm(-1,[(1,9.4)])
  g.torso(); g.el(2,-13,4.8,4.8,(60,110,200)); g.el(2,-13,3.6,3.6,(170,226,244)); g.el(1,-14,1.4,1.2,WHITE); g.ln([(-2,-11),(6,-11)],1,(214,216,226))   # bucket
  g.head(); g.el(-.4,0,4.9,4.9,(250,170,60)); g.ln([(-2.6,-3),(1.6,3)],1.1,(200,110,40)); g.ln([(1.6,-3),(-2.6,3)],1.1,(200,110,40)); return g.done(rot)
def mascot(f=0,rot=0):
  """A photo-for-tips costume nobody can name: matted orange fur, purple patches, one ear up and one flopped."""
  g=Fig(56,SK[0],(240,140,50),(0,0,0),pants=(214,112,40),shoe=(130,76,170)); g.legs(f,4); o=(240,140,50); d=(208,104,36); u=(150,90,196); r=random.Random(5)
  a,b=([(3,14),(6,16)],[(5,11),(10,12)]) if f==0 else ([(5,11),(10,12)],[(3,14),(6,16)]) if f==1 else ([(8,13),(11,15)],[(8,13),(11,15)])
  for s,q in((-1,a),(1,b)): g.arm(s,q,o,u,5.2); x,y=q[-1]; g.el(x+1,s*y,3.6,3.4,u)
  g.ln([(-6,0),(-12,3 if f else -3)],3.4,u)
  def shag(x,y,rx,ry,n,c): g.pg([(x+math.cos(i*math.pi/n)*rx*(1 if i%2 else .84)*r.uniform(.94,1.06),y+math.sin(i*math.pi/n)*ry*(1 if i%2 else .84)*r.uniform(.94,1.06)) for i in range(n*2)],c)
  shag(-1,0,8.6,12,15,d); shag(-1,0,7,10.4,13,o); g.el(-3,7,2.4,2.6,u)
  g.pg([(0,-7),(3,-7),(1,-15)],u); g.pg([(-1,6),(3,7),(-6,14),(-8,11)],u)           # ears: up, flopped
  shag(1.6,0,9.4,9.4,16,d); shag(1.4,0,8.2,8.2,15,(250,160,70)); g.el(-1.6,-3,2.6,2.2,u); g.el(3.6,4,1.9,1.7,u); g.el(8.6,0,2.4,3,(250,226,190))
  for x,y in((-3,3),(1,0),(4,-4),(0,5)): g.ln([(x,y),(x-1.8,y+.8)],.9,d)
  return g.done(rot,(3,4))
def walker(f=0,rot=0):
  """Dog walker: a fistful of leashes in front (the game draws the leash lines), treat pouch on the belt."""
  g=Fig(40,SK[3],(232,232,226),(190,90,60),pants=(90,130,90)); g.legs(f); g.arms(f,[(6,6),(9,3)],[(6,6),(9,3)])
  if f<2:
    for y,c in((-3.6,(226,80,70)),(0,(80,170,230)),(3.6,(250,200,70))): g.ln([(9.6,y*.3),(14,y)],1.3,c)
    g.el(9.6,0,2,2.2,g.sk)
  g.torso(); g.ln([(-3,-5),(3,5)],1.4,(70,130,120)); g.rc(-5,5,-1,9,(70,130,120)); g.head(); g.el(.6,0,5,5,(70,150,120)); g.el(5.4,0,2.4,3.8,(50,116,92)); g.el(-4.4,0,2,1.6,g.hair); return g.done(rot)
DOGS=[dict(c=(226,164,84),e=(186,120,54),L=8,W=3.6,tail=5),(dict(c=(120,74,50),e=(80,48,38),L=8.4,W=2.4,tail=4)),dict(c=(246,244,238),e=(66,58,72),L=6,W=3.7,tail=3)]
def dog(v,f=0,rot=0):
  """0 golden retriever, 1 dachshund, 2 small patched terrier."""
  q=DOGS[v]; p=P(36,36); c=18; L,W,col=q["L"],q["W"],q["c"]; k=1 if f==0 else -1
  for x,s in((L*.55,1),(L*.55,-1),(-L*.6,1),(-L*.6,-1)): t=x+k*s*(1 if x>0 else -1)*1.8; p.ln([(c+x,c+s*W*.6),(c+t,c+s*(W+.1))],1.9,mul(col,.8) if v!=2 else col)
  p.ln([(c-L+1,c),(c-L-q["tail"]*.6,c+k*1.4),(c-L-q["tail"],c+k*2.6)],2 if v!=1 else 1.4,col); p.el(c,c,L,W,col); p.el(c-1,c-.8,L-2.6,W-1.6,mul(col,1.16))
  if v==2: p.el(c-2,c+.8,2.6,2,q["e"])
  p.ln([(c+L*.62,c-W*.8),(c+L*.62,c+W*.8)],1.5,[(226,70,70),(90,200,120),(70,140,230)][v])
  x=c+L+1; p.el(x+3.6,c,2.9,1.5,mul(col,1.16)); p.el(x,c,3.4,3.4,mul(col,1.08))
  for s in(-1,1): p.ln([(x-.4,c+s*3),(x-2,c+s*(5 if v!=2 else 4.4))],2.6,q["e"])
  p.el(x+5.6,c,1,1,INK); return shad(p.out(rot),1,2),18,18
