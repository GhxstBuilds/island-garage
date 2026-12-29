"""Draw original 240 x 112 pixel roads for Island Garage. Requires Pillow only to regenerate."""
from PIL import Image, ImageDraw
from pathlib import Path
import json, random, math

root = Path(__file__).resolve().parents[1] / 'SharedAssets/VehicleAssets.xcassets'
palettes = {
    'sunset': ('43338b','ff637b','ffcb73','ffe998','bb526a','683c77','39295d','211c43'),
    'midnight': ('080936','372c91','ef578d','b8faff','563273','2e2064','1a154a','0c0d2c'),
    'dawn': ('5046a7','fa94ad','ffe2bf','fff5e3','bd7397','6a5999','383966','1c2147'),
    'day': ('0567cc','42cefa','ffefbb','fff9de','73b7c4','39799a','19577b','11344e'),
    'garage': ('070921','1e2148','344562','ccffff','515689','343159','1f1b46','0d1028')
}
def rgb(s):
    return tuple(bytes.fromhex(s))

def gradient(start, end, top, bottom):
    for y in range(start,end):
        t = ((y-start)//2)*2/(end-start)
        line((0,y,239,y),tuple(round(a*(1-t)+b*t) for a,b in zip(top,bottom)))

def palm(x,y,h):
    bend = h//8
    for j in range(h):
        a = x+round(bend*(j/h)**2)
        box((a,y-j,a+max(1, h//14-j//16),y-j),ink)
    for sign in [-1,1]:
        for length,up,drop in [(0.38,0.15,0.21),(0.23,0.27,0.2),(0.28,0.05,0.29),(0.09,0.25,0.14)]:
            for i in range(int(length*h)):
                t=i/(length*h)
                u=x+bend+i*sign
                v=y-h+round(h*(drop*t*t-up*math.sin(t*2)))
                line((u,v,u-sign,v+int(h*0.09*(1-t))+rand(0,2)),ink)

def city(start,end,base):
    x=start
    while x<end:
        w=rand(4,12)
        top=base-rand(5,28)
        c=rng.choice([near,mid])
        box((x,top,x+w,base),c)
        box((x+2,top-2,x+w-2,top),c)
        if rand(0,2)==1:
            line((x+2,top-7,x+2,top),c)
            point((x+2,top-7),'#ff729c')
        for j in range(top+2,base-1,3):
            for i in range(x+1,x+w-1,3):
                if rand(0,3)==0:
                    line((i,j,i+1,j),rng.choice([sun,far,sky]))
        x+=w+rand(1,3)

for name,colors in palettes.items():
    rng=random.Random(35)
    rand=rng.randint
    image=Image.new('RGB',(240,112))
    d=ImageDraw.Draw(image)
    box,line,point=d.rectangle,d.line,d.point
    zenith,sky,horizon,sun,far,mid,near,ink=map(rgb,colors)
    gradient(0,40,zenith,sky)
    gradient(40,65,sky,horizon)
    if name=='garage':
        for x in range(0,240,30):
            box((x,0,x+1,79),ink)
            for y in range(10,79,10):
                line((x,y,x+29,y),near)
        for x in [12,170]:
            box((x,29,x+57,79),ink)
            for j in range(31,78,4):
                box((x+2,j,x+55,j+2),mid)
            box((x,24,x+57,25),'#ff4578')
        for x in [6,87,168]:
            box((x,5,x+64,12),near)
            box((x+2,8,x+62,10),'#59dcff')
            line((x+3,9,x+61,9),sun)
        for x in [76,162]:
            box((x,25,x+1,77),'#73fff9')
        for j in range(12):
            x=96+j*4
            d.polygon([(x,32),(x+3,32),(x-3,41),(x-6,41)],far)
        box((0,80,239,111),ink)
        gradient(80,112,mid,ink)
        for x in range(-30,290,30):
            line((x,80,x*2-120,112),ink)
        for y in [81,87,97,110]:
            line((0,y,239,y),ink)
    else:
        night=name=='midnight'
        if night:
            for i in range(100):
                x,y=rand(0,239),rand(0,38)
                point((x,y),rng.choice([sun,mid,far]))
                if i%18==0:
                    line((x-1,y,x+1,y),sun)
                    line((x,y-1,x,y+1),sun)
        sx,sy,r=(173,20,10) if night else (166,32,23) if name=='sunset' else (75,22,15)
        for j in range(-r,r+1):
            span=round((r*r-j*j)**.5)
            if name!='sunset' or j<2 or j%5!=0:
                line((sx-span,sy+j,sx+span,sy+j),sun)
        for i in range(13):
            x,y=rand(0,235),rand(8,44)
            for a in range(6):
                u=x+rand(-20,10)
                v=y+rand(0,3)
                line((u,v,u+rand(6,22),v),mid if night else horizon if i%3 else sky)
        for layer,c in enumerate([far,mid]):
            peaks=[rand(30+layer*13,58) for _ in range(12)]
            for x in range(240):
                i,t=divmod(x,24)
                y=round(peaks[i]+(peaks[i+1]-peaks[i])*t/24)+rand(-1,1)
                line((x,y,x,62),c)
                if name=='dawn' and y<40 and layer==0:
                    line((x,y,x,y+rand(0,3)),sun)
        if name in ['sunset','midnight']:
            city(0,110,60)
            city(196,240,60)
        gradient(60,80,sky,near)
        for i in range(165):
            x,y=rand(0,239),rand(60,79)
            line((x,y,x+rand(1,10),y),sun if abs(x-sx)<rand(5,26) else rng.choice([mid,near,far]))
        if name=='dawn':
            for x in [*range(0,56,5),*range(197,240,5)]:
                h=rand(16,54)
                for j in range(h):
                    a=round(j*(1+j%6/6)*.1)
                    line((x-a,76-h+j,x+a,76-h+j),ink)
        else:
            palm(10,78,57)
            palm(27,78,34)
            palm(213,78,49)
            palm(230,78,65)
        for x in range(0,240,16):
            box((x,72,x+1,80),ink)
        box((0,71,239,72),ink)
        line((0,70,239,70),horizon)
        box((0,79,239,111),ink)
        line((0,80,239,80),far)
        gradient(82,112,rgb('363550'),rgb('0e1021'))
        for i in range(120):
            x,y=rand(0,239),rand(83,111)
            line((x,y,x+rand(1,6),y),rng.choice(['#27263f','#38374e']))
        line((0,99,239,99),mid)
        line((0,100,239,100),ink)
    folder=root/('road_'+name+'.imageset')
    folder.mkdir(exist_ok=True)
    file='road_'+name+'.png'
    image.save(folder/file)
    (folder/'Contents.json').write_text(json.dumps({'images':[{'idiom':'universal','filename':file}],'info':{'author':'xcode','version':1}},indent=2)+'\n')
