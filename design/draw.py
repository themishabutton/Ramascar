"""Draw the local game sprites. Run from Studio/ with Pillow, numpy, librsvg, Noto Color Emoji, libzstd."""
from pathlib import Path
import re, ctypes as C, math, base64, json, hashlib, io
import numpy as np
from PIL import Image, ImageFont, ImageDraw
from math import sin,cos,pi
here=Path('design')
out=here/'sprites'
out.mkdir(exist_ok=True)
assets=Path('src/shared/Assets')
def src(n):return (assets/(n+'.luau')).read_text()
def ids(n):return re.findall(r'rbxassetid://(\d+)',src(n))
def keys(n):return dict(re.findall(r'(\w+) = "rbxassetid://(\d+)"',src(n)))
def bind(l,n,rest,*args):
    fun=getattr(l,n);fun.restype=rest;fun.argtypes=args;return fun
ptr,I,S,Z=C.c_void_p,C.c_int,C.c_char_p,C.c_size_t
ca=C.CDLL("libcairo.so.2")
rs=C.CDLL("librsvg-2.so.2")
go=C.CDLL("libgobject-2.0.so.0")
cs=bind(ca,"cairo_image_surface_create",ptr,I,I,I)
cc=bind(ca,"cairo_create",ptr,ptr)
rv=bind(rs,"rsvg_handle_new_from_data",ptr,S,Z,ptr)
render=bind(rs,"rsvg_handle_render_cairo",I,ptr,ptr)
read=bind(ca,'cairo_image_surface_get_data',ptr,ptr)
def svg(body,w=80,h=80,v='0 0 100 100'):
    defs=''.join(f'<linearGradient id="{n}" x1="0%" y1="0%" x2="25%" y2="100%"><stop stop-color="#{a}"/><stop offset=".55" stop-color="#{b}"/><stop offset="1" stop-color="#{c}"/></linearGradient>' for n,a,b,c in [
        ('gold','fff6a8','ffc43e','e58016'),('ice','ffffff','d6e8fb','7595bc'),('sea','91faff','30c7fc','2276d1'),('red','ffb279','ff6046','cd2c4b'),('green','d7ff91','82db66','259e74'),('steel','b2ccdc','769abf','384f72'),('plum','decaff','ab80f5','7648c6')])
    s=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="{v}"><defs>{defs}</defs><g stroke="#101c35" stroke-width="5" stroke-linejoin="round" stroke-linecap="round">{body}</g></svg>'.encode()
    surf=cs(0,w,h);ct=cc(surf);handle=rv(s,len(s),None)
    assert handle and render(handle,ct),s
    data=C.string_at(read(surf),w*h*4)
    bind(go,'g_object_unref',None,ptr)(handle)
    bind(ca,'cairo_destroy',None,ptr)(ct)
    bind(ca,'cairo_surface_destroy',None,ptr)(surf)
    return Image.frombytes('RGBa',(w,h),data,'raw','BGRa').convert('RGBA')
K='#101c35';W='#ffffff';G='url(#gold)';R='url(#red)';B='url(#sea)';A='url(#ice)';V='url(#green)';P='url(#plum)';T='url(#steel)';N='none';Y='#ffce50';D='#58d8ff'
def p(s,f=A,w=5,c=K):return f'<path d="{s}" fill="{f}" stroke="{c}" stroke-width="{w}"/>'
def e(x,y,r,f=A,w=5,h=None,c=K):return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{h or r}" fill="{f}" stroke="{c}" stroke-width="{w}"/>'
def box(x,y,w,h,f=A,r=3,b=5):return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke-width="{b}"/>'
def line(s,c=K,w=5):return p(s,N,w,c)
def g(b,t):return f'<g transform="{t}">{b}</g>'
def star(x,y,r,f=G,w=4,n=5,ratio=.51):
    return p('M'+' '.join('%.2f,%.2f'%(x+r*(ratio if i%2 else 1)*sin(i*pi/n),y-r*(ratio if i%2 else 1)*cos(i*pi/n)) for i in range(n*2))+'Z',f,w)
