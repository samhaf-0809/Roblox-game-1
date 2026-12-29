from d3 import *
import os
def ask(r,w=1): C("game.ReplicatedStorage.Remotes.Admin:FireServer('%s')"%r); time.sleep(w)
def cam(a,b): C("workspace:SetAttribute('CA',Vector3.new(%s)) workspace:SetAttribute('CB',Vector3.new(%s))"%(a,b)); time.sleep(1.2)
def setup():
    C("for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA('ScreenGui') then g.Enabled=false end end game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.All,false) game:GetService('RunService'):BindToRenderStep('TestCam',3000,function() local a,b=workspace:GetAttribute('CA'),workspace:GetAttribute('CB') if a then workspace.CurrentCamera.CFrame=CFrame.lookAt(a,b) workspace.CurrentCamera.Focus=CFrame.new(a:Lerp(b,20/(b-a).Magnitude)) end end)")
VIEWS=[('0,18,45','0,12,-60'),('60,50,110','-60,10,-120'),('0,12,-480','0,16,-700'),('-60,140,140','300,0,-300')]
def shots(tag,views=VIEWS):
    for i,(a,b) in enumerate(views): cam(a,b); snap(tag+str(i))
