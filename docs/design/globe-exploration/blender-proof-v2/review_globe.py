import bpy,sys,json
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v2')
sys.path.insert(0,str(ROOT))
from solar import apply_solar_time
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'meridian-satin-v2.blend'))
s=bpy.context.scene
prefs=bpy.context.preferences.addons['cycles'].preferences;prefs.compute_device_type='METAL';prefs.get_devices()
for d in prefs.devices:d.use=d.type=='METAL'
s.cycles.device='GPU';s.cycles.samples=48;s.render.resolution_x=1100;s.render.resolution_y=1100
camera=s.camera
def frame(lon,lat):
    import math
    lo=math.radians(lon);la=math.radians(lat)
    camera.location=Vector((math.cos(la)*math.sin(lo),-math.cos(la)*math.cos(lo),math.sin(la)))*5
    camera.rotation_euler=(-camera.location).to_track_quat('-Z','Y').to_euler()
views=[('02-africa-day-detail',16,18,'2026-09-05T12:00:00Z'),('03-africa-later',16,18,'2026-09-05T18:00:00Z'),('04-americas',-90,18,'2026-09-05T19:00:00Z'),('05-asia-pacific',125,12,'2026-09-05T04:00:00Z'),('06-dateline',180,0,'2026-09-05T01:00:00Z'),('07-north-pole',0,88,'2026-09-05T12:00:00Z'),('08-south-pole',0,-88,'2026-09-05T12:00:00Z')]
records=[]
for name,lon,lat,iso in views:
    frame(lon,lat);apply_solar_time(s,iso)
    s.render.filepath=str(ROOT/'renders'/f'{name}.png');bpy.ops.render.render(write_still=True)
    records.append({'name':name,'camera_lon':lon,'camera_lat':lat,'instant':iso,'native_sun_direction':list(s['native_sun_direction'])})
    print('REVIEW_RENDER_COMPLETE',name,flush=True)
# Controlled v1/v2 comparison: swap only the maps under v2's 12:00 lighting.
frame(16,18);apply_solar_time(s,'2026-09-05T12:00:00Z')
mat=bpy.data.materials['Meridian satin enamel — relightable']
for name in ['basecolor','roughness','normal']:
    img=bpy.data.images.load(str(ROOT.parent/'satin-v1/maps'/f'{name}-4k.png'),check_existing=False)
    if name!='basecolor':img.colorspace_settings.name='Non-Color'
    mat.node_tree.nodes[name].image=img
s.render.filepath=str(ROOT/'renders/09-v1-maps-same-light.png');bpy.ops.render.render(write_still=True)
(ROOT/'review-views.json').write_text(json.dumps(records,indent=2)+'\n')
print('REVIEW_COMPLETE',flush=True)
