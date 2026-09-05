"""Original Meridian enamel pigments constrained by climate, ice and finer terrain."""
from pathlib import Path
import json, hashlib, math
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import map_coordinates, gaussian_filter, distance_transform_edt
ROOT=Path(__file__).resolve().parent
W,H=4096,2048
lon=np.linspace(-180+180/W,180-180/W,W,dtype=np.float32)[None,:]
lat=np.linspace(90-90/H,-90+90/H,H,dtype=np.float32)[:,None]
def smooth(a,b,x):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def rgb(s):return np.array([int(s[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def mix(a,b,t):return a*(1-t[...,None])+b*t[...,None]
def blur(a,s):return gaussian_filter(a,s,mode=('nearest','wrap'))
def raster(name):
    im=Image.new('L',(W*2,H*2),0);draw=ImageDraw.Draw(im)
    for feature in json.loads((ROOT/'sources'/name).read_text())['features']:
        geom=feature['geometry'];polys=geom['coordinates'] if geom['type']=='MultiPolygon' else [geom['coordinates']]
        for poly in polys:
            # Natural Earth's Null Island is a cartographic debugging artifact.
            if name=='ne_10m_land.geojson' and all(abs(p[0])<.1 and abs(p[1])<.1 for p in poly[0]):continue
            for i,ring in enumerate(poly):
                draw.polygon([((x+180)/360*W*2,(90-y)/180*H*2) for x,y,*_ in ring],fill=255 if i==0 else 0)
    return np.asarray(im.resize((W,H),Image.Resampling.LANCZOS),np.float32)/255
land=np.clip(raster('ne_10m_land.geojson')-raster('ne_10m_lakes.geojson'),0,1)
ice=raster('ne_10m_glaciated_areas.geojson')*land
# GMT 03m tiles: gridline registered, north-down. Pillow shifts signed JP2 to
# unsigned; undo +32768, then use GMT's documented scale 0.5 m, offset 0.
terrain=np.zeros((3601,7201),np.float32)
for hemisphere,row in [('N00',0),('S90',1800)]:
    for meridian,col in [('W180',0),('W090',1800),('E000',3600),('E090',5400)]:
        a=np.asarray(Image.open(ROOT/'sources'/f'{hemisphere}{meridian}.earth_relief_03m_g.jp2'),np.float32)
        assert a.shape==(1801,1801)
        terrain[row:row+1801,col:col+1801]=(a-32768)*.5
elev=map_coordinates(terrain,[np.broadcast_to((90-lat)*20,(H,W)),np.broadcast_to((lon+180)*20,(H,W))],order=1,mode='nearest')
elev=np.maximum(elev,0)*land
del terrain
# Historical climate categories guide palette geography; this is not a climate
# display or a claim that climate classes equal present-day vegetation.
climate_image=Image.open(ROOT/'sources/koppen_geiger_0p1.tif')
climate=np.asarray(climate_image.resize((W,H),Image.Resampling.NEAREST),np.uint8)
assert climate.max()<=30 and climate.shape==(H,W)
palette=['53764D','176444','277955','74944D','DCA769','B39773','A9A25D','919775',
         '959B64','7F9A66','70957E','779957','6C9769','6F9080','568B5C','639A75','688C86',
         '8C946F','80977A','73908C','80939C','73915D','598561','517F72','688583',
         '618B61','568270','4D796F','698880','A0B2A8','E6EBE2']
base=np.array([rgb(c) for c in palette])[climate]
base=np.stack([blur(base[...,i],3.2) for i in range(3)],axis=-1)
dry=np.isin(climate,[4,5,6,7]).astype(np.float32)
desert=blur(np.isin(climate,[4,5]).astype(np.float32),3.2)
# Local height, relief and slope colour the material without any light direction.
local=blur(elev,5)
prominence=np.clip((elev-local)/850,-1,1)
gy,gx=np.gradient(elev)
roughterrain=smooth(25,210,np.hypot(gx,gy))
upland=smooth(350,2400,elev)
base=mix(base,rgb('B98158'),desert*upland*.53)
base=mix(base,rgb('66796F'),(1-desert)*smooth(1000,3600,elev)*.58)
base=mix(base,rgb('817685'),roughterrain*(.19+.30*upland))
base=mix(base,rgb('D8C39A'),desert*smooth(1000,2600,local)*.22)
base*=np.clip(1+prominence[...,None]*.12,.84,1.16)
# Pigment grain follows spherical coordinates at several scales, never a light.
rng=np.random.default_rng(735)
cl=np.cos(np.deg2rad(lat));sx=cl*np.sin(np.deg2rad(lon));sy=cl*np.cos(np.deg2rad(lon));sz=np.broadcast_to(np.sin(np.deg2rad(lat)),(H,W))
pigment=np.zeros((H,W),np.float32)
for freq,amp in [(9,.035),(26,.022),(70,.012),(190,.005)]:
    direction=rng.normal(size=3);phase=rng.uniform(0,2*np.pi)
    pigment+=amp*np.sin(freq*(direction[0]*sx+direction[1]*sy+direction[2]*sz)+phase)
base*=1+pigment[...,None]
snowline=5300-2900*smooth(35,80,np.abs(lat))
snow=np.maximum(ice,smooth(snowline-200,snowline+500,elev))
snow=np.maximum(snow,smooth(60,70,-lat)*land)
icecolor=np.broadcast_to(rgb('E6EEE8'),(H,W,3)).copy()
icecolor=mix(icecolor,rgb('B1CBD1'),np.clip(roughterrain*.16+np.maximum(-prominence,0)*.16,0,.3))
base=mix(base,icecolor,np.clip(snow,0,1))
dist=distance_transform_edt(land<.5)
coast=np.exp(-dist/2.2)*(1-land)
ocean=np.broadcast_to(rgb('174BAC'),(H,W,3)).copy()*(1+pigment[...,None]*.55)
ocean=mix(ocean,rgb('328FA1'),coast*.64)
color=np.clip(mix(ocean,base,land),0,1)
roughness=np.clip(.39*(1-land)+(.46-.065*desert+.022*roughterrain+.018*pigment)*land,.30,.52)
height=(.1+land*.025+np.power(np.clip(elev/6500,0,1),.78)*.78).astype(np.float32)
dy,dx=np.gradient(height*.027);dx/=2*np.pi/W*np.maximum(np.cos(np.deg2rad(lat)),.03);dy/=-np.pi/H
normal=np.stack((-dx,-dy,np.ones((H,W),np.float32)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
# Keep the same recorded settlement emission as v1 for controlled comparison.
emission=np.asarray(Image.open(ROOT.parent/'satin-v1/maps/night-emission-4k.png'),np.float32)/255
arrays={'basecolor':color,'roughness':roughness,'height':height,'normal':normal*.5+.5,'night-emission':emission,'land-mask':land}
for name,arr in arrays.items():
    edge=(arr[:,0]+arr[:,-1])*.5;arr[:,0]=edge;arr[:,-1]=edge
    if name in ['basecolor','roughness','height','land-mask']:arr[0]=np.mean(arr[0],axis=0);arr[-1]=np.mean(arr[-1],axis=0)
    if name=='normal':arr[0]=(.5,.5,1);arr[-1]=(.5,.5,1)
    im=Image.fromarray(np.uint16(np.clip(arr,0,1)*65535)) if name=='height' else Image.fromarray(np.uint8(np.clip(arr,0,1)*255))
    im.save(ROOT/'maps'/f'{name}-4k.png')
    if name in ['basecolor','night-emission']:im.resize((2048,1024),Image.Resampling.LANCZOS).save(ROOT/'maps'/f'{name}-2k.webp',quality=90,method=6)
report={'dimensions':[W,H],'projection':'equirectangular; north top; Greenwich centre; dateline seam','surface':'Original unlit enamel pigment maps; no satellite photographs or directional hillshade','elevation':'GMT SRTM15+ v2.7 03m, 15.7 km filter fullwidth; source scale 0.5 m','climate':'Beck et al. 2023, historical 1991-2020, 0.1 degree; CC0; palette constraint only','ice':'Natural Earth glaciated areas plus altitude-based authored pearl treatment','height_scale':.027,'color_space':{'basecolor':'sRGB','night-emission':'sRGB','normal':'Non-Color','height':'Non-Color','roughness':'Non-Color'},'maps':{p.name:{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in (ROOT/'maps').iterdir()}}
(ROOT/'map-manifest.json').write_text(json.dumps(report,indent=2)+'\n')
print('MAPS_COMPLETE',json.dumps({'climate_classes':list(map(int,np.unique(climate))),'max_elevation':float(elev.max())}),flush=True)
