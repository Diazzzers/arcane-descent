"""Original handmade pixel sprites and sound effects; run with Python + Pillow.
All artwork and sounds are procedurally generated for ARCANE DESCENT.
"""
from PIL import Image, ImageDraw
from pathlib import Path
import wave, math, random

ROOT=Path(__file__).resolve().parents[1]
SPR=ROOT/'assets'/'sprites'
SND=ROOT/'assets'/'sounds'
SPR.mkdir(parents=True,exist_ok=True)
SND.mkdir(parents=True,exist_ok=True)

# 32x32 RGBA image with no interpolated edges (Godot imports nearest-neighbor).
def canvas(sz=32):
    img=Image.new('RGBA',(sz,sz),(0,0,0,0))
    return img, ImageDraw.Draw(img)

def polygon(d,pts,fill,outline='#0c1220',width=1):
    d.polygon(pts,fill=fill)
    if outline: d.line(pts+[pts[0]],fill=outline,width=width,joint='curve')

def save(img,name):
    img.save(SPR/(name+'.png'))

img,d=canvas()
# boots, black shoulder outline, cobalt robe and amber accents
polygon(d,[(9,23),(8,29),(13,30),(15,26)],'#25314d')
polygon(d,[(19,23),(18,29),(23,30),(24,25)],'#25314d')
polygon(d,[(7,12),(12,10),(20,10),(25,13),(28,27),(25,30),(6,30),(4,27)],'#22365f')
polygon(d,[(12,13),(19,12),(23,20),(25,29),(12,29),(10,22)],'#32518a',None)
d.line([(15,16),(15,28)],fill='#5f7fbe',width=2)
d.polygon([(5,15),(9,13),(11,17),(7,22)],fill='#24334a')
d.polygon([(22,15),(26,13),(28,19),(24,21)],fill='#344977')
d.rectangle((12,21,21,22),fill='#e9b66c')
# fiery amber hood
polygon(d,[(9,13),(9,7),(11,3),(15,2),(21,4),(24,8),(23,14),(20,18),(12,18)],'#bf713c')
polygon(d,[(11,10),(12,5),(19,5),(21,11),(19,16),(13,16)],'#f7c998',None)
d.rectangle((13,12,14,13),fill='#20212c')
d.rectangle((18,12,19,13),fill='#20212c')
d.line([(8,8),(11,5),(15,4),(21,6)],fill='#ffc16c',width=2)
# staff and ember flame
d.line([(26,24),(28,4)],fill='#a8bac5',width=2)
d.polygon([(24,6),(26,2),(27,4),(29,0),(31,7),(28,10)],fill='#ff6c21')
d.polygon([(26,6),(28,3),(29,7),(27,9)],fill='#ffe397')
save(img,'mage')

img,d=canvas()
d.ellipse((5,13,28,29),fill='#122c2e')
polygon(d,[(3,24),(5,17),(10,11),(17,8),(24,13),(29,20),(29,27),(24,30),(8,30)],'#2eac89')
polygon(d,[(8,18),(12,13),(19,12),(23,16),(25,24),(12,26)],'#63d8a4',None)
d.rectangle((10,17,12,20),fill='#072c31')
d.rectangle((20,17,22,20),fill='#072c31')
d.rectangle((11,24,20,25),fill='#147c70')
d.rectangle((7,27,10,29),fill='#2eac89')
d.rectangle((23,27,27,29),fill='#2eac89')
d.rectangle((12,13,18,14),fill='#a6f3bc')
save(img,'slime')

img,d=canvas()
polygon(d,[(6,22),(6,13),(10,7),(14,5),(21,6),(26,12),(27,23),(29,29),(23,26),(19,30),(15,26),(9,29),(3,26)],'#6b69b9')
polygon(d,[(10,13),(13,9),(20,9),(24,14),(23,22),(16,25),(9,21)],'#a3a0ec',None)
d.rectangle((11,15,14,17),fill='#fcdda1')
d.rectangle((20,15,23,17),fill='#fcdda1')
d.polygon([(13,21),(18,19),(20,22)],fill='#62518e')
d.rectangle((5,22,8,24),fill='#c3a5ff')
d.rectangle((24,22,27,24),fill='#c3a5ff')
save(img,'wraith')

img,d=canvas()
polygon(d,[(8,12),(12,7),(19,7),(24,11),(27,26),(24,29),(7,29),(5,26)],'#682e4c')
polygon(d,[(10,11),(11,4),(16,2),(22,5),(25,12),(22,19),(10,18)],'#b84f57')
polygon(d,[(12,11),(14,9),(20,9),(22,13),(19,19),(13,18)],'#15182b',None)
d.rectangle((13,13,15,14),fill='#ffbf64')
d.rectangle((19,13,21,14),fill='#ffbf64')
d.line([(6,23),(7,12)],fill='#d9a773',width=2)
d.ellipse((4,10,9,15),fill='#f3aa5e',outline='#6e3b3b',width=1)
d.line([(14,22),(21,22)],fill='#ffbf7f',width=1)
d.line([(9,25),(22,25)],fill='#d87771',width=1)
save(img,'cultist')

