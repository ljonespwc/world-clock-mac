import json,math
from pathlib import Path
from solar import sun_direction,blender_sun_direction
r=Path(__file__).resolve().parent
reference=json.loads((r/'solar-reference.json').read_text());cases=[]
for case in reference['cases']:
    iso=case['iso'];native=sun_direction(iso);blender=blender_sun_direction(iso)
    error=max(abs(a-b) for a,b in zip(native,case['vector']));assert error<1e-10
    assert abs(sum(x*x for x in blender)-1)<1e-12
    city_checks=[]
    for name,lon,lat in [('Paris',2.35,48.86),('Cairo',31.24,30.04),('Tokyo',139.69,35.68),('Vancouver',-123.12,49.28)]:
        lo=math.radians(lon);la=math.radians(lat)
        nv=(math.cos(la)*math.sin(lo),math.sin(la),math.cos(la)*math.cos(lo));bv=(nv[0],-nv[2],nv[1])
        nd=sum(a*b for a,b in zip(native,nv));bd=sum(a*b for a,b in zip(blender,bv))
        assert abs(nd-bd)<1e-12
        city_checks.append({'name':name,'daylight_dot':nd,'is_day':nd>0})
    cases.append({'iso':iso,'max_difference_from_web':error,'native_vector':native,'blender_vector':blender,'coordinate_checks':city_checks})
(r/'solar-qa.json').write_text(json.dumps({'source_reference':reference['source'],'source_sha256':reference['source_sha256'],'cases':cases},indent=2)+'\n')
print('SOLAR_PASS',len(cases),'instants; max error',max(c['max_difference_from_web'] for c in cases))
