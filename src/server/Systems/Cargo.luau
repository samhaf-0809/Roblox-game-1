--!strict
-- One lane's cargo: the things to pack, who is carrying them, and the risky ones.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("CargoCatalog"))
local Config = require(Shared:WaitForChild("Config"))
local Gravity = require(Shared:WaitForChild("Gravity"))
local Levels = require(Shared:WaitForChild("Levels"))

export type Item = {
	name: string,
	value: number,
	rare: string?, -- such as "golden" or "giant rainbow"
	def: Catalog.Def,
	model: Model,
	part: Part,
	label: TextLabel,
	detector: DragDetector,
	hold: AlignPosition, -- carries it while somebody has hold of it
	steady: AlignOrientation,
	broken: boolean,
	danger: number, -- 0 to 100: cracks in glass, heat in a bomb
	velocity: Vector3,
	nextHop: number,
	moved: number, -- when somebody last let go of it
}

type Find = { label: string, times: number, scale: number, golden: boolean, rainbow: boolean }

local Cargo = {}

local function buildModel(name: string, def: Catalog.Def, rare: Find?): (Model, Part)
	local scale = if rare then rare.scale else 1
	local model = Instance.new("Model")
	model.Name = name
	local part = Instance.new("Part")
	part.Name = "Body"
	part.Shape = def.shape
	part.Size = def.size * scale
	part.Color = def.color
	part.Material = def.material or Enum.Material.SmoothPlastic
	part.Transparency = if def.hidden then 1 else 0
	part.CustomPhysicalProperties = PhysicalProperties.new(Config.CARGO_DENSITY / scale ^ 2 * (if def.big then 0.5 else 1), 0.5, 0.25)
	part.Parent = model
	model.PrimaryPart = part
	for _, piece in def.pieces or {} do
		local p = Instance.new("Part")
		p.Name = "Piece"
		p.Shape = piece.shape
		p.Size = piece.size * scale
		p.Color = piece.color
		p.Material = piece.material
		p.Transparency = piece.clear or 0
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = part.CFrame * CFrame.new(piece.at * scale) * (if piece.upright then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end
	if rare and (rare.golden or rare.rainbow) then
		local glow = Instance.new("Highlight")
		glow.FillColor = Color3.fromRGB(255, 205, 60)
		glow.FillTransparency = 0.45
		glow.OutlineColor = Color3.fromRGB(255, 244, 190)
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
		if rare.rainbow then
			glow.FillTransparency = 0.3
			glow:AddTag("Rainbow") -- clients cycle its colours
		end
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 226, 110))
		sparkle.Size = NumberSequence.new(0.35, 0)
		sparkle.Lifetime = NumberRange.new(0.6, 1.1)
		sparkle.Rate = 14
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.LightEmission = 0.8
		sparkle.Parent = part
	end
	return model, part
end

-- One to look at: it can't move or be touched.
function Cargo.exhibit(name: string, rare: string): Model?
	local def = Catalog[name]
	if not def then
		return nil
	end
	local kinds: { [string]: boolean } = {}
	for _, kind in string.split(rare, " ") do
		kinds[kind] = true
	end
	local model = buildModel(name, def, Cargo.combine(kinds))
	for _, part in model:GetDescendants() do
		if part:IsA("WeldConstraint") then
			part:Destroy()
		elseif part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		end
	end
	return model
end

local RISK_ICON = { glass = "🔍", bomb = "💣", chicken = "🐔", squish = "🐾" }

local function describe(item: Item)
	local icon = if item.def.big then "🤝 " elseif item.def.risk then RISK_ICON[item.def.noise or item.def.risk] .. " " else ""
	item.label.Text = `{if item.rare then string.upper(item.rare) .. " " else ""}{icon}{item.name}\n${item.value}`
	item.label.TextColor3 = if item.rare then Color3.fromRGB(255, 224, 90) else Color3.new(1, 1, 1)
end

local function addLabel(part: Part, size: Vector3): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(8, 2.1) -- in studs, so labels shrink with distance instead of piling up
	gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(size.X, size.Y, size.Z) / 2 + 1.2, 0)
	gui.MaxDistance = 50 -- only the things near you, or the tags pile up
	gui.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(44, 32, 66)
	stroke.Thickness = 0.09
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	stroke.Parent = text
	text.Parent = gui
	return text
