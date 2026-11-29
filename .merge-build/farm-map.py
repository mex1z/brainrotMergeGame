from copy import deepcopy
from itertools import count
import json, math
from pathlib import Path
import xml.etree.ElementTree as E
path=Path("src/map/MergePlots.rbxmx")
tree=E.parse(path)
world=tree.getroot().find("Item")
assets=json.loads(Path(".merge-build/farm-meshes.json").read_text(encoding="utf-8-sig"))
ids=count()
def ref(): return f"FARM{next(ids)}"
def prop(o,k): return o.find(f"Properties/*[@name='{k}']")
def name(o): return prop(o,"Name").text
def named(o): return {name(v):v for v in o.findall("Item")}
def f(o,k,a): return float(prop(o,k).findtext(a))
def assign(o,k,**data):
    for axis,v in data.items(): prop(o,k).find(axis).text=str(round(v,7))
def copy(o):
    out=deepcopy(o)
    for i in out.iter("Item"): i.set("referent",ref())
    return out
def item(parent,cls,label):
    out=E.SubElement(parent,"Item",{"class":cls,"referent":ref()})
    p=E.SubElement(out,"Properties")
    value(p,"string","Name",label)
    return out,p
def value(p,cls,key,v): E.SubElement(p,cls,name=key).text=str(v)
def coords(p,cls,key,axes,vals):
    t=E.SubElement(p,cls,name=key)
    for axis,v in zip(axes.split(),vals): E.SubElement(t,axis).text=str(round(v,7))
def content(p,key,v):
    if v: E.SubElement(E.SubElement(p,"Content",name=key),"uri").text=v
def place(parent,key,pos,scale=1,yaw=0,label=None):
    model,_=item(parent,"Model",label or key)
    source=assets[key]
    c,s=math.cos(yaw),math.sin(yaw)
    for label,frame,size,color,mesh,texture,material,alpha,maps,double in source["meshes"]:
        obj,p=item(model,"MeshPart",label)
        x,y,z=frame[:3]
        rows=[frame[3:6],frame[6:9],frame[9:12]]
        rotation=[c*x+s*z for x,z in zip(rows[0],rows[2])]+rows[1]+[-s*x+c*z for x,z in zip(rows[0],rows[2])]
        coords(p,"CoordinateFrame","CFrame","X Y Z R00 R01 R02 R10 R11 R12 R20 R21 R22",
               (pos[0]+scale*(c*x+s*z),pos[1]+scale*(y+source["size"][1]/2),pos[2]+scale*(-s*x+c*z),*rotation))
        coords(p,"Vector3","size","X Y Z",(v*scale for v in size))
        color_bytes=bytes(round(v*255) for v in color)
        for prop_name,cls,v in [("Anchored","bool","true"),("CanCollide","bool","false"),("CanTouch","bool","false"),
                               ("CanQuery","bool","false"),("DoubleSided","bool",str(double).lower()),
                               ("Transparency","float",alpha),("Material","token",material),
                               ("Color3uint8","Color3uint8",int.from_bytes(color_bytes,"big"))]: value(p,cls,prop_name,v)
        content(p,"MeshContent",mesh)
        content(p,"TextureContent",texture)
        if maps and any(maps.values()):
            _,p=item(obj,"SurfaceAppearance","SurfaceAppearance")
            for k,v in maps.items(): content(p,k+"Content",v)
    return model

world_parts=named(world)
orchard=world_parts["Orchard District"]
decor,_=item(orchard,"Model","Farm Pack Scenery")
for facing in (-1,1):
    for idx,x in enumerate((-104,-42,42,104)):
        place(decor,"AppleTree",(x,0,facing*103),.65,yaw=idx*1.35)
    for x,z in [(-134,76),(134,76),(-132,35),(132,35)]:
        place(decor,"HayBale",(x,0,z*facing),.66,yaw=facing*.9)
    place(decor,"Barn",(0,0,123*facing),.88,yaw=math.pi if facing>0 else 0)
    place(decor,"Tractor",(25*facing,0,111*facing),.76,yaw=.65*facing)
    place(decor,"WaterWell",(-120*facing,0,102*facing),.85)
    place(decor,"ProduceCart",(125*facing,0,34*facing),.75,yaw=facing*1.4)
    for idx in range(3):
        place(decor,"Hen",(119*facing+idx*2,0,54*facing+idx),.85,yaw=idx*1.6)
