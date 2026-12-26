--!strict
-- Everything scenery is made of. The server uses it beside the roads, and each
-- player's own screen uses it for the land around them.
local rgb = Color3.fromRGB
local Smooth, Wood = Enum.Material.SmoothPlastic, Enum.Material.Wood

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = {}

-- Where things being built are measured from, and what they go in.
local origin = CFrame.identity
local folder: Instance? = nil

function Props.into(at: CFrame, parent: Instance)
	origin, folder = at, parent
end

-- Small, flat and glowing things cast no shadow: nobody would miss it, and every
-- shadow is drawn again each frame.
local function shades(size: Vector3, material: Enum.Material?): boolean
	return math.max(size.X, size.Y, size.Z) > 2.5 and size.Y > 0.35 and material ~= Enum.Material.Neon
end

local FLAT = { roadA = true, roadB = true, girder = true }

function Props.part(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = origin * cframe
	p.Color = color
	p.Material = material or Smooth
	p.CastShadow = shades(size, material)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

-- Scenery nobody can reach, so it costs no physics.
function Props.prop(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Props.part("Prop", size, cframe, color, material, shape)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- A Blender-made model from ReplicatedStorage.Scenery (see art/lavalab). `tint`
-- multiplies its own colours; `size` stretches it.
function Props.put(name: string, cframe: CFrame, size: Vector3?, tint: Color3?): BasePart?
	local models = ReplicatedStorage:FindFirstChild("Scenery")
	local model = models and models:FindFirstChild(name)
	if not (model and model:IsA("BasePart")) then
		return nil
	end
	local p = model:Clone()
	if size then
		local middle = p.PivotOffset.Position
		p.Size *= size
		p.PivotOffset = p.PivotOffset.Rotation + middle * size
	end
	local surface = p:FindFirstChildOfClass("SurfaceAppearance")
	if tint and surface then
		surface.Color = tint
	end
	p.CastShadow = not FLAT[name]
	p:PivotTo(origin * cframe)
	p.Parent = folder
	return p
end

function Props.post(diameter: number, height: number, base: CFrame, y: number, color: Color3, material: Enum.Material?): Part
	return Props.prop(Vector3.new(height, diameter, diameter), base * CFrame.new(0, y + height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end

function Props.wedge(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = "Prop"
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.CanQuery = false
	w.Size = size
	w.CFrame = origin * cframe
	w.Color = color
	w.Material = material
	w.Parent = folder
	return w
end

-- A flat triangle, made of two wedges. The mountains are built from these.
function Props.triangle(a: Vector3, b: Vector3, c: Vector3, color: Color3, material: Enum.Material)
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	if ab > ac and ab > bc then
		a, c = c, a
	elseif ac > bc and ac > ab then
		a, b = b, a
	end
	local long = (c - b).Unit
	local right = (c - a):Cross(b - a).Unit
	local up = long:Cross(right).Unit
	local height = math.abs((b - a):Dot(up))
	Props.wedge(Vector3.new(1, height, math.abs((b - a):Dot(long))), CFrame.fromMatrix((a + b) / 2, right, up, long), color, material)
	Props.wedge(Vector3.new(1, height, math.abs((c - a):Dot(long))), CFrame.fromMatrix((a + c) / 2, -right, up, -long), color, material)
end

-- Roblox has no light that shows up in the air, so a shaft is a few see-through
-- strips inside each other that turn to face the camera and fade out at the top.
function Props.shaft(from: Vector3, to: Vector3, startWidth: number, endWidth: number, color: Color3, strength: number)
	local holder = Props.prop(Vector3.one, CFrame.new(from), color)
	holder.Transparency = 1
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Parent, high.Parent = holder, holder
	high.Position = to - from
	local layers = 5
	for i = 1, layers do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = low, high
		beam.Width0, beam.Width1 = startWidth * i / layers, endWidth * i / layers
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(color)
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - strength / layers), NumberSequenceKeypoint.new(0.4, 1 - strength / layers * 0.55), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments = 8
		beam.Parent = holder
	end
end

local prop, post, wedge = Props.prop, Props.post, Props.wedge

local function gable(base: CFrame, width: number, depth: number, y: number, rise: number, color: Color3, material: Enum.Material)
	local half = depth / 2 + 1
	wedge(Vector3.new(width + 2, rise, half), base * CFrame.new(0, y + rise / 2, -half / 2), color, material)
	wedge(Vector3.new(width + 2, rise, half), base * CFrame.new(0, y + rise / 2, half / 2) * CFrame.Angles(0, math.pi, 0), color, material)
end

local function building(base: CFrame, random: Random, walls: { Color3 }, roof: Color3, size: Vector3)
	local wall = walls[random:NextInteger(1, #walls)]
	prop(size, base * CFrame.new(0, size.Y / 2, 0), wall)
	gable(base, size.X, size.Z, size.Y, size.Y * 0.55, roof, Enum.Material.Slate)
	local front = -size.Z / 2
	prop(Vector3.new(3.4, 6.4, 0.4), base * CFrame.new(0, 3.2, front), rgb(120, 74, 46), Wood)
	for _, x in { -size.X * 0.3, size.X * 0.3 } do
		prop(Vector3.new(4.4, 4.4, 0.3), base * CFrame.new(x, size.Y * 0.55, front), Color3.new(1, 1, 1))
		prop(Vector3.new(3.6, 3.6, 0.4), base * CFrame.new(x, size.Y * 0.55, front - 0.05), rgb(255, 232, 160), Enum.Material.Neon)
	end
end

local BUILD: { [string]: (CFrame, Random) -> () } = {
	tree = function(base, random)
		local s = random:NextNumber(0.8, 1.4)
		post(1.6 * s, 7 * s, base, 0, rgb(126, 84, 52), Wood)
		local green = rgb(random:NextInteger(70, 110), random:NextInteger(160, 190), 74)
		for _, o in { Vector3.new(0, 9, 0), Vector3.new(2.4, 7.4, 1), Vector3.new(-2.2, 7.6, -1.2) } do
			prop(Vector3.one * (if o.X == 0 then 7 else 5.4) * s, base * CFrame.new(o * s), green, Smooth, Enum.PartType.Ball)
		end
	end,
	bush = function(base, random)
		for i = -1, 1 do
			prop(Vector3.one * random:NextNumber(3, 4.4), base * CFrame.new(i * 2, 1.2, 0), rgb(84, 172, 78), Smooth, Enum.PartType.Ball)
		end
	end,
	house = function(base, random)
		building(base, random, { rgb(255, 214, 140), rgb(160, 210, 240), rgb(250, 170, 160), rgb(230, 230, 236) }, rgb(196, 84, 70), Vector3.new(20, 12, 16))
	end,
	barn = function(base, random)
		building(base, random, { rgb(196, 62, 54) }, rgb(96, 70, 60), Vector3.new(24, 15, 20))
	end,
	cabin = function(base, random)
		building(base, random, { rgb(150, 98, 62) }, rgb(244, 248, 255), Vector3.new(18, 10, 14))
	end,
	lamp = function(base)
		post(0.7, 13, base, 0, rgb(60, 66, 84), Enum.Material.Metal)
		prop(Vector3.one * 2.4, base * CFrame.new(0, 13.6, 0), rgb(255, 240, 180), Enum.Material.Neon, Enum.PartType.Ball)
	end,
	hay = function(base)
		prop(Vector3.new(5, 5, 5), base * CFrame.new(0, 2.5, 0), rgb(236, 200, 96), Enum.Material.Grass, Enum.PartType.Cylinder)
	end,
	windmill = function(base)
		post(5, 24, base, 0, rgb(236, 226, 206))
		for i = 0, 3 do
			prop(Vector3.new(2, 13, 0.4), base * CFrame.new(0, 23, -3.2) * CFrame.Angles(0, 0, i * math.pi / 2 + 0.4) * CFrame.new(0, 6.5, 0), rgb(170, 90, 60), Wood)
		end
	end,
	pine = function(base, random)
		local s = random:NextNumber(0.8, 1.5)
		post(1.4 * s, 3 * s, base, 0, rgb(110, 76, 54), Wood)
		for i = 0, 3 do
			post((8 - i * 1.9) * s, 2.6 * s, base, (2.4 + i * 2.4) * s, rgb(50, 124, 92))
			post((7 - i * 1.9) * s, 0.5 * s, base, (4.8 + i * 2.4) * s, rgb(244, 250, 255))
		end
	end,
	snowman = function(base)
		for _, o in { { 5, 2 }, { 3.6, 5.6 }, { 2.4, 8.2 } } do
			prop(Vector3.one * o[1], base * CFrame.new(0, o[2], 0), rgb(248, 252, 255), Enum.Material.Snow, Enum.PartType.Ball)
		end
		prop(Vector3.new(0.4, 0.4, 1.6), base * CFrame.new(0, 8.2, -1.6), rgb(255, 140, 50))
		post(2, 1.8, base, 9.2, rgb(40, 40, 52))
	end,
	rock = function(base, random)
		local s = random:NextNumber(3, 8)
		prop(Vector3.new(s * 1.3, s, s), base * CFrame.new(0, s * 0.3, 0) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 6), 0.3), rgb(140, 128, 128), Enum.Material.Slate)
	end,
	mesa = function(base, random)
		local s = random:NextNumber(1, 1.7)
		post(30 * s, 14 * s, base, -1, rgb(200, 112, 70), Enum.Material.Sandstone)
		post(23 * s, 12 * s, base, 12 * s, rgb(224, 138, 88), Enum.Material.Sandstone)
		post(16 * s, 8 * s, base, 23 * s, rgb(200, 112, 70), Enum.Material.Sandstone)
	end,
	cactus = function(base, random)
		local s = random:NextNumber(0.8, 1.4)
		local green = rgb(84, 168, 96)
		post(2.2 * s, 11 * s, base, 0, green)
		prop(Vector3.new(6 * s, 1.5 * s, 1.5 * s), base * CFrame.new(0, 5 * s, 0), green)
		post(1.5 * s, 4 * s, base * CFrame.new(-3 * s, 0, 0), 4.4 * s, green)
		post(1.5 * s, 3 * s, base * CFrame.new(3 * s, 0, 0), 4.4 * s, green)
	end,
	crystal = function(base, random)
		for i = 1, 3 do
			local h = random:NextNumber(5, 11)
			prop(Vector3.new(2, h, 2), base * CFrame.new(i * 2 - 4, h / 2 - 1, 0) * CFrame.Angles(0.2 * (i - 2), i, 0.3 * (i - 2)), rgb(200, 110, 255), Enum.Material.Neon)
		end
		Props.shaft(base.Position, base.Position + Vector3.yAxis * 30, 9, 16, rgb(170, 70, 255), 0.28)
	end,
	-- Broken black glass.
	shard = function(base, random)
		for i = 1, 3 do
			local h = random:NextNumber(5, 15) * (if i == 2 then 1.3 else 0.8)
			local turn = base * CFrame.new(i * 4 - 8, 0, random:NextNumber(-3, 3)) * CFrame.Angles(random:NextNumber(-0.25, 0.25), random:NextNumber(0, 6), random:NextNumber(-0.25, 0.25))
			local color = rgb(62, 44, 78):Lerp(rgb(112, 84, 130), random:NextNumber())
			wedge(Vector3.new(4.6, h, 3.4), turn * CFrame.new(0, h / 2 - 1, -1.7), color, Enum.Material.Basalt)
			wedge(Vector3.new(4.6, h * 0.8, 3), turn * CFrame.new(0, h * 0.4 - 1, 1.5) * CFrame.Angles(0, math.pi, 0), color, Enum.Material.Basalt)
		end
	end,
	-- A puddle of lava with a crust round it.
	pool = function(base, random)
		local s = random:NextNumber(9, 15)
		local lava = post(s, 0.5, base, -0.35, rgb(255, 104, 24), Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 110, 40), 26, 2.4, false
		light.Parent = lava
		for i = 1, 7 do
			local turn = base * CFrame.Angles(0, i * math.pi * 2 / 7 + random:NextNumber(-0.2, 0.2), 0)
			local w = random:NextNumber(3, 5)
			prop(Vector3.new(w * 1.4, w * 0.7, w * 0.8), turn * CFrame.new(0, w * 0.1, s / 2 + 0.4) * CFrame.Angles(0.3, random:NextNumber(-0.4, 0.4), 0), rgb(74, 56, 88), Enum.Material.Basalt)
		end
	end,
	-- A chimney in the ground, glowing up into the air.
	vent = function(base, random)
		local s = random:NextNumber(0.9, 1.3)
		for i = 0, 2 do
			post((11 - i * 2.8) * s, 4 * s, base * CFrame.Angles(0, i, 0), i * 3.4 * s - 1, rgb(84 + i * 10, 62 + i * 8, 100 + i * 10), Enum.Material.Basalt)
		end
		post(3.6 * s, 0.4, base, 9.8 * s, rgb(255, 120, 30), Enum.Material.Neon)
		local foot = base.Position + Vector3.yAxis * 6 * s
		Props.shaft(foot, foot + Vector3.new(random:NextNumber(-4, 4), 46 * s, 0), 7 * s, 22 * s, rgb(255, 104, 30), 0.75)
	end,
	tank = function(base)
		post(9, 13, base, 0, rgb(150, 160, 180), Enum.Material.Metal)
		post(9.3, 1.6, base, 5, rgb(120, 255, 160), Enum.Material.Neon)
	end,
	island = function(base, random)
		local s = random:NextNumber(0.8, 1.3)
		post(30 * s, 3, base, -1.4, rgb(246, 218, 150), Enum.Material.Sand)
		post(20 * s, 2, base, 1, rgb(110, 196, 92), Enum.Material.Grass)
		for i = 0, 2 do
			prop(Vector3.new(1.4, 5.4 * s, 1.4), base * CFrame.new(i * 1.1, (2.6 + i * 4.6) * s, 0) * CFrame.Angles(0, 0, -0.2), rgb(160, 112, 70), Wood)
		end
		for i = 0, 5 do
			prop(Vector3.new(1.8, 0.4, 8 * s), base * CFrame.new(3.4, 14.4 * s, 0) * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.Angles(0.35, 0, 0) * CFrame.new(0, 0, -3.6 * s), rgb(66, 176, 84))
		end
	end,
	sailboat = function(base, random)
		local colors = { rgb(255, 90, 90), rgb(255, 200, 60), rgb(255, 255, 255) }
		prop(Vector3.new(5, 2.4, 13), base * CFrame.new(0, 1, 0), rgb(150, 96, 60), Wood)
		prop(Vector3.new(3.6, 2.4, 3.6), base * CFrame.new(0, 1, -6.4) * CFrame.Angles(0, math.pi / 4, 0), rgb(150, 96, 60), Wood)
		post(0.7, 20, base, 2, rgb(110, 70, 46), Wood)
		wedge(Vector3.new(0.4, 14, 8), base * CFrame.new(0, 13, 4.6) * CFrame.Angles(0, math.pi, 0), colors[random:NextInteger(1, 3)], Enum.Material.Fabric)
		wedge(Vector3.new(0.4, 10, 5), base * CFrame.new(0, 11, -3.2), colors[random:NextInteger(1, 3)], Enum.Material.Fabric)
	end,
	searock = function(base, random)
		for i = 1, 3 do
			local s = random:NextNumber(3, 8)
			prop(Vector3.new(s, s * 1.4, s), base * CFrame.new(i * 4 - 8, s * 0.3, random:NextNumber(-3, 3)) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 6), 0.3), rgb(112, 116, 134), Enum.Material.Slate)
		end
	end,
	lighthouse = function(base)
		post(24, 5, base, -1, rgb(120, 122, 136), Enum.Material.Slate)
		for i = 0, 4 do
			post(10 - i, 6, base, 4 + i * 6, if i % 2 == 0 then rgb(255, 255, 255) else rgb(230, 60, 56))
		end
		post(8, 0.8, base, 34, rgb(44, 36, 58))
		post(4.4, 4, base, 34.8, rgb(255, 236, 140), Enum.Material.Neon)
		post(7, 1.6, base, 38.8, rgb(230, 60, 56))
	end,
	buoy = function(base)
		post(4, 1.6, base, 0, rgb(255, 86, 60))
		post(2, 4, base, 1.6, rgb(255, 255, 255))
		prop(Vector3.one * 1.8, base * CFrame.new(0, 6.2, 0), rgb(255, 220, 90), Enum.Material.Neon, Enum.PartType.Ball)
	end,
	shark = function(base, random)
		local turn = base * CFrame.Angles(0, random:NextNumber(0, 6), 0)
		prop(Vector3.new(3, 2, 12), turn * CFrame.new(0, 0.2, 0), rgb(92, 108, 138))
		wedge(Vector3.new(0.7, 4.4, 4), turn * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi, 0), rgb(92, 108, 138), Smooth)
		wedge(Vector3.new(0.6, 3, 2.4), turn * CFrame.new(0, 2, 7) * CFrame.Angles(0, math.pi, 0), rgb(92, 108, 138), Smooth)
	end,
	wreck = function(base)
		local tilt = base * CFrame.Angles(0.3, 0.6, 0.35)
		prop(Vector3.new(9, 7, 26), tilt * CFrame.new(0, 0, 0), rgb(112, 74, 52), Enum.Material.WoodPlanks)
		prop(Vector3.new(6.4, 7, 6.4), tilt * CFrame.new(0, 0, -13) * CFrame.Angles(0, math.pi / 4, 0), rgb(96, 62, 44), Enum.Material.WoodPlanks)
		post(1.2, 22, tilt, 2, rgb(84, 54, 40), Wood)
		prop(Vector3.new(12, 0.8, 0.8), tilt * CFrame.new(0, 18, 0), rgb(84, 54, 40), Wood)
		prop(Vector3.new(9, 7, 0.3), tilt * CFrame.new(0, 13.6, 0.6), rgb(214, 206, 190), Enum.Material.Fabric)
	end,
	iceberg = function(base, random)
		local s = random:NextNumber(8, 14)
		prop(Vector3.new(s * 1.4, s, s), base * CFrame.new(0, s * 0.3, 0) * CFrame.Angles(0.2, 0.7, 0.2), rgb(214, 238, 255), Enum.Material.Ice)
		prop(Vector3.new(s * 0.7, s * 1.3, s * 0.7), base * CFrame.new(s * 0.2, s * 0.7, 0) * CFrame.Angles(-0.2, 0.3, 0.25), rgb(236, 248, 255), Enum.Material.Ice)
	end,
}
-- Big things stand further back.
local SETBACK: { [string]: number } = { house = 26, barn = 32, cabin = 24, mesa = 50, vent = 18, pool = 14, windmill = 26, tank = 20, island = 34, lighthouse = 36, wreck = 34, iceberg = 24, sailboat = 24, searock = 14, shark = 16 }

Props.build, Props.setback = BUILD, SETBACK

return Props
