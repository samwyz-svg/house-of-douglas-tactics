import bpy,bmesh,os,math
import numpy as np
def load_src(src):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src)
    o=max((x for x in bpy.context.scene.objects if x.type=='MESH'),key=lambda x:len(x.data.polygons))
    m=o.matrix_world.copy(); o.parent=None; o.matrix_world=m; act(o); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    return o
def act(o):
    bpy.ops.object.select_all(action='DESELECT'); o.hide_set(False); o.select_set(True); bpy.context.view_layer.objects.active=o
def ntris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def dup(o,name):
    d=o.copy(); d.data=o.data.copy(); d.name=name; d.data.name=name; bpy.context.scene.collection.objects.link(d); return d
def weld(o,dist=1e-5):
    if o.data.has_custom_normals: act(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=dist); bm.to_mesh(o.data); bm.free()
def decimate(o,tris):
    for _ in range(4):
        n=ntris(o)
        if n<=tris: break
        m=o.modifiers.new('d','DECIMATE'); m.ratio=max(tris/n*.995,1e-5); m.use_collapse_triangulate=True
        act(o); bpy.ops.object.modifier_apply(modifier=m.name)
def voxel(o,size):
    act(o); o.data.remesh_voxel_size=size; o.data.remesh_voxel_adaptivity=0; o.data.use_remesh_preserve_attributes=False; bpy.ops.object.voxel_remesh()
def drop_specks(o,frac=.004):
    '''remove loose bits (inner bubbles, crumbs) with under frac of the faces'''
    bm=bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); seen=set(); kill=[]
    for f in bm.faces:
        if f.index in seen: continue
        st=[f]; seen.add(f.index); isl=[]
        while st:
            g=st.pop(); isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in seen: seen.add(h.index); st.append(h)
        if len(isl)<frac*len(bm.faces): kill+=isl
    bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(o.data); bm.free()
def outer_only(o,elev=(-10,55),ndir=48,eps=.002):
    '''keep the faces that can be seen from outside (sideways and above): turns thick cloth into one layer'''
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    bm=bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bm.normal_update(); T=BVHTree.FromBMesh(bm)
    ds=[]
    for i in range(ndir):
        e=math.radians(elev[0]+(elev[1]-elev[0])*((i*0.618)%1)); a=2*math.pi*i/ndir
        ds.append(Vector((math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e))))
    n=len(bm.faces); vis=np.zeros(n,bool)
    for f in bm.faces:
        c=f.calc_center_median()+f.normal*eps
        for d in ds:
            if d.dot(f.normal)>.12 and T.ray_cast(c,d)[0] is None: vis[f.index]=True; break
    for _ in range(4):
        new=vis.copy()
        for f in bm.faces:
            nb=[g.index for e in f.edges for g in e.link_faces if g is not f]
            k=sum(vis[x] for x in nb)
            if vis[f.index] and k<=1: new[f.index]=False
            elif not vis[f.index] and k>=len(nb)-1: new[f.index]=True
        vis=new
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not vis[f.index]],context='FACES'); bm.to_mesh(o.data); bm.free()
def principled(mat): return next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
def smooth(o,ang=50):
    act(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(ang)) if hasattr(bpy.ops.object,'shade_smooth_by_angle') else bpy.ops.object.shade_smooth()
def finish_keep(o,name):
    smooth(o,60); o.data.materials[0].name=name
