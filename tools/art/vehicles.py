"""Cars, bus, truck and parade floats, roofs only, facing right. Body size (length, width) is in BODY."""
from common import *
GLASS=(56,72,102); GLINT=(128,160,190)
COLS=dict(taxi=(240,190,50),blue=(92,138,204),van=(232,232,228),red=(196,72,72),green=(108,164,128),suv=(98,96,128),cop_car=(238,240,244))
BODY=dict(taxi=(84,36),blue=(84,36),van=(96,36),red=(84,36),green=(84,36),suv=(90,38),cop_car=(84,36),bus=(150,44),truck=(120,42))
def lights(p,c,L,W,at=12):
  for s in(-1,1): p.rc(c+L-4,c+s*at-2.6,c+L,c+s*at+2.6,(255,246,190)); p.rc(c-L,c+s*at-2.6,c-L+2.4,c+s*at+2.6,(224,60,60))
def car(name,rot=0,door=False):
  p=P(128,128); c=64; col=COLS[name]; L,W=BODY[name][0]/2,BODY[name][1]/2; d,l,g=mul(col,.8),mul(col,1.14),GLASS; van=name=="van"
  if name=="cop_car": l=(250,250,250)
  for x in(-27,26):
    for s in(-1,1): p.rc(c+x-7,c+s*W-2,c+x+7,c+s*W+2,DARK)
  if door:   # driver's side front door swung out on its front hinge, seat showing in the gap
    p.pg([(c+7,c-W+1),(c+10,c-W+1),(c-1,c-W-17),(c-5,c-W-15.6)],col); p.ln([(c+5,c-W-1.6),(c-3,c-W-14.6)],1.4,g)
  p.pg([(c-L+3,c-W+1),(c-L,c-W+5),(c-L,c+W-5),(c-L+3,c+W-1),(c+L-6,c+W-1),(c+L,c+W-7),(c+L,c-W+7),(c+L-6,c-W+1)],col)
  p.rc(c-L+4,c-W+1,c+L-6,c-W+3,l); p.rc(c-L+4,c+W-3,c+L-6,c+W-1,d)
  if van:
    p.rc(c-L+2,c-W+3,c+20,c+W-3,l); p.rc(c-L+6,c-1,c+16,c+1,d); p.pg([(c+22,c-W+4),(c+31,c-W+6),(c+31,c+W-6),(c+22,c+W-4)],g)
  else:
    p.pg([(c+10,c-W+5),(c+20,c-W+3),(c+20,c+W-3),(c+10,c+W-5)],g); r=c-L+20; p.pg([(r,c-W+5),(r-8,c-W+4),(r-8,c+W-4),(r,c+W-5)],g)
    p.rc(r+2,c-W+3,c+9,c-W+5.4,g); p.rc(r+2,c+W-5.4,c+9,c+W-3,g); p.rc(r+1,c-W+6.4,c+9,c+W-6.4,l); p.pg([(c+13,c-9),(c+16,c-10),(c+16,c-2),(c+13,c-1)],GLINT)
    if name=="cop_car":
      for s in(-1,1): p.rc(c+22,c+s*13-3,c+L-6,c+s*13+3,(60,96,190))
      p.rc(c-L+4,c-W+3,c-L+10,c+W-3,(60,96,190))
    for s in(-1,1): p.ln([(c+24,c+s*8),(c+38,c+s*6)],.9,d)
  if door: p.rc(c-8,c-W+.6,c+7,c-W+6.6,(48,40,52)); p.rc(c-6,c-W+2.6,c+1,c-W+6.6,(110,84,80))
  lights(p,c,L,W)
  for s in(-1,1):
    if not(door and s<0): p.rc(c+9,c+s*(W+2)-1.4,c+13,c+s*(W+2)+1.4,d)
  if name=="taxi":
    p.rc(c-9,c-7,c-2,c+7,(255,250,224)); p.rc(c-7,c-4,c-4,c+4,(40,36,46))
    for i in range(6):
      for s in(-1,1):
        if not(door and s<0 and i>1): p.rc(c-20+i*5,c+s*(W-2)-(1 if i%2 else 0)-.6,c-17.6+i*5,c+s*(W-2)-(1 if i%2 else 0)+.6,(40,36,46))
  if name=="suv":
    for s in(-1,1): p.rc(c-22,c+s*9.6-.9,c+7,c+s*9.6+.9,(190,194,206))
    p.rc(c-10,c-6,c+4,c+6,GLASS); p.pg([(c-7,c-4),(c-4,c-5),(c-6,c+3),(c-9,c+3)],GLINT)
  if name=="cop_car":
    p.rc(c-4,c-11,c+3,c+11,(60,56,72)); p.rc(c-3,c-10,c+2,c-3,(236,60,70)); p.rc(c-3,c+3,c+2,c+10,(70,130,250)); p.rc(c-3,c-2,c+2,c+2,(250,250,250)); letters(p,"17",c-13,c,1.1,(60,96,190),1)
  return shad(p.out(rot),4,5),64,64
