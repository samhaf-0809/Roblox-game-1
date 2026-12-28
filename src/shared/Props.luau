--!strict
-- Everything scenery is made of. The server uses it beside the roads, and each
-- player's own screen uses it for the land around them.
local rgb = Color3.fromRGB
local Smooth, Wood = Enum.Material.SmoothPlastic, Enum.Material.Wood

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

-- Puts in something that was made elsewhere.
function Props.keep(thing: Instance)
	thing.Parent = folder
end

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

local prop, post, wedge = Props.prop, Props.post, Props.wedge

-- An egg shape, as long and as thin as you like.
local function egg(size: Vector3, cframe: CFrame, color: Color3): Part
	local p = prop(size, cframe, color, Smooth)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- A shark swimming towards -Z, low enough that the sea hides its underside.
local function swimmer(at: CFrame)
	local grey, white = rgb(98, 122, 164), rgb(244, 247, 252)
	egg(Vector3.new(5.4, 6, 15), at * CFrame.new(0, -1.5, 0), grey)
	egg(Vector3.new(5.5, 4.6, 13.4), at * CFrame.new(0, -2.9, -0.5), white)
	egg(Vector3.new(2.6, 3, 8), at * CFrame.new(0, -1.5, 6.6), grey) -- narrows towards the tail
	wedge(Vector3.new(0.8, 4.4, 4.2), at * CFrame.new(0, 2.7, 0.4), grey, Smooth)
	wedge(Vector3.new(0.7, 5.2, 3.4), at * CFrame.new(0, 0.6, 10.2), grey, Smooth)
	for _, side in { -1, 1 } do
		wedge(Vector3.new(0.6, 5, 3.4), at * CFrame.new(side * 3.6, -2.6, -0.6) * CFrame.Angles(0, 0, -side * 1.9), grey, Smooth)
		prop(Vector3.one * 1.1, at * CFrame.new(side * 1.75, -0.1, -4.6), white, Smooth, Enum.PartType.Ball)
		prop(Vector3.one * 0.75, at * CFrame.new(side * 2.05, -0.05, -4.85), rgb(20, 20, 30), Smooth, Enum.PartType.Ball)
	end
	egg(Vector3.new(4.3, 1.7, 4.4), at * CFrame.new(0, -2.2, -5.1), rgb(168, 34, 58)) -- its mouth
	for i = -2, 2 do
		local x = i * 0.72
		local tooth = wedge(Vector3.new(0.55, 0.8, 0.3), at * CFrame.new(x, -1.75, -7.1 + math.abs(i) ^ 1.6 * 0.33) * CFrame.Angles(math.pi, 0, 0), white, Smooth)
		tooth.CastShadow = false
	end