end

-- Marks a rare find waiting at the depot, so it stands out from ordinary cargo.
local function spotlight(item: Item, color: Color3)
	local tag = item.label.Parent :: BillboardGui
	tag.Size = UDim2.fromScale(18, 4.8)
	tag.StudsOffsetWorldSpace += Vector3.yAxis * 2
	tag.MaxDistance = 250
	local beam = Instance.new("Part") -- starts above the tag
	beam.Name = "Beam"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(60, 2.4, 2.4)
	beam.CFrame = CFrame.new(item.part.Position + tag.StudsOffsetWorldSpace + Vector3.yAxis * 32.5) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Color = color
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.6
	beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = true, false, false, false, false
	beam.Parent = item.model
end

-- Once it has been picked up it is just cargo again, with a normal tag.
local function unmark(item: Item)
	local beam = item.model:FindFirstChild("Beam")
	if beam then
		beam:Destroy()
		local tag = item.label.Parent :: BillboardGui
		tag.Size = UDim2.fromScale(8, 2.1)
		tag.StudsOffsetWorldSpace -= Vector3.yAxis * 2
		tag.MaxDistance = 50
	end
end

local BIG_SPOT = Vector3.new(15, 0, 14) -- where a big delivery waits, between the vehicle and the depot
local REACH = 100 -- how far from themselves anyone can pick up or put down

