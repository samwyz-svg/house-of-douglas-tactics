import bpy, sys, math, json
from mathutils import Matrix, Vector, Quaternion

SRC="/home/claude/anim_dl/ual1/Animation Library[Standard]/Godot/AnimationLibrary_Godot_Standard.glb"
KIT="/home/claude/house-of-douglas-tactics/art/models/infantry_kit/House_Douglas_Infantryman_Kit.glb"
OUT=sys.argv[sys.argv.index('--')+1]
CLIPS=sys.argv[sys.argv.index('--')+2].split(',')
RENDER=len(sys.argv)>sys.argv.index('--')+3 and sys.argv[sys.argv.index('--')+3]=='render'

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
src=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
src_objs=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=KIT)
tgt=[o for o in bpy.data.objects if o.type=='ARMATURE' and o not in src_objs][0]
src_objs=[o for o in src_objs]

# bone map target -> source
MAP={'spine':'DEF-hips','spine.001':'DEF-spine.001','spine.002':'DEF-spine.002','spine.003':'DEF-spine.003',
     'spine.004':'DEF-neck','spine.005':'DEF-head'}
for b in tgt.data.bones:
    n=b.name
    if n in MAP or n.startswith('pelvis') or n.startswith('heel'): continue
    MAP[n]='DEF-'+n
MAP={t:s for t,s in MAP.items() if s in src.data.bones}
print("mapped",len(MAP),"of",len(tgt.data.bones))

YAW=Matrix.Rotation(math.pi,3,'Z')
def rest3(arm,b): return (arm.matrix_world@arm.data.bones[b].matrix_local).to_3x3()
def rest4(arm,b): return arm.matrix_world@arm.data.bones[b].matrix_local
# hierarchy order for target
order=[]
def walk(b):
    order.append(b.name)
    for c in b.children: walk(c)
for b in tgt.data.bones:
    if b.parent is None: walk(b)
hip_t=tgt.data.bones['spine'].head_local.z
hip_s=src.data.bones['DEF-hips'].head_local.z
SC=hip_t/hip_s
print("hip scale",SC)

tgt.animation_data_create()
ad=tgt.animation_data
for pb in tgt.pose.bones: pb.rotation_mode='QUATERNION'
summary={}
for clip in CLIPS:
    act=bpy.data.actions.get(clip)
    if act is None: print("MISSING",clip); continue
    src.animation_data.action=act
    f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
    new=bpy.data.actions.new(clip)
    ad.action=new
    rest_hip_w=rest4(src,'DEF-hips').translation
    for f in range(f0,f1+1):
        bpy.context.scene.frame_set(f)
        posed={}  # target bone -> world matrix
        for t in order:
            tb=tgt.data.bones[t]
            Rt=rest3(tgt,t)
            if t in MAP:
                s=MAP[t]
                spw=src.matrix_world@src.pose.bones[s].matrix
                Rsp=spw.to_3x3(); Rsr=rest3(src,s)
                D=YAW@(Rsp@Rsr.inverted())@YAW.inverted()
                R1=D@Rt
                d1=D@(Rt@Vector((0,1,0)))
                ds=YAW@(Rsp@Vector((0,1,0)))
                q=d1.rotation_difference(ds)
                Rp=q.to_matrix()@R1
            else:
                Rp=None
            # position: attach to parent as in rest
            rest_w=rest4(tgt,t)
            if tb.parent:
                pw=posed[tb.parent.name]
                prest=rest4(tgt,tb.parent.name)
                base=pw@prest.inverted()@rest_w
                loc=base.translation
                if Rp is None: Rp=base.to_3x3()
            else:
                loc=rest_w.translation
                if t=='spine':
                    sp=src.matrix_world@src.pose.bones['DEF-hips'].matrix
                    disp=sp.translation-rest_hip_w
                    loc=rest_w.translation+SC*(YAW@disp)
                if Rp is None: Rp=rest_w.to_3x3()
            M=Rp.to_4x4(); M.translation=loc
            posed[t]=M
            # basis
            if tb.parent:
                parent_rest_local=rest4(tgt,tb.parent.name).inverted()@rest_w
                parent_base=posed[tb.parent.name]@parent_rest_local
            else:
                parent_base=rest_w
            if tb.parent:
                basis=parent_base.inverted()@M
            else:
                basis=rest_w.inverted()@M
            pb=tgt.pose.bones[t]
            pb.rotation_quaternion=basis.to_quaternion()
            pb.keyframe_insert('rotation_quaternion',frame=f)
            if t=='spine':
                pb.location=basis.to_translation()
                pb.keyframe_insert('location',frame=f)
    tr=ad.nla_tracks.new(); tr.name=clip
    st=tr.strips.new(clip,f0,new); st.name=clip
    ad.action=None
    summary[clip]=(f0,f1)
    print("clip",clip,f0,f1)
json.dump(summary,open(OUT+'.json','w'))

if RENDER:
    # render checks: put each clip on, render mid frame
    scn=bpy.context.scene
    scn.render.engine='BLENDER_WORKBENCH'
    scn.display.shading.color_type='MATERIAL'
    scn.display.shading.light='STUDIO'
    scn.render.resolution_x=480; scn.render.resolution_y=640
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); scn.collection.objects.link(cam); scn.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=2.6
    cam.location=(2.2,2.2,1.0); cam.rotation_euler=(math.radians(85),0,math.radians(135))
    for o in bpy.data.objects:
        if o in src_objs or o.name.startswith('Mannequin'): o.hide_render=True; o.hide_viewport=True
    for clip,(f0,f1) in summary.items():
        for tag,fr in (('a',f0+(f1-f0)//3),('b',f0+2*(f1-f0)//3)):
            ad.action=None
            for t in ad.nla_tracks: t.mute=(t.name!=clip)
            scn.frame_set(fr)
            scn.render.filepath=f"{OUT}_{clip}_{tag}.png"
            bpy.ops.render.render(write_still=True)
    for t in ad.nla_tracks: t.mute=False

# remove source objects
for o in list(bpy.data.objects):
    if o in src_objs or o.name.startswith('Mannequin') or o.name=='cam': 
        bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.export_scene.gltf(filepath=OUT+'.glb',export_format='GLB',export_yup=True,export_animations=True,
    export_animation_mode='NLA_TRACKS',export_skins=True,export_apply=False,export_force_sampling=True)
print("DONE",OUT)
