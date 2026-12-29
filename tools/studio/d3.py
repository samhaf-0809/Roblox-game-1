from lib import *
LN='workspace.Lanes.Lane1'
PACK='''local V=require(game.ReplicatedStorage.Shared.Vehicles) local d=V.find(workspace.Lanes.Lane1:GetAttribute('Vehicle')) local ch=workspace.Lanes.Lane1.Van.Chassis
local v=ch.CFrame local half=ch.Size.Z/2 local lim=d.width/2-0.6 local x,z,rowz=-lim,-half+d.bedFrom+0.6,0 local n=0
local L=workspace.Lanes.Lane1.Cargo:GetChildren() table.sort(L,function(a,b) local p,q=a.PrimaryPart.Size,b.PrimaryPart.Size if d.id=='bicycle' then p,q=q,p end return p.X*p.Z>q.X*q.Z end)
local left={}
for _,m in L do local s=m.PrimaryPart.Size local turn=CFrame.identity if s.X>2*lim and s.Z<=2*lim then turn=CFrame.Angles(0,math.pi/2,0) s=Vector3.new(s.Z,s.Y,s.X) end
if x+s.X>lim then x=-lim z+=rowz+0.1 rowz=0 end if z+s.Z<half-0.5 then m.PrimaryPart.Anchored=false m.PrimaryPart.CollisionGroup='Loose' m:PivotTo(v*CFrame.new(x+s.X/2,0.6+s.Y/2,z+s.Z/2)*turn) m.PrimaryPart.AssemblyLinearVelocity=Vector3.zero x+=s.X+0.1 rowz=math.max(rowz,s.Z) n+=1 else table.insert(left,m) end end
if d.rack then local z=-half+d.rack.from+0.5 for _,m in left do local s=m.PrimaryPart.Size if z+s.Z<-half+d.rack.to then m.PrimaryPart.Anchored=false m.PrimaryPart.CollisionGroup='Loose' m:PivotTo(v*CFrame.new(0,d.rack.height+0.2+s.Y/2,z+s.Z/2)) m.PrimaryPart.AssemblyLinearVelocity=Vector3.zero z+=s.Z+0.1 n+=1 end end end
task.wait(1.5) local pl=game.Players:GetPlayers()[1] SIT task.wait(.4) return d.name..': packed '..n..'/'..#L..' aboard '..workspace.Lanes.Lane1:GetAttribute('LoadCount')..' worth '..workspace.Lanes.Lane1:GetAttribute('LoadValue')..' order '..workspace.Lanes.Lane1:GetAttribute('Order')'''
SITME='workspace.Lanes.Lane1.Van.DriverSeat:Sit(pl.Character.Humanoid)'
PACKRAW=PACK
PACK=PACK.replace('SIT',SITME)
SITBOT="""local rig=workspace:FindFirstChild('Rig_Lane1') if rig then rig:Destroy() end pl.Character.Archivable=true rig=pl.Character:Clone() rig.Name='Rig_Lane1' for _,x in rig:GetDescendants() do if x:IsA('LuaSourceContainer') or x:IsA('Accessory') then x:Destroy() elseif x:IsA('BasePart') then x.CollisionGroup='Players' end end rig.Parent=workspace rig:PivotTo(workspace.Lanes.Lane1.Van.DriverSeat.CFrame*CFrame.new(0,3,0)) task.wait(.2) workspace.Lanes.Lane1.Van.DriverSeat:Sit(rig.Humanoid)"""
def packbot(n): return S(PACKRAW.replace('SIT',SITBOT).replace('Lane1','Lane%d'%n))
def use(i): C("game.ReplicatedStorage.Remotes.UseVehicle:FireServer('%s') task.wait(0.8)"%i)
def level(n): C("if workspace.Lanes.Lane1:GetAttribute('Phase')=='Driving' then game.ReplicatedStorage.Remotes.RestartRun:FireServer() task.wait(1.2) end game.ReplicatedStorage.Remotes.PickLevel:FireServer(%d) task.wait(1.4)"%n)
def cash(): return int(S("return game.Players:GetPlayers()[1].leaderstats.Cash.Value"))
def drive(thr=1,shot=None,at=5,packshot=None,quiet=False,limit=60):
    p=S(PACK)
    if packshot: snap(packshot)
    n0=S("return workspace.Lanes.Lane1:GetAttribute('LoadCount')..' '..workspace.Lanes.Lane1:GetAttribute('LoadValue')"); c0=cash()
    C('''if _G.con then _G.con:Disconnect() end local st=workspace.Lanes.Lane1:FindFirstChild('Van').DriverSeat local ch=st.Parent.Chassis
_G.r=nil if _G.rc then _G.rc:Disconnect() end _G.rc=game.ReplicatedStorage.Remotes.Result.OnClientEvent:Connect(function(r) _G.r=r end)
_G.con=game:GetService('RunService').Heartbeat:Connect(function() if not ch.Parent or workspace.Lanes.Lane1:GetAttribute('Phase')=='Results' then _G.con:Disconnect() return end local lv=ch.CFrame.LookVector local yaw=math.atan2(lv.X,-lv.Z) st.ThrottleFloat=%s st.SteerFloat=math.clamp(-ch.Position.X*0.06-yaw*3,-1,1) end)'''%thr)
    t=time.time(); last=''; low=9
    while time.time()-t<limit:
        st=S("local c=workspace.Lanes.Lane1.Van.Chassis return workspace.Lanes.Lane1:GetAttribute('Phase')..string.format(' x%.0f y%.1f z%.0f v%.0f up%.2f n%s',c.Position.X,c.Position.Y,c.Position.Z,c.AssemblyLinearVelocity.Magnitude,c.CFrame.UpVector.Y,tostring(workspace.Lanes.Lane1:GetAttribute('LoadCount')))")
        if st.startswith('Results'): break
        last=st; low=min(low,float(st.split('up')[1].split()[0]))
        if shot and time.time()-t>at: snap(shot); shot=None
        time.sleep(.5)
    el=time.time()-t; time.sleep(.6)
    r=C("local r=_G.r if not r then return 'NO RESULT' end local s=0 for _,i in r.items do if i.fate=='safe' then s+=1 end end return string.format('crashed=%s safe %d/%d value %d x%.2f spd %d trip %d pay %d stars %d order %d extra %d streak %d',tostring(r.crashed),s,#r.items,r.value,r.times,r.speedy,r.trip,r.pay,r.stars,r.reward,r.extra,r.streak)")
    print(p,'\n   %.0fs'%el,r,'minUp',low,'| cash +%d'%(cash()-c0),'' if 'NO RES' not in r else 'LAST '+last,flush=True)
