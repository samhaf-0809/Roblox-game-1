import os
from sz import *
R=os.environ.get('PTV_SRC',r'C:\Users\swoo1\Documents\Pack the Van\Roblox-game-1\src')
out=E("local o={} for _,r in {game.ReplicatedStorage:FindFirstChild('Shared'),game.ServerScriptService:FindFirstChild('Server'),game.StarterPlayer.StarterPlayerScripts:FindFirstChild('Client')} do for _,x in r:GetDescendants() do if x:IsA('LuaSourceContainer') then local h=0 local s=x.Source:gsub('\\r','') for i=1,#s do h=(h*31+s:byte(i))%4294967291 end table.insert(o,x.Name..' '..#s..' '..h) end end if r:IsA('LuaSourceContainer') then local h=0 local s=r.Source:gsub('\\r','') for i=1,#s do h=(h*31+s:byte(i))%4294967291 end table.insert(o,r.Name..' '..#s..' '..h) end end return table.concat(o,'\\n')")
got=sorted(str(out).replace('\\n','\n').split('\n')); want=[]
for d,_,fs in os.walk(R):
    for f in fs:
        if f.endswith('.luau'):
            b=open(os.path.join(d,f),'rb').read().replace(b'\r',b''); h=0
            for c in b: h=(h*31+c)%4294967291
            n={'init.server.luau':'Server','init.client.luau':'Client'}.get(f,f[:-5]); want.append('%s %d %d'%(n,len(b),h))
g=set(x.strip().strip('"') for x in got); w=set(want)
print(len(g),'in Studio,',len(w),'in repo; differ:',sorted(w-g)[:8],sorted(g-w)[:8])
