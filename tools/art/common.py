"""Helpers shared by the sprite modules: baked shadows, 5x7 lettering on supersampled canvases, the RUSH logo."""
import os
from art import *
from font57 import F
HERE=os.path.dirname(os.path.abspath(__file__))
SHADOW=(16,12,30)
WHITE=(252,248,236); CREAM=(248,242,228); RED=(232,60,46); STEEL=(190,194,202); GREY=(150,150,164); DARK=(40,36,50); BROWN=(120,80,56); CARD=(212,160,104); GOLD=(240,200,80)

def shad(s,dx,dy,a=95):
  """Bake a hard shadow, offset down-right, under a finished sprite."""
  o=Image.new("RGBA",(s.width+dx,s.height+dy),(0,0,0,0)); m=Image.new("RGBA",s.size,SHADOW+(0,))
  m.putalpha(s.getchannel("A").point(lambda v:v*a//255)); o.paste(m,(dx,dy)); o.alpha_composite(s,(0,0)); return o
def letters(p,s,cx,cy,px,col,turn=0):
  """Write s in 5x7 letters centred on cx,cy; px = size of one font pixel. turn = quarter turns clockwise."""
  w=len(s)*6-1
  for n,ch in enumerate(s):
    for j,row in enumerate(F.get(ch,"00 00 00 00 00 00 00").split()):
      for i in range(5):
        if int(row,16)>>(4-i)&1:
          x,y=(n*6+i+.5-w/2)*px,(j+.5-3.5)*px
          for _ in range(turn): x,y=-y,x
          p.rc(cx+x-px/2,cy+y-px/2,cx+x+px/2,cy+y+px/2,col)
def logo(p,x,y,w=20,h=8,col=WHITE):
  """The RUSH lid logo with its top-left corner at x,y."""
  m=Image.open(os.path.join(HERE,"rush_logo.png")).resize((int(w*S),int(h*S)))
  p.im.paste(Image.new("RGBA",m.size,p.c(col)),(int(x*S),int(y*S)),m)
def lid(p,a,b,x,y,col,e=2.4):
  """A box seen from above: lit top edge, shaded bottom and back edge."""
  p.rc(a,b,x,y,col); p.rc(a,b,x,b+e,mul(col,1.3)); p.rc(a,y-e,x,y,mul(col,.7)); p.rc(a,b,a+2,y,mul(col,.7))
def star(p,x,y,r,col,k=.45,n=5,turn=-90):
  p.pg([(x+(r if i%2==0 else r*k)*math.cos(math.radians(turn+i*180/n)),y+(r if i%2==0 else r*k)*math.sin(math.radians(turn+i*180/n))) for i in range(n*2)],col)
