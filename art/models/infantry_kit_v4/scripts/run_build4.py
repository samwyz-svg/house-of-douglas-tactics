import sys, os
sys.argv = [sys.argv[0], "/home/claude/work/kit2/out4"]
exec(open("/home/claude/work/kit2/build_kit3.py").read())
exec(open("/home/claude/work/kit2/texture4.py").read())
exec(open("/home/claude/work/kit2/render3.py").read())
tris=0
for o in bpy.data.objects:
    if o.type=='MESH': tris+=sum(len(p.vertices)-2 for p in o.data.polygons)
print("TOTAL tris", tris)
render_views("/home/claude/work/kit2/out4", "rest", views=("front","back","side","face","face34"))
exec(open("/home/claude/work/kit2/export4.py").read())
