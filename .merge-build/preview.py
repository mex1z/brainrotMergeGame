import bpy, math
from mathutils import Vector
from xml.etree import ElementTree as ET
from collections import defaultdict
from pathlib import Path

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
map_root=ET.parse("src/map/MergePlots.rbxmx").getroot()
meshes=defaultdict(lambda:([],[]))
materials={}

def field(item,key,default=None):
    return item.findtext(f"Properties/*[@name='{key}']",default)

def material(rgb,glow=False):
    key=rgb,glow
    if key in materials: return materials[key]
    color=tuple((x/255)**2.2 for x in rgb)
    mat=bpy.data.materials.new(str(key))
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Roughness"].default_value=.78
    if glow:
        shader.inputs["Emission Color"].default_value=(*color,1)
        shader.inputs["Emission Strength"].default_value=.7
    materials[key]=mat
    return mat

cube=[(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]
cube_faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
def sphere():
    n,m=12,8
    vertices=[(0,0,1)]
    faces=[]
    for i in range(1,m):
        phi=math.pi*i/m
        for j in range(n):
            theta=2*math.pi*j/n
            vertices.append((math.sin(phi)*math.cos(theta),math.sin(phi)*math.sin(theta),math.cos(phi)))
    vertices.append((0,0,-1))
    for j in range(n):
        k=(j+1)%n
        faces.append((0,1+j,1+k))
        for i in range(m-2):
            a=1+i*n
            faces.append((a+j,a+n+j,a+n+k,a+k))
        a=1+(m-2)*n
        faces.append((a+k,a+j,len(vertices)-1))
    return vertices,faces
sphere_points,sphere_faces=sphere()

def xyz_blender(x,y,z): return (x,-z,y)
for part in map_root.findall(".//Item[@class='Part']"):
    if field(part,"Transparency")=="1": continue
    cf=part.find("Properties/CoordinateFrame")
    dims=part.find("Properties/Vector3[@name='size']")
    x,y,z=(float(cf.findtext(k)) for k in "XYZ")
    sx,sy,sz=(float(dims.findtext(k))/2 for k in "XYZ")
    matrix=[[float(cf.findtext(f"R{i}{j}")) for j in range(3)] for i in range(3)]
    color=int(field(part,"Color3uint8","8947848"))
    rgb=(color>>16&255,color>>8&255,color&255)
    round_part=field(part,"shape")=="0"
    vertices,faces=meshes[(rgb,field(part,"Material")=="288",round_part)]
    start=len(vertices)
    points,sides=(sphere_points,sphere_faces) if round_part else (cube,cube_faces)
    for a,b,c in points:
        coords=(a*sx,b*sy,c*sz)
        delta=[sum(v*d for v,d in zip(row,coords)) for row in matrix]
        vertices.append(xyz_blender(x+delta[0],y+delta[1],z+delta[2]))
    faces.extend(tuple(start+i for i in face) for face in sides)
    for surface in part.findall("Item[@class='SurfaceGui']"):
        label=surface.find("Item[@class='TextLabel']")
        text=field(label,"Text","")
        if not text.isascii() or not text.isalpha() and " " not in text: continue
        face=field(surface,"Face")
        turn=matrix[2][2]
        curve=bpy.data.curves.new(text,"FONT")
        curve.body=text
        curve.align_x="CENTER"
        curve.align_y="CENTER"
        curve.size=min(sx*3.1/max(1,len(text)), sy*1.25) if face=="2" else min(sx*3.1/max(1,len(text)),sz)
        curve.materials.append(material((255,240,202) if face=="2" else (33,66,56)))
        obj=bpy.data.objects.new(text,curve)
        bpy.context.collection.objects.link(obj)
        obj.location=xyz_blender(x+(sz+.03)*matrix[0][2],y,z+(sz+.03)*turn) if face=="2" else xyz_blender(x,y+sy+.03,z)
        obj.rotation_euler=(math.pi/2 if face=="2" else 0,0,math.atan2(-matrix[2][0],matrix[0][0]))

for (rgb,glow,smooth),(points,faces) in meshes.items():
    mesh=bpy.data.meshes.new("Scenery")
    mesh.from_pydata(points,[],faces)
    mesh.update()
    for face in mesh.polygons: face.use_smooth=smooth
    obj=bpy.data.objects.new("Scenery",mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material(rgb,glow))
bpy.ops.mesh.primitive_plane_add(size=512)
ground=bpy.context.object
ground.location.z=-.02
ground.data.materials.append(material((76,125,84)))

scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.world.use_nodes=True
scene.world.node_tree.nodes.get("Background").inputs[0].default_value=(.64,.78,.92,1)
scene.world.node_tree.nodes.get("Background").inputs[1].default_value=.42
bpy.ops.object.light_add(type="SUN")
sun=bpy.context.object
sun.rotation_euler=(.46,-.55,-.38)
sun.data.energy=3
sun.data.angle=.13
sun.data.color=(1,.88,.73)
bpy.ops.object.camera_add(location=(136,-171,157))
cam=bpy.context.object
cam.rotation_euler=(Vector((0,0,3))-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO"
cam.data.ortho_scale=342
scene.camera=cam
scene.render.resolution_x=1300
scene.render.resolution_y=830
scene.render.resolution_percentage=100
scene.render.filepath=str(Path("CitrusWorks-preview.png").resolve())
bpy.ops.render.render(write_still=True)