def bus(rot=0):
  p=P(188,188); c=94; L,W=75,22; col=(226,230,238); blue=(62,112,196)
  for x in(-48,44):
    for s in(-1,1): p.rc(c+x-9,c+s*W-1.8,c+x+9,c+s*W+1.8,DARK)
  for s in(-1,1): p.ln([(c+L-6,c+s*(W-3)),(c+L+3,c+s*(W+1))],2.2,(60,56,72))
  p.pg([(c-L,c-W+3),(c-L+3,c-W),(c+L-5,c-W),(c+L,c-W+6),(c+L,c+W-6),(c+L-5,c+W),(c-L+3,c+W),(c-L,c+W-3)],blue); p.rc(c-L+3,c-W,c+L-5,c-W+1.6,mul(blue,1.3)); p.rc(c-L+3,c+W-2,c+L-5,c+W,mul(blue,.75))
  p.rc(c-L+3,c-W+5,c+L-9,c+W-5,col); p.rc(c-L+3,c-W+5,c+L-9,c-W+7,WHITE); p.rc(c-L+3,c+W-7,c+L-9,c+W-5,mul(col,.84))
  p.pg([(c+L-7,c-W+4),(c+L-2,c-W+7),(c+L-2,c+W-7),(c+L-7,c+W-4)],GLASS); p.pg([(c+L-6,c-12),(c+L-3,c-11),(c+L-3,c-4),(c+L-6,c-3)],GLINT)
  for x in(-28,16):   # roof hatches
    p.rc(c+x-7,c-7,c+x+7,c+7,(168,174,188)); p.rc(c+x-5.6,c-5.6,c+x+5.6,c+5.6,(204,210,220))
  p.rc(c-66,c-12,c-42,c+12,(150,156,172))      # cooling unit with two fans
  for y in(-5.6,5.6): p.el(c-54,c+y,4.8,4.8,(86,90,106)); p.ln([(c-58,c+y),(c-50,c+y)],1,(170,176,190)); p.ln([(c-54,c+y-4),(c-54,c+y+4)],1,(170,176,190))
  letters(p,"M15",c-6,c,1.5,blue,1); letters(p,"4702",c+41,c,1.3,(96,102,124))
  lights(p,c,L,W,14); return shad(p.out(rot),6,8),94,94
def truck(rot=0):
  p=P(156,156); c=78; L,W=60,21; cab=(70,150,170); box=(238,232,216)
  for x in(-44,-30,42):
    for s in(-1,1): p.rc(c+x-6,c+s*W-2,c+x+6,c+s*W+1.6,DARK)
  p.rc(c+30,c-9,c+36,c+9,(80,76,94))
  p.pg([(c+34,c-W+2),(c+54,c-W+2),(c+L,c-W+7),(c+L,c+W-7),(c+54,c+W-2),(c+34,c+W-2)],cab); p.rc(c+34,c-W+2,c+54,c-W+4,mul(cab,1.25)); p.rc(c+34,c+W-4,c+54,c+W-2,mul(cab,.75))
  p.pg([(c+49,c-W+4),(c+55,c-W+6),(c+55,c+W-6),(c+49,c+W-4)],GLASS); p.pg([(c+50,c-10),(c+53,c-9),(c+53,c-3),(c+50,c-2)],GLINT); p.rc(c+37,c-10,c+45,c+10,mul(cab,1.16))
  for s in(-1,1): p.rc(c+46,c+s*(W+1)-1.6,c+50,c+s*(W+1)+1.6,(60,56,72))
  p.rc(c-L,c-W,c+32,c+W,box); p.rc(c-L,c-W,c+32,c-W+2.4,WHITE); p.rc(c-L,c+W-2.6,c+32,c+W,mul(box,.76)); p.rc(c-L,c-W,c-L+2,c+W,mul(box,.76))
  for x in range(-46,30,13): p.rc(c+x,c-W+2.4,c+x+1.2,c+W-2.6,mul(box,.88))
  p.rc(c-42,c-8,c+16,c+8,(250,150,50)); letters(p,"FRESH",c-13,c,1.7,WHITE)
  lights(p,c,L,W,13); return shad(p.out(rot),6,8),78,78
