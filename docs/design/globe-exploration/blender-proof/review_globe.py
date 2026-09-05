"""Render alternate longitudes and move light independently of the surface."""
import bpy, math, json
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v1')
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'meridian-satin-v1.blend'))
s=bpy.context.scene
prefs=bpy.context.preferences.addons['cycles'].preferences
prefs.compute_device_type='METAL';prefs.get_devices()
for d in prefs.devices:d.use=d.type=='METAL'
s.cycles.device='GPU';s.cycles.samples=32;s.render.resolution_x=900;s.render.resolution_y=900
sun=bpy.data.objects['Preview Sun — move to change time of day'];camera=s.camera
soft=bpy.data.objects['Softbox — satin material highlight']
def v(lon,lat):
    lo=math.radians(lon);la=math.radians(lat)
    return Vector((math.cos(la)*math.sin(lo),-math.cos(la)*math.cos(lo),math.sin(la)))
views=[('02-africa-night',16,18,-100,20),('03-americas',-90,18,-120,30),('04-asia-pacific',125,12,95,30),('05-dateline',180,0,145,25),('06-north-pole',0,88,-35,65),('07-south-pole',0,-88,-35,-65)]
for name,lon,lat,slon,slat in views:
    camera.location=v(lon,lat)*5;camera.rotation_euler=(-camera.location).to_track_quat('-Z','Y').to_euler()
    sun.location=v(slon,slat)*5
    # Keep the first pair's softbox fixed as well as the camera; move only Sun.
    if name!='02-africa-night':
        soft.location=v(slon-10,slat+10)*4;soft.rotation_euler=(-soft.location).to_track_quat('-Z','Y').to_euler()
    s.render.filepath=str(ROOT/'renders'/f'{name}.png');bpy.ops.render.render(write_still=True)
    print('REVIEW_RENDER_COMPLETE',name,flush=True)
(ROOT/'review-views.json').write_text(json.dumps(views,indent=2)+'\n')
print('REVIEW_COMPLETE',flush=True)
