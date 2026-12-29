from th import *
from th4 import shot108
LIGHT="local L=game.Lighting L.ClockTime=10.3 L.Brightness=2 L.GeographicLatitude=-48 L.Ambient=Color3.fromRGB(135,138,150) L.OutdoorAmbient=L.Ambient L.ColorShift_Top=Color3.new() for _,x in L:GetChildren() do if x:IsA('Atmosphere') then x.Color=Color3.fromRGB(190,225,255) x.Decay=Color3.fromRGB(110,170,230) x.Haze=.6 x.Glare=0 x.Density=.25 elseif x:IsA('ColorCorrectionEffect') then x.TintColor=Color3.new(1,1,1) x.Saturation=.15 elseif x:IsA('DepthOfFieldEffect') then x.Enabled=false end end"
def heroes(faces):
    for i,f in enumerate(faces):
        print(S("""local old=workspace:FindFirstChild('H%d') if old then old:Destroy() end local d=Instance.new('HumanoidDescription') d.Shirt=144076358 d.Pants=144076760 d.HairAccessory='63690008' d.Face=%d for _,n in {'Head','Torso','LeftArm','RightArm','LeftLeg','RightLeg'} do d[n..'Color']=Color3.fromRGB(255,204,153) end
local m=game.Players:CreateHumanoidModelFromDescription(d,Enum.HumanoidRigType.R15) for _,x in m:GetDescendants() do if x:IsA('LuaSourceContainer') then x:Destroy() end x.Archivable=true end m.Archivable=true m.Name='H%d' m.HumanoidRootPart.Anchored=true m:PivotTo(CFrame.new(%d,400,0)) m.Parent=workspace return m.Head.TextureID..' '..#m.Head:GetChildren()"""%(i,f,i,i*8)))
PERSON='''local function person(src,feet,yaw,HAIR,POSE,FACE) local s=workspace[src] s.Archivable=true for _,x in s:GetDescendants() do x.Archivable=true end local m=s:Clone() local h=m:FindFirstChildOfClass('Humanoid') h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None h.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff
local hair=m:FindFirstChildOfClass('Accessory').Handle local hoff=m.Head.CFrame:ToObjectSpace(hair.CFrame)
for _,x in m:GetDescendants() do if x:IsA('JointInstance') or x:IsA('Constraint') or x:IsA('WeldConstraint') or x:IsA('BodyColors') then x:Destroy() elseif x:IsA('BasePart') then x.Anchored=true x.CanCollide=false end end
local J={{'LowerTorso','UpperTorso','Waist'},{'UpperTorso','Head','Neck'}} for _,S in {'Left','Right'} do for _,j in {{'UpperTorso','UpperArm','Shoulder'},{'UpperArm','LowerArm','Elbow'},{'LowerArm','Hand','Wrist'},{'LowerTorso','UpperLeg','Hip'},{'UpperLeg','LowerLeg','Knee'},{'LowerLeg','Foot','Ankle'}} do table.insert(J,{(j[1]:find('Torso') and '' or S)..j[1],S..j[2],S..j[3]}) end end
m.LowerTorso.CFrame=CFrame.new(feet+Vector3.new(0,3.12,0))*CFrame.Angles(0,yaw,0)*(POSE.Root or CFrame.identity)
for _,j in J do local a,b=m[j[1] ],m[j[2] ] local n=j[3]..'RigAttachment' b.CFrame=a.CFrame*a[n].CFrame*(POSE[j[3] ] or CFrame.identity)*b[n].CFrame:Inverse() end
hair.Parent=m m:FindFirstChildOfClass('Accessory'):Destroy() hair.CFrame=m.Head.CFrame*HAIR*hoff
if FACE then local H=Instance.new('Part') H.Anchored=true H.CanCollide=false H.Size=Vector3.new(1.2,1.2,1.2) H.Color=Color3.fromRGB(255,204,153) H.Material=Enum.Material.Plastic H.CFrame=m.Head.CFrame local q=Instance.new('SpecialMesh') q.MeshType=Enum.MeshType.Head q.Scale=Vector3.new(1.25,1.25,1.25) q.Parent=H local d=Instance.new('Decal') d.Face=Enum.NormalId.Front d.Texture=game.ReplicatedStorage.TPF[FACE].Texture d.Parent=H H.Parent=m m.Head.Transparency=1 end
for _,S in {'Left','Right'} do m[S..'LowerArm'].Color=Color3.fromRGB(17,16,18) end
local function plate(t,w,hh,y) local p=Instance.new('Part') p.Anchored=true p.CanCollide=false p.CastShadow=false p.Material=Enum.Material.SmoothPlastic p.Color=Color3.fromRGB(10,95,165) p.Size=Vector3.new(w,hh,.03) p.CFrame=t.CFrame*CFrame.new(0,y,-t.Size.Z/2-.004) p.Parent=m end
plate(m.UpperTorso,.61,1.26,-.219) plate(m.LowerTorso,.61,.4,0)
m.Parent=sc return m end
local A=CFrame.Angles
'''
if __name__=='__main__':
    heroes([7699174,20722130,144075659,42070576]); time.sleep(1.5)
    C(LIGHT); C("for _,p in workspace:GetChildren() do if p.Name=='Weather' then p.ParticleEmitter.Enabled=false p.ParticleEmitter:Clear() end end")
    scene(PERSON+'''local hit=workspace:Raycast(Vector3.new(-41,60,-150),Vector3.new(0,-100,0)) print('ground',hit and hit.Position,hit and hit.Instance.Name)
for i=0,3 do person('H'..i,Vector3.new(-41,.0,-145-i*5),-math.pi/2,CFrame.new(0,.0+.09*i,.0+.03*i),{LeftShoulder=A(0,0,-1.85),RightShoulder=A(0,0,2.3),RightElbow=A(0,0,1.75)}) end''',40)
    cam('-27,4.6,-152.5','-41,3.4,-152.5'); shot108('h1'); cam('-34,5.4,-147.5','-41,4.8,-147.5'); shot108('h2'); con()
