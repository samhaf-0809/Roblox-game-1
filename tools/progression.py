"""Estimates how long each unlock takes a typical player, from the numbers in src/shared.

    py tools/progression.py          the files as they are
    py tools/progression.py HEAD~1   an earlier commit, to compare

It is a rough model, set to match test drives. It assumes an hour of play a day.
"""
import re,sys,copy,math
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','src','shared')+'/'
def rd(n,ref=None):
    if ref:
        import subprocess; return subprocess.run(['git','-C',R,'show',f'{ref}:./{n}'],capture_output=True).stdout.decode('utf8')
    return open(R+n,encoding='utf8').read()
def load(ref=None):
    cat=rd('CargoCatalog.luau',ref); V={}
    for m in re.finditer(r'\["([^"]+)"\] = (\{|present|\w+\()',cat):
        s=cat[m.end():m.end()+400]; x=re.match(r'(\d+)',s) if m.group(2)=='big(' else re.search(r'value = (\d+)',s); V[m.group(1)]=160 if m.group(2)=='present' else int(x.group(1))
    lv=[]
    t=rd('Levels.luau',ref)
    for i,b in enumerate(t.split('\n\t\tname = "')[1:]):
        g=lambda k,d=None:(lambda m:float(m.group(1)) if m else d)(re.search(r'\b'+k+r' = ([\d.]+)',b))
        lst=lambda k:re.findall('"([^"]+)"',re.search(k+r' = \{([^}]*)\}',b).group(1))
        w=re.search(r'world = "(\w+)"',b); lv.append(dict(name=b.split('"')[0],price=g('price'),length=g('length'),pace=g('pace',i+1),stars=[float(x) for x in re.search(r'stars = \{([^}]*)\}',b).group(1).split(',')],world=w.group(1) if w else 'land',cargo=[V[n] for n in lst('cargo')],always=[V[n] for n in lst('always')]))
    ve=[]
    for m in re.finditer(r'\{\n\t\tid = "(\w+)", name = "([^"]+)"(.*?)items = (\d+)',rd('Vehicles.luau',ref),re.S):
        b=m.group(3); g=lambda k,d=None:(lambda q:float(q.group(1)) if q else d)(re.search(r'\b'+k+r' = ([\d.]+)',b))
        w=re.search(r'world = "(\w+)"',b); ve.append(dict(id=m.group(1),name=m.group(2),price=g('price'),speed=g('topSpeed'),bonus=g('bonus',1),stretch=g('stretch'),soft=g('soft'),items=int(m.group(4)),paid=' pass = ' in b,world=w.group(1) if w else 'land'))
    up=[dict(id=a,max=int(b),cost=float(c),growth=float(d)) for a,b,c,d in re.findall(r'id = "(\w+)".*?max = (\d+), cost = ([\d.]+), growth = ([\d.]+)',rd('Upgrades.luau',ref))]
    late=re.search(r'local LATE = (\d+)',rd('Upgrades.luau',ref)); hour=2.25 if 'HOURLY' in rd('Jobs.luau',ref) else 0 # first-star targets the hourly jobs pay
    return dict(V=V,lv=lv,ve=ve,up=up,hour=hour,**({'late':int(late.group(1))} if late else {}))
EASY=dict(engine=5,suspension=5,walls=5,bed=4,luck=5,swaps=4)
def gain(u,i,a,b): n=u[i]; return a*min(n,EASY[i])+b*max(0,n-EASY[i])
def run(G,l,v,u,skill=1.0):
    """(cash per run before extras, seconds)"""
    good=l['cargo']+l['always']; val=1.05*sum(good)/len(good)
    n=v['items']*.7*(1+gain(u,'bed',2,.5)*v['stretch']/40)*min(1,.8+.2*skill)
    calm=(gain(u,'suspension',.07,.02)/.45+gain(u,'walls',.4,.15)/2.75)/2
    keep=min(.92,(.5+.27*calm+.12*(v['soft']-1.2))*skill)
    sp=v['speed']*(48+gain(u,'engine',6,2))/48*.8
    eff=sp/(v['speed']*(1+.05*(l['pace']-1))); earned=(eff-.5)/.5 if eff<1 else 1+(eff-1)*1.5
    times=1+max(0,earned)*v['bonus']*(.25+l['length']/1000)
    luck=1+gain(u,'luck',.2,.1); swap=20-gain(u,'swaps',2,.5)
    pack=15+5*n; seen=24*(1+pack/swap)
    rares=min(1.2,seen*.0115*luck*.4,.1*n)
    load=n*val+rares*3.6*val; run.load=n*val
    pay=load*keep*times+.7*load*(1+keep)/2
    return pay*1.19*1.06*1.08+.6*.6*l['stars'][0], pack+l['length']/sp+14, val, rares, keep