for i in range(1,9):
    plot=world_parts[f"Plot{i}"]
    p=named(plot)
    deck=p["Deck"]
    turn=1 if i<=4 else -1
    ox,oz=(f(deck,"CFrame",a) for a in ("X","Z"))
    def loc(x,y,z): return (ox+x*turn,y,oz+z*turn)
    packing=p["Packing House"]
    plinths=[o for o in packing.findall("Item") if name(o)=="Pad plinth"]
    for piece in plinths: packing.remove(piece)
    for piece in packing.findall("Item"):
        if name(piece) in {"Sell signpost","Sell overhead sign"}: packing.remove(piece)
    plot.remove(p["SellButton"])
    for row in range(3):
        depth=(7,-4,-17)[row]
        for side in (-1,1):
            previously=row*2+(1 if side<0 else 2)
            pad_template,chute_template=p[f"Pad{previously}"],p[f"Chute{previously}"]
            plot.remove(pad_template); plot.remove(chute_template)
            for col,x in enumerate((8.75,14,19.25)):
                slot=row*6+(0 if side<0 else 3)+col+1
                pad=copy(pad_template)
                prop(pad,"Name").text=f"Pad{slot}"
                assign(pad,"CFrame",X=ox+turn*side*x)
                assign(pad,"size",X=4.95,Z=7.5)
                pad.find(".//string[@name='Text']").text=str(slot)
                plot.append(pad)
                base=copy(plinths[0])
                assign(base,"CFrame",X=ox+side*x*turn,Y=f(pad,"CFrame","Y")-.05,Z=f(pad,"CFrame","Z"))
                assign(base,"size",X=5.16,Z=7.8)
                packing.append(base)
                chute=copy(chute_template)
                prop(chute,"Name").text=f"Chute{slot}"
                # Keep feeder lanes behind the pad row, with parallel outlets clear of the other characters.
                lane=depth-3.95-col*.39
                end=3.45
                span=x-end
                assign(chute,"CFrame",X=ox+side*turn*(end+span/2),Z=oz+lane*turn)
                assign(chute,"size",X=span,Z=.32)
                plot.append(chute)
    stall,sp=item(plot,"Model","Shard Market")
    place(stall,"FarmStand",loc(15,.33,35.7),1.02,yaw=math.pi if turn==1 else 0,label="Farm Stand")
    place(stall,"Crate",loc(21,.33,35.5),.76,yaw=i*.72)
    place(stall,"Sunflowers",loc(23.4,.33,31),.56,yaw=i)
    place(stall,"Sunflowers",loc(-25,.33,44),.52,yaw=i+1)
    marker=p["SpawnMarker"]
    for label,x,y,z in [("VendorCounter",15,.33,40.4),("VendorSidewalk",15,.4,50),("VendorPrompt",15,2.4,40.9)]:
        anchor=copy(marker)
        prop(anchor,"Name").text=label
        assign(anchor,"CFrame",**dict(zip("XYZ",loc(x,y,z))))
        stall.append(anchor)
    # Add an editable overhead sign using the existing lettering treatment.
    sign=copy(named(packing)["Factory name"])
    prop(sign,"Name").text="Shard Market sign"
    assign(sign,"CFrame",**dict(zip("XYZ",loc(15,8.8,38.36))))
    assign(sign,"size",X=8.8,Y=1.35,Z=.22)
    front=sign.find("Item[@class='SurfaceGui']")
    front.find(".//string[@name='Text']").text="SHARD MARKET"
    rear=copy(front)
    prop(rear,"Face").text="5"
    sign.append(rear)
    stall.append(sign)
E.indent(tree,space="  ")
tree.write(path,encoding="utf-8")