def sticks(s,c=W,w=8):return line(s,K,w+8)+line(s,c,w)
def waves():return sticks('M8 82q10 8 21 0t21 0t21 0t21 0',D,7)
def helmet():return p('M11 59C10 -3 90 -3 89 59L96 67Q50 75 4 67Z',V)+line('M22 43Q26 26 43 24','#eafdc2',6)+p('M11 51H89V62H11Z','#45635c',3)+star(61,37,13,G,2)
def ship():return p('M5 54L94 48 79 75H20Z',T)+line('M21 64L73 61',W,4)+waves()
def rocket():return p('M38 64L25 83V61L38 43M62 64L75 83V61L62 43',R)+p('M37 69V32Q39 16 50 5Q61 16 63 32V69Z',A)+p('M37 30Q40 14 50 5Q61 16 63 30Z',R,4)+box(37,62,26,10,T,2,4)+p('M41 73Q38 85 50 96Q62 85 59 73Z',G,3)
def sword():return p('M44 64V17L50 3 57 17V64Z',A,4)+box(44,63,12,30,'#b96332',4,4)+box(29,60,42,10,G,3,4)+e(50,91,6,G,3)
def wheel(x,y):return e(x,y,12,T,5)+e(x,y,4,K,0)
def person(x,y,c):return g(box(16,54,68,35,c,16)+e(50,35,22,c),'translate(%d %d) scale(.69)'%(x,y))
def skull():return p('M28 72C-19 38 17 5 50 5S119 38 72 72V91H28Z',A)+e(32,47,11,K,0,13)+e(68,47,11,K,0,13)+p('M50 56L43 68H57Z',K,0)+line('M43 83V92M57 83V92',K,4)
art={}
art['city']=box(35,20,36,67,B)+line('M52 8V19')+box(8,44,32,43,A)+box(61,36,31,51,G)+''.join(box(x,y,6,8,K,1,0) for x,y0 in [(16,54),(27,54),(43,30),(54,30),(69,47),(80,47)] for y in range(y0,80,16))+line('M5 88H95',K,6)
art['factory']=p('M62 60L65 12H83L87 60Z',R)+line('M67 24H81',W,6)+p('M8 88V49L34 32V49L60 32V49H91V88Z',G)+''.join(box(x,61,12,16,B,2,3) for x in [18,43,68])
art['port']=e(50,19,12,G)+sticks('M50 32V85M27 42H73M14 59Q50 112 86 59','#e2f1ff',9)+p('M5 73V52L26 57Z M95 73V52L74 57Z',G,4)
art['defense']=p('M9 16Q31 20 50 5Q69 20 91 16V40Q90 73 50 95Q10 73 9 40Z',A)+p('M21 29L50 18 79 29Q78 65 50 81Q22 65 21 29Z',B,3)+star(50,46,20,G,3)
art['sam']=''.join(g(rocket(),f'translate({x} {y}) rotate(36 22 25) scale(.55)') for x,y in [(1,8),(25,12),(47,17)])+box(10,60,77,24,V,6)+wheel(26,80)+wheel(71,80)
art['silo']=g(rocket(),'translate(0 -1)')+box(12,60,76,29,T)+box(7,55,86,10,A)+line('M23 76H35M46 76H58M69 76H76',Y,6)
art['artillery']=sticks('M46 57L85 18','#7896aa',15)+g(box(74,6,18,26,T,2,4),'rotate(45 83 19)')+p('M9 70V53H28L37 38H59L66 64 85 70V80H9Z',V)+wheel(28,78)+wheel(67,78)
art['airfield']=g(p('M43 36V19Q50 -7 57 19V36L95 59V70L57 57V76L68 85V94L50 90 32 94V85L43 76V57L5 70V59Z',A)+line('M50 24V38','#21729e',5)+line('M18 55L18 62M82 55V62','#f44d35',5),'rotate(34 50 50)')
art['railgun']=p('M24 50L67 6 76 15 35 57 43 65 85 22 94 31 51 76Z',B)+line('M39 61L86 14',W,4)+box(8,68,66,19,T)+e(33,60,21,T)+e(33,60,10,B,3)
art['boat']=p('M43 6V52H11Z',G)+p('M51 17V51H86Z',A)+ship()
art['warship']=line('M48 11V31M22 47H7M67 41L89 33',K,7)+p('M14 54V41H32V25H59V36H78V52Z',A)+p('M48 8L71 15 48 22Z',R,3)+ship()
art['atom']=g(rocket(),'rotate(38 50 50)')+e(50,48,9,G,3)+e(50,48,3,K,0)
art['hydrogen']=e(50,50,42,P)+''.join(g(e(50,50,32,N,4,12,W),f'rotate({a} 50 50)') for a in (0,60,120))+e(50,50,8,G,3)
art['mirv']=''.join(g(rocket(),f'rotate({a} 50 93) translate(20 10) scale(.6 .88)') for a in [-31,31,0])
art['attack']=g(sword(),'rotate(-44 50 50)')+g(sword(),'rotate(44 50 50)')
art['retreat']=p('M8 45L48 9V31Q88 28 94 86Q77 58 48 62V82Z',R)
art['play']=p('M19 14Q19 6 29 10L88 44Q96 50 88 56L29 90Q19 95 19 84Z',V)+line('M29 40V24L48 35','#e3ffb0',5)
art['exit']=p('M48 10H9V90H48V72H27V28H48Z',A)+p('M39 40H62V22L96 50 62 78V60H39Z',R)
art['eye']=p('M4 50Q50 -17 96 50Q50 117 4 50Z',A)+e(50,50,23,B)+e(50,50,11,K,0)+e(43,42,6,W,0)
art['globe']=e(50,50,43,B)+p('M11 36L28 19 49 12 41 30 30 35 42 45 31 54 17 48ZM34 53L57 60 42 84 37 70ZM63 18L81 28 89 44 77 43 70 59 61 50 53 38Z',V,2)
art['gold']=e(50,50,43,G)+e(50,50,32,'#ea9423',3,c='#fff8af')+star(50,50,27,G,3)
art['star']=star(50,51,48,G,5)+line('M21 42L42 39 50 22','#fff9c1',5)
art['troops']=e(50,51,40,G)+e(35,65,11,W,4,15)+e(64,65,11,W,4,15)+g(helmet(),'translate(2 -6) scale(.96 .9)')
art['helmet']=g(helmet(),'translate(0 3) scale(1 1.32)')
art['rifle']=g(box(12,39,52,19,T)+box(63,43,32,9,T,1,4)+p('M6 38L29 41V54L6 65ZM38 57L53 55 56 74H44Z','#bc6a3c',4)+line('M62 36V29H40V37',K,5),'rotate(-56 50 50)')
art['clock']=e(50,50,43,B)+e(50,50,34,A,4)+line('M50 25V51L69 61',K,8)+e(50,50,6,R,3)
art['close']=e(50,50,42,R)+sticks('M32 32L68 68M32 68L68 32',W,10)
art['check']=e(50,50,42,V)+sticks('M25 51L43 69 76 32',W,10)
art['help']=e(50,50,42,B)+sticks('M32 37C32 11 80 16 67 42Q64 48 50 54V59',W,9)+e(50,75,7,W,3)
art['target']=e(50,50,36,R)+e(50,50,24,A,3)+e(50,50,12,R,3)+line('M50 4V22M50 78V96M4 50H22M78 50H96',K,7)
art['crown']=p('M6 23L30 44 50 11 70 44 94 23 82 83H18Z',G)+box(14,69,72,17,G,5)+p('M50 40L60 51 50 62 40 51Z',R,3)+''.join(e(x,y,6,G,3) for x,y in [(7,22),(50,10),(93,22)])
art['leaderboard']=box(6,49,29,41,A)+box(65,58,29,32,R)+box(34,36,32,54,G)+star(50,23,21,G,4)+line('M45 58L52 52V76',K,6)
art['users']=person(-2,9,B)+person(32,9,G)+person(15,28,A)
art['alliance']=g(e(50,31,17,G,8,26)+e(50,69,17,B,8,26)+line('M50 37V63',K,12)+line('M50 37V63',W,5),'rotate(45 50 50)')
art['shop']=box(9,24,82,62,'#b76435',9)+box(6,16,88,38,G,10)+box(16,19,12,66,T,3,4)+box(72,19,12,66,T,3,4)+box(37,41,26,26,G,4,4)+e(50,54,5,K,0)
art['music_on']=p('M27 67V21L81 8V67H69V31L40 38V73Z',P)+e(24,76,17,P,4,12)+e(66,66,17,P,4,12)
art['music_off']=art['music_on']+sticks('M15 15L85 85','#ff4e57',8)
art['settings']=''.join(g(box(40,5,20,90,T),f'rotate({a} 50 50)') for a in range(0,180,45))+e(50,50,34,A)+e(50,50,15,B)
art['skull']=skull()
art['betray']=g(sword(),'rotate(38 50 50)')+p('M14 50L52 61 44 81 5 70Z',R)+line('M22 14L29 28M6 31L18 36',Y,6)
art['donate']=e(56,29,23,G)+star(56,27,15,G,2)+p('M7 60L29 51 63 58Q71 63 63 70L84 54Q97 52 91 66L58 90 7 80Z',A)+line('M39 68L63 70',K,4)+box(5,55,18,32,B,3,4)
def eyes(m):
    def half():
        if m=='happy':return sticks('M10 57Q26 22 42 57',W,8)
        if m=='angry':return p('M7 34L45 47C44 83 5 75 7 34Z',W,5)
        if m=='dead':return sticks('M14 34L40 65M14 65L40 34',W,6)
        if m=='smug':return p('M8 48H44Q24 86 8 48Z',W,5)
        if m=='sad':return p('M8 48L44 33C46 76 9 84 8 48Z',W,5)
        if m=='scared':return e(26,50,18,W,5,25)+line('M9 19L26 13',K,6)
        return e(27,50,16,W,5,21)
    return half()+g(half(),'translate(100 0) scale(-1 1)')
