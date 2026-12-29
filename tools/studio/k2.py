from t10 import *
import re
def setupk():
    r=S("local Cargo=require(game.ServerScriptService.Server.Systems.Cargo) local f=game.ReplicatedStorage:FindFirstChild('TP') or Instance.new('Folder') f.Name='TP' f.Parent=game.ReplicatedStorage local o={} for _,q in {{'Fridge',''},{'Washing machine',''},{'Telly',''},{'Moving box',''},{'Rolled rug',''},{'Bowling ball',''},{'Tall lamp',''},{'Sofa','golden'},{'Telly','rainbow'}} do local m=Cargo.exhibit(q[1],q[2]) local n=q[2]=='' and q[1] or q[2]..' '..q[1] if m and not f:FindFirstChild(n) then m.Name=n m.Parent=f end table.insert(o,n..(m and '' or ' MISSING')) end return table.concat(o,', ')")
    print(r); heroes([0]); time.sleep(.6)
    print(S("local f=game.ReplicatedStorage:FindFirstChild('TPF') or Instance.new('Folder') f.Name='TPF' f.Parent=game.ReplicatedStorage local m=game:GetService('InsertService'):LoadAsset(23932048) local d=m:FindFirstChildWhichIsA('Decal',true) d.Name='a' d.Parent=f return 'face'"))
def veh_(v): ask('vehicle:'+v,1.6); print(grab(v))
SUN="local L=game.Lighting L.ClockTime=10.6 L.GeographicLatitude=20 L.Ambient=Color3.fromRGB(150,150,158) L.OutdoorAmbient=L.Ambient L.Brightness=2.2 "
LOAD={'pickup':'''
put('Fridge',-2.35,3.5,.35,0,math.pi,0) put('Washing machine',2.2,2.3,.35,0,math.pi,0) put('Telly',1.45,5.6,.5,0,math.pi,0)
put('Moving box',-2.35,2,3.6,0,.05,0) put('Moving box',.85,2,3.6,0,-.04,0) put('Moving box',-2.3,5,3.6,0,.12,0)
put('Washing machine',-2.2,2.3,6.85,0,math.pi,0) put('Moving box',1.1,2,6.85,0,.05,0) put('Rolled rug',1.6,4.3,5.6,0,math.pi/2,0) put('Bowling ball',-2.2,5.1,6.85,0,0,0)'''}
def pack(v='pickup',sofa='.2,9.6,11.5',srot='.18,.35,.3',man='4.6,0,16.2',yaw=.75,wait=None,fov=50,py=2.9):
    body=CARRY.replace('local U=FS','local U=.0070')+'''
local v=veh('%s',CFrame.new(0,%s,0)) local AT=CFrame.new(0,%s,0)
local function put(n,x,y,z,a,b,c) return item(AT,n,nil,x,y,z,a,b,c) end
%s
for _,m in workspace.Lanes.Lane1.Cargo:GetChildren() do for _,x in m:GetDescendants() do if x:IsA('BasePart') then x.LocalTransparencyModifier=0 elseif x:IsA('Highlight') then x.Enabled=true end end end
local SF=CFrame.new(%s)*CFrame.Angles(%s) local sofa=item(SF,'golden Sofa',nil,0,0,0,0,0,0)
%s
local m=person('H0',Vector3.new(%s),%s,CFrame.new(0,.12,0)*A(.2,0,0),{Root=A(.06,0,0),Waist=A(.12,0,0),Neck=A(.12,0,0),LeftHip=A(.35,0,-.05),LeftKnee=A(-.4,0,0),RightHip=A(-.3,0,.05),RightKnee=A(-.12,0,0)},'a')
local low=1e9 for _,n in {'LeftFoot','RightFoot'} do local f=m[n] for _,sx in {-1,1} do for _,sy in {-1,1} do for _,sz in {-1,1} do low=math.min(low,(f.CFrame*(f.Size/2*Vector3.new(sx,sy,sz))).Y) end end end end
for _,p in m:GetDescendants() do if p:IsA('BasePart') then p.CFrame+=Vector3.new(0,-low,0) end end
local W=CFrame.Angles(0,%s,0) for _,Q in {'Left','Right'} do local s=Q=='Left' and -1 or 1 limb(m,Q,m.UpperTorso.Position+W.LookVector*.35+W.RightVector*s*1.75+Vector3.new(0,2.9,0),W.RightVector*s-W.LookVector*.3) end face(m,.74)
for _,x in workspace:GetDescendants() do if x:IsA('BasePart') and (x.Name:find('Arrow') or x.Name=='Guide' or (x.Material==Enum.Material.Neon and x.Color.R>.95 and x.Color.B<.2 and x.Position.Y>5 and x.Position.Y<12 and x.Position.Z>-25 and x.Position.X>20)) then x.LocalTransparencyModifier=1 end end
'''%(v,py,py,LOAD[v],sofa,srot,wait,man,yaw,yaw)
    scene(body,fov)
