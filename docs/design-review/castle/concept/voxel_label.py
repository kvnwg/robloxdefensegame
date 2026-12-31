# labels for the stills, the health bar and captions for the clip
import glob, json, sys
from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/opentype/inter/'; font=lambda s,b=1: ImageFont.truetype(F+('InterDisplay-ExtraBold.otf' if b else 'Inter-Medium.otf'),s)
INK,PAPER,SAND='#1b1410','#fff6e0','#f0d9a8'
def tag(g,x,y,t,d='',size=30,to=None):
    f1,f2=font(size),font(int(size*.7),0); w=max(g.textlength(t,f1),g.textlength(d,f2))+size*1.4; h=size*(2.55 if d else 1.75)
    if to:
        cx=max(x,min(to[0],x+w)); cy=max(y,min(to[1],y+h)); g.line((cx,cy,*to),fill=INK,width=9); g.line((cx,cy,*to),fill=PAPER,width=4); g.ellipse((to[0]-9,to[1]-9,to[0]+9,to[1]+9),fill=PAPER,outline=INK,width=4)
    g.rounded_rectangle((x,y,x+w,y+h),14,fill=INK); g.text((x+size*.7,y+size*.28),t,font=f1,fill=PAPER)
    if d: g.text((x+size*.7,y+size*1.45),d,font=f2,fill=SAND)
if sys.argv[1]=='stills':
    o=Image.new('RGB',(2010,1000),INK)
    for i,(p,t,d) in enumerate([('l1.jpg','1. Drag it close','Green means it fits. It turns by itself to line up'),('l2.jpg','2. It clicks on','Flush to the side, or on top. Any style fits any other')]):
        im=Image.open(p); tag(ImageDraw.Draw(im),26,880,t,d,36); o.paste(im,(i*1010,0))
    o.save('latch.jpg',quality=88)
    im=Image.open('in.jpg'); g=ImageDraw.Draw(im)
    for a in json.load(open('labels.json')): tag(g,*a[0],a[1],a[2],30,a[3])
    im.save('inside.jpg',quality=88)
else:
    left=dict((round(k*20),v) for f in glob.glob('clip/left*.json') for k,v in json.load(open(f)))
    for n in sorted(left):
        t,l=n/20,left[n]; im=Image.open(f'clip/{n:04d}.jpg'); g=ImageDraw.Draw(im); W,H=im.size
        cap=('The wall takes hits','Cubes break off where it is hit') if t<7.3 else ('5% left: still in the way','Nobody gets past the last row of cubes') if t<9.3 else ('Gone: now they can move on','') if t<11.8 else ('Wave over: it builds itself back up','')
        if t>=1.2: tag(g,24,H-(98 if cap[1] else 74),cap[0],cap[1],30)
        x,y,w,h=W-324,28,300,34; g.rounded_rectangle((x-6,y-6,x+w+6,y+h+6),14,fill=INK)
        if l>.004: g.rounded_rectangle((x,y,x+max(14,w*l),y+h),9,fill='#57c84d' if l>.5 else '#f2b63a' if l>.2 else '#e5483b')
        s=f'WALL {round(l*100)}%'; f=font(22); g.text((x+w/2-g.textlength(s,f)/2,y+3),s,font=f,fill=PAPER,stroke_width=3,stroke_fill=INK); im.save(f'clip/c{n:04d}.png')
