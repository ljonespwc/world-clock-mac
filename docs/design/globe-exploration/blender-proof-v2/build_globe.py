"""Build a reusable satin-enamel globe with independent light and unlit maps."""
import bpy, math, json, sys
from pathlib import Path
from mathutils import Vector
ROOT=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v2')
# This script runs in its own --factory-startup background process, not the GUI scene.
assert bpy.app.background
for obj in list(bpy.data.objects): bpy.data.objects.remove(obj,do_unlink=True)
scene=bpy.context.scene
scene.name='Meridian — Satin Enamel v2'
scene['status']='Blender authoring proof only; not integrated or accepted'
scene['palette']='Original pigments guided by Natural Earth, Beck 1991-2020 climate classes and GMT 03m elevation'
scene['lighting']='Move Preview Sun to relight surface and night-emission mask together'
scene['night_lights']='Stylized recorded settlements; not measured night-light intensities'
scene.render.engine='CYCLES'
scene.cycles.samples=64
scene.cycles.use_denoising=True
scene.cycles.max_bounces=5
scene.cycles.transparent_max_bounces=6
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type='METAL';prefs.get_devices()
    for device in prefs.devices: device.use=device.type=='METAL'
    if any(device.use for device in prefs.devices):scene.cycles.device='GPU'
    print('CYCLES_DEVICES',[(x.name,x.type,x.use) for x in prefs.devices],flush=True)
except Exception as e: print('CPU_RENDER',str(e),flush=True)
scene.render.resolution_x=1400;scene.render.resolution_y=1400
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.film_transparent=False
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=.3
world=bpy.data.worlds.new('Meridian deep ink');world.use_nodes=True;scene.world=world
nodes=world.node_tree.nodes;links=world.node_tree.links;nodes.clear()
ambient=nodes.new('ShaderNodeBackground');ambient.inputs['Color'].default_value=(.16,.22,.35,1);ambient.inputs['Strength'].default_value=.008
back=nodes.new('ShaderNodeBackground');back.inputs['Color'].default_value=(.0015,.0021,.0027,1);back.inputs['Strength'].default_value=1
ray=nodes.new('ShaderNodeLightPath');wmix=nodes.new('ShaderNodeMixShader');out=nodes.new('ShaderNodeOutputWorld')
links.new(ray.outputs['Is Camera Ray'],wmix.inputs[0]);links.new(ambient.outputs[0],wmix.inputs[1]);links.new(back.outputs[0],wmix.inputs[2]);links.new(wmix.outputs[0],out.inputs[0])

def vector(lon,lat):
    lo=math.radians(lon);la=math.radians(lat)
    return Vector((math.cos(la)*math.sin(lo),-math.cos(la)*math.cos(lo),math.sin(la)))
bpy.ops.object.empty_add(type='PLAIN_AXES');origin=bpy.context.object;origin.name='Earth centre'
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.name='Preview Sun — move to change time of day'
sun.data.energy=2.4;sun.data.angle=math.radians(.53);sun.data.color=(1,.94,.85)
track=sun.constraints.new('TRACK_TO');track.target=origin;track.track_axis='TRACK_NEGATIVE_Z';track.up_axis='UP_Y'
sys.path.insert(0,str(ROOT))
from solar import apply_solar_time
apply_solar_time(scene,'2026-09-05T16:00:00Z')
# Build a geographically aligned sphere with explicit longitude UVs.
bpy.ops.mesh.primitive_uv_sphere_add(segments=512,ring_count=256,radius=1)
earth=bpy.context.object;earth.name='Meridian Earth — authored satin enamel'
for face in earth.data.polygons:face.use_smooth=True
uv=earth.data.uv_layers.active
for face in earth.data.polygons:
    values=[]
    for loop_index in face.loop_indices:
        co=earth.data.vertices[earth.data.loops[loop_index].vertex_index].co.normalized()
        values.append([math.atan2(co.x,-co.y)/(2*math.pi)+.5,math.asin(max(-1,min(1,co.z)))/math.pi+.5])
    if max(x[0] for x in values)-min(x[0] for x in values)>.5:
        for x in values:
            if x[0]<.5:x[0]+=1
    for loop_index,value in zip(face.loop_indices,values): uv.data[loop_index].uv=value
mat=bpy.data.materials.new('Meridian satin enamel — relightable');mat.use_nodes=True;earth.data.materials.append(mat)
n=mat.node_tree.nodes;l=mat.node_tree.links;n.clear()
out=n.new('ShaderNodeOutputMaterial');out.location=(1050,200)
bsdf=n.new('ShaderNodeBsdfPrincipled');bsdf.location=(700,240)
bsdf.inputs['Metallic'].default_value=.0
bsdf.inputs['IOR'].default_value=1.48
bsdf.inputs['Specular IOR Level'].default_value=.24
bsdf.inputs['Coat Weight'].default_value=.18
bsdf.inputs['Coat Roughness'].default_value=.40
l.new(bsdf.outputs['BSDF'],out.inputs['Surface'])

