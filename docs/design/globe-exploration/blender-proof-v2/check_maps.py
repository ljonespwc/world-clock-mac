from PIL import Image
import numpy as np,json,hashlib
from pathlib import Path
r=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v2');m=json.loads((r/'map-manifest.json').read_text());checks={}
for name,entry in m['maps'].items():
    p=r/'maps'/name;im=Image.open(p);a=np.array(im)
    checks[name]={'size':list(im.size),'sha256_matches':hashlib.sha256(p.read_bytes()).hexdigest()==entry['sha256'],'max_seam_difference':int(np.abs(a[:,0].astype(int)-a[:,-1].astype(int)).max())}
    assert checks[name]['sha256_matches']
    assert im.size == ((2048,1024) if '2k' in name else (4096,2048))
    if '4k' in name:assert checks[name]['max_seam_difference']==0
mask=np.array(Image.open(r/'maps/land-mask-4k.png'))
spots={'Paris':(2.35,48.86,True),'Denver':(-104.99,39.74,True),'Cairo':(31.24,30.04,True),'Tokyo':(139.69,35.68,True),'Sydney':(151.21,-33.87,True),'Pacific':(-150,0,False),'Atlantic':(-35,0,False),'Greenwich Equator':(0,0,False),'Antarctica':(0,-85,True)}
checkspots={}
for name,(lon,lat,land) in spots.items():
    x=int((lon+180)/360*4096)%4096;y=int((90-lat)/180*2048);value=int(mask[y,x]);checkspots[name]={'lon':lon,'lat':lat,'land_mask':value,'expected_land':land,'passed':(value>127)==land}
    assert checkspots[name]['passed'],name
(r/'map-qa.json').write_text(json.dumps({'maps':checks,'coordinate_samples':checkspots,'limit':'Map checks only; runtime marker alignment and rotation acceptance remain pending.'},indent=2)+'\n')
print(json.dumps({'map_count':len(checks),'coordinate_samples':checkspots},indent=2))
