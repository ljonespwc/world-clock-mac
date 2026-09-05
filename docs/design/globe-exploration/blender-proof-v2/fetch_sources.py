from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import urllib.request, hashlib, json, shutil, zipfile
R=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v2/sources')
V1=R.parents[1]/'satin-v1/sources'
for p in V1.glob('ne_*.geojson'):shutil.copy2(p,R/p.name)
urls={f'{lat}{lon}.earth_relief_03m_g.jp2':f'https://oceania.generic-mapping-tools.org/server/earth/earth_relief/earth_relief_03m_g/{lat}{lon}.earth_relief_03m_g.jp2' for lat in ['N00','S90'] for lon in ['E000','E090','W090','W180']}
urls['koppen_geiger_tif.zip']='https://ndownloader.figshare.com/files/42602809'
urls['ne_10m_glaciated_areas.geojson']='https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_10m_glaciated_areas.geojson'
def get(item):
    name,url=item;p=R/name
    if not p.exists():
        with urllib.request.urlopen(url,timeout=180) as response,p.open('wb') as f:shutil.copyfileobj(response,f)
    print(name,p.stat().st_size,flush=True)
with ThreadPoolExecutor(max_workers=3) as pool:list(pool.map(get,urls.items()))
z=R/'koppen_geiger_tif.zip'
assert hashlib.md5(z.read_bytes()).hexdigest()=='544e895588b90ecc5903c27f50f4b761'
with zipfile.ZipFile(z) as f:
    print('ZIP_MEMBERS',f.namelist(),flush=True)
    for name in f.namelist():
        if '1991_2020' in name and '0p1.tif' in name:
            p=R/Path(name).name;p.write_bytes(f.read(name));print('EXTRACTED',p,flush=True)
        if name.lower().endswith('.txt'):
            print(name,f.read(name).decode(errors='replace')[:8000],flush=True)
(R.parent/'source-manifest.json').write_text(json.dumps({'urls':urls,'files':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in R.iterdir() if p.is_file()},'climate_license':'CC0, Figshare article 21937571; Beck et al. 2023; baseline 1991-2020'},indent=2)+'\n')
