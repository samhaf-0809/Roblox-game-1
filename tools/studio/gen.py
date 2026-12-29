import json
def m(*steps):
    a=[]
    for s in steps:
        if s[0]=='w': a.append({'action':'wait','wait_time_ms':s[1]})
        elif s[0]=='mv': a.append({'action':'moveTo','x':s[1],'y':s[2]})
        else: a.append({'action':{'d':'mouseButtonDown','u':'mouseButtonUp'}[s[0]],'mouse_button':'left'})
    return ['user_mouse_input',{'datamodel_type':'Client','actions':a}]
def drag(x,y,X,Y,up=True):
    p=[('mv',x,y),('w',250),('d',),('w',150)]
    for i in range(1,9): p+=[('mv',x+(X-x)*i/8,y+(Y-y)*i/8),('w',60)]
    p.append(('w',500))
    if up: p+=[('u',),('w',400)]
    return m(*p)
def key(*a): return ['user_keyboard_input',{'datamodel_type':'Client','actions':[({'action':'wait','wait_time_ms':x} if isinstance(x,int) else {'action':x[0],'key_code':x[1]}) for x in a]}]
def lua(c,w='Server'): return ['execute_luau',{'datamodel_type':w,'code':c}]
STAT="local r={workspace:GetAttribute('Phase'),workspace:GetAttribute('LoadCount')} for _,c in workspace.Cargo:GetChildren() do table.insert(r,c.Name..' '..string.format('%.1f %.1f %.1f',c.Position.X,c.Position.Y,c.Position.Z)) end return table.concat(r,'; ')"
def shot(i): return ['screen_capture',{'datamodel_type':'Client','capture_id':f'ScreenCapture_{i}'}]
def save(l,f='c.json'): json.dump(l,open(f,'w'))
