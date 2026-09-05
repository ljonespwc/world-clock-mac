"""Change only emission geography in the existing v2 Blender proof."""
import bpy,sys,json,math
from pathlib import Path
from mathutils import Vector
R=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v3')
sys.path.insert(0,str(R.parent/'satin-v2'))
from solar import apply_solar_time
bpy.ops.wm.open_mainfile(filepath=str(R.parent/'satin-v2/meridian-satin-v2.blend'))
s=bpy.context.scene;s.name='Meridian — Satin Enamel v3 measured night'
s['night_lights']='NASA Black Marble measured 2016 night-light geography; warm tint; not current population counts'
mat=bpy.data.materials['Meridian satin enamel — relightable']
oldnight=mat.node_tree.nodes['night-emission'].image
newnight=bpy.data.images.load(str(R/'maps/night-emission-4k.png'),check_existing=False)
newnight.colorspace_settings.name='sRGB';newnight.pack();newnight.use_fake_user=True
mat.node_tree.nodes['night-emission'].image=newnight
oldnight.use_fake_user=False
if oldnight.users==0:bpy.data.images.remove(oldnight)
prefs=bpy.context.preferences.addons['cycles'].preferences;prefs.compute_device_type='METAL';prefs.get_devices()
for d in prefs.devices:d.use=d.type=='METAL'
s.cycles.device='GPU';s.cycles.samples=64
s.render.resolution_x=1400;s.render.resolution_y=1400
apply_solar_time(s,'2026-09-05T18:00:00Z')
s.render.filepath=str(R/'renders/01-africa-evening.png')
bpy.ops.wm.save_as_mainfile(filepath=str(R/'meridian-satin-v3.blend'))
bpy.ops.render.render(write_still=True)
records=[]
def frame(lon,lat):
    lo=math.radians(lon);la=math.radians(lat)
    s.camera.location=Vector((math.cos(la)*math.sin(lo),-math.cos(la)*math.cos(lo),math.sin(la)))*5
    s.camera.rotation_euler=(-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.render.resolution_x=1200;s.render.resolution_y=1200;s.cycles.samples=48
for name,lon,lat,iso in [('02-europe-africa-night',20,30,'2026-09-06T00:00:00Z'),('03-americas-night',-90,25,'2026-09-06T06:00:00Z'),('04-asia-night',110,25,'2026-09-05T18:00:00Z'),('05-daylight-check',16,18,'2026-09-05T12:00:00Z')]:
    frame(lon,lat);apply_solar_time(s,iso)
    s.render.filepath=str(R/'renders'/f'{name}.png');bpy.ops.render.render(write_still=True)
    records.append({'file':name+'.png','camera_lon':lon,'camera_lat':lat,'instant':iso})
    print('RENDER_COMPLETE',name,flush=True)
(R/'review-views.json').write_text(json.dumps(records,indent=2)+'\n')
print('NIGHT_PROOF_COMPLETE',flush=True)
