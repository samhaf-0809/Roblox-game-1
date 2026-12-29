# thumbnail scenes: grab vehicles and items, then place them on this client only
from sz import *
from pose import SCENE
def props(names):
    r=S("local Cargo=require(game.ServerScriptService.Server.Systems.Cargo) local f=game.ReplicatedStorage:FindFirstChild('TP') or Instance.new('Folder') f.Name='TP' f.Parent=game.ReplicatedStorage local bad={} for _,n in {%s} do if not f:FindFirstChild(n) then local m=Cargo.exhibit(n,'') if m then m.Name=n m.Parent=f else table.insert(bad,n) end end end return 'props '..#f:GetChildren()..' missing '..table.concat(bad,',')"%','.join('"%s"'%n for n in names))
    print(r)
def grab(id):
    return C("_G.veh=_G.veh or {} local v=workspace.Lanes.Lane1.Van local b=v.Chassis.CFrame v.Archivable=true for _,x in v:GetDescendants() do x.Archivable=true end local c=v:Clone() for i,x in v:GetDescendants() do local y=c:GetDescendants()[i] if x:IsA('BasePart') then y:SetAttribute('Off',b:ToObjectSpace(x.CFrame)) end end _G.veh['%s']=c return 'chassis '..tostring(b.Position)..' look '..tostring(b.LookVector)..' size '..tostring(v:GetExtentsSize())"%id)
BASE='''if _G.sc then _G.sc:Destroy() end local sc=Instance.new('Folder') sc.Name='ThumbScene' sc.Parent=workspace _G.sc=sc
for _,m in {workspace.Lanes.Lane1.Van,game.Players.LocalPlayer.Character} do for _,x in m:GetDescendants() do if x:IsA('BasePart') or x:IsA('Decal') then x.LocalTransparencyModifier=1 elseif x:IsA('Light') or x:IsA('ParticleEmitter') or x:IsA('Beam') or x:IsA('Trail') then x.Enabled=false end end end
for _,m in workspace.Lanes.Lane1.Cargo:GetChildren() do for _,x in m:GetDescendants() do if x:IsA('BasePart') then x.LocalTransparencyModifier=1 elseif x:IsA('Highlight') or x:IsA('ParticleEmitter') then x.Enabled=false end end end
for _,x in workspace:GetDescendants() do if x:IsA('BillboardGui') or x:IsA('SurfaceGui') then x.Enabled=false end end
local function still(m) for _,x in m:GetDescendants() do if x:IsA('BasePart') then x.Anchored=true x.CanCollide=false elseif x:IsA('LuaSourceContainer') or x:IsA('BillboardGui') or x:IsA('SurfaceGui') or x:IsA('ProximityPrompt') or x:IsA('DragDetector') or x:IsA('Constraint') or x:IsA('Sound') or x:IsA('Beam') then x:Destroy() end end end
local function veh(id,AT,k) k=k or 1 local v=_G.veh[id]:Clone() still(v) v.Parent=sc for _,x in v:GetDescendants() do if x:IsA('BasePart') and x:GetAttribute('Off') then x.CFrame=AT*x:GetAttribute('Off') end end if k~=1 then v.WorldPivot=AT v:ScaleTo(k) v:PivotTo(AT) end return v end
local function item(AT,n,rare,x,y,z,a,b,c,k) local m=game.ReplicatedStorage.TP:FindFirstChild(n) if not m then print('missing',n) return end m=m:Clone() still(m) if k then m:ScaleTo(k) end
 if rare then local h=Instance.new('Highlight') h.FillColor=if rare=='gold' then Color3.fromRGB(255,195,40) else Color3.fromHSV(rare,.8,1) h.FillTransparency=if rare=='gold' then .4 else .3 h.OutlineColor=Color3.fromRGB(255,244,190) h.DepthMode=Enum.HighlightDepthMode.Occluded h.Parent=m end
 m:PivotTo(AT*CFrame.new(x,y,z)*CFrame.Angles(a,b,c)) m.Parent=sc return m end
'''
def scene(body,fov=50): print(C(BASE+body+" _G.fov=%s return 'ok'"%fov))
def start(level,vehicle):
    ask('vehicle:'+vehicle,1.3); ask('level:%d'%level,3)