font=ImageFont.truetype('/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',109)
def symbol(t):
    im=Image.new('RGBA',(170,140))
    assert font.getlength(t)<170,t
    ImageDraw.Draw(im).text((0,0),t,font=font,embedded_color=True)
    assert im.getbbox(),t
    return im.crop(im.getbbox())
def ball(k):
    if k=='california':
        flag=svg(box(0,0,100,100,W,0,0)+box(0,82,100,18,'#da3749',0,0)+star(20,27,13,R,0)+e(49,67,30,'#7dad5f',0,6)+e(53,53,24,'#975741',0,12)+e(29,46,10,'#975741',0))
    elif k=='eo':
        flag=svg(box(0,0,100,100,'#129356',0,0)+box(0,0,45,45,W,0,0)+star(26,24,17,'#129356',0))
    else:
        flag=symbol(''.join(chr(ord(c)-97+0x1f1e6) for c in k))
    # Spherical projection of a typeset national flag.
    y,x=np.mgrid[-1:1:116j,-1:1:116j]
    r=np.hypot(x,y)
    u=.5+.455*x*(.85+.15*r)
    v=.5+.418*y
    ar=np.asarray(flag)
    if k=='np':u=.5+.46*x
    sample=ar[np.clip((v*flag.height).astype(int),0,flag.height-1),np.clip((u*flag.width).astype(int),0,flag.width-1)].copy()
    sample[sample[:,:,3]<120]=[248,249,255,255]
    sh=1-.17*np.clip(np.floor((y*.8+x*.3+r*.45)*3)/3,0,1)
    rgb=sample[:,:,:3]*sh[:,:,None]
    rgb[(x+.42)**2+((y+.56)*1.5)**2<.022]=[255,255,255]
    rgb[r>.89]=[14,22,40]
    rgb[r>.99]=0
    return Image.fromarray(np.dstack((rgb,(r<=.99)*255)).astype('uint8')).resize((58,58),Image.Resampling.BOX)
