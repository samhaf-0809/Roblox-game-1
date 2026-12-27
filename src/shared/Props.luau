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
		post(8 * s, 0.8, base, 24.8 * s, rgb(255, 120, 36))
		-- Lava running down over the steps.
		for i = 0, 2 do
			local turn = base * CFrame.Angles(0, i * 2.1 + 0.5, 0)
			for step = 0, 3 do
				local out = (16 - step * 3.5) * s
				prop(Vector3.new(3.4 * s, 7 * s, 0.8), turn * CFrame.new(0, (step * 6.5 + 2.5) * s, -out), rgb(255, 120, 36))
				if step > 0 then
					prop(Vector3.new(3.4 * s, 0.6, 4 * s), turn * CFrame.new(0, (step * 6.5) * s - 0.7, -out - 1.6 * s), rgb(255, 156, 50))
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
local SETBACK: { [string]: number } = { house = 26, barn = 32, cabin = 24, mesa = 50, volcano = 46, lab = 26, windmill = 26, tank = 20, island = 34, lighthouse = 36, wreck = 34, iceberg = 24, sailboat = 24, searock = 14, shark = 16 }

Props.build, Props.setback = BUILD, SETBACK

return Props
