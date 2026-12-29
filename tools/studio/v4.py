from sz import *; from lv import *
P="local H=game:GetService('HttpService') local s=workspace:GetAttribute('Saved') if not s then return 'no save' end local p=H:JSONDecode(s).profile return 'level '..p.level..' cash '..p.cash..' fleet '..H:JSONEncode(p.fleet)..' up '..H:JSONEncode(p.upgrades)..' starter '..tostring(p.starter)..' receipts '..H:JSONEncode(p.receipts)..' passes '..tostring(p.passes)"
time.sleep(2); print(S(P)); click('X'); click('Shop'); time.sleep(2.5); snap('u0')
S("workspace:SetAttribute('TestReceipt','abc#1') task.wait(1.5)"); print(S("return workspace:GetAttribute('TestAnswer')"),S(P))
S("workspace:SetAttribute('TestReceipt','abc#2') task.wait(1.5)"); print('same again',S("return workspace:GetAttribute('TestAnswer')"),S(P))
snap('u1'); click('X'); click('Vehicles'); time.sleep(.5); snap('u2'); con()
