"""Build c_push.json that installs src/ into the open place (Edit mode)."""
import json,os
R=os.environ.get('PTV_SRC',r'C:\Users\swoo1\Documents\Pack the Van\Roblox-game-1\src')
import sys,re
def lua(s): return '[===[\n'+s+']===]'
def rd(p):
    s=open(os.path.join(R,p),encoding='utf8').read()
    if len(sys.argv)>1 and p=='shared/Config.luau': s=s.replace('xx','xx')
    if 'gold' in sys.argv and p=='shared/VehicleBody.luau':
        import re as _r
        n=len(s); s=s.replace('gold: boolean): ({ Mesh }, { Wheel })\n','gold: boolean): ({ Mesh }, { Wheel })\n\tgold = true\n'); assert len(s)>n
    if 'fakeids' in sys.argv and p=='shared/Shop.luau':
        import re as _q
        k=[0]
        def f(m): k[0]+=1; return 'id = %d,'%(900000+k[0])
        s=_q.sub(r'id = 0,',f,s)
    if 'receipt' in sys.argv and p=='server/Systems/Shop.luau':
        q='	MarketplaceService.ProcessReceipt = receive\n'; assert q in s
        s=s.replace(q,q+'	workspace:GetAttributeChangedSignal("TestReceipt"):Connect(function() local pl=Players:GetPlayers()[1] local r=receive({ProductId=900003,PlayerId=pl.UserId,PurchaseId=string.split(workspace:GetAttribute("TestReceipt"),"#")[1]}) workspace:SetAttribute("TestAnswer",(workspace:GetAttribute("TestAnswer") or "")..r.Name.." ") end)\n')
    if 'cheap' in sys.argv and p=='shared/Levels.luau': s=s.replace('price = 1500','price = 300')
    if 'attr' in sys.argv and p=='shared/Upgrades.luau':
        a='function Upgrades.stats(levels: Levels): Stats'; assert a in s
        s=s.replace(a,a+'\n	levels={engine=workspace:GetAttribute("TE") or 0,suspension=workspace:GetAttribute("TS") or 0,walls=workspace:GetAttribute("TW") or 0,bed=workspace:GetAttribute("TB") or 0}')
    if 'attr' in sys.argv and p=='server/Systems/Data.luau':
        assert 'level = 1, upgrades' in s; s=s.replace('level = 1, upgrades','level = 8, upgrades')
    if 'attr' in sys.argv and p=='shared/Vehicles.luau':
        a='	return vehicle.price == 0 or'; assert a in s; s=s.replace(a,'	if true then return true end\n'+a)
    if 'nopark' in sys.argv and p=='server/Systems/Round.luau':
        assert '		current.park()' in s; s=s.replace('		current.park()','		local _ = 0')
    if 'inv' in sys.argv and p.endswith('init.client.luau'):
        a='SocialService:PromptGameInvite(Players.LocalPlayer)'; assert a in s; s=s.replace(a,a+' print("INVTEST prompt called without an error")')
    if 'rich' in sys.argv and p=='server/Systems/Data.luau': assert 'cash = 0, runs = 0' in s; s=s.replace('cash = 0, runs = 0','cash = 1500, runs = 0')
    if 'old' in sys.argv and p=='server/Systems/Data.luau': assert 'cash = 0, runs = 0' in s; s=s.replace('cash = 0, runs = 0','cash = 0, runs = 5')
    if 'steps' in sys.argv and p=='server/Systems/Steps.luau':
        a='AnalyticsService:LogOnboardingFunnelStepEvent(player, index, name)'; assert a in s; s=s.replace(a,a+' workspace:SetAttribute("Steps",(workspace:GetAttribute("Steps") or "")..index.." "..name.."; ")')
    if 'phone' in sys.argv and p.endswith('init.client.luau'):
        a='gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")'
        assert a in s
        s=s.replace(a,a+'\nlocal phone = Instance.new("Frame") phone.Name = "HUD" phone.Size = UDim2.fromOffset(740, 360) phone.BackgroundTransparency = 0.6 phone.Parent = gui gui.Name = "Outer" gui = phone :: any')
    if 'boom' in sys.argv and p=='shared/Config.luau': s=s.replace('BOMB_HEAT = 4.5','BOMB_HEAT = 60').replace('bridge','bridge')
    if len(sys.argv)>1 and sys.argv[1]!='x' and p=='shared/Upgrades.luau':
        u=sys.argv[1].split(',')
        s=s.replace('function Upgrades.stats(levels: Levels): Stats','function Upgrades.stats(levels: Levels): Stats\n	levels={engine=%s,suspension=%s,walls=%s,bed=%s}'%tuple(u))
    if len(sys.argv)>1 and p=='server/Systems/Cargo.luau': s=s.replace('Cargo.hardestImpact = math.max','if impact>8 then workspace:SetAttribute("TestImpacts",(workspace:GetAttribute("TestImpacts") or "")..item.name:sub(1,4)..math.floor(impact).." ") end\n		Cargo.hardestImpact = math.max')
    if 'show' in sys.argv and p=='server/Systems/Data.luau':
        q='showroom = { items = {}, held = 0, since = 0 }'; assert q in s
        s=s.replace(q,'showroom = { items = { {name="Telly",rare="golden",value=390}, {name="Fish tank",rare="giant",value=1280}, {name="Bowling ball",rare="rainbow",value=480}, {name="Sofa",rare="giant golden rainbow",value=15840} }, held = 0, since = os.time() - 1800 }')
    if 'full' in sys.argv and p=='server/Systems/Data.luau':
        q='showroom = { items = {}, held = 0, since = 0 }'; assert q in s
        s=s.replace(q,'showroom = { items = {'+'{name="Telly",rare="golden",value=390},'*6+'}, held = 0, since = os.time() }')
    if 'full' in sys.argv and p=='server/Systems/Showroom.luau':
        s=s.replace('function Showroom.start()\n','function Showroom.start()\n	workspace:GetAttributeChangedSignal("TestCash"):Connect(function() local pl = Players:GetPlayers()[1] local d = Data.get(pl) :: any d.cash = workspace:GetAttribute("TestCash") Progress.send(pl) end)\n	workspace:GetAttributeChangedSignal("TestOffer"):Connect(function() local pl = Players:GetPlayers()[1] Showroom.offer(pl, { [2] = { piece = { name = "Fish tank", rare = "giant", value = 1280 }, cost = 2664 } }) end)\n')
    if 'full' in sys.argv and p=='client/init.client.luau':
        s=s.replace('ready:FireServer()','workspace:GetAttributeChangedSignal("TestOffer"):Connect(function() task.wait(0.3) Results.show({ level = 1, crashed = false, items = { { name = "Sofa", value = 110, fate = "safe" }, { name = "Fish tank", value = 1280, rare = "giant", fate = "safe", cost = 2664 } }, value = 1390, times = 1.5, seconds = 20, trip = 100, best = 0, pay = 2700, stars = 2, order = "x", reward = 0, extra = 0, streak = 0 } :: any, latest) end)\nready:FireServer()')
    if 'own' in sys.argv and p=='server/Systems/Data.luau': s=s.replace('level = 1, upgrades = {}, fleet = {}','level = 13, upgrades = {}, fleet = { monster = true, hovercraft = true, buggy = true, shuttle = true, freighter = true, bicycle = true, saloon = true, pickup = true, van = true, truck = true, raft = true, speedboat = true, ship = true }')
    if 'fakestore' in sys.argv and p=='server/Systems/Data.luau':
        q='		Data.saving = store ~= nil\n'; assert q in s
        s=s.replace(q,'		local mem: any = {} local H=game:GetService("HttpService") store = { UpdateAsync=function(_,key,f) local v=f(mem[key]) if v~=nil then mem[key]=H:JSONDecode(H:JSONEncode(v)) workspace:SetAttribute("Saved",H:JSONEncode(v)) workspace:SetAttribute("Saves",(workspace:GetAttribute("Saves") or 0)+1) end return v end } :: any\n'+q).replace('local AUTOSAVE = 60','local AUTOSAVE = 2')
    if 'away' in sys.argv and p=='server/Systems/Data.luau':
        q='UpdateAsync=function(_,key,f) '; assert q in s
        s=s.replace(q,q+'if mem[key]==nil then mem[key]={time=0,profile={version=1,cash=1000,runs=9,gold=false,level=6,upgrades={},fleet={},ride="bicycle",boat="raft",safeRuns=3,stars={["1"]=1},best={},daily={day=0,streak=0},showroom={items={{name="Piano",rare="golden",value=14920}},held=0,since=os.time()-28800}}} end ')
    if 'mid' in sys.argv and p=='server/Systems/Pickup.luau': assert 'random:NextInteger(-1, 1) * 9' in s; s=s.replace('random:NextInteger(-1, 1) * 9','0')
    if 'side' in sys.argv and p=='server/Systems/Pickup.luau': s=s.replace('random:NextInteger(-1, 1) * 9','9')
    if 'tall' in sys.argv and p=='server/Systems/Data.luau': s=s.replace('\"bicycle\"','\"van\"').replace('bicycle = true','bicycle = true, van = true')
    if 'trace' in sys.argv and p=='server/Systems/Cargo.luau':
        s=s.replace('			local above = origin.Y - height\n','			local above = origin.Y - height\n			workspace:SetAttribute("Tr", string.format("carry %.1f hit %s %.1f half %.1f height %.1f camera %.1f owner %s", carryHeight, if result then result.Instance.Name else "sky", point.Y, half, height, origin.Y, tostring(item.part:GetNetworkOwner())))\n')
        s=s.replace('	local function letGo(item: Item)\n		local part = item.part\n','	local function letGo(item: Item)\n		local part = item.part\n		workspace:SetAttribute("Lg", (workspace:GetAttribute("Lg") or "") .. part.CollisionGroup .. string.format(" y%.1f ", part.Position.Y) .. debug.traceback():gsub("\\n", "<"))\n')
    if 'cap' in sys.argv and p=='shared/Config.luau': assert 'HELP_CAP = 2' in s; s=s.replace('HELP_CAP = 2','HELP_CAP = 0.1')
    if 'rare' in sys.argv and p=='shared/Config.luau': s=s.replace('chance = 0.0075,','chance = 0.5,').replace('chance = 0.0032,','chance = 0.2,')
    if 'quick' in sys.argv and p=='shared/Config.luau': s=s.replace('EVENT_FIRST = 150','EVENT_FIRST = 3').replace('EVENT_SECONDS = 180','EVENT_SECONDS = 2').replace('EVENT_GAP = 300','EVENT_GAP = 1')
    if 'event' in sys.argv and p=='server/Systems/Events.luau':
        q='function Events.start()\n'; assert q in s
        s=s.replace(q,q+'	workspace:GetAttributeChangedSignal("Force"):Connect(function() local k = Kinds.find(workspace:GetAttribute("Force")) task.spawn(set, k, 170) end)\n	if true then task.spawn(set, nil, 150) return end\n')
    if 'mesh' in sys.argv and p=='shared/VehicleMeshes.luau':
        s=s.replace('return {} :: { [string]: number }','local o={} for _,d in require(script.Parent.VehicleParts) do for _,x in d.parts do o[x.mesh]=1 end for _,w in d.wheels do for _,x in w.parts do o[x.mesh]=1 end end end return o :: { [string]: number }')
    if 'mesh' in sys.argv and p=='server/Systems/Models.luau':
        q='return AssetService:CreateMeshPartAsync(Content.fromAssetId(id), { CollisionFidelity = Enum.CollisionFidelity.Box })'
        assert q in s; s=s.replace(q,'local q = Instance.new("Part") if name:find("Wheel") then q.Shape = Enum.PartType.Cylinder end return q').replace('mesh.clear\n','math.max(mesh.clear, 0.35)\n')
    if 'lane2' in sys.argv and p=='server/Systems/Lanes.luau':
        assert s.count('if not lane.owner then')==1; s=s.replace('if not lane.owner then','if lane ~= lanes[1] and not lane.owner then')
    if 'bots' in sys.argv and p=='server/Systems/Showroom.luau':
        s=s.replace('	player:SetAttribute("Kept", "")','	if typeof(player) == "Instance" then player:SetAttribute("Kept", "") end')
    if 'bots' in sys.argv:
        def r(x,y):
            nonlocal s
            assert s.count(x)==1,(p,s.count(x),x[:60]); s=s.replace(x,y)
        if p=='server/Systems/Lanes.luau':
            r("	Models.load() --","	local t0 = os.clock() Models.load() workspace:SetAttribute('LoadTook', os.clock() - t0) --")
            r("	holder.Parent = workspace\n","""	holder.Parent = workspace
	workspace:GetAttributeChangedSignal("Bots"):Connect(function()
		for i, spec in string.split(workspace:GetAttribute("Bots"), ",") do
			local bits = string.split(spec, ":")
			local bot = { DisplayName = "Bot" .. i, UserId = -i, Parent = workspace, v = bits[1], l = tonumber(bits[2]) } :: any
			friends[bot] = {}
			for _, real in Players:GetPlayers() do friends[bot][real] = bits[3] ~= "no" end
			if lanes[i + 1].round then (lanes[i + 1].round :: any).close() end
			open(lanes[i + 1], bot)
		end
	end)
""")
        if p=='server/Systems/Round.luau': r("		results:FireClient(owner, result)\n","		if typeof(owner) == 'Instance' then results:FireClient(owner, result) else lane:SetAttribute('Res', string.format('%s safe %d/%d value %d x%.2f trip %d pay %d stars %d order %d %.0fs', if crashed then 'CRASH' else 'ok', #survivors, #list, value, times, trip, pay, stars, reward, seconds)) end\n"); r("current.seat.Occupant then owner else nil","current.seat.Occupant and typeof(owner) == 'Instance' then owner else nil")
        if p=='server/Systems/Progress.luau':
            r("function Progress.notice(player: Player, text: string)\n","function Progress.notice(player: Player, text: string)\n	if typeof(player) == 'table' then return end\n")
            r("function Progress.level(player: Player): number\n","function Progress.level(player: Player): number\n	if typeof(player) == 'table' then return (player :: any).l end\n")
            r("function Progress.vehicle(player: Player, world: Levels.World): (Vehicles.Vehicle, Vehicles.Stats, boolean)\n","function Progress.vehicle(player: Player, world: Levels.World): (Vehicles.Vehicle, Vehicles.Stats, boolean)\n	if typeof(player) == 'table' then local v = Vehicles.grown(Vehicles.find((player :: any).v) :: Vehicles.Vehicle, (player :: any).l) local n = workspace:GetAttribute('BotUp') or 0 return v, Vehicles.stats(v, {engine=n,suspension=n,walls=n,bed=math.min(n,8)}), false end\n")
        if p=='server/Systems/Van.luau':
            r("		if occupant and Players:GetPlayerFromCharacter","		if occupant and typeof(owner) == 'Instance' and Players:GetPlayerFromCharacter")
    return s
