import k2
from k2 import *
k2.LOAD['van']=k2.LOAD['van'].replace("put('Washing machine',2.6,2.3,-.7,0,math.pi,0) put('Washing machine',2.6,5.9,-.7,0,math.pi,0)","put('Washing machine',2.55,2.3,-.7,0,0,0) put('Washing machine',2.55,5.9,-.7,0,0,0)")
W="local G=CFrame.new(0,0,0) item(G,'rainbow Fridge',nil,11.6,3,6.2,0,3.5,0) item(G,'Moving box',nil,15.2,1.5,2.6,0,.3,0) item(G,'Bowling ball',nil,8.6,1,9.6,0,0,0) item(G,'Washing machine',nil,11.4,1.8,-.6,0,-1,0) "
HIDE="""for _,x in workspace:GetDescendants() do if x:IsA('BillboardGui') or x:IsA('SurfaceGui') then x.Enabled=false end end local g=workspace:FindFirstChild('GuideArrow') if g then g:Destroy() end
for _,x in _G.sc:GetDescendants() do if x:IsA('Highlight') then x:RemoveTag('Rainbow') if x.Parent.Name=='golden Sofa' then x.FillColor=Color3.fromRGB(255,214,0) x.FillTransparency=.55 for _,p in x.Parent:GetDescendants() do if p:IsA('BasePart') then local _,_,v=p.Color:ToHSV() p.Color=Color3.fromHSV(.135,.85,math.clamp(v*1.08,.78,1)) end end elseif x.Parent.Name=='rainbow Fridge' then x.FillColor=Color3.fromHSV(.9,.8,1) x.FillTransparency=.4 end end end"""
LIST="local o={} for _,x in workspace:GetDescendants() do if x:IsA('BasePart') and x.Position.Y>4 and math.abs(x.Position.X)<45 and x.Position.Z>-45 and x.Position.Z<30 and not x:IsDescendantOf(_G.sc) and not x:IsDescendantOf(workspace.Lanes.Lane1.Van) and not x:FindFirstAncestorOfClass('Model') then table.insert(o,x:GetFullName():sub(11)..' '..tostring(x.Position)..' '..tostring(x.Size)..' '..x.Color:ToHex()) end end return table.concat(o,'\\n')"
def shot(sofa='1.4,14.9,9.6',srot='0,3.85,0)*CFrame.Angles(-.28,0,.26',man='-2.4,0,15.3',yaw=-.85,fov=45,ca='18.5,12.4,24',cb='2.6,7,4.6'):
    pack('van',sofa=sofa,srot=srot,man=man,yaw=yaw,wait=W,fov=fov); C(HIDE); cam(ca,cb)
if __name__=='__main__':
    play(); time.sleep(1); setupk()
    print(S("local Cargo=require(game.ServerScriptService.Server.Systems.Cargo) local m=Cargo.exhibit('Fridge','rainbow') m.Name='rainbow Fridge' m.Parent=game.ReplicatedStorage.TP return 'ok'"))
    veh_('van'); ask('level:1',3); C(SCENE); C(LIGHT); C(SUN); shot(); print(C(LIST)[:3500]); shot108('k1')
