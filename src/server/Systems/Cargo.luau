--!strict
-- Spawns the things to pack, lets players drag them, and runs the risky ones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("CargoCatalog"))
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))

export type Item = {
	name: string,
	value: number,
	golden: boolean,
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
}

local Cargo = {}
Cargo.effect = nil :: ((kind: string, position: Vector3) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Cargo"
folder.Parent = workspace

local items: { Item } = {}
local held: { [Player]: Item } = {}
local carryHeight = 6
local random = Random.new()

local function hit(item: Item)
	if Cargo.effect then
		Cargo.effect(item.def.risk or "thud", item.part.Position)
	end
end

local function buildModel(name: string, def: Catalog.Def, golden: boolean): (Model, Part)
	local model = Instance.new("Model")
	model.Name = name
	local part = Instance.new("Part")
	part.Name = "Body"
	part.Shape = def.shape
	part.Size = def.size
	part.Color = def.color
	part.Material = def.material or Enum.Material.SmoothPlastic
	part.Transparency = if def.hidden then 1 else 0
	part.CustomPhysicalProperties = PhysicalProperties.new(Config.CARGO_DENSITY, 0.5, 0.25)
	part.Parent = model
	model.PrimaryPart = part
	for _, piece in def.pieces or {} do
		local p = Instance.new("Part")
		p.Name = "Piece"
		p.Shape = piece.shape
		p.Size = piece.size
		p.Color = piece.color
		p.Material = piece.material
		p.Transparency = piece.clear or 0
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CFrame = part.CFrame * CFrame.new(piece.at) * (if piece.upright then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
	end
	if golden then
		local glow = Instance.new("Highlight")
		glow.FillColor = Color3.fromRGB(255, 205, 60)
		glow.FillTransparency = 0.45
		glow.OutlineColor = Color3.fromRGB(255, 244, 190)
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = model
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

local RISK_ICON = { glass = "🔍", bomb = "💣", chicken = "🐔" }

local function describe(item: Item)
	local icon = if item.def.risk then RISK_ICON[item.def.risk] .. " " else ""
	item.label.Text = `{if item.golden then "⭐ GOLDEN " else ""}{icon}{item.name}\n${item.value}`
	item.label.TextColor3 = if item.golden then Color3.fromRGB(255, 224, 90) else Color3.new(1, 1, 1)
end

local function addLabel(part: Part, size: Vector3): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, math.max(size.X, size.Y, size.Z) / 2 + 1.2, 0)
	gui.MaxDistance = 60
	gui.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextSize = 16
	text.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(44, 32, 66)
	stroke.Thickness = 2
	stroke.Parent = text
	text.Parent = gui
	return text
end

-- How far the part reaches below its centre at this rotation.
local function halfHeight(size: Vector3, rotation: CFrame): number
	return (math.abs(rotation.RightVector.Y) * size.X + math.abs(rotation.UpVector.Y) * size.Y + math.abs(rotation.LookVector.Y) * size.Z) / 2
end

local function makeDraggable(item: Item)
	local detector = item.detector
	detector.DragStyle = Enum.DragDetectorDragStyle.Scriptable
	detector.ResponseStyle = Enum.DragDetectorResponseStyle.Physical
	detector.MaxActivationDistance = 55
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
	end)
	detector.DragEnd:Connect(function(player: Player)
		held[player] = nil
	end)
end

-- A different pick from the level's cargo each run, one of them golden.
local function choose(level: Levels.Level): { string }
	local names = table.clone(level.always)
	local pool = table.clone(level.cargo)
	while #names < level.itemCount and #pool > 0 do
		table.insert(names, table.remove(pool, random:NextInteger(1, #pool)) :: string)
	end
	for i = #names, 2, -1 do
		local j = random:NextInteger(1, i)
		names[i], names[j] = names[j], names[i]
	end
	return names
end

function Cargo.spawn(level: Levels.Level)
	local names = choose(level)
	local lucky = random:NextInteger(1, #names)
	for index, name in names do
		local def = Catalog[name]
		local golden = index == lucky
		local model, part = buildModel(name, def, golden)
		local column, row = (index - 1) % 2, (index - 1) // 2
		model:PivotTo(CFrame.new(29 + column * 13, def.size.Y / 2 + 0.1, -18 + row * 9))
		local item: Item = {
			name = name,
			value = def.value * (if golden then Config.GOLDEN_MULTIPLIER else 1),
			golden = golden,
			def = def,
			model = model,
			part = part,
			label = addLabel(part, def.size),
			detector = Instance.new("DragDetector"),
			turn = part.CFrame.Rotation,
			loaded = false,
			broken = false,
			danger = 0,
			velocity = Vector3.zero,
			nextHop = 0,
		}
		describe(item)
		makeDraggable(item)
		model.Parent = folder
		table.insert(items, item)
	end
end

function Cargo.clear()
	folder:ClearAllChildren()
	table.clear(items)
	table.clear(held)
end

function Cargo.setCarryHeight(height: number)
	carryHeight = height
end

function Cargo.inside(contains: (Vector3) -> boolean): { Item }
	local found = {}
	for _, item in items do
		if item.part.Parent and not item.broken and contains(item.part.Position) then
			table.insert(found, item)
		end
	end
	return found
end

-- Called as the van sets off. The driver simulates the van, so they must
-- simulate its load too or it jitters through the floor.
function Cargo.depart(driver: Player?, loaded: { Item })
	table.clear(held)
	for _, item in items do
		item.detector.Enabled = false
		item.label.Text = ""
	end
	for _, item in loaded do
		item.loaded = true
		item.velocity = item.part.AssemblyLinearVelocity
		item.nextHop = os.clock() + random:NextNumber(Config.CHICKEN_HOP_SECONDS[1], Config.CHICKEN_HOP_SECONDS[2])
		if item.part:CanSetNetworkOwnership() then
			item.part:SetNetworkOwner(driver)
		end
	end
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
		if item ~= bomb and offset.Magnitude < 22 then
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

Cargo.hardestImpact = 0 -- for tuning in tests

-- Runs every frame while driving.
function Cargo.risks(dt: number, contains: (Vector3) -> boolean)
	local now = os.clock()
	for _, item in items do
		local risk = item.def.risk
		if not risk or not item.loaded or item.broken then
			continue
		end
		local velocity = item.part.AssemblyLinearVelocity
		local impact = (velocity - item.velocity).Magnitude
		item.velocity = velocity
		Cargo.hardestImpact = math.max(Cargo.hardestImpact, impact)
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
end

function Cargo.loadedItems(): { Item }
	local loaded = {}
	for _, item in items do
		if item.loaded then
			table.insert(loaded, item)
		end
	end
	return loaded
end

function Cargo.rotateHeld(player: Player)
	local item = held[player]
	if item then
		-- Turn a quarter around, tipping over as well so every side can face down.
		item.turn = CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) * item.turn
	end
end

function Cargo.forget(player: Player)
	held[player] = nil
end

return Cargo
