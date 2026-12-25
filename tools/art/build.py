#!/usr/bin/env python3
"""Regenerate every generated image in assets/:  python3 tools/art/build.py [--only player|sprites|font] [--out dir]
Rotations are drawn natively: the supersampled canvas is turned first, then shrunk to art pixels."""
import argparse, json, os, time
from multiprocessing import Pool
from PIL import Image
import riders, people, vehicles, props, icons, fonts
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
turn=lambda a,n: -a*360/n          # step a of n, clockwise on screen, as PIL's counter-clockwise degrees
ITEMS="""bell shove whistle bagel news coffee airhorn subway trafficcop everything sunday bodega_special
loudspeaker elbow hivis basket thermos narrow brakes helmet skitch knobby suspension reinforced slick bigbag hotbag rack trailer sandwich
heart bolt box clock tip star lock wrench cross bodega radio""".split()
PROP_NAMES="""tower ac sky garden hatch tree0 tree1 tree2 tree3 bush hyd trash cart halal bench planter fountain statue rock0 rock1 rock2 dumpster newsbox subway
bikedock cone barrel sawhorse pothole0 pothole1 steam0 steam1 steam2 steam3 manhole crate rubble0 rubble1 coffee_spill0 coffee_spill1 bagel paper drain crane solar pool""".split()
VEHICLES="taxi blue van red green suv cop_car bus truck".split()
WALKERS="sprinter king squeegee mascot walker".split()

def player_jobs():
  for r,look in enumerate(riders.RIDERS):
    for b in("road","trail"):
      for g in("cube","big","hot","rack"):
        for s in(0,1):
          for a in range(32): yield f"r{r}_{b}_{g}_{s}_{a}",riders.courier,dict(bike=b,bag=g,k=1-2*s,rot=turn(a,32),**look)
  for a in range(32): yield f"trailer_{a}",riders.trailer,dict(rot=turn(a,32))
def sprite_jobs():
  for a in range(32):
    t=turn(a,32)
    for s in(0,1):
      for n,look in riders.RIVALS.items(): yield f"{n}{s}_{a}",riders.courier,dict(k=1-2*s,rot=t,rival=True,**look)
      yield f"ebike{s}_{a}",riders.ebike,dict(k=1-2*s,rot=t)
    for n in VEHICLES: yield f"{n}_{a}",vehicles.vehicle,dict(name=n,rot=t)
    for n in("taxi","blue","suv"): yield f"{n}_door_{a}",vehicles.vehicle,dict(name=n,rot=t,door=True)
    for v in(0,1): yield f"float{v}_{a}",vehicles.float_,dict(v=v,rot=t)
  for a in range(16):
    t=turn(a,16); yield f"reader_{a}",people.reader,dict(rot=t)
    for f in(0,1,2):     # frame 2 = shoved, for everyone who can be bumped
      for i in range(20): yield f"p{i}_{f}_{a}",people.ped,dict(i=i,f=f,rot=t)
      for v in range(4):
        for n in("cheer","march","protest","riot"): yield f"{n}{v}_{f}_{a}",getattr(people,n),dict(v=v,f=f,rot=t)
      for n in["cop"]+WALKERS: yield f"{n}_{f}_{a}",getattr(people,n),dict(f=f,rot=t)
      if f<2:
        for v in range(3): yield f"dog{v}_{f}_{a}",people.dog,dict(v=v,f=f,rot=t)
  for a in range(8): t=turn(a,8); yield f"rat_{a}",props.rat,dict(rot=t); yield f"pg_{a}",props.pigeon,dict(fly=False,rot=t); yield f"pf_{a}",props.pigeon,dict(fly=True,rot=t)
  for n in PROP_NAMES: yield n,prop,dict(name=n)
  for n in ITEMS: yield f"i_{n}",icons.render,dict(name=n)
def prop(name): return props.PROPS[name]()

def expected():
  """Every name docs/SPEC.md promises, written out separately from the job lists above."""
  P={f"r{r}_{b}_{g}_{s}_{a}" for r in range(4) for b in("road","trail") for g in("cube","big","hot","rack") for s in(0,1) for a in range(32)}|{f"trailer_{a}" for a in range(32)}
  E={f"{n}{s}_{a}" for n in("rival","rivalb","rivalc","ebike") for s in(0,1) for a in range(32)}|{f"float{v}_{a}" for v in(0,1) for a in range(32)}
  E|={f"p{i}_{f}_{a}" for i in range(20) for f in range(3) for a in range(16)}|{f"{n}{v}_{f}_{a}" for n in("cheer","march","protest","riot") for v in range(4) for f in(0,1) for a in range(16)}
  E|={f"reader_{a}" for a in range(16)}|{f"cop_{f}_{a}" for f in(0,1) for a in range(16)}|{f"{n}_{f}_{a}" for n in WALKERS for f in range(3) for a in range(16)}|{f"dog{v}_{f}_{a}" for v in range(3) for f in(0,1) for a in range(16)}
  E|={f"{n}_{a}" for n in VEHICLES+["taxi_door","blue_door","suv_door"] for a in range(32)}|{f"{n}_{a}" for n in("rat","pg","pf") for a in range(8)}|set(PROP_NAMES)|{"i_"+n for n in ITEMS}
  return P,E

def run(job):
  n,fn,kw=job; im,ax,ay=fn(**kw)
  if n.startswith("i_"): assert im.size==(20,20); return n,im,0,0
  b=im.getbbox(); clipped=min(b[0],b[1],im.width-b[2],im.height-b[3])<1 and not n.startswith("steam")
  if clipped: print("CLIPPED by its canvas:",n,b,im.size,flush=True)
  return n,im.crop(b),ax-b[0],ay-b[1]
def pack(sprites,path,W=4096):
  """Shelf packing, tallest first, one clear pixel between sprites."""
  x=y=shelf=0; pos={}
  for n,s,ax,ay in sorted(sprites,key=lambda t:(-t[1].height,t[0])):
    if x+s.width+1>W: x=0; y+=shelf+1; shelf=0
    pos[n]=[x,y,s.width,s.height,ax,ay]; shelf=max(shelf,s.height); x+=s.width+1
  sheet=Image.new("RGBA",(W,y+shelf),(0,0,0,0))
  for n,s,_,_ in sprites: sheet.paste(s,tuple(pos[n][:2]))
  assert sheet.height<=4096,f"{path} is {sheet.size}, over 4096"
  sheet.save(path+".png",optimize=True); json.dump(pos,open(path+".json","w"),separators=(",",":")); return sheet.size
def main():
  ap=argparse.ArgumentParser(); ap.add_argument("--out",default=os.path.join(ROOT,"assets")); ap.add_argument("--only"); o=ap.parse_args(); os.makedirs(o.out,exist_ok=True); t=time.time()
  with Pool() as pool:
    for name,jobs,want in zip(("player","sprites"),(player_jobs,sprite_jobs),expected()):
      if o.only and o.only!=name: continue
      done=pool.map(run,list(jobs()),chunksize=16); names=[d[0] for d in done]
      assert len(names)==len(set(names)) and not want-set(names),sorted(want-set(names))[:20]
      print(name,pack(done,os.path.join(o.out,name)),len(done),"sprites",f"{time.time()-t:.0f}s",flush=True)
  if o.only in(None,"font"): print("fonts",fonts.build(o.out))
if __name__=="__main__": main()
