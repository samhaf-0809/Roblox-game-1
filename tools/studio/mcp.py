"""Minimal MCP stdio client: py mcp.py calls.json  (list of [tool,args])."""
import subprocess,json,sys,os,threading,queue,base64,time
d=os.path.join(os.environ['LOCALAPPDATA'],'Roblox')
p=subprocess.Popen(['cmd.exe','/c','.\\mcp.bat'],cwd=d,stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL)
q=queue.Queue()
def rd():
    for l in p.stdout: q.put(l)
    q.put(None)
threading.Thread(target=rd,daemon=True).start()
n=0
def send(o): p.stdin.write((json.dumps(o)+'\n').encode()); p.stdin.flush()
def req(m,pr,t=120):
    global n; n+=1; send({'jsonrpc':'2.0','id':n,'method':m,'params':pr})
    while True:
        l=q.get(timeout=t)
        if l is None: raise SystemExit('server closed')
        try:o=json.loads(l)
        except ValueError: continue
        if o.get('id')==n and 'method' not in o: return o
try:
    r=req('initialize',{'protocolVersion':'2025-03-26','capabilities':{},'clientInfo':{'name':'claude-code','version':'1'}})
    send({'jsonrpc':'2.0','method':'notifications/initialized'})
    if len(sys.argv)<2:
        print(json.dumps(r)[:3000])
    else:
        for _ in range(20):
            L=json.loads(req('tools/call',{'name':'list_roblox_studios','arguments':{}})['result']['content'][0]['text'])['studios']
            if len(L)>1: raise SystemExit('MORE THAN ONE STUDIO OPEN: stopping')
            L=[x for x in L if x.get('placeId')==87797669875694]
            if L: break
            time.sleep(1)
        print('STUDIOS',L)
        for i,(t,a) in enumerate(json.load(open(sys.argv[1],encoding='utf8'))):
            a.setdefault('studio_id',L[0]['id'] if L else '')
            a['studio_id']=L[0]['id'] if L else ''
            o=req('tools/call',{'name':t,'arguments':a})
            for c in o.get('result',{}).get('content',[]):
                if c['type']=='image':
                    f=os.path.join(os.path.dirname(os.path.abspath(__file__)),f'img{i}.png'); open(f,'wb').write(base64.b64decode(c['data'])); print('IMG',f)
                else: print(f'[{t}]',c.get('text','')[:6000])
            if 'error' in o: print('ERR',o['error'])
finally: p.kill()