def bake(hi,lo,name,size=1024,cage=.012,dist=.03,samples=4,uvmargin=.004,recolour=None):
    """New UVs on lo, colour / roughness+metal / normal baked from hi (which may carry only the wanted faces)."""
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=samples; s.cycles.use_denoising=False
    act(lo)
    while lo.data.uv_layers: lo.data.uv_layers.remove(lo.data.uv_layers[0])
    lo.data.uv_layers.new(name='UVMap'); smooth(lo,60)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=uvmargin,area_weight=0,correct_aspect=True)
    bpy.ops.object.mode_set(mode='OBJECT')
    src=hi.data.materials[0]; P=principled(src); nt=src.node_tree
    outn=next(n for n in nt.nodes if n.type=='OUTPUT_MATERIAL')
    em=nt.nodes.new('ShaderNodeEmission')
    def feed(sock):
        for l in list(em.inputs[0].links): nt.links.remove(l)
        if sock.is_linked: nt.links.new(sock.links[0].from_socket,em.inputs[0])
        else:
            v=sock.default_value; em.inputs[0].default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
    m=bpy.data.materials.new(name); m.use_nodes=True; n2=m.node_tree; lo.data.materials.clear(); lo.data.materials.append(m)
    tex=n2.nodes.new('ShaderNodeTexImage'); n2.nodes.active=tex
    def go(kind,cs):
        im=bpy.data.images.new(f'{name}_{kind}',size,size,alpha=False); im.colorspace_settings.name=cs; tex.image=im
        act(lo); hi.select_set(True)
        bpy.ops.object.bake(type='NORMAL' if kind=='normal' else 'EMIT',use_selected_to_active=True,cage_extrusion=cage,max_ray_distance=dist,margin=10,margin_type='EXTEND')
        a=np.empty(size*size*4,'f'); im.pixels.foreach_get(a); return im,a.reshape(size,size,4)
    nt.links.new(em.outputs[0],outn.inputs[0]); feed(P.inputs['Base Color']); col,ca=go('color','sRGB')
    feed(P.inputs['Roughness']); r,ra=go('r','Non-Color'); feed(P.inputs['Metallic']); me,ma=go('m','Non-Color')
    mk=None
    if 'mask_node' in hi:
        mn=nt.nodes[hi['mask_node']]
        for l in list(em.inputs[0].links): nt.links.remove(l)
        nt.links.new(mn.outputs[0],em.inputs[0]); _,mk=go('mask','Non-Color')
    nt.links.new(P.outputs[0],outn.inputs[0]); nor,na=go('normal','Non-Color')
    if mk is not None:
        k=mk[:,:,:1]; na[:,:,:3]=na[:,:,:3]*(1-k)+np.array([.5,.5,1.])*k; nor.pixels.foreach_set(na.astype('f').ravel())
    if recolour is not None:
        ca[:,:,:3],wool=recolour(ca[:,:,:3]); ma[:,:,0]*=1-wool; ra[:,:,0]=ra[:,:,0]*(1-wool)+.88*wool; col.pixels.foreach_set(ca.ravel())
    orm=bpy.data.images.new(f'{name}_orm',size,size,alpha=False); orm.colorspace_settings.name='Non-Color'
    o=np.ones_like(ra); o[:,:,1]=ra[:,:,0]; o[:,:,2]=ma[:,:,0]; orm.pixels.foreach_set(o.ravel())
    p2=principled(m); L=n2.links
    def T(im):
        t=n2.nodes.new('ShaderNodeTexImage'); t.image=im; im.pack(); return t
    n2.nodes.remove(tex); L.new(T(col).outputs[0],p2.inputs['Base Color'])
    sp=n2.nodes.new('ShaderNodeSeparateColor'); L.new(T(orm).outputs[0],sp.inputs[0]); L.new(sp.outputs[1],p2.inputs['Roughness']); L.new(sp.outputs[2],p2.inputs['Metallic'])
    nm=n2.nodes.new('ShaderNodeNormalMap'); L.new(T(nor).outputs[0],nm.inputs['Color']); L.new(nm.outputs[0],p2.inputs['Normal'])
    m.use_backface_culling=False
    return ca
def export(o,dst):
    """dst is a staging file; finish.py (system Python) makes the final small copy."""
    os.makedirs(os.path.dirname(os.path.abspath(dst)),exist_ok=True); act(o)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst),export_format='GLB',use_selection=True,export_animations=False,export_tangents=False)