def mods(d,var): return ''.join('mk("ModuleScript","%s",%s,%s)\n'%(f[:-5],var,lua(rd(d+'/'+f))) for f in sorted(os.listdir(os.path.join(R,d))) if f.endswith('.luau') and not f.startswith('init'))
c=['local function mk(cls,name,parent,src) local o=parent:FindFirstChild(name) if o then o:Destroy() end o=Instance.new(cls) o.Name=name if src then o.Source=src end o.Parent=parent return o end\n']
a=c[0]+'local sh=mk("Folder","Shared",game.ReplicatedStorage)\n'+mods('shared','sh')+'return "shared"'
b=c[0]+'local sv=mk("Script","Server",game.ServerScriptService,%s)\nlocal sy=mk("Folder","Systems",sv)\n'%lua(rd('server/init.server.luau'))+mods('server/Systems','sy')+'return "server"'
d=c[0]+'local cl=mk("LocalScript","Client",game.StarterPlayer.StarterPlayerScripts,%s)\n'%lua(rd('client/init.client.luau'))+(mods('client','cl'))+'return "client"'
json.dump([["start_stop_play",{"is_start":False}]]+[["execute_luau",{"code":x,"datamodel_type":"Edit"}] for x in (a,b,d)],open('c_push.json','w'))
