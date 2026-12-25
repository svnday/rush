"""BMFont output: the 5x7 body face with matching lower case, and a bold 14 px display face grown from the same rows."""
import numpy as np
from PIL import Image
from font57 import F
# lower case and the rest of ASCII: nine rows, the last two hang below the baseline
LOW={'a':'00 00 0E 01 0F 11 0F','b':'10 10 1E 11 11 11 1E','c':'00 00 0E 11 10 11 0E','d':'01 01 0F 11 11 11 0F','e':'00 00 0E 11 1F 10 0E','f':'06 08 1C 08 08 08 08',
'g':'00 00 0F 11 11 11 0F 01 0E','h':'10 10 1E 11 11 11 11','i':'04 00 0C 04 04 04 0E','j':'02 00 06 02 02 02 02 12 0C','k':'10 10 12 14 18 14 12','l':'0C 04 04 04 04 04 0E','m':'00 00 1A 15 15 15 15',
'n':'00 00 1E 11 11 11 11','o':'00 00 0E 11 11 11 0E','p':'00 00 1E 11 11 11 1E 10 10','q':'00 00 0F 11 11 11 0F 01 01','r':'00 00 16 19 10 10 10','s':'00 00 0F 10 0E 01 1E','t':'08 08 1C 08 08 09 06',
'u':'00 00 11 11 11 11 0F','v':'00 00 11 11 11 0A 04','w':'00 00 11 11 15 15 0A','x':'00 00 11 0A 04 0A 11','y':'00 00 11 11 11 11 0F 01 0E','z':'00 00 1F 02 04 08 1F',
'"':'0A 0A 0A 00 00 00 00','#':'0A 0A 1F 0A 1F 0A 0A','%':'18 19 02 04 08 13 03','&':'0C 12 14 08 15 12 0D','*':'00 04 15 0E 15 04 00',';':'00 0C 0C 00 0C 04 08','=':'00 00 1F 00 1F 00 00','@':'0E 11 17 15 17 10 0E',
'[':'0E 08 08 08 08 08 0E','\\':'00 10 08 04 02 01 00',']':'0E 02 02 02 02 02 0E','^':'04 0A 11 00 00 00 00','_':'00 00 00 00 00 00 1F','`':'08 04 02 00 00 00 00','{':'06 04 04 08 04 04 06','|':'04 04 04 04 04 04 04','}':'0C 04 04 02 04 04 0C','~':'00 00 08 15 02 00 00',
'\u2019':'0C 04 08 00 00 00 00','\u2018':'04 08 0C 00 00 00 00','\u201c':'0A 14 1E 00 00 00 00','\u201d':'0F 05 0A 00 00 00 00','\u2013':'00 00 00 0E 00 00 00','\u2014':'00 00 00 1F 00 00 00','\u2026':'00 00 00 00 00 15 15','\u2022':'00 00 0E 0E 0E 00 00','\u00d7':'00 11 0A 04 0A 11 00','\u00e9':'02 04 0E 11 1F 10 0E','\u00c9':'02 04 1F 10 1E 10 1F'}
GLYPHS={**F,**LOW,' ':'00'}
def rows(ch):
  g=[int(r,16) for r in GLYPHS[ch].split()]; g+=[0]*(9-len(g)); return np.array([[r>>(4-i)&1 for i in range(5)] for r in g],bool)
def grow(m):
  """Scale2x (keeps diagonals smooth), then thicken every stroke one pixel to the right."""
  q=np.pad(m,1); up,dn,lf,rt=q[:-2,1:-1],q[2:,1:-1],q[1:-1,:-2],q[1:-1,2:]; o=np.zeros((m.shape[0]*2,m.shape[1]*2+1),bool); e=m
  o[0::2,0:-1:2]=np.where((lf==up)&(up!=rt)&(lf!=dn),lf,e); o[0::2,1:-1:2]=np.where((up==rt)&(up!=lf)&(rt!=dn),rt,e)
  o[1::2,0:-1:2]=np.where((lf==dn)&(lf!=up)&(dn!=rt),lf,e); o[1::2,1:-1:2]=np.where((dn==rt)&(lf!=dn)&(up!=rt),rt,e)
  o[:,1:]|=o[:,:-1].copy(); return o
def write(path,name,face,shape,advance,line,base,size):
  """White glyphs on clear, plus the text .fnt. Glyph cells are fixed-width so numbers never jitter."""
  chars=sorted(GLYPHS,key=ord); cells=[shape(rows(c)) for c in chars]; h,w=cells[0].shape; n=16; H=-(-len(chars)//n)*(h+1)+1; W=n*(w+1)+1
  a=np.zeros((H,W,4),np.uint8); a[...,:3]=255; out=[]
  for i,(c,m) in enumerate(zip(chars,cells)): x,y=i%n*(w+1)+1,i//n*(h+1)+1; a[y:y+h,x:x+w,3]=m*255; out.append(f"char id={ord(c)} x={x} y={y} width={w} height={h} xoffset=0 yoffset={base-h*7//9} xadvance={advance} page=0 chnl=15")
  Image.fromarray(a,"RGBA").save(f"{path}/{name}.png",optimize=True)
  head=[f'info face="{face}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=0',f"common lineHeight={line} base={base} scaleW={W} scaleH={H} pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4",f'page id=0 file="{name}.png"',f"chars count={len(chars)}"]
  open(f"{path}/{name}.fnt","w").write("\n".join(head+out)+"\n"); return W,H
def build(path): return write(path,"font","RUSH",lambda m:m,6,11,8,8),write(path,"fontbig","RUSH Display",grow,13,20,16,16)