def effects():
    im=Image.new('RGBA',(720,218))
    for name,y,w,h,n in re.findall(r'(\w+) = \{ x = 0, y = (\d+), w = (\d+), h = (\d+), frames = (\d+)',src('MapFx')):
        y,w,h,n=map(int,(y,w,h,n))
        for i in range(n):
            frame=Image.new('RGBA',(w,h));d=ImageDraw.Draw(frame)
            t=i/(n-1);a=2*pi*i/n
            def circ(x,y,r,c):
                d.ellipse((x-r,y-r,x+r,y+r),fill=c)
            if name in ('banner','flag'):
                for x in range(6,22):
                    b=round(2*sin(x*.42-a))
                    if name=='banner':
                        shade=int(219+36*sin(x*.42-a))
                        d.line((x,5+b,x,13+b),fill=(shade,shade,shade))
                    else:
                        for j in (4,14): d.point((x,j+b),fill=K)
                if name=='flag':
                    d.rectangle((3,3,5,22),fill=K);d.line((4,4,4,21),fill=W);circ(4,3,2,Y)
            elif name in ('nuke','sam','building'):
                mushroom=name=='nuke'
                x=w//2;cy=int(h*(.74-.47*t)) if mushroom else h//2
                r=max(1,int(w*(.14+.24*sin(pi*t*.82))))
                if mushroom:
                    d.polygon([(x-10,55),(x-4,cy),(x+4,cy),(x+10,55)],fill='#ef7125')
                    d.ellipse((4,49,56,58),fill='#ef9d28',outline='#91433b')
                for j in range(7):
                    px=x+int(.68*r*cos(j*2*pi/7));py=cy+round(.36*r*sin(j*2*pi/7))
                    circ(px,py,.52*r,'#c04020' if t<.65 else '#73505b')
                    circ(px,py-.11*r,.43*r,'#ff9932' if t<.65 else '#b37d62')
                circ(x,cy,.65*r,'#ffcf4b' if t<.7 else '#e68246')
                circ(x,cy,.36*r,'#fffacd')
                if t>.64:frame.putalpha(frame.getchannel('A').point(lambda z:round(z*(1-t)/.36)))
            else:
                for j in range(4):
                    u=(i/n+j*.25)%1
                    cx=w*(.48+.15*sin(a+j));cy=h*(.85-.7*u)
                    circ(cx,cy,w*(.16+.05*u),(106,93,102,int(210*(1-u))))
                if 'fire' in name:
                    cx=w//2;d.polygon([(cx-3,h-1),(cx+2*sin(a),h*.34),(cx+3,h-1)],fill='#ff7139')
                    circ(cx,h-2,1,Y)
            im.paste(frame,(i*w,y))
    return im