def best(G,S):
    o=(0,)
    for i in range(S['level']):
        l=G['lv'][i]
        for v in G['ve']:
            if v['world']==l['world'] and v['id'] in S['own']:
                p,s,val,r,k=run(G,l,v,S['u'],S['skill'])
                if p/s>o[0]: o=(p/s,i,v['name'],p,s,val,r,k)
    return o
def side(G,S,b):
    """cash a minute from jobs, daily rewards, showroom and the book"""
    s1=G['lv'][S['level']-1]['stars'][0]; h=G.get('hour',0)
    jobs=s1*(6*.8/60+26*.7/7/60+2.9/60+h*.8/60)
    items=min(6,S['mins']/15); val=b[5]*4.6*.7
    show=items*val*.02*G.get('show',1)*(1+.5*480/60*.6)*.85
    return jobs,show
def sim(G,skill=.85,share=.25,show=False,paid=()):
    S=dict(level=1,own={v['id'] for v in G['ve'] if not v['price'] and not v['paid']}|set(paid),u={x['id']:0 for x in G['up']},mins=0.,skill=skill); cash=0; rows=[]; last=0; seen=set()
    first={w:next(i+1 for i,l in enumerate(G['lv']) if l['world']==w) for w in('land','water','space')}
    price=lambda x:round(x['cost']*x['growth']**min(S['u'][x['id']],EASY[x['id']])*G.get('late',x['growth'])**max(0,S['u'][x['id']]-EASY[x['id']])/10)*10
    while True:
        opt=[]
        if S['level']<len(G['lv']): l=G['lv'][S['level']]; opt.append((l['price'],'level',l['name'],None))
        for v in G['ve']:
            if v['id'] not in S['own'] and not v['paid'] and S['level']>=first[v['world']]: opt.append((v['price'],'vehicle',v['name'],v['id']))
        ups=[(price(x),'up',x['id'],None) for x in G['up'] if S['u'][x['id']]<x['max']]
        if not opt and not ups: break
        if opt:
            goal=min(opt); c=[u for u in ups if u[0]<=goal[0]*share]; pick=min(c) if c else goal
        else: pick=min(ups)
        b=best(G,S); j,sh=side(G,S,b); rate=b[0]*60+j+sh
        if S['level'] not in seen: seen.add(S['level']); cash+=sum(G['lv'][S['level']-1]['cargo'])*.8
        need=pick[0]-cash
        if need>0: S['mins']+=need/rate; cash=pick[0]
        cash-=pick[0]
        if pick[1]=='level': S['level']+=1
        elif pick[1]=='vehicle': S['own'].add(pick[3])
        else: S['u'][pick[2]]+=1
        if pick[1]!='up' : rows.append((pick[2],pick[1],pick[0],S['mins']-last,S['mins'],rate,b,j,sh,sum(S['u'].values()))); last=S['mins']
    rows.append(('all upgrades maxed','up',0,S['mins']-last,S['mins'],rate,b,j,sh,sum(S['u'].values())))
    return rows
def fmt(x): return '%.3gM'%(x/1e6) if x>=1e6 else '%.3gk'%(x/1e3) if x>=1e4 else '%d'%x
if __name__=='__main__':
    G=load(sys.argv[1] if len(sys.argv)>1 else None); print(len(G['lv']),len(G['ve']),len(G['up']))
    for k in (.85,):
        for r in sim(G,k): b=r[6]; print('%-18s %-8s %7s  %5.1f min  total %5.1fh | %7s/min on %d %-14s run %7s %3ds keep %.2f | jobs %2d%% show %2d%% ups %d'%(r[0],r[1],fmt(r[2]),r[3],r[4]/60,fmt(r[5]),b[1]+1,b[2],fmt(b[3]),b[4],b[7],100*r[7]/r[5],100*r[8]/r[5],r[9]))
    for k in(.7,1.05): print('skill',k,' '.join('%.0f'%r[3] for r in sim(G,k)))
