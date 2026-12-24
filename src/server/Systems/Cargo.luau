--!strict
-- One lane's cargo: the things to pack, dragging them, and the risky ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("CargoCatalog"))
local Config = require(Shared:WaitForChild("Config"))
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
	turn: CFrame,
	loaded: boolean, -- was in the van when it set off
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
	part.CustomPhysicalProperties = PhysicalProperties.new(Config.CARGO_DENSITY / scale ^ 2, 0.5, 0.25)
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

local RISK_ICON = { glass = "🔍", bomb = "💣", chicken = "🐔" }

local function describe(item: Item)
	local icon = if item.def.risk then RISK_ICON[item.def.risk] .. " " else ""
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

-- How far the part reaches below its centre at this rotation.
local function halfHeight(size: Vector3, rotation: CFrame): number
	return (math.abs(rotation.RightVector.Y) * size.X + math.abs(rotation.UpVector.Y) * size.Y + math.abs(rotation.LookVector.Y) * size.Z) / 2
end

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
	force.Force = part.AssemblyMass * (speed / seconds + Vector3.yAxis * workspace.Gravity)
	force.Parent = part
	task.delay(seconds, function()
		force:Destroy()
		at:Destroy()
	end)
end

export type Cargo = {
	spawn: (level: Levels.Level, seed: number, lucky: number) -> { Item },
	-- Swaps what is waiting for new things and returns those.
	swap: (level: Levels.Level, seed: number, lucky: number, contains: (Vector3) -> boolean, keep: Item?) -> { Item },
	clear: () -> (),
	destroy: () -> (),
	inside: (contains: (Vector3) -> boolean) -> { Item },
	loadedItems: () -> { Item },
	showLabels: (aboard: { Item }) -> (),
	setCarryHeight: (height: number) -> (),
	depart: (driver: Player?, loaded: { Item }) -> (),
	risks: (dt: number, contains: (Vector3) -> boolean) -> (),
	rotateHeld: (player: Player) -> (),
	forget: (player: Player) -> (),
}

