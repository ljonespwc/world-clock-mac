"""Convert measured NASA night-light geography into Meridian's emission palette."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image
R=Path(__file__).resolve().parent
source=R/'sources/BlackMarble_2016_3km_gray_geo.tif'
Image.MAX_IMAGE_PIXELS=150000000
im=Image.open(source)
assert im.size==(13500,6750)
assert tuple(im.tag_v2[33922])[3:5]==(-180,90)
assert abs(im.tag_v2[33550][0]-360/13500)<1e-12
# The NASA source is a visualized grayscale composite, not raw radiance units.
# Area resampling retains the measured light distribution without invented dots,
# artificial roads, population reweighting or a coastline crop.
gray=im.convert('L').resize((4096,2048),Image.Resampling.BOX)
values=np.asarray(gray,np.float32)/255
color=np.array([1,.78,.48],np.float32)
out=np.clip(values[...,None]*color,0,1)
out[:,0]=(out[:,0]+out[:,-1])*.5;out[:,-1]=out[:,0]
out[0]=0;out[-1]=0
img=Image.fromarray(np.uint8(out*255))
img.save(R/'maps/night-emission-4k.png')
img.resize((2048,1024),Image.Resampling.BOX).save(R/'maps/night-emission-2k.webp',quality=95,method=6)
gray.save(R/'maps/measured-intensity-4k.png')
qa={}
for name,lon,lat in [('Paris',2.35,48.86),('Cairo',31.24,30.04),('Tokyo',139.69,35.68),('Delhi',77.21,28.61),('New York',-74.0,40.71),('Sahara interior',10,24),('Pacific',-150,0)]:
    x=int((lon+180)/360*4096);y=int((90-lat)/180*2048)
    patch=values[max(0,y-2):y+3,max(0,x-2):x+3]
    qa[name]={'lon':lon,'lat':lat,'mean_display_intensity':float(patch.mean()),'peak_display_intensity':float(patch.max())}
for name in ['Paris','Cairo','Tokyo','Delhi','New York']:
    assert qa[name]['mean_display_intensity']>qa['Sahara interior']['mean_display_intensity']+.05,name
assert qa['Pacific']['peak_display_intensity']<.03
data={'source_url':'https://assets.science.nasa.gov/content/dam/science/esd/eo/images/imagerecords/144000/144897/BlackMarble_2016_3km_gray_geo.tif','source_page':'https://science.nasa.gov/earth/earth-observatory/earth-at-night/maps/','observation_year':2016,'credit':'NASA Earth Observatory / Suomi NPP VIIRS / Black Marble team','source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'source_dimensions':[13500,6750],'georeference':{'origin':[-180,90],'pixel_degrees':360/13500,'crs':'EPSG:4326'},'processing':'Area-resample visualized measured grayscale to 4K; uniform warm RGB multiplier [1,.78,.48]; equalize dateline edge texels; zero pole rows. No synthetic settlement points, added glow, invented connecting lines or population-derived brightness. 2K WebP uses quality 95.','meaning':'Historical observed lighting, not population counts, live illumination or calibrated radiance. Includes non-residential light sources present in the composite.','night_shader':'Existing v2 solar gate and emission strength unchanged.','maps':{p.name:{'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in (R/'maps').iterdir()},'coordinate_qa':qa}
(R/'night-manifest.json').write_text(json.dumps(data,indent=2)+'\n')
print(json.dumps(data,indent=2),flush=True)