WAIT='''local G=CFrame.new(0,0,0) item(G,'Fridge',nil,12,3.1,5,0,2.6,0) item(G,'rainbow Telly',nil,11.6,1.6,11,0,2.5,0) item(G,'Moving box',nil,16,1.6,9,0,.3,0) item(G,'Bowling ball',nil,8.6,1.1,13.4,0,0,0) item(G,'Washing machine',nil,17,1.9,3,0,2.8,0)'''
LOAD['van']='''
put('Fridge',-2.7,3.5,-.7,0,math.pi,0) put('Washing machine',2.6,2.3,-.7,0,math.pi,0) put('Washing machine',2.6,5.9,-.7,0,math.pi,0) put('Telly',1.85,9.2,-.5,0,math.pi,0)
for _,x in {-2.75,.8} do for i=0,1 do put('Moving box',x,2+i*3,2.4,0,.03-i*.06,0) end end put('Moving box',-2.7,8,2.4,0,.14,0)
put('Washing machine',-2.6,2.3,5.6,0,math.pi,0) put('Washing machine',-2.6,5.9,5.6,0,math.pi,0) put('Moving box',.8,2,5.5,0,0,0) put('Moving box',.8,5,5.5,0,.05,0)
put('Rolled rug',.9,7.3,4.4,0,math.pi/2,0) put('Bowling ball',-2.6,8.7,5.4,0,0,0) put('Moving box',-2.7,2,8.9,0,0,0) put('Fridge',-2.7,6.5,8.9,0,math.pi,0)'''
WAIT='''local G=CFrame.new(0,0,0) item(G,'Fridge',nil,14.5,3,-2,0,2.7,0) item(G,'rainbow Telly',nil,11.6,1.5,6,0,2.5,0) item(G,'Moving box',nil,16,1.5,3,0,.3,0) item(G,'Bowling ball',nil,9.6,1,10.5,0,0,0) item(G,'Washing machine',nil,10.5,1.8,-2.5,0,2.8,0)
for _,x in sc:GetDescendants() do if x:IsA('Highlight') and x:HasTag('Rainbow') then x:RemoveTag('Rainbow') x.FillColor=Color3.fromHSV(.88,.85,1) end end'''

WAIT1="local G=CFrame.new(0,0,0) item(G,'rainbow Telly',nil,11,1.5,13.5,0,2.6,0) item(G,'Moving box',nil,14.5,1.5,6.5,0,.3,0) item(G,'Bowling ball',nil,8.2,1,15.5,0,0,0) item(G,'Washing machine',nil,9.8,1.8,6,0,2.6,0) item(G,'Fridge',nil,17,3,10,0,2.4,0) "+WAIT[WAIT.index('for _,x in sc'):]
WAIT2="local G=CFrame.new(0,0,0) item(G,'Fridge',nil,13.5,3,-4,0,2.7,0) item(G,'rainbow Telly',nil,11,1.5,3.5,0,2.3,0) item(G,'Moving box',nil,14.5,1.5,.6,0,.3,0) item(G,'Bowling ball',nil,8.8,1,8.4,0,0,0) item(G,'Washing machine',nil,9.8,1.8,-3.5,0,2.8,0) "+WAIT[WAIT.index('for _,x in sc'):]
def p1(): pack('van',sofa='3.4,13.2,10.4',srot='0,2.36,.3',man='1.5,0,17.6',yaw=-.1,wait=WAIT1,fov=46); cam('-18,14,31','2.6,6.4,5')
def p2(): pack('van',sofa='1.8,13.4,10.6',srot='0,-2.5,-.28',man='-2.2,0,18.2',yaw=-.35,wait=WAIT2,fov=50); cam('20,13.5,24','1.5,6.2,4')
