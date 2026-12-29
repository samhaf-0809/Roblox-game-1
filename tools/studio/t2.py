from st import *
HELD="local m for _,c in workspace.Lanes.Lane1.Cargo:GetChildren() do if c.PrimaryPart and c.PrimaryPart.CollisionGroup=='Held' then m=c end end if not m then return 'none held' end local p=m.PrimaryPart return m.Name..' '..tostring(p.Position)..' up '..tostring(p.CFrame.UpVector)"
R=lambda k='R': call(['user_keyboard_input',{'datamodel_type':'Client','actions':[{'action':'keyPress','key_code':k},{'action':'wait','wait_time_ms':300}]}])
def aim(n=1): w=where(n); nm,x,y=w.split('|'); return nm,float(x),float(y)
LOG="_G.log={} local U=game:GetService('UserInputService') if _G.lc then _G.lc:Disconnect() end _G.lc=U.InputBegan:Connect(function(i,p) if i.UserInputType==Enum.UserInputType.Keyboard then table.insert(_G.log,i.KeyCode.Name..' '..tostring(p)) end end)"
def keys():
    C(LOG); print(' hud on',C("return tostring(game.Players.LocalPlayer.PlayerGui.HUD.Enabled)")); R(); R('T'); nm,x,y=aim(); mouse(M(x,y),W(300),D,W(500),M(487,330),W(400)); a=C(HELD); R(); R('T'); print(' ',C("return table.concat(_G.log,', ')"),'|',a,'|',C(HELD)); mouse(M(488,330),W(100),U,W(500))
FACE="local r=game.Players.LocalPlayer.Character.PrimaryPart local c=workspace.CurrentCamera local back=c.CFrame.LookVector:Dot(r.CFrame.LookVector)<0 if back then c.CFrame=CFrame.lookAt(r.Position-r.CFrame.LookVector*12+Vector3.new(0,5,0),r.Position+Vector3.new(0,1.5,0)) end task.wait(.3) return 'camera was backwards: '..tostring(back)"