end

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
	volcano = function(base, random)
		local s = random:NextNumber(0.9, 1.4)
		for i = 0, 3 do
			post((32 - i * 7) * s, 7 * s, base, i * 6.5 * s - 1, if i % 2 == 0 then rgb(134, 88, 92) else rgb(156, 104, 104), Enum.Material.Slate)
		end
		post(8 * s, 0.8, base, 24.8 * s, rgb(255, 112, 30), Enum.Material.Neon)
		-- Smoke, lit from below, that turns the sky over it red and then purple.
		local mouth = prop(Vector3.new(7, 1, 7) * s, base * CFrame.new(0, 25.6 * s, 0), rgb(255, 112, 30))
		mouth.Transparency = 1
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 120, 60)), ColorSequenceKeypoint.new(0.2, rgb(170, 66, 70)), ColorSequenceKeypoint.new(0.55, rgb(96, 58, 104)), ColorSequenceKeypoint.new(1, rgb(58, 46, 62)) })
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.12, 0.35), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
		smoke.Size = NumberSequence.new(7 * s, 34 * s)
		smoke.Rate, smoke.Lifetime, smoke.Speed = 2.2, NumberRange.new(9, 12), NumberRange.new(9, 12)
		smoke.SpreadAngle, smoke.Acceleration = Vector2.new(9, 9), Vector3.new(1.4, 0, 0)
		smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-12, 12)
		smoke.LightInfluence = 0
		smoke.Parent = mouth
		-- Lava running down over the steps.
		for i = 0, 2 do
			local turn = base * CFrame.Angles(0, i * 2.1 + 0.5, 0)
			for step = 0, 3 do
				local out = (16 - step * 3.5) * s
				prop(Vector3.new(3.4 * s, 7 * s, 0.8), turn * CFrame.new(0, (step * 6.5 + 2.5) * s, -out), rgb(255, 112, 30), Enum.Material.Neon)
				if step > 0 then
					prop(Vector3.new(3.4 * s, 0.6, 4 * s), turn * CFrame.new(0, (step * 6.5) * s - 0.7, -out - 1.6 * s), rgb(255, 140, 40), Enum.Material.Neon)
				end
			end
		end
	end,
	lab = function(base, random)
		building(base, random, { rgb(236, 234, 244), rgb(214, 226, 240) }, rgb(150, 84, 200), Vector3.new(22, 13, 16))
	end,
	-- A tree the lava got to.
	burnt = function(base, random)
		local s = random:NextNumber(0.8, 1.4)
		local bark = rgb(96, 70, 76)
		post(1.6 * s, 10 * s, base, 0, bark, Wood)
		for i, side in { -1, 1 } do
			prop(Vector3.new(1 * s, 6 * s, 1 * s), base * CFrame.new(side * 1.8 * s, (6 + i * 1.6) * s, 0) * CFrame.Angles(0, 0, -side * 0.8), bark, Wood)
			prop(Vector3.one * 3.4 * s, base * CFrame.new(side * 4 * s, (8 + i * 1.6) * s, 0), rgb(255, 150, 60), Smooth, Enum.PartType.Ball)
		end
		prop(Vector3.one * 4.6 * s, base * CFrame.new(0, 11 * s, 0), rgb(240, 104, 56), Smooth, Enum.PartType.Ball)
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
		swimmer(base * CFrame.new(0, 3.4, 0) * CFrame.Angles(0, random:NextNumber(0, 6), 0))
	end,
	wreck = function(base)
		local tilt = base * CFrame.Angles(0.3, 0.6, 0.35)
		prop(Vector3.new(9, 7, 26), tilt * CFrame.new(0, 0, 0), rgb(112, 74, 52), Enum.Material.WoodPlanks)
		prop(Vector3.new(6.4, 7, 6.4), tilt * CFrame.new(0, 0, -13) * CFrame.Angles(0, math.pi / 4, 0), rgb(96, 62, 44), Enum.Material.WoodPlanks)
		post(1.2, 22, tilt, 2, rgb(84, 54, 40), Wood)
		prop(Vector3.new(12, 0.8, 0.8), tilt * CFrame.new(0, 18, 0), rgb(84, 54, 40), Wood)
		prop(Vector3.new(9, 7, 0.3), tilt * CFrame.new(0, 13.6, 0.6), rgb(214, 206, 190), Enum.Material.Fabric)
	end,
	-- A galleon lying across the view, with its flag up.
	pirateship = function(base, random)
		local ship = base * CFrame.Angles(0, math.pi / 2 + random:NextNumber(-0.25, 0.25), 0)
		local dark, trim = rgb(104, 66, 48), rgb(226, 176, 72)
		prop(Vector3.new(10, 8, 30), ship * CFrame.new(0, 3, 0), dark, Enum.Material.WoodPlanks)
		prop(Vector3.new(7.1, 8, 7.1), ship * CFrame.new(0, 3, -15) * CFrame.Angles(0, math.pi / 4, 0), dark, Enum.Material.WoodPlanks)
		prop(Vector3.new(11, 6, 9), ship * CFrame.new(0, 9, 11), rgb(126, 82, 58), Enum.Material.WoodPlanks)
		prop(Vector3.new(11.6, 1, 9.6), ship * CFrame.new(0, 12.2, 11), trim)
		prop(Vector3.new(10.6, 0.9, 30.4), ship * CFrame.new(0, 6.6, 0), trim)
		prop(Vector3.new(0.9, 0.9, 11), ship * CFrame.new(0, 9, -22) * CFrame.Angles(0.35, 0, 0), dark, Wood)
		for _, side in { -1, 1 } do
			for i = -1, 1 do
				prop(Vector3.new(3, 1.6, 1.6), ship * CFrame.new(side * 5.6, 4, i * 7), rgb(44, 44, 56), Enum.Material.Metal, Enum.PartType.Cylinder)
			end
			prop(Vector3.new(2, 2.4, 0.3), ship * CFrame.new(side * 2.6, 9, 15.6), rgb(255, 214, 120), Enum.Material.Neon)
		end
		for i, z in { -7, 5 } do
			local tall = 24 + i * 3
			post(1.1, tall, ship * CFrame.new(0, 0, z), 6, rgb(84, 54, 40), Wood)
			for row = 0, 1 do
				local wide, y = 15 - row * 4, 16 + row * 9
				prop(Vector3.new(wide + 1.4, 0.7, 0.7), ship * CFrame.new(0, y + 3.8, z - 0.9), rgb(84, 54, 40), Wood)
				prop(Vector3.new(wide, 7, 0.4), ship * CFrame.new(0, y, z - 1.1), rgb(54, 46, 62), Enum.Material.Fabric)
			end
		end
		-- The skull on the biggest sail.
		local face = ship * CFrame.new(0, 16.4, -8.5)
		prop(Vector3.new(0.3, 4.2, 4.2), face * CFrame.Angles(0, math.pi / 2, 0), Color3.new(1, 1, 1), Smooth, Enum.PartType.Cylinder)
		prop(Vector3.new(2.4, 1.6, 0.3), face * CFrame.new(0, -2.1, 0), Color3.new(1, 1, 1))
		for _, x in { -0.9, 0.9 } do
			prop(Vector3.new(0.4, 1.1, 1.1), face * CFrame.new(x, 0.1, -0.05) * CFrame.Angles(0, math.pi / 2, 0), rgb(30, 26, 36), Smooth, Enum.PartType.Cylinder)
		end
	end,
	-- A rock like a giant skull, with lights in its eyes.
	skullrock = function(base, random)
		local s = random:NextNumber(0.85, 1.25)
		local stone, dark = rgb(196, 182, 176), rgb(44, 34, 46)
		egg(Vector3.new(24, 22, 22) * s, base * CFrame.new(0, 13 * s, 0), stone)
		prop(Vector3.new(13, 8, 11) * s, base * CFrame.new(0, 3.4 * s, -4.5 * s), stone, Enum.Material.Slate)
		for _, side in { -1, 1 } do
			prop(Vector3.one * 7 * s, base * CFrame.new(side * 5 * s, 13 * s, -7.8 * s), dark, Smooth, Enum.PartType.Ball)
			prop(Vector3.one * 2.6 * s, base * CFrame.new(side * 5 * s, 13 * s, -10.6 * s), rgb(255, 150, 60), Enum.Material.Neon, Enum.PartType.Ball)
		end
		wedge(Vector3.new(2.6, 3.4, 2) * s, base * CFrame.new(0, 9 * s, -10.6 * s), dark, Smooth)
		for i = -2, 2 do
			prop(Vector3.new(1.9, 3, 1) * s, base * CFrame.new(i * 2.4 * s, 4.6 * s, -10.2 * s), Color3.new(1, 1, 1))
		end
		post(30 * s, 2.4, base, -0.8, rgb(120, 110, 116), Enum.Material.Slate)
	end,
	-- A bit of sand with somebody's treasure on it.
	loot = function(base, random)
		local gold = rgb(255, 204, 60)
		post(15, 2.4, base, -0.6, rgb(244, 212, 150), Enum.Material.Sand)
		local chest = base * CFrame.new(0, 1.8, 0) * CFrame.Angles(0, random:NextNumber(-0.6, 0.6), 0)
		prop(Vector3.new(6, 3, 4), chest * CFrame.new(0, 1.5, 0), rgb(134, 84, 48), Enum.Material.WoodPlanks)
		prop(Vector3.new(6, 3.4, 0.8), chest * CFrame.new(0, 4.4, 2.2) * CFrame.Angles(0.3, 0, 0), rgb(134, 84, 48), Enum.Material.WoodPlanks)
		egg(Vector3.new(5.4, 2.6, 3.4), chest * CFrame.new(0, 3, 0), gold).Material = Enum.Material.Neon
		for _, x in { -2.2, 2.2 } do
			prop(Vector3.new(0.7, 3.1, 4.2), chest * CFrame.new(x, 1.5, 0), rgb(232, 180, 60), Enum.Material.Metal)
		end
		post(0.6, 9, base * CFrame.new(-5, 0, 1), 1, rgb(110, 70, 46), Wood)
		prop(Vector3.new(4.4, 3, 0.2), base * CFrame.new(-2.6, 8.2, 1), rgb(44, 40, 54), Enum.Material.Fabric)
		prop(Vector3.new(0.3, 1.5, 1.5), base * CFrame.new(-2.6, 8.3, 0.95) * CFrame.Angles(0, math.pi / 2, 0), Color3.new(1, 1, 1), Smooth, Enum.PartType.Cylinder)
	end,
	-- In space.
	toadstool = function(base, random)
		local caps = { rgb(196, 104, 255), rgb(255, 108, 190), rgb(94, 214, 255) }
		local cap = caps[random:NextInteger(1, 3)]
		for i = 0, random:NextInteger(1, 2) do
			local s = if i == 0 then random:NextNumber(0.9, 1.6) else random:NextNumber(0.35, 0.6)
			local at = base * CFrame.Angles(0, i * 2.3, 0) * CFrame.new(i * 5, 0, 0)
			post(3 * s, 13 * s, at, 0, rgb(226, 240, 206))
			egg(Vector3.new(15, 8, 15) * s, at * CFrame.new(0, 14 * s, 0), cap)
			post(13 * s, 0.7 * s, at, 11.6 * s, cap:Lerp(Color3.new(1, 1, 1), 0.55), Enum.Material.Neon)
			for spot = 0, 4 do
				local turn = at * CFrame.new(0, 14 * s, 0) * CFrame.Angles(0, spot * 1.26, 0)
				prop(Vector3.one * 2.4 * s, turn * CFrame.new(5 * s, 2.3 * s, 0), rgb(255, 250, 220), Smooth, Enum.PartType.Ball)
			end
		end
	end,
	-- Somebody big and soft that lives there.
	blob = function(base, random)
		local s = random:NextNumber(0.7, 1.5)
		local color = if random:NextNumber() < 0.7 then rgb(120, 232, 80) else rgb(206, 130, 255)
		local body = egg(Vector3.new(12, 11, 12) * s, base * CFrame.new(0, 3.6 * s, 0), color)
		body.Reflectance = 0.06
		egg(Vector3.new(15, 2.4, 15) * s, base, color)
		for _, x in { -2.2, 2.2 } do
			prop(Vector3.one * 3 * s, base * CFrame.new(x * s, 5.4 * s, -4.4 * s), Color3.new(1, 1, 1), Smooth, Enum.PartType.Ball)
			prop(Vector3.one * 1.6 * s, base * CFrame.new(x * s, 5.4 * s, -5.6 * s), rgb(24, 30, 36), Smooth, Enum.PartType.Ball)
		end
		egg(Vector3.new(4, 1.3, 1) * s, base * CFrame.new(0, 2.8 * s, -5.7 * s), rgb(36, 84, 44))
	end,
	-- A vent with slime coming out of the top and down the sides.
	geyser = function(base, random)
		local s = random:NextNumber(0.8, 1.3)
		local slime = rgb(150, 255, 70)
		for i = 0, 3 do
			post((18 - i * 3.6) * s, 5 * s, base, (i * 4.4 - 1) * s, if i % 2 == 0 then rgb(72, 108, 88) else rgb(90, 132, 104), Enum.Material.Slate)
		end
		post(6 * s, 1 * s, base, 16.8 * s, slime, Enum.Material.Neon)
		for i = 0, 2 do
			prop(Vector3.one * (4 - i) * s, base * CFrame.new((i - 1) * 1.4 * s, (19 + i * 3.4) * s, 0), slime, Smooth, Enum.PartType.Ball)
			local turn = base * CFrame.Angles(0, i * 2.1 + 0.4, 0)
			for step = 0, 3 do
				prop(Vector3.new(2.6, 5, 0.7) * s, turn * CFrame.new(0, (step * 4.4 + 1.6) * s, -(9 - step * 1.8) * s), slime)
			end
		end
	end,
	moonrock = function(base, random)
		local s = random:NextNumber(3, 8)
		prop(Vector3.new(s * 1.3, s, s), base * CFrame.new(0, s * 0.3, 0) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 6), 0.3), rgb(158, 164, 184), Enum.Material.Slate)
	end,
	redrock = function(base, random)
		local s = random:NextNumber(3, 8)
		prop(Vector3.new(s * 1.3, s, s), base * CFrame.new(0, s * 0.3, 0) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 6), 0.3), rgb(176, 78, 54), Enum.Material.Slate)
	end,
	crater = function(base, random)
		local s = random:NextNumber(0.8, 1.5)
		post(18 * s, 1.4, base, -0.4, rgb(206, 210, 224), Enum.Material.Sand)
		post(14 * s, 1.5, base, -0.4, rgb(112, 118, 142), Enum.Material.Sand)
		post(9 * s, 1.6, base, -0.4, rgb(88, 94, 118), Enum.Material.Sand)
	end,
	dome = function(base, random)
		local glows = { rgb(120, 230, 255), rgb(255, 214, 110), rgb(150, 255, 170) }
		post(26, 3, base, 0, rgb(236, 238, 246))
		post(26.6, 0.8, base, 2.4, glows[random:NextInteger(1, 3)], Enum.Material.Neon)
		local shell = prop(Vector3.one * 24, base * CFrame.new(0, 3, 0), rgb(170, 226, 255), Enum.Material.Glass, Enum.PartType.Ball)
		shell.Transparency = 0.55
		post(1.4, 5, base, 3, rgb(126, 84, 52), Wood)
		prop(Vector3.one * 7, base * CFrame.new(0, 9.4, 0), rgb(84, 184, 84), Smooth, Enum.PartType.Ball)
		prop(Vector3.new(7, 7, 6), base * CFrame.new(0, 3.5, -12.5), rgb(236, 238, 246))
		prop(Vector3.new(4.4, 5.4, 0.4), base * CFrame.new(0, 2.8, -15.5), rgb(255, 138, 51))
	end,
	rocket = function(base)
		post(7, 16, base, 5, rgb(245, 246, 250))
		post(7.2, 2, base, 15, rgb(236, 60, 66))
		for i, across in { 5.8, 4.2, 2.4 } do
			post(across, 2, base, 19 + i * 2, rgb(236, 60, 66))
		end
		post(4.6, 2.4, base, 2.8, rgb(90, 96, 116), Enum.Material.Metal)
		prop(Vector3.new(0.6, 3, 3), base * CFrame.new(0, 13, -3.4) * CFrame.Angles(0, math.pi / 2, 0), rgb(120, 220, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		for i = 0, 2 do
			prop(Vector3.new(0.8, 7, 4), base * CFrame.Angles(0, i * math.pi * 2 / 3, 0) * CFrame.new(0, 3.5, 4.6), rgb(236, 60, 66))
		end
		post(12, 0.8, base, 0, rgb(90, 96, 116), Enum.Material.Metal)
	end,
	dish = function(base)
		post(2.4, 10, base, 0, rgb(150, 160, 184), Enum.Material.Metal)
		local tilt = base * CFrame.new(0, 12, 0) * CFrame.Angles(0.7, 0, 0)
		post(14, 1.2, tilt, 0, rgb(240, 242, 250))
		post(11, 1.3, tilt, 0.1, rgb(196, 204, 224))
		post(0.7, 6, tilt, 1, rgb(150, 160, 184), Enum.Material.Metal)
		prop(Vector3.one * 1.8, tilt * CFrame.new(0, 7.4, 0), rgb(255, 90, 80), Enum.Material.Neon, Enum.PartType.Ball)
	end,
	spire = function(base, random)
		local s = random:NextNumber(0.8, 1.6)
		for i = 0, 4 do
			post((15 - i * 2.8) * s, 7 * s, base * CFrame.new(i % 2 * 1.4 * s, 0, 0), i * 6.4 * s - 1, if i % 2 == 0 then rgb(192, 82, 54) else rgb(224, 112, 72), Enum.Material.Sandstone)
		end
	end,
	alienplant = function(base, random)
		local s = random:NextNumber(0.8, 1.5)
		post(1.2 * s, 9 * s, base, 0, rgb(120, 70, 170))
		prop(Vector3.new(7 * s, 3 * s, 7 * s), base * CFrame.new(0, 9.4 * s, 0), rgb(110, 236, 140), Smooth)
		for i = 0, 2 do
			local turn = base * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(3 * s, 0, 0)
			post(0.7 * s, (3 + i) * s, turn, 0, rgb(120, 70, 170))
			prop(Vector3.one * 2.2 * s, turn * CFrame.new(0, (3.6 + i) * s, 0), rgb(255, 120, 220), Enum.Material.Neon, Enum.PartType.Ball)
		end
	end,
	crystals = function(base, random)
		local colors = { rgb(90, 220, 255), rgb(220, 110, 255), rgb(255, 120, 200) }
		local color, s = colors[random:NextInteger(1, 3)], random:NextNumber(0.8, 1.7)
		for i = 0, 4 do
			local tall = (if i == 0 then 16 else random:NextNumber(6, 11)) * s
			local lean = base * CFrame.Angles(0, i * 1.6, 0) * CFrame.Angles(if i == 0 then 0.08 else 0.5, 0, 0)
			prop(Vector3.new(3 * s, tall, 3 * s), lean * CFrame.new(0, tall / 2 - 1, 0) * CFrame.Angles(0, math.pi / 4, 0), color:Lerp(Color3.new(1, 1, 1), i * 0.1), if i % 2 == 0 then Enum.Material.Neon else Enum.Material.Glass)
		end
	end,
	-- These two float.
	asteroid = function(base, random)
		local s = random:NextNumber(5, 12)
		local at = base * CFrame.new(0, random:NextNumber(10, 34), 0) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		prop(Vector3.new(s * 1.3, s, s * 1.1), at, rgb(124, 104, 176), Enum.Material.Slate)
		prop(Vector3.new(s, s * 1.2, s * 0.9), at * CFrame.Angles(0.8, 0.5, 0.4), rgb(102, 84, 154), Enum.Material.Slate)
	end,
	ringed = function(base, random)
		local s = random:NextNumber(12, 18)
		local at = base * CFrame.new(0, s + 8, 0) * CFrame.Angles(0.35, 0, 0.25)
		prop(Vector3.one * s, at, rgb(255, 170, 90), Smooth, Enum.PartType.Ball)
		post(s * 1.9, 0.5, at, -0.25, rgb(255, 226, 170), Enum.Material.Neon)
	end,
	iceberg = function(base, random)
		local s = random:NextNumber(8, 14)
		prop(Vector3.new(s * 1.4, s, s), base * CFrame.new(0, s * 0.3, 0) * CFrame.Angles(0.2, 0.7, 0.2), rgb(214, 238, 255), Enum.Material.Ice)
		prop(Vector3.new(s * 0.7, s * 1.3, s * 0.7), base * CFrame.new(s * 0.2, s * 0.7, 0) * CFrame.Angles(-0.2, 0.3, 0.25), rgb(236, 248, 255), Enum.Material.Ice)
	end,
}
-- Big things stand further back.
local SETBACK: { [string]: number } = { house = 26, barn = 32, cabin = 24, mesa = 50, volcano = 46, lab = 26, windmill = 26, tank = 20, island = 34, lighthouse = 36, wreck = 34, pirateship = 38, skullrock = 34, loot = 18, toadstool = 20, blob = 18, geyser = 24, iceberg = 24, sailboat = 24, crater = 20, dome = 30, rocket = 22, dish = 22, spire = 24, crystals = 16, asteroid = 20, ringed = 36, alienplant = 14, searock = 14, shark = 16 }

Props.build, Props.setback = BUILD, SETBACK

-- Things that cross the road, each built round its own middle. The player's Rollers.luau moves them.
export type Roller = "hay" | "snowball" | "boulder" | "lavaball" | "beachball" | "shark" | "mine" | "asteroid" | "redrock" | "ufo" | "barrel" | "slimeball"
Props.ROLLER = 4.4 -- how far they reach from their middle

local function lump(color: Color3, spot: Color3, spots: number, material: Enum.Material?, glow: boolean?)
	local across = Props.ROLLER * 2
	prop(Vector3.one * across, CFrame.identity, color, material, Enum.PartType.Ball)
	for i = 1, spots do
		-- Spread evenly over the ball.
		local y = 1 - 2 * (i - 0.5) / spots
		local out = math.sqrt(1 - y * y)
		local way = Vector3.new(math.cos(i * 2.4) * out, y, math.sin(i * 2.4) * out)
		prop(Vector3.one * (2 + i % 3 * 0.7), CFrame.new(way * (Props.ROLLER - 0.7)), spot, if glow then Enum.Material.Neon else material, Enum.PartType.Ball)
	end
end

local ROLLERS: { [Roller]: { rolls: boolean, build: () -> () } } = {
	hay = { rolls = true, build = function()
		local across = Props.ROLLER * 2
		local turn = CFrame.Angles(0, math.pi / 2, 0)
		prop(Vector3.new(9, across, across), turn, rgb(240, 204, 96), Enum.Material.Grass, Enum.PartType.Cylinder)
		for _, z in { -2.6, 2.6 } do
			prop(Vector3.new(0.6, across + 0.2, across + 0.2), turn * CFrame.new(z, 0, 0), rgb(206, 150, 60), Smooth, Enum.PartType.Cylinder)
		end
		prop(Vector3.new(9.2, 3, 1), turn, rgb(206, 150, 60)) -- shows that it turns
	end },
	snowball = { rolls = true, build = function()
		lump(rgb(246, 250, 255), rgb(206, 224, 246), 9, Enum.Material.Snow)
	end },
	boulder = { rolls = true, build = function()
		lump(rgb(190, 104, 62), rgb(150, 78, 48), 10, Enum.Material.Sandstone)
	end },
	lavaball = { rolls = true, build = function()
		lump(rgb(92, 66, 76), rgb(255, 126, 40), 12, Enum.Material.Slate, true)
	end },
	beachball = { rolls = true, build = function()
		lump(rgb(255, 255, 255), rgb(255, 86, 90), 8)
	end },
	barrel = { rolls = true, build = function()
		local across = Props.ROLLER * 2
		local turn = CFrame.Angles(0, math.pi / 2, 0)
		prop(Vector3.new(10, across - 0.8, across - 0.8), turn, rgb(164, 104, 58), Enum.Material.WoodPlanks, Enum.PartType.Cylinder)
		prop(Vector3.new(5, across, across), turn, rgb(182, 118, 66), Enum.Material.WoodPlanks, Enum.PartType.Cylinder)
		for _, x in { -3.6, 3.6 } do
			prop(Vector3.new(0.9, across - 0.2, across - 0.2), turn * CFrame.new(x, 0, 0), rgb(84, 88, 104), Enum.Material.Metal, Enum.PartType.Cylinder)
		end
		prop(Vector3.new(10.3, 5, 1.4), turn, rgb(255, 90, 70)) -- a cross on each end, which shows that it turns
		prop(Vector3.new(10.3, 1.4, 5), turn, rgb(255, 90, 70))
	end },
	mine = { rolls = true, build = function()
		local across = Props.ROLLER * 2
		prop(Vector3.one * (across - 1.4), CFrame.identity, rgb(52, 58, 76), Enum.Material.Metal, Enum.PartType.Ball)
		for _, turn in { CFrame.identity, CFrame.Angles(0, 0, math.pi / 2), CFrame.Angles(0, math.pi / 2, 0), CFrame.Angles(0, 0, math.pi / 4), CFrame.Angles(0, 0, -math.pi / 4) } do
			prop(Vector3.new(across, 1.1, 1.1), turn, rgb(255, 80, 70), Enum.Material.Neon, Enum.PartType.Cylinder)
		end
	end },
	asteroid = { rolls = true, build = function()
		lump(rgb(140, 146, 168), rgb(98, 104, 128), 11, Enum.Material.Slate)
	end },
	redrock = { rolls = true, build = function()
		lump(rgb(196, 86, 56), rgb(142, 56, 42), 11, Enum.Material.Slate)
	end },
	-- These face the way they go, which is -Z here.
	slimeball = { rolls = false, build = function()
		local slime = rgb(130, 244, 76)
		egg(Vector3.new(9.4, 8.4, 9.4), CFrame.new(0, -0.3, 0), slime).Reflectance = 0.06
		egg(Vector3.new(11.6, 2, 11.6), CFrame.new(0, -3.9, 0.6), slime)
		for _, x in { -1.8, 1.8 } do
			prop(Vector3.one * 2.6, CFrame.new(x, 1.2, -3.4), Color3.new(1, 1, 1), Smooth, Enum.PartType.Ball)
			prop(Vector3.one * 1.4, CFrame.new(x, 1.2, -4.4), rgb(24, 30, 36), Smooth, Enum.PartType.Ball)
		end
		egg(Vector3.new(3.8, 1.8, 1), CFrame.new(0, -1.2, -4.4), rgb(40, 96, 46))
		egg(Vector3.new(2.6, 2.2, 2.6), CFrame.new(1, 4, 0.6), rgb(186, 255, 130))
	end },
	shark = { rolls = false, build = function()
		swimmer(CFrame.identity)
	end },
	ufo = { rolls = false, build = function()
		local flat = CFrame.Angles(0, 0, math.pi / 2)
		prop(Vector3.new(1.6, 11, 11), flat, rgb(196, 204, 224), Enum.Material.Metal, Enum.PartType.Cylinder)
		prop(Vector3.new(0.7, 11.6, 11.6), flat, rgb(120, 255, 170), Enum.Material.Neon, Enum.PartType.Cylinder)
		prop(Vector3.new(1.4, 7, 7), CFrame.new(0, -1.3, 0) * flat, rgb(130, 138, 164), Enum.Material.Metal, Enum.PartType.Cylinder)
		prop(Vector3.one * 5.6, CFrame.new(0, 1.2, 0), rgb(130, 230, 255), Enum.Material.Glass, Enum.PartType.Ball).Transparency = 0.45
		prop(Vector3.one * 2.4, CFrame.new(0, 1.6, 0), rgb(110, 236, 110), Smooth, Enum.PartType.Ball)
		for _, x in { -0.5, 0.5 } do
			prop(Vector3.one * 0.7, CFrame.new(x, 1.9, -1), rgb(20, 20, 30), Smooth, Enum.PartType.Ball)
		end
	end },
}

-- One of them as a model that can be moved as a whole, around where `into` points.
function Props.roller(kind: Roller, at: CFrame): (Model, boolean)
	local outside, home = origin, folder
	local model = Instance.new("Model")
	model.Name = "Roller"
	Props.into(outside * at, model)
	ROLLERS[kind].build()
	model.WorldPivot = outside * at
	Props.into(outside, home :: Instance)
	return model, ROLLERS[kind].rolls
end

return Props
