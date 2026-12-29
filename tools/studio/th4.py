from th import *
from PIL import Image
if __name__=='__main__' and len(sys.argv2)>0:
    print(dev('HD 1080')); time.sleep(.5); play(False); play(); time.sleep(1); click('X')
    props(['Rubber duck','Barrel','Treasure chest','Octopus','Giant clam',"Ship's wheel",'Mermaid statue','Deckchair','Fish crate']); start(7,'speedboat'); print(grab('speedboat')); C(SCENE)
def go(): scene('''local AT=CFrame.new(0,3.6,-309)*CFrame.Angles(.21,0,.04) local v=veh('speedboat',AT)
for _,x in v:GetDescendants() do if x:IsA('Light') then x:Destroy() elseif x:IsA('BasePart') and x.Material==Enum.Material.Neon then x.Material=Enum.Material.SmoothPlastic x.Color=Color3.fromRGB(255,236,170) end end
item(AT,'Barrel',nil,2.4,2.9,2.6,0,0,0,1.25) item(AT,'Barrel',nil,2.4,2.9,6.4,0,0,0,1.25) item(AT,'Fish crate',nil,2,2.6,10,0,.1,0,1.2)
item(AT,'Rubber duck',nil,1,8,3.4,0,-.5,.05,1.7) item(AT,'Octopus',nil,.6,7.5,9,0,-.7,-.06,2) item(AT,'Barrel',nil,.8,12.9,8.6,.5,0,.3,1.25) item(AT,'Barrel',nil,-2,2.9,4.5,0,0,0,1.25)
item(AT,'Treasure chest','gold',2.5,12.2,16,.75,1.3,.35,1.5)
local P=require(game.ReplicatedStorage.Shared.Props) local m=P.roller('shark',CFrame.new(0,0,0)) m:ScaleTo(2.1) m.WorldPivot=CFrame.new() m:PivotTo(CFrame.new(0,8,-273)*CFrame.Angles(0,-.22,0)*CFrame.Angles(.44,0,0)) m.Parent=sc
if not _G.moved then _G.moved=true for _,x in workspace.Lanes.Lane1.World:GetDescendants() do if x:IsA('BasePart') and x.Name=='Prop' and (Vector3.new(x.Position.X,0,x.Position.Z)-Vector3.new(-57,0,-293)).Magnitude<=17 and x.Size.X<100 then x.CFrame+=Vector3.new(0,0,50) x:SetAttribute('Palm',true) end end end
local w=Instance.new('Part') w.Anchored=true w.CanCollide=false w.CastShadow=false w.Material=Enum.Material.SmoothPlastic w.Color=Color3.fromRGB(34,128,222) w.Transparency=0 w.Size=Vector3.new(196,.1,700) w.Position=Vector3.new(0,.72,-290) w.Parent=sc
for _,x in workspace.Lanes.Lane1.World:GetDescendants() do if x:IsA('BasePart') then local p,c=x.Position,x.Color:ToHex() if x.Size.Y<.21 and x.Size.X>25 then x.Material=Enum.Material.SmoothPlastic x.Reflectance=0 x.Transparency=.35 x.Color=Color3.fromRGB(40,150,235) elseif x.Name~='Ground' and x.Name~='Road' and x.Name~='Quay' and (p.X>-24 or not x:GetAttribute('Palm') or p.Z>-60 or c=='627aa4' or c=='f4f7fc' or c=='a8223a' or c=='14141e') then x.LocalTransparencyModifier=1 end end end
local r=Random.new(7) local function drop(x,y,z,s,f) local p=Instance.new('Part') p.Anchored=true p.CanCollide=false p.CastShadow=false p.Material=Enum.Material.SmoothPlastic p.Color=Color3.fromRGB(244,251,255) if f then p.Shape=Enum.PartType.Cylinder p.Size=Vector3.new(.25,s,s*.7) p.CFrame=CFrame.new(x,y,z)*CFrame.Angles(0,r:NextNumber(0,3),math.pi/2) else p.Shape=Enum.PartType.Ball p.Size=Vector3.one*s p.Position=Vector3.new(x,y,z) end p.Parent=sc end
local function splash(x,z,wx,wz,n,h) for i=1,n do local a,q=r:NextNumber(0,6.28),r:NextNumber(.75,1.15) local t=r:NextNumber()^2 drop(x+math.cos(a)*wx*(q+t*.35),.4+t*h,z+math.sin(a)*wz*(q+t*.3),(1-t)*1.5+.25) end for i=1,n//3 do local a,q=r:NextNumber(0,6.28),r:NextNumber(.9,1.5) drop(x+math.cos(a)*wx*q,.8,z+math.sin(a)*wz*q,r:NextNumber(1.5,4),true) end end
splash(0,-263,6,8,170,8) splash(0,-262,7,9,90,3) for i=0,40 do local t=i/40 drop(r:NextNumber(-1,1)*(3+t*3),.5+r:NextNumber()^2*(3*(1-t)),-297+t*9,r:NextNumber(.5,1.9)) end''',44)
def shot108(n):
    snap(n); im=Image.open(f's_{n}.png').convert('RGB')
    if im.height<1080: o=Image.new('RGB',(1920,1080)); o.paste(im.crop((0,im.height-1,1920,im.height)).resize((1920,1080-im.height)),(0,im.height)); o.paste(im,(0,0)); im=o
    im.save(f's_{n}.png')
if __name__=='__main__':
    go(); cam('50,3.5,-291.5','0,12.3,-291.5'); shot108('j1'); cam('51,3.8,-312','0,12.5,-294.5'); shot108('j2'); con()
