import time
import sys,json
sys.argv2=sys.argv[1:]
sys.argv=['mcp.py','none.json']; json.dump([],open('none.json','w'))
_src=open('mcp.py').read().split("        for i,(t,a)")[0].replace("\nfinally","")
_src=_src.replace("try:\n    r=req","if 1:\n    r=req",1).replace("print('STUDIOS',L)","pass")
exec(_src)
from gen import *
sid=L[0]['id']
def call(c):
    c[1]['studio_id']=sid
    o=req('tools/call',{'name':c[0],'arguments':c[1]})
    r=''
    for x in o.get('result',{}).get('content',[]):
        if x['type']=='image': call.img=base64.b64decode(x['data'])
        else: r+=x.get('text','')
    return r
def S(c): return call(lua(c))
def C(c): return call(lua(c,'Client'))
def snap(name): call(shot(name)); open(f's_{name}.png','wb').write(call.img)
_n=[None]
def notch():
    if _n[0] is None: _n[0]=float(C("local s=Instance.new('ScreenGui') s.ScreenInsets=Enum.ScreenInsets.None s.Parent=game.Players.LocalPlayer.PlayerGui task.wait(.2) local x=-s.AbsolutePosition.X s:Destroy() return x"))
    return _n[0]
def click(text,nth=1):
    r=C("local n=0 for _,b in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if b:IsA('TextButton') and b:FindFirstChild('Label') and b.Label.Text:find("+json.dumps(text)+",1,true) then local v,o=true,b while o and o:IsA('GuiObject') do v=v and o.Visible o=o.Parent end if v then n+=1 if n=="+str(nth)+" then return (b.AbsolutePosition.X+b.AbsoluteSize.X/2)..' '..(b.AbsolutePosition.Y+b.AbsoluteSize.Y/2) end end end end return 'none'")
    if r=='none': print('NO BUTTON',text); return
    x,y=map(float,r.split()); x+=notch()
    call(['user_mouse_input',{'datamodel_type':'Client','actions':[{'action':'moveTo','x':x,'y':y},{'action':'wait','wait_time_ms':80},{'action':'mouseButtonClick','mouse_button':'left'},{'action':'wait','wait_time_ms':350}]}])
def con(): print('CONSOLE',call(['get_console_output',{}])[-1200:])
