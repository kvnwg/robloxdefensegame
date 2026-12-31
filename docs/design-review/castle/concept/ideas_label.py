# the turret idea sheets: python3 ideas_label.py
from PIL import Image, ImageDraw
import sys; sys.argv=['x','none']
from PIL import ImageFont
F='/usr/share/fonts/opentype/inter/'; font=lambda s,b=1: ImageFont.truetype(F+('InterDisplay-ExtraBold.otf' if b else 'Inter-Medium.otf'),s)
INK,PAPER,SAND='#1b1410','#fff6e0','#f0d9a8'
S=[('titan','1  Castle Giant','Stick arms on a tower and it wakes up and punches'),('junk','2  Junk Cannon','Shoots the items you roll and don\'t want'),('dice','3  Dice Thrower','Rolls a 5: five explosions. Rolls a 1: oh no'),('dragon','4  Dragon Egg','Keep the egg safe. It grows up during the run'),('train','5  Ghost Train','Comes out of your wall and runs over the lane'),('human','6  Human Cannonball','Climb in. YOU are the ammo'),
('disco','7  Disco Ball','The beat drops and every monster has to dance'),('cat','8  Giant Cat','Swats monsters off your wall. When it feels like it'),('pinball','9  Pinball Cannon','The ball never stops. Your walls are the table'),('moon','10  Moon Winch','Winds all night, then pulls the moon down on them'),('fish','11  The Fisherman','Hooks the biggest one, reels it up, lets go'),('snow','12  Snowball Roller','Rolls up monsters and gets bigger with each one')]
for k in (0,1):
    o=Image.new('RGB',(1620,3*772+4),INK)
    for i,(n,t,d) in enumerate(S[k*6:k*6+6]):
        im=Image.open(f'i_{n}.jpg'); x,y=5+(i%2)*810,5+(i//2)*772; o.paste(im,(x,y)); g=ImageDraw.Draw(o); g.rectangle((x,y+640,x+800,y+767),fill=INK); g.text((x+22,y+650),t,font=font(40),fill=PAPER); g.text((x+22,y+704),d,font=font(28,0),fill=SAND)
    o.save(f'ideas-{k+1}.jpg',quality=88)
