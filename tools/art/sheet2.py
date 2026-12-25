from top import *
W,H=640,290; im=Image.new("RGBA",(W,H),(38,33,54,255)); d=ImageDraw.Draw(im)
text(d,14,8,"THE COURIER FROM ABOVE: SAME RIDER, DIFFERENT RUN",(255,220,90))
cards=[("STARTING BIKE","road","sling","One small package.","Quick on pavement."),("RACER","road","cube","Hot food, short clock.","Weaves through traffic."),("TRAIL CUTTER","trail","cube","Lots, parks, trails.","Knobby tires, suspension."),("HAULER: CARGO RACK","road","rack","Large orders.","Wider, harder to steer."),("HAULER: TRAILER","road","trailer","Biggest payouts.","Very wide, slow to turn.")]
r=random.Random(5)
for (n,b,g,l1,l2),(x,y) in zip(cards,[(12,24),(220,24),(428,24),(116,156),(324,156)]):
  g0=(122,96,66) if b=="trail" else (56,122,88)
  d.rectangle([x,y,x+200,y+124],fill=(62,56,80),outline=(206,170,96)); d.rectangle([x+1,y+20,x+199,y+82],fill=g0)
  for i in range(260): d.point((r.randint(x+1,x+199),r.randint(y+20,y+82)),fill=mul(g0,r.choice([.86,1.14])))
  if b=="trail":
    for i in range(26): a,c=r.randint(x+4,x+196),r.choice([r.randint(y+22,y+30),r.randint(y+72,y+80)]); d.ellipse([a-3,c-2,a+3,c+2],fill=r.choice([(74,140,84),(58,112,74)]))
  else: d.line([x+1,y+24,x+199,y+24],fill=(232,228,216)); d.line([x+1,y+78,x+199,y+78],fill=(232,228,216))
  s=courier_top(b,g); m=Image.new("RGBA",s.size,(16,12,30,0)); m.putalpha(s.getchannel("A").point(lambda v:110 if v else 0)); cx=x+30+(8 if g=="trailer" else 0); im.alpha_composite(m,(cx+5,y-13+6)); im.alpha_composite(s,(cx,y-13)); d=ImageDraw.Draw(im)
  text(d,x+8,y+5,n,(255,220,90)); text(d,x+8,y+90,l1); text(d,x+8,y+104,l2,(190,184,204))
im.convert("RGB").resize((W*3,H*3),0).save("courier-builds-v2.png")