-- `may` says who can touch it, and `effect` tells the players there about bangs.
function Cargo.new(base: CFrame, parent: Instance, may: (Player) -> boolean, effect: (kind: string, position: Vector3) -> ()): Cargo
	local folder = Instance.new("Folder")
	folder.Name = "Cargo"
	folder.Parent = parent

	local items: { Item } = {}
	local held: { [Player]: Item } = {}
	local carryHeight = 6
	local random = Random.new()
	local dry, lastSeed, certain = 0, 0, false -- runs since the last rare find

	local function hit(item: Item)
		effect(item.def.risk or "thud", item.part.Position)
	end

	local function makeDraggable(item: Item)
		local detector = item.detector
		detector.DragStyle = Enum.DragDetectorDragStyle.Scriptable
		detector.ResponseStyle = Enum.DragDetectorResponseStyle.Physical
		detector.MaxActivationDistance = 70
		detector.PermissionPolicy = Enum.DragDetectorPermissionPolicy.Scriptable
		detector:SetPermissionPolicyFunction(function(player: Player?): boolean
			return player ~= nil and may(player)
		end)
		detector.Parent = item.part

		-- Carried items float above the van's walls, straight under the cursor, so
		-- they drop into the van instead of jamming against its side.
		detector:SetDragStyleFunction(function(cursorRay: Ray): CFrame?
			local origin, direction = cursorRay.Origin, cursorRay.Direction.Unit
			local ignore: { Instance } = { item.model }
			for player in held do
				if player.Character then
					table.insert(ignore, player.Character)
				end
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = ignore
			local result = workspace:Raycast(origin, direction * 150, params)
			if not result then
				return nil
			end
			local point = result.Position
			if point.Y < carryHeight and origin.Y > carryHeight then
				point = origin + direction * ((carryHeight - origin.Y) / direction.Y)
			end
			return CFrame.new(point + Vector3.yAxis * (halfHeight(item.part.Size, item.turn) + 0.3)) * item.turn
		end)
		detector.DragStart:Connect(function(player: Player)
			held[player] = item
			item.turn = item.part.CFrame.Rotation
			-- Waiting cargo is fixed to the spot, which costs nothing to simulate.
			if item.part.Anchored then
				item.part.Anchored = false
				item.part.CollisionGroup = "Loose"
			end
		end)
		detector.DragEnd:Connect(function(player: Player)
			held[player] = nil
			item.moved = os.clock()
		end)
	end

	local function slotAt(slot: number): Vector3
		return Vector3.new(28 + (slot - 1) % 4 * 11.4, 0, -21.5 + (slot - 1) // 4 * 8.6)
	end

	local function place(name: string, rare: Find?, slot: number): Item
		local def = Catalog[name]
		local size = def.size * (if rare then rare.scale else 1)
		local model, part = buildModel(name, def, rare)
		part.Anchored = true
		model:PivotTo(base * CFrame.new(slotAt(slot) + Vector3.yAxis * (size.Y / 2 + 0.1)))
		local item: Item = {
			name = name,
			value = def.value * (if rare then rare.times else 1),
			rare = if rare then rare.label else nil,
			def = def,
			model = model,
			part = part,
			label = addLabel(part, size),
			detector = Instance.new("DragDetector"),
			turn = part.CFrame.Rotation,
			loaded = false,
			broken = false,
			danger = 0,
			velocity = Vector3.zero,
			nextHop = 0,
			moved = 0,
		}
		describe(item)
		makeDraggable(item)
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
		for _, item in items do
			local offset = item.part.Position - centre
			if item ~= bomb and item.loaded and offset.Magnitude < 22 then
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local away = if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis
				kick(item.part, away * random:NextNumber(14, 26) + Vector3.yAxis * random:NextNumber(44, 62))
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
			for index, name in names do
				place(name, finds[index] :: Find?, index)
			end
			return items
		end,

		-- Leaves whatever is aboard, being carried or lately set down, and `keep`.
		swap = function(level: Levels.Level, seed: number, lucky: number, contains: (Vector3) -> boolean, keep: Item?): { Item }
			random = Random.new(seed)
			lastSeed, certain = seed, false
			local carried: { [Item]: boolean } = {}
			for _, item in held do
				carried[item] = true
			end
			local staying: { Item }, aside: { Item } = {}, {}
			for _, item in items do
				if item == keep or carried[item] or contains(item.part.Position) then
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

			local fresh = {}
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
					if rare then
						dry = 0
					end
					table.insert(fresh, place(name, rare, slot))
				end
			end
			return fresh
		end,

		clear = function()
			folder:ClearAllChildren()
			table.clear(items)
			table.clear(held)
		end,

		destroy = function()
			table.clear(items)
			table.clear(held)
			folder:Destroy()
		end,

		inside = function(contains: (Vector3) -> boolean): { Item }
			local found = {}
			for _, item in items do
				if item.part.Parent and not item.broken and contains(item.part.Position) then
					table.insert(found, item)
				end
			end
			return found
		end,

		loadedItems = function(): { Item }
			local loaded = {}
			for _, item in items do
				if item.loaded then
					table.insert(loaded, item)
				end
			end
			return loaded
		end,

		-- Things already aboard don't need a price tag in the way.
		showLabels = function(aboard: { Item })
			for _, item in items do
				item.label.Visible = table.find(aboard, item) == nil
			end
		end,

		setCarryHeight = function(height: number)
			carryHeight = height
		end,

		-- Called as the van sets off. The driver simulates the van, so they must
		-- simulate its load too or it jitters through the floor.
		depart = function(driver: Player?, loaded: { Item })
			table.clear(held)
			for _, item in items do
				item.detector.Enabled = false
				item.label.Text = ""
				item.label.Visible = true
			end
			for _, item in loaded do
				item.loaded = true
				item.velocity = item.part.AssemblyLinearVelocity
				item.nextHop = os.clock() + random:NextNumber(Config.CHICKEN_HOP_SECONDS[1], Config.CHICKEN_HOP_SECONDS[2])
				if item.part:CanSetNetworkOwnership() then
					item.part:SetNetworkOwner(driver)
				end
			end
		end,

		-- Runs every frame while driving.
		risks = function(dt: number, contains: (Vector3) -> boolean)
			local now = os.clock()
			for _, item in items do
				local risk = item.def.risk
				if not risk or not item.loaded or item.broken then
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

		rotateHeld = function(player: Player)
			local item = held[player]
			if item then
				-- Turn a quarter around, tipping over as well so every side can face down.
				item.turn = CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) * item.turn
			end
		end,

		forget = function(player: Player)
			held[player] = nil
		end,
	}
end

return Cargo