def ground():
    page=Image.new('RGBA',(980,368))
    y,x=np.mgrid[:88,:192]
    for i,b in enumerate(re.findall(r'(\w+) = \{\s*frames = \{(.*?)\},\s*split = ([\d.]+|nil), enemy = (.*?), advance = (\d+)',src('ArsenalMaps'),re.S)):
        name,positions,split,enemy,advance=b
        for j,pos in enumerate(re.findall(r'Vector2.new\((\d+), (\d+)\)',positions)):
            im=np.empty((88,192,3),dtype='uint8')
            im[:]=[150,92,226]
            if split!='nil':
                edge=x-192*float(split)-j*int(advance)/8+6*np.cos(y/9+i)+3*np.sin(y/3)
                im[edge<0]=[int(z) for z in re.findall(r'\d+',enemy)[-3:]]
                im[abs(edge)<1.15]=[67,41,101]
            coast=y+12*np.cos(x/23+i)+5*np.cos(x/7+i)+1.5*np.sin(x)-8
            im[coast<1]=[86,170,188];im[coast<0]=[25,95,145]
            im[(np.sin(x/12+y/10)*np.cos(y/7)>.7)]=(im[(np.sin(x/12+y/10)*np.cos(y/7)>.7)]*.91).astype('uint8')
            page.paste(Image.fromarray(im),tuple(map(int,pos)))
    assert page.getbbox()[3]==366,page.getbbox()
    return page
