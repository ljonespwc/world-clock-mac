"""Author unlit Meridian maps from geographic masks and elevation, on Hooli."""
from pathlib import Path
import json, hashlib, math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
from netCDF4 import Dataset
ROOT=Path(__file__).resolve().parent
W,H=4096,2048
lon=np.linspace(-180+180/W,180-180/W,W,dtype=np.float32)[None,:]
lat=np.linspace(90-90/H,-90+90/H,H,dtype=np.float32)[:,None]

def raster(name):
    im=Image.new('L',(W*2,H*2),0); draw=ImageDraw.Draw(im)
    obj=json.loads((ROOT/'sources'/name).read_text())
    for feature in obj['features']:
        geom=feature['geometry']
        polys=geom['coordinates'] if geom['type']=='MultiPolygon' else [geom['coordinates']]
        for poly in polys:
            for i,ring in enumerate(poly):
                pts=[((x+180)/360*W*2,(90-y)/180*H*2) for x,y,*_ in ring]
                draw.polygon(pts,fill=255 if i==0 else 0)
    return np.asarray(im.resize((W,H),Image.Resampling.LANCZOS),dtype=np.float32)/255
land=np.clip(raster('ne_10m_land.geojson')-raster('ne_10m_lakes.geojson'),0,1)
d=Dataset(ROOT/'sources/earth_relief_06m_g.grd')
z=np.asarray(d.variables['z'][:],dtype=np.float32)
elev=map_coordinates(z,[np.broadcast_to((lat+90)*10,(H,W)),np.broadcast_to((lon+180)*10,(H,W))],order=1,mode='nearest')
elev=np.maximum(elev,0)*land

def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def ellipse(cx,cy,rx,ry):
    dx=(lon-cx+180)%360-180
    return np.exp(-((dx/rx)**4+((lat-cy)/ry)**4))
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def rgb(hexcode): return np.array([int(hexcode[i:i+2],16)/255 for i in (0,2,4)],dtype=np.float32)
# Authored colour regions, not a claim about current vegetation or weather.
arid=np.maximum.reduce([
    ellipse(10,25,29,11)*smooth(9,18,lat),
    ellipse(45,23,14,10),ellipse(61,34,15,8),ellipse(91,40,19,7),
    ellipse(134,-25,17,11),ellipse(19,-24,10,8),ellipse(-112,30,10,8),
    ellipse(-70,-25,3.3,13),ellipse(-68,-46,5,10)])
arid=np.clip(arid,0,1)
wet=np.exp(-(lat/24)**2)
base=mix(rgb('4F7846'),rgb('267B53'),np.broadcast_to(wet,(H,W)))
base=mix(base,rgb('E7AB63'),arid)
high=smooth(600,4200,elev)*0.52
base=mix(base,rgb('B59163'),high*(1-arid*.5))
# Glacier-like pearl treatment is an authored atlas convention, not live snow.
snowline=5000-3500*smooth(30,73,np.abs(lat))
snow=smooth(snowline-500,snowline+600,elev)
snow=np.maximum(snow,smooth(64,78,lat))
snow=np.maximum(snow,smooth(60,70,-lat))
snow=np.maximum(snow,ellipse(-42,75,15,18)*.99)
base=mix(base,rgb('E4E9DD'),np.clip(snow,0,1))
# Seeded pigment variation is spherical so there is no longitude discontinuity.
rng=np.random.default_rng(735)
cl=np.cos(np.deg2rad(lat)); sx=cl*np.sin(np.deg2rad(lon)); sy=cl*np.cos(np.deg2rad(lon)); sz=np.broadcast_to(np.sin(np.deg2rad(lat)),(H,W))
pigment=np.zeros((H,W),np.float32)
for freq,amp in [(8,.025),(21,.016),(58,.009),(140,.004)]:
    direction=rng.normal(size=3); phase=rng.uniform(0,2*np.pi)
    pigment+=amp*np.sin(freq*(direction[0]*sx+direction[1]*sy+direction[2]*sz)+phase)
base=np.clip(base*(1+pigment[...,None]),0,1)
# A narrow coast tint is authored from distance to land; no painted highlights.
dist=distance_transform_edt(land<.5)
coast=np.exp(-dist/2.8)*(1-land)
ocean=np.broadcast_to(rgb('164AAF'),(H,W,3)).copy()
ocean*=1+pigment[...,None]*1.4
ocean=mix(ocean,rgb('2B939E'),coast*.78)
color=mix(ocean,base,land)
roughness=.34*(1-land)+(.43-.06*arid)*land
height=(.1+land*.045+np.power(np.clip(elev/6500,0,1),.72)*.78).astype(np.float32)
# Normal map in tangent space, +Y north. 0.027 is the authored relative relief scale.
dy,dx=np.gradient(height*.027)
dx/=2*np.pi/W*np.maximum(np.cos(np.deg2rad(lat)),.03)
dy/=-np.pi/H
normal=np.stack((-dx,-dy,np.ones((H,W),np.float32)),axis=-1)
normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
# Stylized warm settlement emission, anchored to recorded populated-place coordinates.
lights=np.zeros((H,W),np.float32); count=0
for feature in json.loads((ROOT/'sources/ne_10m_populated_places_simple.geojson').read_text())['features']:
    x,y=feature['geometry']['coordinates']; pop=feature['properties'].get('pop_max',0) or 0
    if pop<15000: continue
    ix=int((x+180)/360*W)%W; iy=int((90-y)/180*H)
    if not 0<=iy<H: continue
    lights[iy,ix]+=float(np.clip((math.log10(max(pop,1))-3.8)/3.8,.08,1))
    count+=1
halo=gaussian_filter(lights,.9,mode=('nearest','wrap'))*1.9
lights=np.clip(lights*.75+halo,0,1)
emission=lights[...,None]*rgb('FFC367')
# Match seam texels explicitly; poles have one azimuth-independent material sample.
arrays={'basecolor':color,'roughness':roughness,'height':height,'normal':normal*.5+.5,'night-emission':emission,'land-mask':land}
for name,arr in arrays.items():
    edge=(arr[:,0]+arr[:,-1])*.5; arr[:,0]=edge; arr[:,-1]=edge
    if name in ['basecolor','roughness','height','land-mask']:
        arr[0]=np.mean(arr[0],axis=0);arr[-1]=np.mean(arr[-1],axis=0)
    if name=='normal': arr[0]=(.5,.5,1);arr[-1]=(.5,.5,1)
    if name=='height': im=Image.fromarray(np.uint16(np.clip(arr,0,1)*65535))
    else: im=Image.fromarray(np.uint8(np.clip(arr,0,1)*255))
    im.save(ROOT/'maps'/f'{name}-4k.png')
    if name in ['basecolor','night-emission']:
        im.resize((2048,1024),Image.Resampling.LANCZOS).save(ROOT/'maps'/f'{name}-2k.webp',quality=90,method=6)
report={'dimensions':[W,H],'projection':'equirectangular; north top; Greenwich centre; dateline seam',
        'surface':'unlit original palette, no satellite photographs or baked illumination',
        'elevation':d.title,'settlement_points':count,'night':'stylized populated-place markers, not observed night-light intensity',
        'height_scale':.027,'color_space':{'basecolor':'sRGB','night-emission':'sRGB','normal':'Non-Color','height':'Non-Color','roughness':'Non-Color'},
        'sources':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in (ROOT/'sources').iterdir()},
        'maps':{p.name:{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in (ROOT/'maps').iterdir()}}
(ROOT/'map-manifest.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps({'maps':list(report['maps']),'settlement_points':count}),flush=True)
