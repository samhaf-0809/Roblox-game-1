# After the mouse jumps, how long until the carried item has gone half and nine tenths of the way.
from d3 import *
REC='''_G.m=nil _G.f={} if _G.rec then _G.rec:Disconnect() end local U=game:GetService('UserInputService')
_G.rec=game:GetService('RunService').PreRender:Connect(function() for _,c in workspace.Lanes.Lane1.Cargo:GetChildren() do if c.PrimaryPart.CollisionGroup=='Held' then _G.m=c end end local m=_G.m if not (m and m.PrimaryPart) then return end table.insert(_G.f,{os.clock(),U:GetMouseLocation().X,m.PrimaryPart.Position}) end)'''
ANA='''_G.rec:Disconnect() local f=_G.f if #f<20 then return 'nothing picked up' end local out={} local marks={} local ref=f[1][2] for i=2,#f do if math.abs(f[i][2]-ref)>60 then table.insert(marks,i) ref=f[math.min(#f,i+8)][2] end end
for k,i in marks do if k>1 then local last=(marks[k+1] or #f+1)-16 if last<=i then break end local b=math.max(1,i-15) local from,to=f[b][3],f[last][3] local D=(to-from).Magnitude local mx0,mx1=f[b][2],f[last][2] local t={} for j=b,last do local g=1-(to-f[j][3]).Magnitude/D local h=(f[j][2]-mx0)/(mx1-mx0) for _,q in {.5,.9} do if g>=q then t['i'..q]=t['i'..q] or f[j][1] end if h>=q then t['m'..q]=t['m'..q] or f[j][1] end end end table.insert(out,string.format('%.0f studs: behind by %d / %d ms',D,(t['i0.5']-t['m0.5'])*1000,(t['i0.9']-t['m0.9'])*1000)) end end
return table.concat(out,' | ')'''
NET={'none':(0,0,0,0),'wifi':(30,12,30,15),'4g':(45,20,55,30)}
def net(k):
    a,b,c,d=NET[k]; return C(f"local n=settings().Network n.InboundNetworkMinDelayMs={a} n.InboundNetworkJitterMs={b} n.OutboundNetworkMinDelayMs={c} n.OutboundNetworkJitterMs={d} return n.InboundNetworkMinDelayMs..' '..n.OutboundNetworkMinDelayMs")
def where(n=1):
    return C("local l={} for _,m in workspace.Lanes.Lane1.Cargo:GetChildren() do local p=m.PrimaryPart if p.Anchored then local v,on=workspace.CurrentCamera:WorldToViewportPoint(p.Position) local h=workspace:Raycast(workspace.CurrentCamera.CFrame.Position,(p.Position-workspace.CurrentCamera.CFrame.Position)*1.2) if on and v.Z<65 and h and h.Instance==p then table.insert(l,{m.Name,v.X,v.Y,v.Z,m}) end end end table.sort(l,function(a,b) return a[4]<b[4] end) local r=l[%d] if not r then return 'none' end _G.m=r[5] return r[1]..'|'..r[2]..'|'..r[3]"%n)
W=lambda t:{'action':'wait','wait_time_ms':t}
M=lambda x,y:{'action':'moveTo','x':x,'y':y-58}
D={'action':'mouseButtonDown','mouse_button':'left'}; U={'action':'mouseButtonUp','mouse_button':'left'}
def mouse(*a): return call(['user_mouse_input',{'datamodel_type':'Client','actions':list(a)}])
def measure(n=1,dx=120):
    w=where(n)
    if w=='none': print(w); return
    nm,x,y=w.split('|'); x=float(x); y=float(y); C(REC)
    s=[M(x,y),W(300),D,W(900)]
    for i in range(3): s+=[M(x+dx,y+10),W(900),M(x,y+10),W(900)]
    mouse(*s,U,W(900)); print(nm,'>',C(ANA)); return nm
