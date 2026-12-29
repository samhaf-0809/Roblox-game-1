from t2 import *
from lv import cam
POSE='''
if _G.sc then _G.sc:Destroy() end local sc=Instance.new('Folder') sc.Name='ThumbScene' sc.Parent=workspace _G.sc=sc
local AT=%s local GAP=%s
local lane=workspace.Lanes.Lane1 local van=lane.Van local ch=game.Players.LocalPlayer.Character
local base=van.Chassis.CFrame
local function still(m) for _,x in m:GetDescendants() do if x:IsA('BasePart') then x.Anchored=true x.CanCollide=false elseif x:IsA('LuaSourceContainer') or x:IsA('BillboardGui') or x:IsA('SurfaceGui') or x:IsA('ProximityPrompt') or x:IsA('DragDetector') or x:IsA('Constraint') or x:IsA('Sound') then x:Destroy() end end end
if not _G.v1 then for _,m in {van,ch} do m.Archivable=true for _,x in m:GetDescendants() do x.Archivable=true if x:IsA('BasePart') then x:SetAttribute('Off',base:ToObjectSpace(x.CFrame)) end end end _G.v1=van:Clone() _G.c1=ch:Clone() end
local v,c=_G.v1:Clone(),_G.c1:Clone()
for _,m in {v,c} do for _,x in m:GetDescendants() do if x:IsA('BasePart') and x:GetAttribute('Off') then x.Anchored=true x.CFrame=AT*x:GetAttribute('Off') end end end
still(v) still(c) local h=c:FindFirstChildOfClass('Humanoid') if h then h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None h.HealthDisplayType=Enum.HumanoidHealthDisplayType.AlwaysOff h.PlatformStand=true end
v.Name='V' c.Name='C' v.Parent=sc c.Parent=sc
for _,x in van:GetDescendants() do if x:IsA('BasePart') then x.LocalTransparencyModifier=1 elseif x:IsA('Light') or x:IsA('ParticleEmitter') then x.Enabled=false end end _G.van=van
for _,x in ch:GetDescendants() do if x:IsA('BasePart') or x:IsA('Decal') then x.LocalTransparencyModifier=1 end end
for _,x in workspace:GetDescendants() do if x:IsA('BillboardGui') or x:IsA('SurfaceGui') then x.Enabled=false end end
for _,p in workspace:GetChildren() do if p.Name=='Weather' then p.ParticleEmitter.Enabled=false p.ParticleEmitter:Clear() end end if GAP then for _,p in lane.World:GetChildren() do if p.Name=='Road' and math.abs(p.Position.Z+162.5)<.1 and p.Size.Z==75 then p.LocalTransparencyModifier=1 _G.road=p
 for _,s in {{-125,GAP[1]},{GAP[2],-200}} do local q=p:Clone() q.LocalTransparencyModifier=0 q.Size=Vector3.new(22,1,s[1]-s[2]) q.Position=Vector3.new(0,-.5,(s[1]+s[2])/2) q.Parent=sc end end
 if p.Name=='Prop' and p.Size.X==23 and p.Position.Z<GAP[1]+.6 and p.Position.Z>GAP[2]-.6 then p.LocalTransparencyModifier=1 end end end
for _,i in {%s} do local m=_G.props:FindFirstChild(i[1]) if m then m=m:Clone() still(m) for _,x in m:GetDescendants() do if x.Name=='Beam' then x:Destroy() elseif x:IsA('Highlight') and x:HasTag('Rainbow') then x:RemoveTag('Rainbow') x.FillColor=Color3.fromRGB(255,60,200) end end m:PivotTo(AT*CFrame.new(i[2],i[3],i[4])*CFrame.Angles(i[5],i[6],i[7])) m.Parent=sc else print('missing',i[1]) end end
_G.fov=%s return 'ok'
'''
SCENE="for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA('ScreenGui') then g.Enabled=false end end game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.All,false) pcall(function() game:GetService('StarterGui'):SetCore('TopbarEnabled',false) end) game:GetService('UserInputService').MouseIconEnabled=false game:GetService('RunService'):BindToRenderStep('TestCam',3000,function() local a,b=workspace:GetAttribute('CA'),workspace:GetAttribute('CB') if a then workspace.CurrentCamera.CFrame=CFrame.lookAt(a,b) workspace.CurrentCamera.FieldOfView=_G.fov or 50 end end)"
def pose(at,gap,items,fov): 
    r=C(POSE%(at,'{%s,%s}'%gap if gap else 'nil',','.join("{'%s',%s}"%(n,p) for n,p in items),fov)); 
    if r!='ok': print(r)
# x across, y up, z back (behind is +z), then turns
ITEMS=[('Telly|giant rainbow','-1,9.5,13,0.3,2.2,0.35'),('Washing machine|','2,5.5,19,0.5,0.9,0.3'),('Sofa|','-1,12.5,24,0.4,0.5,-0.35'),('Moving box|','3,10.5,20.5,0.5,0.4,0.8'),('Moving box|','1,2.5,26,0.9,0.2,0.3'),('Beach ball|','2,14.5,17,0,0,0'),('Tall lamp|','0,7.5,28,0.8,0.3,0.9')]
