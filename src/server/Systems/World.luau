--!strict
-- Builds a level: the depot, the road, the finish and the scenery.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))

type Theme = {
	ground: Color3,
	groundMaterial: Enum.Material,
	road: Color3,
	roadMaterial: Enum.Material,
	edge: Color3,
	hazard: Color3,
	props: { string },
	time: number,
	ambient: Color3,
	haze: Color3,
	density: number,
	pit: Color3,
	pitMaterial: Enum.Material,
	sea: Color3?, -- water lies over everything but the depot
}

local rgb = Color3.fromRGB
local Smooth, Wood = Enum.Material.SmoothPlastic, Enum.Material.Wood

local THEMES: { [string]: Theme } = {
	suburb = {
		ground = rgb(116, 196, 92), groundMaterial = Enum.Material.Grass, road = rgb(92, 96, 110), roadMaterial = Enum.Material.Asphalt,
		edge = rgb(240, 240, 244), hazard = rgb(255, 196, 50), props = { "house", "tree", "tree", "bush", "lamp" },
		time = 14, ambient = rgb(150, 160, 180), haze = rgb(200, 226, 255), density = 0.28, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	farm = {
		ground = rgb(168, 200, 84), groundMaterial = Enum.Material.Grass, road = rgb(168, 124, 82), roadMaterial = Enum.Material.Ground,
		edge = rgb(150, 100, 60), hazard = rgb(120, 82, 50), props = { "barn", "tree", "hay", "hay", "bush", "windmill" },
		time = 16.6, ambient = rgb(176, 154, 130), haze = rgb(255, 224, 170), density = 0.32, pit = rgb(60, 140, 220), pitMaterial = Enum.Material.Glass,
	},
	snow = {
		ground = rgb(240, 246, 255), groundMaterial = Enum.Material.Snow, road = rgb(122, 134, 156), roadMaterial = Enum.Material.Slate,
		edge = rgb(200, 222, 244), hazard = rgb(255, 120, 90), props = { "pine", "pine", "pine", "snowman", "rock", "cabin" },
		time = 9, ambient = rgb(160, 176, 206), haze = rgb(220, 236, 255), density = 0.38, pit = rgb(120, 200, 240), pitMaterial = Enum.Material.Ice,
	},
	canyon = {
		ground = rgb(222, 146, 88), groundMaterial = Enum.Material.Sand, road = rgb(168, 104, 72), roadMaterial = Enum.Material.Sandstone,
		edge = rgb(130, 74, 50), hazard = rgb(255, 214, 90), props = { "mesa", "cactus", "cactus", "rock", "rock" },
		time = 17.3, ambient = rgb(184, 140, 120), haze = rgb(255, 196, 140), density = 0.34, pit = rgb(120, 60, 40), pitMaterial = Enum.Material.Rock,
	},
	lava = {
		ground = rgb(104, 84, 118), groundMaterial = Enum.Material.Basalt, road = rgb(150, 140, 176), roadMaterial = Enum.Material.DiamondPlate,
		edge = rgb(255, 120, 40), hazard = rgb(190, 90, 255), props = { "spike", "spike", "crystal", "volcano", "tank" },
		time = 18, ambient = rgb(206, 160, 196), haze = rgb(236, 120, 110), density = 0.34, pit = rgb(255, 96, 20), pitMaterial = Enum.Material.Neon,
	},
	harbour = {
		ground = rgb(36, 150, 200), groundMaterial = Smooth, road = rgb(60, 184, 222), roadMaterial = Smooth, sea = rgb(120, 224, 246),
		edge = rgb(255, 92, 70), hazard = rgb(206, 148, 90), props = { "island", "sailboat", "searock", "lighthouse", "buoy", "buoy" },
		time = 14.5, ambient = rgb(160, 176, 190), haze = rgb(206, 240, 255), density = 0.26, pit = rgb(20, 90, 150), pitMaterial = Smooth,
	},
	shark = {
		ground = rgb(22, 92, 168), groundMaterial = Smooth, road = rgb(34, 118, 196), roadMaterial = Smooth, sea = rgb(80, 176, 236),
		edge = rgb(255, 204, 50), hazard = rgb(120, 130, 150), props = { "shark", "shark", "searock", "wreck", "island", "buoy" },
		time = 17, ambient = rgb(160, 150, 170), haze = rgb(255, 206, 170), density = 0.32, pit = rgb(20, 60, 120), pitMaterial = Smooth,
	},
	storm = {
		ground = rgb(36, 54, 98), groundMaterial = Smooth, road = rgb(48, 74, 126), roadMaterial = Smooth, sea = rgb(92, 126, 184),
		edge = rgb(190, 90, 255), hazard = rgb(150, 110, 80), props = { "searock", "searock", "wreck", "iceberg", "shark", "lighthouse" },
		time = 6.4, ambient = rgb(120, 124, 160), haze = rgb(120, 130, 170), density = 0.46, pit = rgb(20, 30, 60), pitMaterial = Smooth,
	},
}

local World = {}

local folder: Folder? = nil

local function part(name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Smooth
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end

-- Scenery nobody can reach, so it costs no physics.
local function prop(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = part("Prop", size, cframe, color, material, shape)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

local function post(diameter: number, height: number, base: CFrame, y: number, color: Color3, material: Enum.Material?): Part
	return prop(Vector3.new(height, diameter, diameter), base * CFrame.new(0, y + height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end

local function wedge(size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = "Prop"
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.CanQuery = false
	w.Size = size
	w.CFrame = cframe
	w.Color = color
	w.Material = material
	w.Parent = folder
	return w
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
	spike = function(base, random)
		local s = random:NextNumber(4, 9)
		prop(Vector3.new(s, s * 3, s), base * CFrame.new(0, s, 0) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 6), random:NextNumber(-0.3, 0.3)), rgb(92, 74, 106), Enum.Material.Basalt)
	end,
	crystal = function(base, random)
		for i = 1, 3 do
			local h = random:NextNumber(5, 11)
			prop(Vector3.new(2, h, 2), base * CFrame.new(i * 2 - 4, h / 2 - 1, 0) * CFrame.Angles(0.2 * (i - 2), i, 0.3 * (i - 2)), rgb(200, 110, 255), Enum.Material.Neon)
		end
	end,
	volcano = function(base)
		for i = 0, 5 do
			post(60 - i * 8, 9, base, i * 8 - 1, rgb(112, 86, 108), Enum.Material.Basalt)
		end
		post(18, 2, base, 47, rgb(255, 110, 30), Enum.Material.Neon)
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
local SETBACK: { [string]: number } = { house = 26, barn = 32, cabin = 24, mesa = 60, volcano = 95, windmill = 26, tank = 20, island = 34, lighthouse = 36, wreck = 34, iceberg = 24, sailboat = 24, searock = 14, shark = 16 }

local function textBoard(board: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- faces a player looking towards -Z
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.8)
	label.Position = UDim2.fromScale(0.03, 0.1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
end

local function arch(text: string, z: number, color: Color3)
	local half = Config.ROAD_WIDTH / 2 + 2.5
	for _, x in { -half, half } do
		part("Post", Vector3.new(2, 18, 2), CFrame.new(x, 9, z), color)
		part("Post", Vector3.new(3, 1.4, 3), CFrame.new(x, 0.7, z), rgb(44, 32, 66))
		prop(Vector3.one * 3, CFrame.new(x, 19.6, z), rgb(255, 214, 80), Enum.Material.Neon, Enum.PartType.Ball)
	end
	part("Board", Vector3.new(half * 2, 6.6, 1.2), CFrame.new(0, 17, z), rgb(44, 32, 66))
	textBoard(part("Board", Vector3.new(half * 2 - 1, 5.6, 1.4), CFrame.new(0, 17, z), color), text)
end

-- The sea is one see-through sheet, cut away around the depot's dry dock.
local SEA_LEVEL = 0.6
local function sea(color: Color3, near: number, far: number)
	local function sheet(x1: number, x2: number, z1: number, z2: number)
		local s = prop(Vector3.new(x2 - x1, 0.2, z1 - z2), CFrame.new((x1 + x2) / 2, SEA_LEVEL - 0.1, (z1 + z2) / 2), color, Enum.Material.Glass)
		s.Transparency = 0.45
		s.Reflectance = 0.08
		s.CastShadow = false
	end
	sheet(-350, 21, near, far)
	sheet(21, 350, near, 24)
	sheet(21, 350, -24, far)
end

-- A long smooth swell with foam along the top.
local function swell(z: number, height: number, width: number, theme: Theme)
	local radius = 24 -- a gentle slope, or long boats dig their nose in
	local body = part("Wave", Vector3.new(width, radius * 2, radius * 2), CFrame.new(0, height - radius, z), theme.road:Lerp(theme.sea :: Color3, 0.35), Smooth, Enum.PartType.Cylinder)
	body.CustomPhysicalProperties = PhysicalProperties.new(1, 0.9, 0)
	for i = -1, 1 do
		local foam = prop(Vector3.new(width / 3 - 1.5, 0.14, if i == 0 then 2.4 else 1.6), CFrame.new(i * width / 3, height + 0.03, z + i * 0.5), Color3.new(1, 1, 1))
		foam.Transparency = 0.15
	end
end

local function light(theme: Theme)
	Lighting.ClockTime = theme.time
	Lighting.Brightness = 2.4
	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.ambient
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	local function effect(class: string): any
		local old = Lighting:FindFirstChildOfClass(class)
		if old then
			return old
		end
		local new = Instance.new(class :: any)
		new.Parent = Lighting
		return new
	end
	local air = effect("Atmosphere")
	air.Density, air.Color, air.Decay, air.Haze, air.Glare, air.Offset = theme.density, theme.haze, theme.haze, 1.4, 0.2, 0.1
	local bloom = effect("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.5, 24, 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation, grade.Contrast = 0.16, 0.06
	effect("SunRaysEffect").Intensity = 0.06
end

function World.build(index: number)
	local level = Levels.list[index]
	local theme = THEMES[level.theme]
	local finish = -level.length
	if folder then
		folder:Destroy()
	end
	for _, name in { "Baseplate", "SpawnLocation" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local built = Instance.new("Folder")
	built.Name = "World"
	folder = built

	light(theme)
	local width = Config.ROAD_WIDTH
	local near, far = 110, finish - 130

	-- Ground and road are laid in stretches, leaving a pit under each bridge.
	local function stretch(from: number, to: number)
		local long, middle = from - to, (from + to) / 2
		part("Ground", Vector3.new(700, 6, long), CFrame.new(0, -3.2, middle), theme.ground, theme.groundMaterial)
		part("Road", Vector3.new(width, 1, long), CFrame.new(0, -0.5, middle), theme.road, theme.roadMaterial)
	end
	local cursor = near
	local pits: { { from: number, to: number } } = {}
	for _, o in level.obstacles do
		if o.kind == "bridge" then
			local to = o.z - (o.length or 60)
			stretch(cursor, o.z)
			cursor = to
			table.insert(pits, { from = o.z, to = to })
			local long, middle, wide = o.z - to, (o.z + to) / 2, o.width or 20
			part("Road", Vector3.new(wide, 1, long), CFrame.new(0, -0.5, middle), rgb(170, 118, 74), Wood)
			for z = o.z - 4, to, -8 do
				prop(Vector3.new(wide + 1, 0.12, 1), CFrame.new(0, 0.02, z), rgb(126, 84, 52), Wood)
			end
			local pit = prop(Vector3.new(700, 2, long), CFrame.new(0, -26, middle), theme.pit, theme.pitMaterial)
			pit.Transparency = 0
			for _, z in { o.z, to } do
				prop(Vector3.new(700, 24, 1), CFrame.new(0, -14, z), theme.ground, Enum.Material.Rock)
			end
		end
	end
	stretch(cursor, far)
	if theme.sea then
		sea(theme.sea, near, far)
	end

	for z = Config.START_Z, finish, -24 do
		local overPit = false
		for _, pit in pits do
			overPit = overPit or (z < pit.from + 6 and z > pit.to - 6)
		end
		if not overPit then
			if theme.sea then
				-- Little ripples instead of a painted line.
				for i = -1, 1 do
					prop(Vector3.new(4, 0.06, 0.5), CFrame.new(i * 11 + z % 7 - 3, SEA_LEVEL + 0.02, z + i * 5), Color3.new(1, 1, 1)).Transparency = 0.45
				end
			else
				prop(Vector3.new(0.9, 0.05, 10), CFrame.new(0, 0.02, z), Color3.new(1, 1, 1))
			end
		end
	end

	-- Kerbs, then invisible slippery walls: the van scrapes along them and
	-- can't jump over. Bridges have neither.
	local function edge(from: number, to: number)
		if from <= to then
			return
		end
		for _, x in { -width / 2, width / 2 } do
			if theme.sea then
				-- A rope of floats.
				prop(Vector3.new(0.4, 0.4, from - to), CFrame.new(x, 0.9, (from + to) / 2), Color3.new(1, 1, 1), Enum.Material.Fabric)
				for z = from - 4, to, -10 do
					prop(Vector3.new(3.4, 1.8, 1.8), CFrame.new(x, 0.9, z) * CFrame.Angles(0, math.pi / 2, 0), if (from - z) // 10 % 2 == 0 then theme.edge else Color3.new(1, 1, 1), Smooth, Enum.PartType.Cylinder)
				end
			else
				part("Kerb", Vector3.new(1.5, 3, from - to), CFrame.new(x, 0.6, (from + to) / 2), theme.edge, Enum.Material.Concrete)
			end
			local wall = part("RoadEdge", Vector3.new(1.6, 60, from - to), CFrame.new(x, 30, (from + to) / 2), theme.edge)
			wall.Transparency = 1
			wall.CanQuery = false
			wall.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1)
		end
	end
	cursor = Config.START_Z
	for _, pit in pits do
		edge(cursor, pit.from)
		cursor = pit.to
	end
	edge(cursor, far)
	part("EndWall", Vector3.new(width, 12, 2), CFrame.new(0, 6, far + 4), theme.edge)

	for _, o in level.obstacles do
		local height = o.height or 1
		if o.kind == "ramp" then
			local w = wedge(Vector3.new(width - 1.6, height, 22), CFrame.new(0, height / 2, o.z) * CFrame.Angles(0, math.pi, 0), theme.hazard, Enum.Material.Metal)
			w.Name = "Ramp"
			w.CanCollide = true
			w.CanTouch = true
		elseif o.kind == "ice" then
			local long = o.length or 50
			local sheet = part("Ice", Vector3.new(width - 1.6, 0.2, long), CFrame.new(0, 0, o.z - long / 2), rgb(170, 226, 255), Enum.Material.Ice)
			sheet.Reflectance = 0.15
			sheet.CustomPhysicalProperties = PhysicalProperties.new(1, 0.04, 0, 100, 1)
		elseif o.kind == "wave" then
			swell(o.z, height, width - 1.6, theme)
		elseif o.kind ~= "bridge" then
			-- A wide cylinder sunk into the road so only `height` studs show.
			local radius = 4
			local across = if o.kind == "bump" then width - 1.6 else width / 2 - 0.8
			local x = if o.kind == "leftBump" then -width / 4 elseif o.kind == "rightBump" then width / 4 else 0
			part("Bump", Vector3.new(across, radius * 2, radius * 2), CFrame.new(x, height - radius, o.z), theme.hazard, if theme.sea then Wood else Smooth, Enum.PartType.Cylinder)
		end
	end

	-- Scenery, the same every time a level loads.
	local random = Random.new(index * 97)
	for _, side in { -1, 1 } do
		local z = if side == 1 then -50 else 40
		while z > far do
			local kind = theme.props[random:NextInteger(1, #theme.props)]
			local back = (SETBACK[kind] or 8) + random:NextNumber(0, 14)
			local x = side * (width / 2 + back)
			local clear = true
			for _, pit in pits do
				clear = clear and not (z < pit.from + 16 and z > pit.to - 16)
			end
			if clear then
				-- Buildings face the road.
				BUILD[kind](CFrame.new(x, 0, z) * CFrame.Angles(0, side * math.pi / 2, 0), random)
			end
			z -= if (SETBACK[kind] or 0) > 20 then 34 else random:NextNumber(12, 22)
		end
	end

	-- The depot, with a warehouse behind it.
	part("Depot", Vector3.new(34, 1, 48), CFrame.new(38, -0.45, 0), rgb(206, 198, 186), Enum.Material.Concrete)
	for _, rim in {
		{ x = 21.5, z = 0, sx = 1, sz = 48 }, { x = 54.5, z = 0, sx = 1, sz = 48 },
		{ x = 38, z = -23.5, sx = 32, sz = 1 }, { x = 38, z = 23.5, sx = 32, sz = 1 },
	} do
		part("Rim", Vector3.new(rim.sx, 0.9, rim.sz), CFrame.new(rim.x, 0.45, rim.z), rgb(255, 196, 50))
	end
	local house = CFrame.new(68, 0, 0)
	prop(Vector3.new(24, 20, 56), house * CFrame.new(0, 10, 0), rgb(66, 128, 220))
	prop(Vector3.new(26, 2, 58), house * CFrame.new(0, 21, 0), rgb(44, 32, 66))
	for _, z in { -17, 0, 17 } do
		prop(Vector3.new(0.6, 13, 13), house * CFrame.new(-12.1, 6.5, z), rgb(230, 234, 244))
		prop(Vector3.new(4, 0.8, 14), house * CFrame.new(-13.6, 14, z), rgb(255, 138, 51))
	end
	local bay = part("Bay", Vector3.new(16, 0.1, 30), CFrame.new(0, 0.01, 0), rgb(255, 196, 50))
	bay.CanCollide = false
	bay.CanQuery = false
	local inner = part("Bay", Vector3.new(15, 0.12, 29), CFrame.new(0, 0.01, 0), theme.road, theme.roadMaterial)
	inner.CanCollide = false
	inner.CanQuery = false

	arch(string.upper(level.name), Config.START_Z, level.color)
	arch("DELIVERY", finish, rgb(60, 186, 100))
	for i = 0, 7 do
		for row = 0, 1 do
			prop(Vector3.new(5, 0.08, 3), CFrame.new(-17.5 + i * 5, 0.03, finish + row * 3), if (i + row) % 2 == 0 then Color3.new(1, 1, 1) else rgb(30, 30, 38))
		end
	end

	local pad = Instance.new("SpawnLocation")
	pad.Name = "DepotSpawn"
	pad.Anchored = true
	pad.Neutral = true
	pad.Size = Vector3.new(9, 0.4, 9)
	pad.CFrame = CFrame.new(16, 0.2, 28)
	pad.Color = rgb(255, 138, 51)
	pad.Material = Smooth
	pad.TopSurface = Enum.SurfaceType.Smooth
	for _, decal in pad:GetChildren() do
		decal:Destroy()
	end
	pad.Parent = built

	built.Parent = workspace
end

return World