def vehicle(name,rot=0,door=False): return bus(rot) if name=="bus" else truck(rot) if name=="truck" else car(name,rot,door)

def balloon(p,x,y,c,r=5): p.el(x,y,r,r,c); p.el(x-r*.35,y-r*.35,r*.35,r*.35,mul(c,1.45) if min(c)>60 else WHITE)
def fan(p,x,y,top,hair,s):   # tiny performer waving from the deck
  p.ln([(x,y-4.6),(x+4,y-8)],2.6,top); p.ln([(x,y+4.6),(x+4,y+8)],2.6,top); p.el(x+5,y-8.6,1.6,1.6,s); p.el(x+5,y+8.6,1.6,1.6,s); p.el(x,y,3.6,6.4,top); p.el(x+1.6,y,2.7,2.6,s); p.el(x,y,3.4,3.5,hair)
def float_(v,rot=0):
  """Parade floats, 150x60: 0 a giant red apple, 1 a giant bagel with a coffee."""
  p=P(188,188); c=94; L,W=75,30; deck,trim=((92,74,156),(250,206,80)) if v==0 else ((44,140,150),(250,150,176)); r=random.Random(v+3)
  for x in range(-72,74,8):     # scalloped skirt
    for s in(-1,1): p.el(c+x,c+s*(W-3),4.6,4,trim if (x//8)%2 else WHITE)
  for y in range(-24,25,8):
    for s in(-1,1): p.el(c+s*(L-3),c+y,4,4.6,trim if (y//8)%2 else WHITE)
  p.rc(c-L+4,c-W+4,c+L-4,c+W-4,mul(deck,.8)); p.rc(c-L+6,c-W+6,c+L-6,c+W-6,deck)
  for i in range(46): x,y=r.uniform(-66,66),r.uniform(-21,21); p.rc(c+x,c+y,c+x+1.8,c+y+1.8,r.choice([(250,206,80),(240,110,150),(130,226,230),WHITE]))
  if v==0:
    for x in(-50,44): star(p,c+x,c,15,trim); star(p,c+x,c,10,mul(trim,1.1))
    p.el(c-2,c+2,25,23,(168,36,48)); p.el(c-3,c-6,20,17,(222,54,58)); p.el(c-3,c+8,20,16,(222,54,58)); p.el(c-3,c,22,21,(222,54,58)); p.el(c-9,c-10,7,5,(250,120,110)); p.el(c-11,c-12,3,2,(255,210,200))
    p.el(c-1,c,6.4,5.6,(150,32,46)); p.ln([(c-1,c),(c+8,c-5)],3.4,(110,70,44)); p.pg([(c+4,c-2),(c+13,c+2),(c+20,c+11),(c+10,c+10)],(92,176,88)); p.ln([(c+6,c),(c+17,c+9)],1,(56,122,70))
    fan(p,c+62,c-14,(250,150,60),(56,40,46),SK[1]); fan(p,c+62,c+14,(80,170,230),(222,180,96),SK[0])
  else:
    dough=(220,160,90); p.el(c-14,c,25,24,(170,108,56)); p.el(c-15,c-1,23,22,dough); p.el(c-18,c-5,17,15,(236,184,116)); p.el(c-15,c-1,15,14,dough); p.el(c-14,c,9.4,9,(150,92,48)); p.el(c-13.4,c+1,8,7.6,mul(deck,.7))
    for i in range(34): a=r.random()*6.28; k=r.uniform(12.6,21); x,y=c-15+math.cos(a)*k,c-1+math.sin(a)*k*.95; p.ln([(x,y),(x+1.4,y+.6)],1.4,WHITE if i%3 else (70,56,60))
    p.el(c+37,c,15,15,(226,222,212)); p.el(c+37,c,13.4,13.4,WHITE); p.el(c+37,c,11.6,11.6,BROWN); p.el(c+36,c-1,9,9,(150,102,70)); p.ln([(c+31,c-3),(c+35,c+2),(c+39,c-2),(c+42,c+2)],2,(236,214,180))
    fan(p,c+61,c-13,(240,110,150),(120,74,44),SK[2]); fan(p,c+61,c+13,(250,206,80),(56,40,46),SK[3]); fan(p,c-54,c,(150,96,200),(84,72,78),SK[1])
  for x,y,k in((-64,-20,0),(-57,-22,1),(-65,-12,2),(-64,20,1),(-57,22,2),(-65,12,0),(24,-22,2),(24,22,0)): balloon(p,c+x,c+y,[(240,80,110),(80,190,240),(250,206,80)][k])
  return shad(p.out(rot),5,7),94,94
