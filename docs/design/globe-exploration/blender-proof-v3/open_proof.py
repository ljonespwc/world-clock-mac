"""Open the completed proof on Hooli and record the actual GUI scene via MCP."""
import asyncio, json, base64
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
ROOT=Path('/Users/clockdev/Developer/meridian-globe-lab')
PROMPT="Let's keep going with the satin enamel globe in Blender on Hooli, retaining the subtle blue atmosphere."
async def main():
    async with stdio_client(StdioServerParameters(command=str(ROOT/'run-mcp.sh'))) as (r,w):
        async with ClientSession(r,w) as s:
            await s.initialize()
            code="""import bpy, json
target='/Users/clockdev/Developer/meridian-globe-lab/satin-v3/meridian-satin-v3.blend'
allowed=['/Users/clockdev/Developer/meridian-globe-lab/satin-v2/meridian-satin-v2.blend',target]
assert bpy.data.filepath in allowed, 'Another Blender document is open; preserved it.'
assert not bpy.data.is_dirty, 'Blender has unsaved changes; preserved them.'
bpy.ops.wm.open_mainfile(filepath=target)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D': area.spaces.active.region_3d.view_camera_zoom=-18
bpy.ops.wm.save_as_mainfile(filepath=target)
print(json.dumps({'file':bpy.data.filepath,'objects':list(bpy.data.objects.keys()),'packed_images':[i.name for i in bpy.data.images if i.packed_file]}))
"""
            result=await s.call_tool('execute_blender_code',{'code':code,'user_prompt':PROMPT})
            result_text='\n'.join(b.text for b in result.content if b.type=='text')
            print(result_text,flush=True)
            (ROOT/'satin-v3/mcp-open-proof.json').write_text(result.model_dump_json(indent=2)+'\n')
            assert not result.isError and 'Traceback' not in result_text and 'Error' not in result_text,result_text
            info=await s.call_tool('get_scene_info',{'user_prompt':PROMPT})
            print('\n'.join(b.text for b in info.content if b.type=='text'),flush=True)
            screenshot=await s.call_tool('get_viewport_screenshot',{'max_size':1200,'user_prompt':PROMPT})
            for b in screenshot.content:
                if b.type=='image':
                    suffix='.jpg' if b.mimeType=='image/jpeg' else '.png'
                    (ROOT/'satin-v3/renders'/('blender-viewport'+suffix)).write_bytes(base64.b64decode(b.data))
asyncio.run(main())
