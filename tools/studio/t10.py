from th6 import *
CARRY=PERSON+'''
local function limb(m,S,T,pole) -- arm from the shoulder to T, elbow towards pole
 local ut,ua,la,ha=m.UpperTorso,m[S..'UpperArm'],m[S..'LowerArm'],m[S..'Hand']
 local s=ut.CFrame*ut[S..'ShoulderRigAttachment'].Position local a1,a2=ua[S..'ShoulderRigAttachment'].Position,ua[S..'ElbowRigAttachment'].Position local b1,b2=la[S..'ElbowRigAttachment'].Position,la[S..'WristRigAttachment'].Position local w=ha[S..'WristRigAttachment'].Position
 local l1,l2=a1.Y-a2.Y,b1.Y-b2.Y+w.Y local d=T-s local L=math.min(d.Magnitude,(l1+l2)*.995) d=d.Unit
 local c=(l1*l1+L*L-l2*l2)/(2*l1*L) local q=(pole-d*pole:Dot(d)).Unit local e=s+d*l1*c+q*l1*math.sqrt(math.max(0,1-c*c)) local t=s+d*L
 local side=(S=='Left' and -1 or 1)
 local function along(from,to) local up=(from-to).Unit local x=ut.CFrame.RightVector x=(x-up*x:Dot(up)) if x.Magnitude<.2 then x=ut.CFrame.LookVector x=x-up*x:Dot(up) end x=x.Unit return x,up end
 local x,up=along(s,e) local R=CFrame.fromMatrix(Vector3.zero,x,up) ua.CFrame=R+(s-R*a1)
 x,up=along(e,t) R=CFrame.fromMatrix(Vector3.zero,x,up) la.CFrame=R+(ua.CFrame*a2-R*b1) ha.CFrame=R+(la.CFrame*b2-R*w)
 print(S,'reach',(T-s).Magnitude,l1+l2) end
local function face(m,R) local head for _,x in m:GetChildren() do if x:FindFirstChildOfClass('SpecialMesh') and x:FindFirstChildOfClass('Decal') then head=x end end if not head then print('no head') return end head:FindFirstChildOfClass('Decal'):Destroy()
 local K,W,B=Color3.fromRGB(28,22,24),Color3.new(1,1,1),Color3.fromRGB(96,44,22) local U=FS
 local function strip(x0,y0,x1,y1,h,c,lay,n) n=n or 1 for i=0,n-1 do local xa,xb=x0+(x1-x0)*i/n,x0+(x1-x0)*(i+1)/n local ya,yb=y0+(y1-y0)*i/n,y0+(y1-y0)*(i+1)/n local x,y=(xa+xb)/2*U,(ya+yb)/2*U local t=x/R
  local p=Instance.new('Part') p.Anchored=true p.CanCollide=false p.CastShadow=false p.Material=Enum.Material.SmoothPlastic p.Color=c p.Size=Vector3.new(math.sqrt((xb-xa)^2+(yb-ya)^2)*U+.012,h*U,.02) p.CFrame=head.CFrame*CFrame.Angles(0,-t,0)*CFrame.new(0,y,-R-lay*.004)*CFrame.Angles(0,0,math.atan2(yb-ya,xb-xa)) p.Parent=m end end
 local function disc(x,y,w,h,c,lay) for i=0,1 do end local p=Instance.new('Part') p.Anchored=true p.CanCollide=false p.CastShadow=false p.Material=Enum.Material.SmoothPlastic p.Color=c p.Size=Vector3.new(w*U,h*U,.03) local q=Instance.new('SpecialMesh') q.MeshType=Enum.MeshType.Sphere q.Parent=p p.CFrame=head.CFrame*CFrame.Angles(0,-x*U/R,0)*CFrame.new(0,y*U,-R-lay*.004) p.Parent=m end
 for _,s in {-1,1} do disc(s*29,22,23,34,K,1) disc(s*29+4,28,8,10,W,5) strip(s*14,s==1 and 58 or 58,s*46,44,11,B,2,4) end
 strip(-42,-26,42,-26,46,K,0,12) strip(-36,-26,36,-26,34,W,2,12) strip(-36,-26,36,-26,4.5,K,4,12) for i=1,4 do local x=-36+i*14.4 strip(x-1.8,-26,x+1.8,-26,34,K,4) end end
'''
def go(facekind,x=-4,z=-240,yaw=.6,roll=.1,ytop=.5,neck=.95,turn=-.4,bend=.55,waist=.6,van='CFrame.new(13.5,2.94,-267)*CFrame.Angles(0,-.35,0)',R=.74,FS=.0070,fov=40,extra=''):
    body=CARRY.replace('local U=FS','local U=%s'%FS)+'''
local Y=math.pi+%s local P={Root=A(-%s,0,0),Waist=A(-%s,0,0),Neck=A(%s,0,0)*A(0,TURN,0),RightHip=A(%s+.75,0,.12),RightKnee=A(-.8,0,0),RightAnkle=A(.05,0,0),LeftHip=A(%s-.45,0,-.12),LeftKnee=A(-.55,0,0),LeftAnkle=A(.45,0,0)}
local m=person('H0',Vector3.new(%s,0,%s),Y,CFrame.new(0,.12,0)*A(.2,0,0),P,'a')
local low=1e9 for _,n in {'LeftFoot','RightFoot'} do local f=m[n] for _,sx in {-1,1} do for _,sy in {-1,1} do for _,sz in {-1,1} do low=math.min(low,(f.CFrame*(f.Size/2*Vector3.new(sx,sy,sz))).Y) end end end print(n,f.Position,f.CFrame.UpVector.Y) end
for _,p in m:GetDescendants() do if p:IsA('BasePart') then p.CFrame+=Vector3.new(0,-low,0) end end
local ut=m.UpperTorso.CFrame local F=ut*CFrame.new(0,%s-2.55,.5+2.55)*CFrame.Angles(0,%s,0)*CFrame.Angles(0,0,math.pi/2)
-- door towards the head: the fridge's own front (-Z) to the torso's up (+Y)
F=CFrame.fromMatrix(ut*Vector3.new(0,%s-2.6,.5+2.6),(ut*A(0,0,0)).ZVector*-1,ut.XVector,-ut.YVector) F=F*CFrame.Angles(0,0,%s)
local g=item(F,'Fridge','gold',0,0,0,0,0,0,1.7) local h=g:FindFirstChildOfClass('Highlight') h.FillColor=Color3.fromRGB(255,208,0) h.FillTransparency=.22
for _,S in {'Left','Right'} do local s=S=='Left' and -1 or 1 limb(m,S,ut*Vector3.new(s*1.95,%s+.14,1.15),ut*Vector3.new(s*3,1,-.5)-ut*Vector3.new(s,.6,0)) end
%s
local v=veh('van',%s) %s
print('torso',ut.Position,'fridge',F.Position,'head',m.Head.Position)'''%(yaw,bend,waist,neck,bend,bend,x,z,ytop,roll,ytop,roll,ytop,'face(m,%s)'%R if facekind=='b' else '',van,extra)
    scene(body.replace('TURN',str(turn)),fov)
