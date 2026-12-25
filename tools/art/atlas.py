import json, re, inspect, base64, io
import top
from top import *
# leg-mirrored variants
src=inspect.getsource(top.courier_top).split("\n"); out=[]
on=False
for l in src:
  if "# pedals, legs" in l: on=True
  if "# bars" in l: on=False
  if on and "p.ln" in l: l=re.sub(r"cy([-+])([\d.]+)",lambda m:f"cy{m[1]}{m[2]}*k",l)
  out.append(l)
code="\n".join(out).replace("def courier_top(","def courier2(").replace('logo="RUSH")','logo="RUSH",k=1)'); exec(code)
ps=inspect.getsource(top.ped_top).replace("def ped_top(kind,rng,rot=0)","def ped2(kind,rng,rot=0,k=1)")
ps=ps.replace("else: p.ln([(c,c-3),(c+5,c-3)],3.2,(56,62,96)); p.el(c+6,c-3,2,1.7,sh); p.ln([(c,c+3),(c-5,c+3)],3.2,(56,62,96)); p.el(c-6,c+3,2,1.7,sh)",
 "else: p.ln([(c,c-3*k),(c+5,c-3*k)],3.2,(56,62,96)); p.el(c+6,c-3*k,2,1.7,sh); p.ln([(c,c+3*k),(c-5,c+3*k)],3.2,(56,62,96)); p.el(c-6,c+3*k,2,1.7,sh)"); assert "3*k" in ps; exec(ps)
def shad(s,dx,dy,a=95):
  W,H=s.size; o=Image.new("RGBA",(W+dx,H+dy),(0,0,0,0)); m=Image.new("RGBA",s.size,(16,12,30,0)); m.putalpha(s.getchannel("A").point(lambda v:a if v else 0)); o.paste(m,(dx,dy)); o.alpha_composite(s,(0,0)); return o
spr=[]
def add(n,s,ax,ay):
  b=s.getbbox(); spr.append((n,s.crop(b),ax-b[0],ay-b[1]))
for v,kw in dict(road=dict(),trail=dict(bike="trail"),rival=dict(jacket=(70,150,120),bagc=(60,180,90),skin=(134,88,62),frame=(230,120,60),helmet=(90,94,120),logo=None)).items():
  for st,k in((0,1),(1,-1)):
    for a in range(32): add(f"{v}{st}_{a}",shad(courier2(rot=-a*11.25,k=k,**kw),4,5),64,64)
kinds=["walk","tourist","phone","coffee","shop","pack","walk","tourist","phone","walk","shop","coffee"]
for i,kd in enumerate(kinds):
  for a in range(16):
    for st,k in((0,1),(1,-1)): add(f"p{i}_{st}_{a}",shad(ped2(kd,random.Random(i*7+2),-a*22.5,k),2,3),20,20)
    add(f"p{i}_2_{a}",shad(ped2("shove",random.Random(i*7+2),-a*22.5),2,3),20,20)
for i,(c,t,v) in enumerate([((240,190,50),1,0),((92,138,204),0,0),((232,232,228),0,1),((196,72,72),0,0),((108,164,128),0,0)]):
  for a in range(4): add(f"c{i}_{a}",shad(car_top(c,bool(t),rot=-a*90,van=bool(v)),4,5),56,56)
for a in range(8):
  add(f"rat_{a}",shad(rat_top(-a*45),1,1),12,12); add(f"pg_{a}",shad(pig_top(-a*45),1,2),13,13); add(f"pf_{a}",shad(pig_top(-a*45,True),4,6),13,13)
# decor drawn with the mockup helpers
sc=open('scene2.py').read(); g=dict(globals())
def grab(name):
  m=re.search(rf"^def {name}\(.*?(?=^\S)",sc,re.S|re.M); return m[0]
g['R']=None
pre="import math\n"+grab("dark")+grab("tower")+grab("ac")+grab("sky")+grab("garden")+grab("hatch")+grab("tree")+grab("hyd")+grab("trash")+grab("brolly")
def deco(call,w,h,ax,ay,name,seed=1):
  ns=dict(g); ns['r']=random.Random(seed); ns['im']=Image.new("RGBA",(w,h),(0,0,0,0)); ns['d']=ImageDraw.Draw(ns['im'])
  ns['R']=lambda a,b,c,e,f,o=None: ns['d'].rectangle([a,b,c,e],fill=f,outline=o)
  exec(pre,ns); exec(call,ns); add(name,ns['im'],ax,ay)
deco("tower(20,20)",50,50,20,20,"tower");deco("ac(4,4)",40,40,4,4,"ac");deco("sky(4,4)",40,40,4,4,"sky");deco("garden(4,4,56,30)",80,50,4,4,"garden");deco("hatch(4,4)",30,30,4,4,"hatch")
for i in range(3): deco("tree(30,30)",70,70,30,30,f"tree{i}",i+3)
deco("hyd(12,12)",30,30,12,12,"hyd");deco("trash(4,4)",40,40,4,4,"trash");deco("brolly(30,30)",80,70,30,30,"cart")
# font
for ch in range(33,127):
  im=Image.new("RGBA",(10,14),(0,0,0,0)); ImageDraw.Draw(im).text((1,1),chr(ch),font=font,fill=(255,255,255,255)); 
  spr.append((f"f{ch}",im.crop((1,1,8,13)),0,0))
W=1400; x=y=rh=0; pos={}
for n,s,ax,ay in sorted(spr,key=lambda t:-t[1].height):
  if x+s.width+1>W: x=0; y+=rh+1; rh=0
  pos[n]=[x,y,s.width,s.height,ax,ay]; rh=max(rh,s.height); x+=s.width+1
A=Image.new("RGBA",(W,y+rh),(0,0,0,0))
for n,s,_,_ in spr: A.paste(s,tuple(pos[n][:2]))
A.save("game/atlas.png",optimize=True); json.dump(pos,open("game/atlas.json","w"),separators=(",",":")); print(A.size,len(spr))