-- A different pick from the level's cargo each run.
local function choose(random: Random, level: Levels.Level): { string }
	local names = table.clone(level.always)
	local pool = {}
	while #names < Config.CARGO_COUNT do
		if #pool == 0 then
			pool = table.clone(level.cargo)
		end
		table.insert(names, table.remove(pool, random:NextInteger(1, #pool)) :: string)
	end
	for i = #names, 2, -1 do
		local j = random:NextInteger(1, i)
		names[i], names[j] = names[j], names[i]
	end
	return names
end

-- Being two kinds of rare at once multiplies the price by both.
function Cargo.combine(kinds: { [string]: boolean }): Find
	local find: Find = { label = "", times = 1, scale = 1, golden = kinds.golden == true, rainbow = kinds.rainbow == true }
	for _, rare in Config.RARE do
		if kinds[rare.kind] then
			find.label ..= (if find.label == "" then "" else " ") .. rare.kind
			find.times *= rare.times
			find.scale *= rare.scale
		end
	end
	return find
end

-- Rolls for one thing at the depot. `lucky` makes finds that many times likelier.
function Cargo.roll(random: Random, lucky: number, certain: boolean): Find?
	local kinds: { [string]: boolean } = {}
	local others: { string } = {}
	local total = 0
	for _, rare in Config.RARE do
		total += rare.chance
	end
	local roll = random:NextNumber() * (if certain then total else 1 / lucky)
	for _, rare in Config.RARE do
		if roll >= 0 and roll < rare.chance then
			kinds[rare.kind] = true
		else
			table.insert(others, rare.kind)
		end
		roll -= rare.chance
	end
	if next(kinds) == nil then
		return nil
	end
	while #others > 0 and random:NextNumber() < Config.RARE_STACK do
		kinds[table.remove(others, random:NextInteger(1, #others)) :: string] = true
	end
	return Cargo.combine(kinds)
end

-- Throws a part. A force works whoever simulates it; setting its speed doesn't.
local function kick(part: BasePart, speed: Vector3)
	local seconds = 0.15
	local at = Instance.new("Attachment")
	at.Parent = part
	local force = Instance.new("VectorForce")
	force.Attachment0 = at
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = part.AssemblyMass * (speed / seconds + Vector3.yAxis * Gravity.on(nil, workspace:GetAttribute("Event")))
	force.Parent = part
	task.delay(seconds, function()
		force:Destroy()
		at:Destroy()
	end)
end

-- What is aboard weighs as much as it would on Earth, or every bump in space would empty
-- the vehicle. Whatever falls out loses the extra weight and drifts away.
local function ballast(item: Item, level: number?, aboard: boolean)
	local event = workspace:GetAttribute("Event")
	local missing = if aboard then Gravity.on(nil, event) - Gravity.on(level, event) else 0
	local force = item.part:FindFirstChild("Ballast") :: VectorForce?
	if not force then
		if missing <= 0 then
			return
		end
		local at = Instance.new("Attachment")
		at.Parent = item.part
		local new = Instance.new("VectorForce")
		new.Name = "Ballast"
		new.Attachment0 = at
		new.RelativeTo = Enum.ActuatorRelativeTo.World
		new.ApplyAtCenterOfMass = true
		new.Parent = item.part
		force = new
	end
	local push = Vector3.yAxis * -missing * item.part.AssemblyMass;
	if not (force :: VectorForce).Force:FuzzyEq(push, 0.01) then
		(force :: VectorForce).Force = push
	end
end

-- Where a vehicle takes cargo, measured from the middle of its floor.
export type Bed = { model: Model, frame: CFrame, width: number, front: number, back: number, top: number }

export type Cargo = {
	spawn: (level: Levels.Level, seed: number, lucky: number) -> { Item },
	-- Swaps what is waiting for new things and returns those. One is certain to be `sure`.
	swap: (level: Levels.Level, seed: number, lucky: number, contains: (Vector3) -> boolean, keep: Item?, sure: Find?) -> { Item },
	clear: () -> (),
	destroy: () -> (),
	inside: (contains: (Vector3) -> boolean) -> { Item },
	loadedItems: () -> { Item },
	big: () -> Item?, -- the big delivery, wherever it is
	addBig: (name: string, alone: boolean) -> Item, -- `alone` lets one person lift it, for testing
	removeBig: () -> (), -- unless somebody has moved it
	bestWaiting: () -> Item?, -- the priciest rare find nobody has picked up yet
	showLabels: (aboard: { Item }) -> (),
	setBed: (new: Bed) -> (),
	handTo: (driver: Player, contains: (Vector3) -> boolean) -> (),
	depart: (driver: Player?, loaded: { Item }) -> (),
	risks: (dt: number, contains: (Vector3) -> boolean) -> (),
	grab: (player: Player, model: unknown, guest: boolean) -> Item?, -- returns it if it needs a second person
	holding: (player: Player) -> boolean,
	aim: (player: Player, at: unknown) -> (), -- where the second person is pointing
	drop: (player: Player, at: unknown) -> (),
	forget: (player: Player) -> (),
}

-- `may` says who can touch it, and `effect` tells the players there about bangs.
function Cargo.new(base: CFrame, parent: Instance, may: (Player) -> boolean, effect: (kind: string, position: Vector3) -> ()): Cargo
	local folder = Instance.new("Folder")
	folder.Name = "Cargo"
	folder.Parent = parent

	local items: { Item } = {}
	local held: { [Player]: Item } = {}
	-- Nil while packing. During a drive, only this fixed list can earn money
	-- or needs per-frame physics checks.
	local manifest: { Item }? = nil
	local random = Random.new()
	local dry, lastSeed, certain = 0, 0, false -- runs since the last rare find
	local dull = 0 -- swaps since the last one
	local alone = false -- big things can be lifted by one person

	local function hit(item: Item)
		effect(item.def.noise or item.def.risk or "thud", item.part.Position)
	end

	-- Validate both explicit drops and the replicated pose used on disconnect.
	local function depotPose(at: CFrame): boolean
		local p = base:PointToObjectSpace(at.Position)
		return math.abs(p.X) < Config.LANE_SPACING / 2 and p.Z >= Config.START_Z - 10
			and p.Z <= Config.STREET_Z and p.Y >= 0 and p.Y <= 60
			and math.abs(at.RightVector.Magnitude - 1) < 0.01
			and math.abs(at.UpVector.Magnitude - 1) < 0.01
			and at.RightVector:Cross(at.UpVector):Dot(-at.LookVector) > 0.99
			and math.abs(at.LookVector.Magnitude - 1) < 0.01
	end

	-- Puts it down at `where`, or just above whatever is already there.
	local function letGo(item: Item, where: CFrame?)
		local part = item.part
		if part.CollisionGroup ~= "Held" or not part.Parent then
			return
		end
		item.moved = os.clock()
		item.hold.Enabled, item.steady.Enabled = false, false
		if part:CanSetNetworkOwnership() then
			part:SetNetworkOwner(nil)
		end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignore: { Instance } = { item.model }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		for _, other in held do
			table.insert(ignore, other.model)
		end
		params.FilterDescendantsInstances = ignore
		params.RespectCanCollide = true
		local at = where or part.CFrame
		if not depotPose(at) then
			-- These targets were captured by the server before handing over physics.
			at = CFrame.new(item.hold.Position) * item.steady.CFrame.Rotation
		end
		for _ = 1, 60 do
			if #workspace:GetPartBoundsInBox(at, part.Size - Vector3.one * 0.1, params) == 0 then
				break
			end
			at += Vector3.yAxis * 0.4
		end
		part.CFrame = at
		part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		part.CollisionGroup = "Loose"
		part:SetAttribute("Holder", nil)
		part:SetAttribute("Helper", nil)
		part:SetAttribute("Aim", nil)
		part:SetAttribute("Drops", (part:GetAttribute("Drops") or 0) + 1) -- tells whoever carried it to stop
	end

	-- Whatever this player has hold of goes down. With two carrying it, one is enough.
	local function release(player: Player, where: CFrame?)
		local item = held[player]
		if not item then
			return
		end
		for other, thing in table.clone(held) do
			if thing == item then
				held[other] = nil
			end
		end
		if item.part.CollisionGroup == "Held" then
			letGo(item, where)
		else -- they were still waiting for somebody to take the other end
			item.part:SetAttribute("Holder", nil)
			item.part:SetAttribute("Drops", (item.part:GetAttribute("Drops") or 0) + 1)
		end
		if item.def.big then
			describe(item)
		end
	end

	local function lift(item: Item, player: Player)
		local part = item.part
		unmark(item)
		-- Waiting cargo is fixed to the spot, which costs nothing to simulate.
		part.Anchored = false
		part.CollisionGroup = "Held" -- touches nothing, so it can't snag on a wall
		item.hold.Position, item.steady.CFrame = part.Position, part.CFrame.Rotation
		item.hold.Enabled, item.steady.Enabled = true, true
		part:SetNetworkOwner(player)
		part:SetAttribute("Holder", player.UserId)
	end

	local function near(player: Player, position: Vector3): boolean
		local root = player.Character and player.Character.PrimaryPart
		return root ~= nil and (root.Position - position).Magnitude < REACH -- false for a position that isn't a number
	end

	-- Players carry things on their own computers (client/Carry.luau) and ask here.
	local function makeDraggable(item: Item)
		local detector = item.detector
		detector.RunLocally = true
		detector.DragStyle = Enum.DragDetectorDragStyle.Scriptable
		detector.ResponseStyle = Enum.DragDetectorResponseStyle.Custom -- its own pull drifts off the cursor
		detector.MaxActivationDistance = 70
		detector.PermissionPolicy = Enum.DragDetectorPermissionPolicy.Scriptable
		detector.Parent = item.part
	end

	local function slotAt(slot: number): Vector3
		return Vector3.new(28 + (slot - 1) % 4 * 11.4, 0, -21.5 + (slot - 1) // 4 * 8.6)
	end

	local function place(name: string, rare: Find?, spot: Vector3): Item
		local def = Catalog[name]
		local size = def.size * (if rare then rare.scale else 1)
		local model, part = buildModel(name, def, rare)
		part.Anchored = true
		model:PivotTo(base * CFrame.new(spot + Vector3.yAxis * (size.Y / 2 + 0.1)) * CFrame.Angles(0, if def.big then math.pi else 0, 0)) -- big ones face whoever walks up
		local middle = Instance.new("Attachment")
		middle.Parent = part
		local hold = Instance.new("AlignPosition")
		hold.Mode = Enum.PositionAlignmentMode.OneAttachment
		hold.Attachment0 = middle
		hold.ApplyAtCenterOfMass = true
		hold.MaxForce = math.huge
		hold.Responsiveness = 45
		hold.Enabled = false
		hold.Parent = part
		local steady = Instance.new("AlignOrientation")
		steady.Mode = Enum.OrientationAlignmentMode.OneAttachment
		steady.Attachment0 = middle
		steady.MaxTorque = math.huge
		steady.Responsiveness = 35
		steady.Enabled = false
		steady.Parent = part
		local item: Item = {
			name = name,
			value = def.value * (if rare then rare.times else 1),
			rare = if rare then rare.label else nil,
			def = def,
			model = model,
			part = part,
			label = addLabel(part, size),
			detector = Instance.new("DragDetector"),
			hold = hold,
			steady = steady,
			broken = false,
			danger = 0,
			velocity = Vector3.zero,
			nextHop = 0,
			moved = 0,
		}
		describe(item)
		makeDraggable(item)
		if rare then
			spotlight(item, if rare.rainbow then Color3.fromRGB(255, 90, 220) elseif rare.golden then Color3.fromRGB(255, 205, 40) else Color3.fromRGB(80, 210, 255))
		end
		model:SetAttribute("Rare", item.rare)
		if def.big then
			part:SetAttribute("Big", true)
			spotlight(item, Color3.fromRGB(120, 255, 90))
		else
			model:AddTag("Cargo") -- each player's screen marks the ones missing from their book
		end
		model.Parent = folder
		table.insert(items, item)
		return item
	end

	local function smash(item: Item)
		item.broken = true
		item.label.Text = "SMASHED!"
		item.label.TextColor3 = Color3.fromRGB(255, 110, 100)
		for _, p in item.model:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				p.Transparency = 0.75
				p.Color = Color3.fromRGB(190, 200, 214)
			end
		end
		hit(item)
	end

	local function explode(bomb: Item)
		bomb.broken = true
		bomb.label.Text = "BOOM!"
		local centre = bomb.part.Position
		local blast = Instance.new("Explosion")
		blast.BlastPressure = 0
		blast.DestroyJointRadiusPercent = 0
		blast.BlastRadius = 14
		blast.Position = centre
		blast.Parent = workspace
		hit(bomb)
		for _, item in manifest or {} do
			local offset = item.part.Position - centre
			if item ~= bomb and item.part.Parent and offset.Magnitude < 22 then
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local away = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
				kick(item.part, away * random:NextNumber(14, 26) + Vector3.yAxis * random:NextNumber(38, 54))
			end
		end
		for _, p in bomb.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 1
				p.CanCollide = false
			end
		end
	end

	return {
		-- Puts things out at the depot and returns them. The same seed gives the
		-- same luck, so starting over doesn't roll again for a rare find.
		spawn = function(level: Levels.Level, seed: number, lucky: number): { Item }
			random = Random.new(seed)
			local names = choose(random, level)
			local finds: { [number]: Find } = {}
			for index in names do
				finds[index] = Cargo.roll(random, lucky, false) :: any
			end
			if seed ~= lastSeed then
				lastSeed = seed
				dry = if next(finds) then 0 else dry + 1
				certain = dry >= Config.RARE_AFTER
				if certain then
					dry = 0
				end
			end
			if certain and next(finds) == nil then
				finds[random:NextInteger(1, #names)] = Cargo.roll(random, 1, true) :: Find
			end
			if next(finds) then
				dull = 0
			end
			for index, name in names do
				place(name, finds[index] :: Find?, slotAt(index))
			end
			return items
		end,

		-- Leaves whatever is aboard, being carried or lately set down, and `keep`.
		swap = function(level: Levels.Level, seed: number, lucky: number, contains: (Vector3) -> boolean, keep: Item?, sure: Find?): { Item }
			random = Random.new(seed)
			lastSeed, certain = seed, false
			local carried: { [Item]: boolean } = {}
			for _, item in held do
				carried[item] = true
			end
			local staying: { Item }, aside: { Item } = {}, {}
			for _, item in items do
				if item == keep or item.def.big or carried[item] or contains(item.part.Position) then
					table.insert(staying, item)
				elseif not item.part.Anchored then
					table.insert(aside, item)
				else
					item.model:Destroy()
				end
			end
			table.sort(aside, function(a, b)
				return a.moved > b.moved
			end)
			for index, item in aside do
				if index <= Config.ASIDE_MAX then
					table.insert(staying, item)
				else
					item.model:Destroy()
				end
			end
			table.clear(items)
			table.move(staying, 1, #staying, 1, items)

			local fresh, places, found = {}, {}, false
			for slot, name in choose(random, level) do
				local rare = Cargo.roll(random, lucky, false)
				local spot, free = slotAt(slot), true
				for _, item in staying do
					local offset = base:PointToObjectSpace(item.part.Position) - spot
					if Vector2.new(offset.X, offset.Z).Magnitude < 7 then
						free = false -- something is still lying there
						break
					end
				end
				if free then
					if sure then
						rare, sure = sure, nil
					end
					if rare then
						found = true
					end
					table.insert(fresh, place(name, rare, spot))
					table.insert(places, slot)
				end
			end
			if not found and #fresh > 0 and dull >= Config.RARE_SWAPS then
				-- A long dry spell ends here: one of them turns out to be special.
				local pick = random:NextInteger(1, #fresh)
				local plain = fresh[pick]
				table.remove(items, table.find(items, plain))
				plain.model:Destroy()
				fresh[pick] = place(plain.name, Cargo.roll(random, 1, true), slotAt(places[pick]))
				found = true
			end
			if found then
				dry, dull = 0, 0
			else
				dull += 1
			end
			return fresh
		end,

		clear = function()
			manifest = nil
			folder:ClearAllChildren()
			table.clear(items)
			table.clear(held)
		end,

		destroy = function()
			manifest = nil
			table.clear(items)
			table.clear(held)
			folder:Destroy()
		end,

		inside = function(contains: (Vector3) -> boolean): { Item }
			local found = {}
			for _, item in manifest or items do
				if item.part.Parent and not item.broken
					and item.part.CollisionGroup == "Loose" and contains(item.part.Position) then
					table.insert(found, item)
				end
			end
			return found
		end,

		loadedItems = function(): { Item }
			return manifest or {}
		end,

		big = function(): Item?
			for _, item in items do
				if item.def.big and item.part.Parent then -- it may have been dropped off the edge of the world
					return item
				end
			end
			return nil
		end,

		addBig = function(name: string, byOne: boolean): Item
			alone = byOne
			return place(name, nil, BIG_SPOT)
		end,

		removeBig = function()
			for index, item in items do
				if item.def.big and item.part.Anchored and not item.part:GetAttribute("Holder") then
					table.remove(items, index)
					item.model:Destroy()
					return
				end
			end
		end,

		-- Things already aboard don't need a price tag in the way.
		bestWaiting = function(): Item?
			local best: Item? = nil
			for _, item in items do
				if item.rare and item.part.Anchored and (not best or item.value > best.value) then
					best = item
				end
			end
			return best
		end,

		showLabels = function(aboard: { Item })
			for _, item in items do
				item.label.Visible = table.find(aboard, item) == nil
			end
		end,

		setBed = function(new: Bed)
			for name, value in { BedFrame = new.frame, BedWidth = new.width, BedFront = new.front, BedBack = new.back, BedTop = new.top } :: { [string]: any } do
				new.model:SetAttribute(name, value) -- for whoever is carrying something
			end
		end,

		-- The driver's computer moves the van, so it has to move the cargo as well,
		-- from the same moment. Split between two computers they shove each other.
		handTo = function(driver: Player, contains: (Vector3) -> boolean)
			for _, item in manifest or items do
				if item.part.CollisionGroup == "Loose"
					and contains(item.part.Position) and item.part:CanSetNetworkOwnership() then
					item.part:SetNetworkOwner(driver)
				end
			end
		end,

		-- Packing is over: nothing can be picked up, and what is aboard counts.
		depart = function(driver: Player?, loaded: { Item })
			manifest = table.clone(loaded)
			for player in table.clone(held) do
				release(player)
			end
			for _, item in items do
				item.detector.Enabled = false
				if item.part.CollisionGroup == "Loose" and not table.find(loaded, item) and item.part:CanSetNetworkOwnership() then
					item.part:SetNetworkOwner(nil)
				end
				item.label.Text = ""
				item.label.Visible = true
			end
			for _, item in loaded do
				local level = parent:GetAttribute("Level")
				if level and Levels.list[level].gravity then
					ballast(item, level, true)
				end
				item.velocity = item.part.AssemblyLinearVelocity
				item.nextHop = os.clock() + random:NextNumber(Config.CHICKEN_HOP_SECONDS[1], Config.CHICKEN_HOP_SECONDS[2])
				if item.part:CanSetNetworkOwnership() then
					item.part:SetNetworkOwner(driver)
				end
			end
		end,

		-- Runs every frame while driving.
		risks = function(dt: number, contains: (Vector3) -> boolean)
			if not manifest then
				return
			end
			local now = os.clock()
			local level = parent:GetAttribute("Level")
			local lowGravity = level and Levels.list[level].gravity
			for _, item in manifest do
				if not item.part.Parent then
					continue
				end
				if lowGravity then
					ballast(item, level, contains(item.part.Position))
				end
				local risk = item.def.risk
				if not risk or item.broken then
					continue
				end
				local velocity = item.part.AssemblyLinearVelocity
				local impact = (velocity - item.velocity).Magnitude
				item.velocity = velocity
				if risk == "chicken" then
					if now >= item.nextHop and contains(item.part.Position) then
						item.nextHop = now + random:NextNumber(Config.CHICKEN_HOP_SECONDS[1], Config.CHICKEN_HOP_SECONDS[2])
						kick(item.part, Vector3.new(random:NextNumber(-7, 7), Config.CHICKEN_HOP_SPEED, random:NextNumber(-4, 4)))
						hit(item)
					end
					continue
				end
				if risk == "glass" then
					item.danger += math.max(0, impact - Config.GLASS_SAFE_IMPACT) * Config.GLASS_DAMAGE
					if item.danger >= 100 then
						smash(item)
						continue
					end
				else
					item.danger += math.max(0, impact - Config.BOMB_SAFE_IMPACT) * Config.BOMB_HEAT
					item.danger = math.max(0, item.danger - Config.BOMB_COOLING * dt)
					if item.danger >= 100 then
						explode(item)
						continue
					end
				end
				local shown = math.floor(item.danger)
				local text = if shown < 1 then "" elseif risk == "glass" then `🔍 {100 - shown}%` else `💣 {shown}%`
				if item.label.Text ~= text then
					item.label.Text = text
					item.label.TextColor3 = Color3.fromRGB(255, 255 - math.floor(shown * 1.7), 255 - math.floor(shown * 2.2))
				end
			end
		end,

		holding = function(player: Player): boolean
			return held[player] ~= nil
		end,

		grab = function(player: Player, model: unknown, guest: boolean): Item?
			for _, item in items do
				local part = item.part
				if item.model ~= model or not item.detector.Enabled or not (guest or may(player))
					or not near(player, part.Position) or not depotPose(part.CFrame) then
					continue
				end
				local taken = part:GetAttribute("Holder") ~= nil
				if taken and (not item.def.big or part:GetAttribute("Helper") or held[player] == item) then
					return nil
				end
				release(player)
				if taken then
					-- Somebody has one end already, so up it goes.
					for other, thing in table.clone(held) do
						if thing == item then
							held[player] = item
							part:SetAttribute("Helper", player.UserId)
							describe(item)
							lift(item, other)
							break
						end
					end
					return nil
				end
				held[player] = item
				if item.def.big and not alone then
					part:SetAttribute("Holder", player.UserId)
					item.label.Text = `🤝 1 OF 2 LIFTING\nGrab the {string.lower(item.name)} too!`
					return item
				end
				if item.def.big then
					part:SetAttribute("Helper", player.UserId)
				end
				lift(item, player)
				return nil
			end
			return nil
		end,

		aim = function(player: Player, at: unknown)
			local item = held[player]
			if item and item.part:GetAttribute("Helper") == player.UserId and typeof(at) == "Vector3" and near(player, at) then
				item.part:SetAttribute("Aim", at)
			end
		end,

		drop = function(player: Player, at: unknown)
			local item = held[player]
			local leads = item ~= nil and item.part:GetAttribute("Holder") == player.UserId
			release(player, if leads and typeof(at) == "CFrame" and near(player, at.Position) and depotPose(at) then at:Orthonormalize() else nil)
		end,

		forget = function(player: Player)
			release(player)
		end,
	}
end

return Cargo