img,d=canvas(64)
# Boss Ash Guardian, volcanic stone armor with horns and burning heart.
polygon(d,[(16,25),(9,14),(6,2),(20,13),(23,23)],'#594451',width=2)
polygon(d,[(45,24),(51,13),(57,2),(58,19),(51,31)],'#594451',width=2)
polygon(d,[(6,32),(11,21),(23,17),(41,17),(53,21),(59,34),(53,48),(44,51),(20,51),(11,46)],'#4b485a',width=2)
polygon(d,[(21,19),(29,11),(37,12),(45,21),(43,37),(23,37)],'#786170',width=2)
polygon(d,[(24,26),(32,21),(40,25),(42,35),(33,42),(23,35)],'#392b40',width=2)
d.polygon([(22,29),(26,27),(28,31),(25,33)],fill='#ffc05a')
d.polygon([(38,28),(42,27),(41,32),(37,33)],fill='#ffc05a')
d.line([(21,37),(29,33),(34,35),(43,33)],fill='#e16e47',width=2)
# pauldrons and chunky fists
polygon(d,[(8,27),(17,25),(22,33),(19,42),(8,43),(4,35)],'#696074',width=2)
polygon(d,[(45,33),(52,25),(61,30),(60,43),(48,44)],'#696074',width=2)
polygon(d,[(3,40),(13,38),(16,47),(10,54),(2,50)],'#a36b55',width=2)
polygon(d,[(49,42),(59,38),(63,48),(56,55),(48,50)],'#a36b55',width=2)
polygon(d,[(21,39),(44,39),(47,55),(39,61),(25,61),(17,54)],'#534d62',width=2)
d.polygon([(27,44),(34,40),(40,44),(39,49),(33,54),(26,49)],fill='#e96c33')
d.polygon([(30,44),(34,42),(38,45),(36,50),(32,51)],fill='#ffd17d')
d.line([(19,26),(24,23),(29,25)],fill='#e78959',width=2)
d.line([(40,24),(45,22),(48,26)],fill='#e78959',width=2)
d.line([(25,53),(23,59)],fill='#ec8d59',width=2)
d.line([(40,54),(42,60)],fill='#ec8d59',width=2)
save(img,'boss')

# Project icon. Pixel-perfect upscaled character over a fiery halo.
icon=Image.new('RGBA',(128,128),'#101827')
ia=ImageDraw.Draw(icon)
ia.ellipse((13,13,115,115),fill='#533042',outline='#ed8f4f',width=5)
ia.ellipse((26,26,102,102),outline='#f5ac64',width=2)
icon.alpha_composite(img.resize((90,90),Image.Resampling.NEAREST),(19,19))
icon.save(ROOT/'assets'/'icon.png')

random.seed(8)
SAMPLE_RATE=22050

def wav(name,duration,make_sample):
    n=round(SAMPLE_RATE*duration)
    samples=[]
    for i in range(n):
        t=i/SAMPLE_RATE
        val=max(-1.0,min(1.0,make_sample(t,duration)))
        samples.append(round(val*32767*.55).to_bytes(2,'little',signed=True))
    with wave.open(str(SND/(name+'.wav')),'wb') as output:
        output.setnchannels(1);output.setsampwidth(2);output.setframerate(SAMPLE_RATE)
        output.writeframes(b''.join(samples))

def noise():
    return random.uniform(-1.0,1.0)

def fire(t,T):
    fade=(1-t/T)**2
    return fade*(.35*math.sin(2*math.pi*(600-420*t/T)*t)+.16*noise())

def hands(t,T):
    fade=(1-t/T)**1.2
    return fade*(.4*math.sin(2*math.pi*(160+80*t/T)*t)+.23*noise())

def charge(t,T):
    fade=.35+.65*t/T
    return fade*.32*math.sin(2*math.pi*(120+520*t*t/T**2)*t)

def boom(t,T):
    fade=(1-t/T)**2.8
    return fade*(.60*math.sin(2*math.pi*(110-75*t/T)*t)+.32*noise())

def dash(t,T):
    fade=(1-t/T)**2
    return fade*(.25*math.sin(2*math.pi*(800-550*t/T)*t)+.17*noise())

def up(t,T):
    fade=(1-t/T)**1.6
    f=[392,494,588,784][min(3,int(t/T*4))]
    return .4*fade*(math.sin(2*math.pi*f*t)+.4*math.sin(2*math.pi*2*f*t))

def down(t,T):
    return .3*(1-t/T)**2*(math.sin(2*math.pi*(320-220*t/T)*t)+.22*noise())

def boss(t,T):
    return .45*(1-t/T)*(math.sin(2*math.pi*72*t)+.2*math.sin(2*math.pi*88*t))

def victory(t,T):
    f=[294,370,440,587][min(3,int(t/T*4))]
    return .3*(1-t/T)**0.4*(math.sin(2*math.pi*f*t)+.4*math.sin(2*math.pi*1.5*f*t))

for name,length,fn in [('fire',.15,fire),('hands',.38,hands),('meteor_charge',.72,charge),('meteor',.64,boom),('dash',.23,dash),('upgrade',.52,up),('enemy_down',.26,down),('boss',.78,boss),('victory',1.05,victory)]:
    wav(name,length,fn)
print('Generated sprites:',[p.name for p in SPR.glob('*.png')])
print('Generated sounds:',[p.name for p in SND.glob('*.wav')])
