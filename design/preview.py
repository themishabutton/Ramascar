from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import re
def read(name):return Image.open('design/sprites/'+name+'.png').convert('RGBA')
canvas=Image.new('RGBA',(1080,868),'#101929')
d=ImageDraw.Draw(canvas)
def text(x,y,t,size,color='#eef6ff',anchor='la'):
    d.text((x,y),t,font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',size),fill=color,anchor=anchor)
text(32,23,'Field guide',32)
text(1044,37,'LOCAL SPRITES    /    19 DEC 2026',14,'#74ddff','ra')
groups=['city port factory defense sam silo artillery airfield railgun warship','attack retreat boat atom hydrogen mirv troops alliance donate betray','gold star crown leaderboard skull shop users target globe eye','play exit close check help settings music_on music_off clock rifle']
for j,line in enumerate(groups):
    for i,n in enumerate(line.split()):
        x=32+i*102;y=86+j*119
        d.rounded_rectangle((x,y,x+94,y+111),12,fill='#223651')
        canvas.alpha_composite(read(n),(x+7,y+3))
        text(x+47,y+84,n.replace('_',' ').title(),12,'#d4e3f6','ma')
text(32,590,'Countryballs',22)
for j,(code,mood) in enumerate(zip('ch br jp gb us de fr ca in'.split(),'neutral angry happy sad smug scared dead neutral happy'.split())):
    for a,line in enumerate(re.findall(r'"([a-z ]+)"',Path('src/shared/Assets/CountryballFlags.luau').read_text())):
        if code not in line.split():continue
        k=line.split().index(code);u=k%8*64+3;v=k//8*64+3
        ball=read('flags'+str(a+1)).crop((u,v,u+58,v+58)).resize((92,92))
        x=39+j*114;y=636
        canvas.alpha_composite(ball,(x,y))
        canvas.alpha_composite(read(mood).resize((76,76)),(x+8,y))
        if code=='ca':canvas.alpha_composite(read('helmet').resize((88,88)),(x+2,y-31))
text(32,766,'Structures at map scale',18)
for j,n in enumerate(groups[0].split()[:9]):
    x=34+j*48;canvas.alpha_composite(read(n).resize((30,30)),(x,802))
    d.rounded_rectangle((x+7,835,x+25,837),2,fill='#6ef5eb')
text(541,766,'Explosion sequence',18)
canvas.alpha_composite(read('battlefx').crop((0,0,720,60)).resize((509,43)),(535,794))
canvas.convert('RGB').save('../../RoEmpire-Local-Art-preview.png')
