import bpy,json,hashlib
from pathlib import Path
r=Path('/Users/clockdev/Developer/meridian-globe-lab/satin-v3')
bpy.ops.wm.open_mainfile(filepath=str(r/'meridian-satin-v3.blend'))
old=json.loads((r.parent/'satin-v2/map-manifest.json').read_text())
new=json.loads((r/'night-manifest.json').read_text())
n=bpy.data.materials['Meridian satin enamel — relightable'].node_tree.nodes
checks={}
for name in ['basecolor','normal','roughness','night-emission']:
    im=n[name].image;digest=hashlib.sha256(bytes(im.packed_file.data)).hexdigest()
    expected=(new if name=='night-emission' else old)['maps'][name+'-4k.png']['sha256']
    assert digest==expected
    checks[name]={'packed_sha256':digest,'matches_expected':True,'source_version':3 if name=='night-emission' else 2}
assert bpy.data.objects['Softbox — satin material highlight'].data.energy==0
assert bpy.context.scene['review_instant_utc']=='2026-09-05T18:00:00Z'
checks['review_instant']=bpy.context.scene['review_instant_utc']
(r/'scene-qa.json').write_text(json.dumps(checks,indent=2)+'\n')
print('SCENE_QA_PASS',json.dumps(checks),flush=True)