def texture(name,noncolor,y):
    image=bpy.data.images.load(str(ROOT/'maps'/f'{name}-4k.png'),check_existing=True)
    if noncolor:image.colorspace_settings.name='Non-Color'
    image.pack();image.use_fake_user=True
    tex=n.new('ShaderNodeTexImage');tex.image=image;tex.label=name+' (unlit map)';tex.name=name;tex.location=(-1000,y);tex.interpolation='Linear';tex.extension='REPEAT'
    return tex
color=texture('basecolor',False,650);rough=texture('roughness',True,360);normal=texture('normal',True,50);night=texture('night-emission',False,-220)
l.new(color.outputs['Color'],bsdf.inputs['Base Color']);l.new(rough.outputs['Color'],bsdf.inputs['Roughness'])
normal_node=n.new('ShaderNodeNormalMap');normal_node.location=(-620,50);normal_node.inputs['Strength'].default_value=.8;l.new(normal.outputs['Color'],normal_node.inputs['Color'])
# Fine enamel grain is object-space and deliberately much shallower than the terrain.
coord=n.new('ShaderNodeTexCoord');coord.location=(-1000,-520)
noise=n.new('ShaderNodeTexNoise');noise.location=(-580,-470);noise.inputs['Scale'].default_value=240;noise.inputs['Detail'].default_value=2;noise.inputs['Roughness'].default_value=.65
l.new(coord.outputs['Generated'],noise.inputs['Vector'])
bump=n.new('ShaderNodeBump');bump.location=(-230,50);bump.inputs['Strength'].default_value=.09;bump.inputs['Distance'].default_value=.002
l.new(noise.outputs['Fac'],bump.inputs['Height']);l.new(normal_node.outputs['Normal'],bump.inputs['Normal']);l.new(bump.outputs['Normal'],bsdf.inputs['Normal'])
# Night reveal follows the same Sun object as the renderer light, with no painted terminator.
geom=n.new('ShaderNodeNewGeometry');geom.location=(-570,-820)
sunvec=n.new('ShaderNodeCombineXYZ');sunvec.location=(-550,-1030);sunvec.label='World-space sun direction from Preview Sun location'
for index in range(3):
    driver=sunvec.inputs[index].driver_add('default_value').driver
    var=driver.variables.new();var.name='position';var.type='SINGLE_PROP';var.targets[0].id=sun;var.targets[0].data_path=f'location[{index}]';driver.expression='position'
normalize=n.new('ShaderNodeVectorMath');normalize.operation='NORMALIZE';normalize.location=(-320,-900);l.new(sunvec.outputs[0],normalize.inputs[0])
dot=n.new('ShaderNodeVectorMath');dot.operation='DOT_PRODUCT';dot.location=(-100,-710);l.new(geom.outputs['Normal'],dot.inputs[0]);l.new(normalize.outputs[0],dot.inputs[1])
nightmask=n.new('ShaderNodeMapRange');nightmask.location=(110,-650);nightmask.clamp=True;nightmask.interpolation_type='SMOOTHSTEP';nightmask.inputs['From Min'].default_value=-.08;nightmask.inputs['From Max'].default_value=.10;nightmask.inputs['To Min'].default_value=1;nightmask.inputs['To Max'].default_value=0;l.new(dot.outputs['Value'],nightmask.inputs['Value'])
nightcol=n.new('ShaderNodeMixRGB');nightcol.blend_type='MULTIPLY';nightcol.inputs[0].default_value=1;nightcol.location=(350,-240);l.new(night.outputs['Color'],nightcol.inputs[1]);l.new(nightmask.outputs['Result'],nightcol.inputs[2]);l.new(nightcol.outputs[0],bsdf.inputs['Emission Color']);bsdf.inputs['Emission Strength'].default_value=3.2
# Thin transparent atmospheric shell; appearance is calculated from view angle.
bpy.ops.mesh.primitive_uv_sphere_add(segments=256,ring_count=128,radius=1.0002)
aura=bpy.context.object;aura.name='Atmosphere — view-dependent edge'
for face in aura.data.polygons:face.use_smooth=True
for name in ['visible_shadow','visible_diffuse','visible_glossy']:
    if hasattr(aura,name):setattr(aura,name,False)