def paint_out(o,balls):
    """hide crests: inside each ball (x,y,z,r) use the plain material colour found just outside it, no metal, smooth surface"""
    me=o.data; mat=me.materials[0]; nt=mat.node_tree; P=principled(mat); L=nt.links
    im=next(l.from_node.image for l in P.inputs['Base Color'].links); w,h=im.size
    px=np.empty(w*h*4,'f'); im.pixels.foreach_get(px); px=px.reshape(h,w,4)
    uv=np.empty(len(me.loops)*2,'f'); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,2)
    vi=np.empty(len(me.loops),'i'); me.loops.foreach_get('vertex_index',vi); co=np.empty(len(me.vertices)*3,'f'); me.vertices.foreach_get('co',co); Q=co.reshape(-1,3)[vi]
    g=nt.nodes.new('ShaderNodeNewGeometry'); noise=nt.nodes.new('ShaderNodeTexNoise'); noise.inputs['Scale'].default_value=60; L.new(g.outputs['Position'],noise.inputs['Vector'])
    def mixin(name,typ,mask,val=None,src=None):
        s=P.inputs[name]; m=nt.nodes.new('ShaderNodeMix'); m.data_type=typ
        i={'FLOAT':(2,3,0),'VECTOR':(4,5,1),'RGBA':(6,7,2)}[typ]
        if s.is_linked: L.new(s.links[0].from_socket,m.inputs[i[0]])
        elif name=='Normal': L.new(g.outputs['Normal'],m.inputs[i[0]])
        else: m.inputs[i[0]].default_value=s.default_value
        if src: L.new(src,m.inputs[i[1]])
        else: m.inputs[i[1]].default_value=val
        L.new(mask,m.inputs[0]); L.new(m.outputs[i[2]],s)
    masks=[]
    for x,y,z,r in balls:
        d=np.linalg.norm(Q-[x,y,z],axis=1); k=(d>r*1.05)&(d<r*1.5)
        c=np.median(px[(np.clip(uv[k,1],0,.9999)*h).astype(int),(np.clip(uv[k,0],0,.9999)*w).astype(int),:3],0); print('PAINT',(x,y,z),c.round(3),int(k.sum()))
        rough=.6; rs=P.inputs['Roughness']; sk=rs
        while sk.is_linked and sk.links[0].from_node.type!='TEX_IMAGE': sk=next(i for i in sk.links[0].from_node.inputs if i.is_linked)
        if sk.is_linked and not masks:
            ri=sk.links[0].from_node.image; rw,rh=ri.size; rp_=np.empty(rw*rh*4,'f'); ri.pixels.foreach_get(rp_); rp_=rp_.reshape(rh,rw,4); o['r_ring']=1
        if sk.is_linked or masks: rough=float(np.median(rp_[(np.clip(uv[k,1],0,.9999)*rh).astype(int),(np.clip(uv[k,0],0,.9999)*rw).astype(int),1]))
        print('PAINT rough',rough); lin=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
        vm=nt.nodes.new('ShaderNodeVectorMath'); vm.operation='DISTANCE'; L.new(g.outputs['Position'],vm.inputs[0]); vm.inputs[1].default_value=(x,y,z)
        mr=nt.nodes.new('ShaderNodeMapRange'); L.new(vm.outputs['Value'],mr.inputs['Value']); mr.inputs['From Min'].default_value=r*.93; mr.inputs['From Max'].default_value=r*1.05; mr.inputs['To Min'].default_value=1; mr.inputs['To Max'].default_value=0
        masks.append(mr.outputs[0]); rp=nt.nodes.new('ShaderNodeMix'); rp.data_type='RGBA'; L.new(noise.outputs[0],rp.inputs[0]); rp.inputs[6].default_value=(*(lin*.75),1); rp.inputs[7].default_value=(*(lin*1.25),1)
        mixin('Base Color','RGBA',mr.outputs[0],src=rp.outputs[2]); mixin('Roughness','FLOAT',mr.outputs[0],rough); mixin('Metallic','FLOAT',mr.outputs[0],0.); mixin('Normal','VECTOR',mr.outputs[0],src=g.outputs['Normal'])
    tot=masks[0]
    for k in masks[1:]:
        ad=nt.nodes.new('ShaderNodeMath'); ad.operation='MAXIMUM'; L.new(tot,ad.inputs[0]); L.new(k,ad.inputs[1]); tot=ad.outputs[0]
    o['mask_node']=tot.node.name
def khaki(c):
    """green cloth -> drab khaki-brown wool; fur, trim, belt and lining stay"""
    r,g,b=c[...,0],c[...,1],c[...,2]; k=np.clip((g/np.maximum(np.maximum(r,b),.004)-1.06)/.18,0,1)[...,None]
    l=(.35*r+.55*g+.1*b)[...,None]; t=np.clip(l*2.15,0,1)*np.array([1.0,.83,.58]); return (c*(1-k)+t*k).astype('f'),k[...,0]
