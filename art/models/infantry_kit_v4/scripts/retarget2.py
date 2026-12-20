import bpy, sys, math, json, os
from mathutils import Matrix, Vector, Quaternion
A=sys.argv.index('--')
KITGLB=sys.argv[A+1]; OUTGLB=sys.argv[A+2]; RENDER=(len(sys.argv)>A+3 and sys.argv[A+3]=='render')
UAL1="/home/claude/anim_dl/ual1/Animation Library[Standard]/Godot/AnimationLibrary_Godot_Standard.glb"
UAL2="/home/claude/anim_dl/ual2/Universal Animation Library 2 [Standard]/Unreal-Godot/UAL2_Standard.glb"
JOBS=[(UAL1,"ual1",["Idle_Loop","Walk_Loop","Jog_Fwd_Loop","Sprint_Loop","Crouch_Idle_Loop","Crouch_Fwd_Loop","Hit_Chest","Hit_Head","Death01",
                    "Pistol_Idle_Loop","Pistol_Aim_Neutral","Pistol_Shoot","Pistol_Reload","Sword_Idle","Sword_Attack","Roll","Interact"]),
      (UAL2,"ual2",["OverhandThrow","Hit_Knockback","Sword_Regular_A","Sword_Regular_B","Sword_Block"])]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=KITGLB)
tgt=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
kit_objs=set(bpy.data.objects)

def ual1_map(tbones, sbones):
    M={'pelvis':'DEF-hips','spine_01':'DEF-spine.001','spine_02':'DEF-spine.002','spine_03':'DEF-spine.003','neck_01':'DEF-neck','Head':'DEF-head'}
    for sd,su in (('l','L'),('r','R')):
        M[f'clavicle_{sd}']=f'DEF-shoulder.{su}'; M[f'upperarm_{sd}']=f'DEF-upper_arm.{su}'; M[f'lowerarm_{sd}']=f'DEF-forearm.{su}'; M[f'hand_{sd}']=f'DEF-hand.{su}'
        M[f'thigh_{sd}']=f'DEF-thigh.{su}'; M[f'calf_{sd}']=f'DEF-shin.{su}'; M[f'foot_{sd}']=f'DEF-foot.{su}'; M[f'ball_{sd}']=f'DEF-toe.{su}'
        for f,fn in (('index','f_index'),('middle','f_middle'),('ring','f_ring'),('pinky','f_pinky')):
            for i in (1,2,3): M[f'{f}_0{i}_{sd}']=f'DEF-{fn}.0{i}.{su}'
        for i in (1,2,3): M[f'thumb_0{i}_{sd}']=f'DEF-thumb.0{i}.{su}'
    return {t:s for t,s in M.items() if t in tbones and s in sbones}
def ual2_map(tbones, sbones):
    return {t:t for t in tbones if t in sbones and t!='root'}

def facing(arm, foot, toe):
    f=arm.data.bones[foot].head_local; t=arm.data.bones[toe].head_local
    return 1 if (arm.matrix_world@t).y > (arm.matrix_world@f).y else -1
def rest3(arm,b): return (arm.matrix_world@arm.data.bones[b].matrix_local).to_3x3()
def rest4(arm,b): return arm.matrix_world@arm.data.bones[b].matrix_local

order=[]
def walk(b):
    order.append(b.name)
    for c in b.children: walk(c)
for b in tgt.data.bones:
    if b.parent is None: walk(b)