a=bpy.data.materials.new('Localized cyan atmosphere');a.use_nodes=True;aura.data.materials.append(a)
ns=a.node_tree.nodes;ls=a.node_tree.links;ns.clear()
fr=ns.new('ShaderNodeFresnel');fr.inputs['IOR'].default_value=1.03
tr=ns.new('ShaderNodeBsdfTransparent');em=ns.new('ShaderNodeEmission');em.inputs['Color'].default_value=(.035,.26,.48,1);em.inputs['Strength'].default_value=.22
mix=ns.new('ShaderNodeMixShader');oo=ns.new('ShaderNodeOutputMaterial');ls.new(fr.outputs[0],mix.inputs[0]);ls.new(tr.outputs[0],mix.inputs[1]);ls.new(em.outputs[0],mix.inputs[2]);ls.new(mix.outputs[0],oo.inputs[0])
bpy.ops.object.camera_add();camera=bpy.context.object;camera.name='Review camera';camera.data.type='ORTHO';camera.data.ortho_scale=2.32;scene.camera=camera
# A camera-facing procedural halo has a smooth outer falloff, like the native
# analytical atmosphere. It belongs to this preview rig, never the surface maps.
bpy.ops.mesh.primitive_plane_add(size=2.16)
halo=bpy.context.object;halo.name='Atmosphere — soft outer aura (preview rig)'
halo.parent=camera;halo.location=(0,0,-6);halo.rotation_euler=(0,0,0)
for name in ['visible_shadow','visible_diffuse','visible_glossy','visible_transmission']:
    if hasattr(halo,name):setattr(halo,name,False)
hm=bpy.data.materials.new('Soft blue aura — no sunlight dependency');hm.use_nodes=True;halo.data.materials.append(hm)
hn=hm.node_tree.nodes;hl=hm.node_tree.links;hn.clear()
hc=hn.new('ShaderNodeTexCoord')
sub=hn.new('ShaderNodeVectorMath');sub.operation='SUBTRACT';sub.inputs[1].default_value=(.5,.5,0);hl.new(hc.outputs['UV'],sub.inputs[0])
scale=hn.new('ShaderNodeVectorMath');scale.operation='SCALE';scale.inputs['Scale'].default_value=2.16;hl.new(sub.outputs[0],scale.inputs[0])
length=hn.new('ShaderNodeVectorMath');length.operation='LENGTH';hl.new(scale.outputs[0],length.inputs[0])
fall=hn.new('ShaderNodeMapRange');fall.clamp=True;fall.interpolation_type='SMOOTHSTEP';fall.inputs['From Min'].default_value=1;fall.inputs['From Max'].default_value=1.055;fall.inputs['To Min'].default_value=1;fall.inputs['To Max'].default_value=0;hl.new(length.outputs['Value'],fall.inputs['Value'])
power=hn.new('ShaderNodeMath');power.operation='POWER';power.inputs[1].default_value=2;hl.new(fall.outputs['Result'],power.inputs[0])
strength=hn.new('ShaderNodeMath');strength.operation='MULTIPLY';strength.inputs[1].default_value=.08;hl.new(power.outputs[0],strength.inputs[0])
ht=hn.new('ShaderNodeBsdfTransparent');he=hn.new('ShaderNodeEmission');he.inputs['Color'].default_value=(.35,.65,.82,1)
hmix=hn.new('ShaderNodeMixShader');hout=hn.new('ShaderNodeOutputMaterial');hl.new(strength.outputs[0],hmix.inputs[0]);hl.new(ht.outputs[0],hmix.inputs[1]);hl.new(he.outputs[0],hmix.inputs[2]);hl.new(hmix.outputs[0],hout.inputs[0])

# Broad off-axis reflection for the satin sheen, with low contribution to the night side.
bpy.ops.object.light_add(type='AREA');soft=bpy.context.object;soft.name='Softbox — satin material highlight';soft.data.shape='DISK';soft.data.size=3;soft.data.energy=0
soft.location=vector(-35,44)*4;soft.rotation_euler=(-soft.location).to_track_quat('-Z','Y').to_euler()
reference=bpy.data.images.load('/Users/clockdev/Developer/meridian-globe-lab/reference/02-satin-enamel.png',check_existing=True);reference.use_fake_user=True;reference.pack()
scene['reference']=reference.name
bpy.ops.object.select_all(action='DESELECT');earth.select_set(True);bpy.context.view_layer.objects.active=earth

def frame(lon,lat):
    camera.location=vector(lon,lat)*5
    camera.rotation_euler=(-camera.location).to_track_quat('-Z','Y').to_euler()
frame(16,18)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.region_3d.view_camera_zoom=-18
            area.spaces.active.overlay.show_overlays=False
            area.spaces.active.shading.type='MATERIAL'
            area.spaces.active.shading.use_scene_world=True
            area.spaces.active.shading.use_scene_lights=True
scene.render.filepath=str(ROOT/'renders/01-africa-europe.png')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'meridian-satin-v2.blend'))
bpy.ops.render.render(write_still=True)
print('HERO_RENDER_COMPLETE',scene.render.filepath,flush=True)
