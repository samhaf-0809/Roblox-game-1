from race import *
from sz import *; from lv import *
S("workspace:SetAttribute('TestReceipt','abc#1') task.wait(2)"); print('riding',S("return workspace.Lanes.Lane1:GetAttribute('Vehicle')"))
for k in ['double','vip']: ask('shop:'+k,.7)
ask('vehicle:van',2)
f=FILL.replace('LaneN','Lane1').replace('WALL','5.8').replace('SEED','3')
f=f[:f.index('task.wait(2) local pl=')]
print(S(f+"task.wait(1.5) local pl=game.Players:GetPlayers()[1] snapshot=1 lane.Van.DriverSeat:Sit(pl.Character.Humanoid) task.wait(.5) return 'packed '..n..' aboard '..lane:GetAttribute('LoadCount')"))
snap('u0')
G="return game.Players.LocalPlayer.PlayerGui.HUD:GetDescendants()"
call(['user_keyboard_input',{'datamodel_type':'Client','actions':[{'action':'keyDown','key_code':'W'}]+[{'action':'wait','wait_time_ms':9000}]*3+[{'action':'keyUp','key_code':'W'}]}])
for i in range(8):
    if S("return workspace.Lanes.Lane1:GetAttribute('Phase')")=='Results': break
    time.sleep(1.5)
time.sleep(3); snap('u1'); con()
