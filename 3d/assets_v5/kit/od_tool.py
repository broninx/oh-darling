"""python3 od_tool.py TOOL BLEND|- -- [args]   Starts one tool of EL4CTEO/blender-skills with the bpy module."""
import glob, os, runpy, sys
import bpy
S = os.environ.get("OD_SKILLS", "/home/user/el4cteo/blender-skills/skills")
name, blend = sys.argv[1:3]
if blend != "-": bpy.ops.wm.open_mainfile(filepath=blend)
else: bpy.ops.wm.read_factory_settings(use_empty=True)
f = glob.glob(f"{S}/*/scripts/{name}.py")[0]
sys.path.insert(0, os.path.dirname(f)); sys.argv = [f] + sys.argv[3:]
runpy.run_path(f, run_name="__main__")