def badge_pages():
    marks='🎃 🦇 💀 🧪 👻 🕸️ 🦁 🐺 🐉 🔥 ☢️ 💣 🚀 🔴 🐙 ⚓ ☠️ 🗼 👨‍🚀 🚀 🪐 ☄️ 😼 🐹 🦆 🍕 🌋 ⚡ 👑 🌪️'.split()
    pages=[Image.new('RGBA',(464,468)),Image.new('RGBA',(464,156))]
    locations=re.findall(r'big_rect = \{ (\d+), (\d+), (\d+), 228, 152 \}',src('ShopFlags'))
    assert len(locations)==len(marks)
    colors=['#ec8443','#9264ea','#c5acfa','#61cd92','#65c9ff','#dcd6f4','#ffcc49']
    for n,((page,x,y),mark) in enumerate(zip(locations,marks)):
        accent=colors[n%len(colors)]
        badge=Image.new('RGBA',(114,76),K)
        d=ImageDraw.Draw(badge);d.polygon([(0,0),(50,0),(0,50)],accent);d.polygon([(114,76),(64,76),(114,26)],accent)
        d.ellipse((23,4,91,72),fill='#273b61',outline=accent,width=2)
        glyph=symbol(mark);glyph.thumbnail((51,51))
        badge.alpha_composite(glyph,((114-glyph.width)//2,(76-glyph.height)//2))
        pages[int(page)-1].paste(badge,(int(x)//2,int(y)//2))
    return pages
index={}
def add(key,id,im):
    assert id not in index and im.getbbox(),key
    assert max(im.size)<=1024
    if key.startswith("flags"):
        a=np.array(im);a[:,:,:3]=np.rint(a[:,:,:3]/8)*7.96875;im=Image.fromarray(a)
    im.save(out/(key+'.png'))
    index[id]=key
for name,id in keys('RoEmpireIcons').items():
    if name.startswith('hud_'):continue
    add(name,id,svg(art[name]))
for name,id in keys('Countryball').items():
    if name in ['helmet','rifle']:add(name,id,svg(art[name],80,80))
    if name in 'happy neutral smug angry sad scared dead'.split():add(name,id,svg(eyes(name),72,72))
for k,id in enumerate(ids('CountryballFlags')):
    codes=re.findall(r'"([a-z ]+)"',src('CountryballFlags'))[k].split()
    im=Image.new('RGBA',(512,64*math.ceil(len(codes)/8)))
    for j,code in enumerate(codes):im.paste(ball(code),(j%8*64+3,j//8*64+3))
    add('flags'+str(k+1),id,im)
im=Image.new('RGBA',(9*80,80))
for j,key in enumerate('city port factory defense sam silo artillery airfield railgun'.split()):
    im.paste(svg(art[key]),(80*j,0))
add('structures',ids('MapSprites')[0],im)
add('battlefx',ids('MapFx')[0],effects())
add('previews',ids('ArsenalMaps')[0],ground())
for i,im in enumerate(badge_pages()):add('badges'+str(i+1),ids('ShopFlags')[1+i],im)
y,x=np.mgrid[-1:1:128j,-1:1:128j]
for k in ['glow','rays','sparkle']:
    r=np.hypot(x,y)
    mask={'glow':(1-r.clip(0,1))**2,'rays':(np.cos(np.arctan2(y,x)*14)>.1)*(1-r.clip(0,1)), 'sparkle':(abs(x)**.45+abs(y)**.45<1)}[k]
    im=Image.new('RGBA',(128,128),'white');im.putalpha(Image.fromarray((mask*255).astype('uint8')))
    add(k,keys('CrateArt')[k],im)
(here/'index.json').write_text(json.dumps(index,indent=2))
