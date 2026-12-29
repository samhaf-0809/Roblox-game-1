"""race.py veh:level:throttle ... (three at a time, stand-in owners)"""
from d3 import *
import json
MID=0
FILL='''local V=require(game.ReplicatedStorage.Shared.Vehicles) local lane=workspace.Lanes.LaneN local d=V.find(lane:GetAttribute('Vehicle')) local ch=lane.Van.Chassis
local v,half=ch.CFrame,ch.Size.Z/2 local lim=d.width/2-0.75 local wall=WALL local rnd=Random.new(SEED) local L=lane.Cargo:GetChildren() local CC=require(game.ReplicatedStorage.Shared.CargoCatalog) for i=#L,1,-1 do local d=(CC.items or CC.list or CC)[L[i].Name] if d==nil then warn('no def '..L[i].Name) elseif d.risk=='bomb' then table.remove(L,i) end end for i=#L,2,-1 do local j=rnd:NextInteger(1,i) L[i],L[j]=L[j],L[i] end
local n=0 local function fill(z0,z1,y0,y1) local y,x,z,rowz,lay=y0,-lim,z0,0,0 local tries=0
 while #L>0 and tries<3 do local put=false for i=1,#L do local m=L[i] local s=m.PrimaryPart.Size local turn=CFrame.identity if s.X>2*lim and s.Z<=2*lim then turn=CFrame.Angles(0,math.pi/2,0) s=Vector3.new(s.Z,s.Y,s.X) end
  local xx,zz,rr=x,z,rowz if xx+s.X>lim then xx=-lim zz+=rr+0.1 rr=0 end
  if s.X<=2*lim and zz+s.Z<=z1 and y+s.Y<=y1 then m.PrimaryPart.Anchored=false m.PrimaryPart.CollisionGroup='Loose' m:PivotTo(v*CFrame.new(xx+s.X/2,y+0.1+s.Y/2,zz+s.Z/2)*turn) m.PrimaryPart.AssemblyLinearVelocity=Vector3.zero x=xx+s.X+0.1 z=zz rowz=math.max(rr,s.Z) lay=math.max(lay,s.Y) n+=1 table.remove(L,i) put=true break end end
  if not put then if lay==0 then break end y+=lay+0.1 x=-lim z=z0 rowz=0 lay=0 tries+=1 end end end
fill(-half+d.bedFrom+0.4,half-0.6,0.5,0.5+math.max(wall+1.2,3.4)) if d.rack then fill(-half+d.rack.from+0.4,-half+d.rack.to-0.4,d.rack.height,d.rack.height+3.4) end
task.wait(2) local pl=game.Players:GetPlayers()[1] SITBOT task.wait(.3) return lane:GetAttribute('Vehicle')..' L'..lane:GetAttribute('Level')..': packed '..n..' aboard '..lane:GetAttribute('LoadCount')..' worth '..lane:GetAttribute('LoadValue')'''
GO='''local Lv=require(game.ReplicatedStorage.Shared.Levels) local function go(i,thr) local lane=workspace.Lanes['Lane'..i] local st=lane.Van.DriverSeat local ch=st.Parent.Chassis local base=CFrame.new((i-1)*200,0,0) if lane:FindFirstChild('World') then end
local pts={{0,0}} for _,o in Lv.list[lane:GetAttribute('Level')].obstacles do if o.kind=='bridge' then table.insert(pts,{o.z+6,o.x or 0}) table.insert(pts,{o.z-o.length+2,o.x or 0}) elseif o.kind=='leftBarrier' or o.kind=='rightBarrier' then local x=(if o.kind=='leftBarrier' then 1 else -1)*o.width/2 table.insert(pts,{o.z,x}) table.insert(pts,{o.z-o.width*0.6-10,x}) end end table.insert(pts,{-3000,0})
local function want(z) for k=1,#pts-1 do local a,b=pts[k],pts[k+1] if z<=a[1] and z>=b[1] then local far=math.min(70,a[1]-b[1]) return a[2]+(b[2]-a[2])*math.clamp((a[1]-z)/math.max(far,1),0,1) end end return 0 end
local LO=require(game.ReplicatedStorage.Shared.Layout) base=LO.base(i)
local tr,ln='',-1 local c c=game:GetService('RunService').Heartbeat:Connect(function() if not ch.Parent or lane:GetAttribute('Phase')=='Results' then c:Disconnect() return end local p=base:PointToObjectSpace(ch.Position) local lv=base:VectorToObjectSpace(ch.CFrame.LookVector) local n=lane:GetAttribute('LoadCount') if n~=ln then tr..=string.format('%d@%.0f ',n,-p.Z) ln=n lane:SetAttribute('Tr',tr) end local v=ch.AssemblyLinearVelocity.Magnitude if os.clock()-(lane:GetAttribute('PT') or 0)>0.25 then lane:SetAttribute('PT',os.clock()) lane:SetAttribute('PV',v) end local D=math.max(20,v*0.55) local tx=want(p.Z-D) st.ThrottleFloat=math.min(1,(lane:GetAttribute('Speed0') or 999)/lane:GetAttribute('TopSpeed')) lane:SetAttribute('Low',math.min(lane:GetAttribute('Low') or 1,ch.CFrame.UpVector.Y)) local steer=math.atan2(tx-p.X,D)-math.atan2(lv.X,-lv.Z) local most=math.rad(26+(7-26)*math.clamp(v/lane:GetAttribute('TopSpeed'),0,1)) st.SteerFloat=math.clamp(steer*1.6/most,-1,1) end) end '''
def race(specs,walls=None,seed=1,limit=58):
    sp=[s.split(',') for s in specs]
    S("workspace:SetAttribute('Bots','') workspace:SetAttribute('Bots','%s') task.wait(1.4)"%','.join(a+':'+b for a,b,*_ in sp))
    wall={'bicycle':1.9,'saloon':2.0,'pickup':2.6,'van':5.8,'truck':5.2,'raft':1.1,'speedboat':2.4,'ship':3,'monster':4.95,'hovercraft':3.6,'buggy':1.6,'shuttle':2.8,'freighter':4,'trolley':5.05,'pirate':3.4,'hover':3.4}
    code=''
    for i,(a,b,t) in enumerate(sp):
        f=FILL.replace('SITBOT',SITBOT.replace('Lane1','LaneN')).replace('LaneN','Lane%d'%(i+2)).replace('WALL',str((walls or 0)+wall[a])).replace('SEED',str(seed*10+i))
        code+="local r%d task.spawn(function() r%d=(function() %s end)() end) "%(i,i,f)
    p=S(code+"task.wait(3.2) return "+"..' | '..".join('tostring(r%d)'%i for i in range(len(sp))))
    S(''.join("workspace.Lanes.Lane%d:SetAttribute('Res',nil) workspace.Lanes.Lane%d:SetAttribute('Low',nil) workspace.Lanes.Lane%d:SetAttribute('Speed0',%s) "%(i+2,i+2,i+2,t if t!='full' else 'nil') for i,(a,b,t) in enumerate(sp))+GO+' '.join('go(%d,1)'%(i+2) for i in range(len(sp))))
    t0=time.time(); sw=MID
    while time.time()-t0<limit:
        if sw and time.time()-t0>sw: S("workspace:SetAttribute('Force','none')"); print('gravity back to',S('return workspace.Gravity')); sw=0
        r=S("local o={} for i=2,%d do table.insert(o,tostring(workspace.Lanes['Lane'..i]:GetAttribute('Res'))) end return table.concat(o,'|')"%(len(sp)+1)).split('|')
        if 'nil' not in r: break
        time.sleep(1)
    low=S("local o={} for i=2,%d do local l=workspace.Lanes['Lane'..i] table.insert(o,string.format('%%.2f z%%.0f',l:GetAttribute('Low') or 9,l:FindFirstChild('Van') and l.Van.Chassis.Position.Z or 0)..' '..tostring(l:GetAttribute('Tr'))) end return table.concat(o,'|')"%(len(sp)+1)).split('|')
    for a,b,c,s in zip(p.split(' | '),r,low,specs): print(s,'|',a,'|',b,'| up',c,flush=True)
if __name__=='__main__':
    w=0; sd=1; a=[]; MID=0
    for x in sys.argv2:
        if x.startswith('w='): w=float(x[2:])
        elif x.startswith('mid='): MID=float(x[4:]); S("workspace:SetAttribute('Force','gravity') task.wait(1)")
        elif x.startswith('u='): S("workspace:SetAttribute('BotUp',%s)"%x[2:])
        elif x.startswith('s='): sd=int(x[2:])
        else: a.append(x)
    race(a,w,sd); con()
