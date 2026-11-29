from copy import deepcopy
from itertools import count
from pathlib import Path
from math import hypot
import xml.etree.ElementTree as E
path=Path("src/map/MergePlots.rbxmx")
tree=E.parse(path)
world=tree.getroot().find("Item")
serial=count()
def prop(o,k): return o.find(f"Properties/*[@name='{k}']")
def name(o): return prop(o,"Name").text
def named(o): return {name(child):child for child in o.findall("Item")}
def get(o,k,axis): return float(prop(o,k).findtext(axis))
def put(o,k,**values):
    for field,v in values.items(): prop(o,k).find(field).text=str(round(v,8))
def group(o,label):
    out=E.SubElement(o,"Item",{"class":"Model","referent":f"STEP{next(serial)}"})
    E.SubElement(E.SubElement(out,"Properties"),"string",name="Name").text=label
    return out
orchard=named(world)["Orchard District"]
template=named(orchard)["Street lantern"]
for part in orchard.findall("Item[@class='Part']"):
    if name(part) in {"Orchard ridge","Citrus trunk","Citrus crown","Tangerine"}:
        z=get(part,"CFrame","Z")
        put(part,"CFrame",Z=z+(22 if z>0 else -22))
for i in range(1,9):
    plot=named(world)[f"Plot{i}"]
    parts=named(plot)
    packing=parts["Packing House"]
    turn=1 if i<=4 else -1
    ox=get(parts["Deck"],"CFrame","X")
    oz=get(parts["Deck"],"CFrame","Z")-21*turn
    for part in plot.iter("Item[@class='Part']"):
        put(part,"CFrame",Z=get(part,"CFrame","Z")-21*turn)
    terraces=group(plot,"Terraces")
    forecourt=group(plot,"Roadside Forecourt")
    def block(parent,label,x,y,z,size,color,solid=True):
        o=deepcopy(template)
        o.set("referent",f"STEP{next(serial)}")
        prop(o,"Name").text=label
        prop(o,"Color3uint8").text=str(int(color,16))
        prop(o,"CanCollide").text=str(solid).lower()
        put(o,"CFrame",X=ox+x*turn,Y=y,Z=oz+z*turn)
        put(o,"size",**dict(zip("XYZ",size)))
        parent.append(o)
    block(forecourt,"Building apron",0,.15,37.5,(54,.3,21),"DAD3B7")
    block(forecourt,"Entry walk",0,.317,37.5,(8,.024,21),"F7E9CA",False)
    for x,side in [(-15,"Left"),(15,"Right")]:
        block(forecourt,side+" building lot",x,.317,37.5,(20,.028,15.5),"C4C8A9",False)
    rise={7:.75,-4:3.4,-17:6.0}
    for side in (-1,1):
        for z,depth in [(7,11),(-4,11),(-17,15)]:
            floor=.8+rise[z]
            block(terraces,"Terrace foundation",side*14,floor/2,z,(16.5,floor,depth),"B6AD91")
            block(terraces,"Terrace tile",side*14,floor+.01,z,(16.35,.018,depth-.05),"E7D8AF",False)
        segments=[(13.5,11.5,.38),(11.5,1.5,.75),(1.5,.25,1.42),(.25,-1,2.08),
                  (-1,-2.25,2.74),(-2.25,-9.5,3.4),(-9.5,-10.75,4.05),
                  (-10.75,-12,4.7),(-12,-13.25,5.35),(-13.25,-24.5,6)]
        for start,end,height in segments:
            floor=.8+height
            block(terraces,"Stair tread",side*24,floor/2,(start+end)/2,(4.2,floor,start-end),"C8BA98")
    plinths=[p for p in packing.findall("Item") if name(p)=="Pad plinth"]
    assert len(plinths)==6
    for slot in range(1,7):
        new_slot=(5,6,3,4,1,2)[slot-1]
        z=(-17,-4,7)[(slot-1)//2]
        for part in (parts[f"Pad{slot}"],parts[f"Chute{slot}"],plinths[slot-1]):
            put(part,"CFrame",Y=get(part,"CFrame","Y")+rise[z],Z=oz+z*turn)
        for kind in ("Pad","Chute"):
            part=parts[f"{kind}{slot}"]
            prop(part,"Name").text=f"{kind}{new_slot}"
            text=part.find(".//string[@name='Text']")
            if text is not None: text.text=str(new_slot)
    slope=7/37
    scale=hypot(1,slope)
    c,s=1/scale,slope/scale
    for part in [*plot.findall("Item[@class='Part']"),*packing.findall("Item[@class='Part']")]:
        label=name(part)
        if label in {"Conveyor","ConveyorRail","Belt running light","Conveyor tread"}:
            z=(get(part,"CFrame","Z")-oz)*turn
            y=get(part,"CFrame","Y")+(14-z)*slope
            put(part,"CFrame",Y=y,R11=c,R12=-s,R21=s*turn,R22=c*turn)
            if label!="Conveyor tread": put(part,"size",Z=get(part,"size","Z")*scale)
        elif label=="Canopy column":
            put(part,"CFrame",Y=get(part,"CFrame","Y")+3)
            put(part,"size",Y=get(part,"size","Y")+6)
        elif label in {"Rear fascia","Factory name","Canvas stripe","Scalloped valance"}:
            put(part,"CFrame",Y=get(part,"CFrame","Y")+6)
E.indent(tree,space="  ")
tree.write(path,encoding="utf-8")