HIP='pelvis'
tgt.animation_data_create(); ad=tgt.animation_data
for pb in tgt.pose.bones: pb.rotation_mode='QUATERNION'
summary={}
for path,tag,clips in JOBS:
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path)
    new_objs=[o for o in bpy.data.objects if o not in before]
    src=[o for o in new_objs if o.type=='ARMATURE'][0]
    MAP=(ual1_map if tag=='ual1' else ual2_map)(set(b.name for b in tgt.data.bones), set(b.name for b in src.data.bones))
    hipsrc=MAP[HIP]
    same = facing(src, MAP['foot_l'], MAP['ball_l']) == facing(tgt,'foot_l','ball_l')
    YAW=Matrix.Identity(3) if same else Matrix.Rotation(math.pi,3,'Z')
    SC=tgt.data.bones[HIP].head_local.z/src.data.bones[hipsrc].head_local.z
    print(tag,"mapped",len(MAP),"yaw180" if not same else "same facing","hipscale",round(SC,3))
    for clip in clips:
        act=bpy.data.actions.get(clip)
        if act is None: print("MISSING",clip); continue
        src.animation_data.action=act
        f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
        newa=bpy.data.actions.new(clip); ad.action=newa
        rest_hip=rest4(src,hipsrc).translation
        for f in range(f0,f1+1):
            bpy.context.scene.frame_set(f)
            posed={}
            for t in order:
                tb=tgt.data.bones[t]; Rt=rest3(tgt,t); rest_w=rest4(tgt,t)
                Rp=None
                if t in MAP:
                    s=MAP[t]; Rsp=(src.matrix_world@src.pose.bones[s].matrix).to_3x3(); Rsr=rest3(src,s)
                    D=YAW@(Rsp@Rsr.inverted())@YAW.inverted()
                    R1=D@Rt; d1=D@(Rt@Vector((0,1,0))); ds=YAW@(Rsp@Vector((0,1,0)))
                    Rp=d1.rotation_difference(ds).to_matrix()@R1
                if tb.parent:
                    base=posed[tb.parent.name]@rest4(tgt,tb.parent.name).inverted()@rest_w
                    loc=base.translation
                    if t==HIP:
                        sp=src.matrix_world@src.pose.bones[hipsrc].matrix
                        loc=loc+SC*(YAW@(sp.translation-rest_hip))
                    if Rp is None: Rp=base.to_3x3()
                    parent_base=posed[tb.parent.name]@rest4(tgt,tb.parent.name).inverted()@rest_w
                    M=Rp.to_4x4(); M.translation=loc
                    basis=parent_base.inverted()@M
                else:
                    M=rest_w.copy(); basis=Matrix.Identity(4)
                posed[t]=M
                pb=tgt.pose.bones[t]
                pb.rotation_quaternion=basis.to_quaternion()
                pb.keyframe_insert('rotation_quaternion',frame=f)
                if t==HIP:
                    pb.location=basis.to_translation(); pb.keyframe_insert('location',frame=f)
        tr=ad.nla_tracks.new(); tr.name=clip; st=tr.strips.new(clip,f0,newa); st.name=clip
        ad.action=None; summary[clip]=(f0,f1); print("clip",clip,f0,f1)
    for o in new_objs: bpy.data.objects.remove(o,do_unlink=True)
json.dump(summary,open(OUTGLB+'.json','w'))
if RENDER:
    scn=bpy.context.scene; scn.render.engine='BLENDER_WORKBENCH'
    scn.display.shading.color_type='TEXTURE'; scn.display.shading.light='STUDIO'
    scn.render.resolution_x=480; scn.render.resolution_y=640
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); scn.collection.objects.link(cam); scn.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=2.6; cam.location=(-2.2,2.2,1.0); cam.rotation_euler=(math.radians(85),0,math.radians(-135))
    for clip,(f0,f1) in summary.items():
        for tag,fr in (('a',f0+(f1-f0)//3),('b',f0+2*(f1-f0)//3)):
            for t in ad.nla_tracks: t.mute=(t.name!=clip)
            scn.frame_set(fr); scn.render.filepath=f"{OUTGLB}_{clip}_{tag}.png"; bpy.ops.render.render(write_still=True)
    for t in ad.nla_tracks: t.mute=False
    bpy.data.objects.remove(cam,do_unlink=True)
bpy.ops.export_scene.gltf(filepath=OUTGLB,export_format='GLB',export_yup=True,export_animations=True,
    export_animation_mode='NLA_TRACKS',export_skins=True,export_force_sampling=True,export_image_format='AUTO')
print("DONE")
