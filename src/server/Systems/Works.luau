--!strict
-- The look of an industrial road: worn asphalt, concrete barriers, steel
-- bridges, pipes and lamps. World.luau still builds everything you can bump into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Props = require(Shared:WaitForChild("Props"))

local Works = {}

local part, prop, post, wedge = Props.part, Props.prop, Props.post, Props.wedge
local rgb = Color3.fromRGB
local Asphalt, Concrete, Metal, Rust, Plate = Enum.Material.Asphalt, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.CorrodedMetal, Enum.Material.DiamondPlate
local Cylinder = Enum.PartType.Cylinder

local HALF = Config.ROAD_WIDTH / 2
local TAR, PAINT, YELLOW = rgb(58, 56, 60), rgb(186, 182, 174), rgb(206, 152, 44)
local LAVA_LIGHT = rgb(255, 106, 34)
local CEMENT, STEEL, DARK, RUST = rgb(134, 128, 122), rgb(96, 98, 104), rgb(42, 42, 46), rgb(122, 78, 56)

local function alongZ(diameter: number, long: number, x: number, y: number, z: number, color: Color3, material: Enum.Material): Part
	return prop(Vector3.new(long, diameter, diameter), CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0), color, material, Cylinder)
end

-- A beam between two points.
local function beam(from: Vector3, to: Vector3, thick: number, color: Color3, material: Enum.Material): Part
	return prop(Vector3.new(thick, thick, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color, material)
end

-- Paint, patches and cracks on one unbroken length of road.
function Works.surface(from: number, to: number, random: Random)
	local long, middle = from - to, (from + to) / 2
	for _, x in { 1.9 - HALF, HALF - 1.9 } do
		prop(Vector3.new(0.45, 0.04, long), CFrame.new(x, 0.01, middle), PAINT, Concrete).Transparency = 0.25
	end
	-- Darker where the wheels go.
	for _, x in { -11.5, -5.5, 5.5, 11.5 } do
		prop(Vector3.new(2.4, 0.03, long), CFrame.new(x, 0.002, middle), rgb(36, 35, 38), Asphalt).Transparency = 0.45
	end
	local z = from - random:NextNumber(8, 30)
	while z > to + 14 do
		local x = random:NextNumber(-14, 14)
		if random:NextNumber() < 0.55 then
			local size = Vector3.new(random:NextNumber(5, 11), 0.03, random:NextNumber(6, 14))
			prop(size, CFrame.new(x, 0.012, z), rgb(44, 43, 47), Asphalt)
			for _, side in { -1, 1 } do
				prop(Vector3.new(0.22, 0.035, size.Z), CFrame.new(x + side * size.X / 2, 0.014, z), rgb(24, 24, 27), Asphalt)
			end
		else
			-- A crack with heat showing through.
			local at, turn = Vector3.new(x, 0.02, z + 6), random:NextNumber(-0.5, 0.5)
			for i = 1, random:NextInteger(3, 5) do
				local step = random:NextNumber(2, 4)
				local nextAt = at + Vector3.new(math.sin(turn) * step, 0, -math.cos(turn) * step)
				local crack = prop(Vector3.new(0.5 - i * 0.05, 0.04, step + 0.2), CFrame.lookAt((at + nextAt) / 2, nextAt), rgb(28, 24, 25), Asphalt)
				crack.CastShadow = false
				prop(Vector3.new(0.14, 0.05, step), crack.CFrame, rgb(226, 84, 26), Enum.Material.Neon)
				at, turn = nextAt, turn + random:NextNumber(-0.9, 0.9)
			end
		end
		z -= random:NextNumber(26, 54)
	end
end

-- Concrete barriers down both sides, dressing the kerbs.
function Works.barrier(from: number, to: number)
	local long, middle = from - to, (from + to) / 2
	for _, side in { -1, 1 } do
		local x = side * HALF
		prop(Vector3.new(2.6, 0.9, long), CFrame.new(x, 0.35, middle), CEMENT, Concrete)
		prop(Vector3.new(0.9, 1.3, long), CFrame.new(x, 2.6, middle), CEMENT, Concrete)
		for z = from - 7, to + 4, -14 do
			prop(Vector3.new(1.7, 3.1, 0.18), CFrame.new(x, 1.7, z), rgb(60, 57, 55), Concrete)
			prop(Vector3.new(0.12, 0.4, 0.7), CFrame.new(x - side * 0.52, 2.7, z - 5), rgb(255, 140, 50), Enum.Material.Neon)
		end
		-- Striped ends, where a bridge or the start leaves a gap.
		for _, z in { from - 1.4, to + 1.4 } do
			for i = 0, 2 do
				prop(Vector3.new(1.62, 3.05, 0.95), CFrame.new(x, 1.68, z + (i - 1) * 0.95), if i % 2 == 0 then YELLOW else DARK, Concrete)
			end
		end
	end
end

function Works.bridge(from: number, to: number, width: number)
	local long, middle = from - to, (from + to) / 2
	for z = from - 5, to + 2, -10 do
		prop(Vector3.new(width, 0.05, 0.35), CFrame.new(0, 0.015, z), DARK, Metal)
		prop(Vector3.new(width + 3, 1.2, 0.9), CFrame.new(0, -1.7, z), RUST, Rust)
	end
	for _, x in { -width / 2 + 0.9, 0, width / 2 - 0.9 } do
		prop(Vector3.new(0.9, 2.4, long), CFrame.new(x, -2.2, middle), RUST, Rust)
	end
	for _, side in { -1, 1 } do
		-- A lip in worn yellow, too low to save anybody.
		prop(Vector3.new(0.5, 0.06, long), CFrame.new(side * (width / 2 - 0.35), 0.02, middle), YELLOW, Metal)
		alongZ(0.6, long, side * (width / 2 + 1.1), -1, middle, STEEL, Metal)
	end
	-- Legs down into the lava, braced crosswise.
	for i = 1, math.max(1, long // 34) do
		local z = from - long * i / (long // 34 + 1)
		for _, x in { -width / 2 + 1, width / 2 - 1 } do
			prop(Vector3.new(1.6, 25, 1.6), CFrame.new(x, -15, z), RUST, Rust)
		end
		beam(Vector3.new(-width / 2 + 1, -4, z), Vector3.new(width / 2 - 1, -20, z), 0.8, RUST, Rust)
		beam(Vector3.new(width / 2 - 1, -4, z), Vector3.new(-width / 2 + 1, -20, z), 0.8, RUST, Rust)
	end
end

-- The glow of a pit on everything over it.
function Works.glow(from: number, to: number, left: number, right: number)
	for z = from - 20, to + 10, -34 do
		for x = left + 40, right - 30, 50 do
			local lamp = prop(Vector3.one, CFrame.new(x, -18, z), LAVA_LIGHT, Metal)
			lamp.Transparency = 1
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness, light.Shadows = LAVA_LIGHT, 46, 2.2, false
			light.Parent = lamp
		end
	end
end

function Works.hump(x: number, z: number, height: number, across: number, radius: number)
	local stripes = math.floor(across / 4)
	local wide = across / stripes
	for i = 1, stripes, 2 do
		prop(Vector3.new(wide, radius * 2 + 0.06, radius * 2 + 0.06), CFrame.new(x - across / 2 + (i - 0.5) * wide, height - radius, z), YELLOW, Concrete, Cylinder)
	end
end

function Works.ramp(z: number, height: number, width: number)
	local turn = CFrame.Angles(0, math.pi, 0)
	for _, x in { -width / 2 + 0.8, width / 2 - 0.8 } do
		wedge(Vector3.new(1.6, height, 22), CFrame.new(x, height / 2 + 0.05, z) * turn, YELLOW, Metal)
	end
	for _, x in { -width / 6, width / 6 } do
		wedge(Vector3.new(0.35, height, 22), CFrame.new(x, height / 2 + 0.04, z) * turn, DARK, Metal)
	end
	-- Arrows up the slope.
	local slope = math.atan2(height, 22)
	for i = -1, 1 do
		local up = CFrame.new(0, height / 2 + 0.1 - i * height / 3.6, z + i * 22 / 3.6) * CFrame.Angles(slope, 0, 0)
		for _, side in { -1, 1 } do
			prop(Vector3.new(0.9, 0.08, 4.6), up * CFrame.new(side * 1.45, 0, 0) * CFrame.Angles(0, side * 0.75, 0), YELLOW, Metal)
		end
	end
end

local function truss(x: number, z: number, high: number)
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			prop(Vector3.new(0.45, high, 0.45), CFrame.new(x + a, high / 2, z + b), STEEL, Metal)
		end
	end
	for y = 1.6, high - 2, 3.2 do
		for _, b in { -1, 1 } do
			beam(Vector3.new(x - 1, y, z + b), Vector3.new(x + 1, y + 3, z + b), 0.25, STEEL, Metal)
		end
	end
	part("Post", Vector3.new(4, 2, 4), CFrame.new(x, 0.8, z), CEMENT, Concrete)
end

-- A steel gantry. Returns the board for World to write on.
function Works.gantry(z: number, color: Color3): BasePart
	local half = HALF + 3.6
	for _, x in { -half, half } do
		truss(x, z, 21)
	end
	for _, y in { 14, 20.4 } do
		for _, b in { -1, 1 } do
			prop(Vector3.new(half * 2 + 2, 0.45, 0.45), CFrame.new(0, y, z + b), STEEL, Metal)
		end
	end
	prop(Vector3.new(half * 2 - 3, 6.8, 0.5), CFrame.new(0, 17.2, z + 1.2), DARK, Concrete)
	local board = part("Board", Vector3.new(half * 2 - 4, 5.8, 0.3), CFrame.new(0, 17.2, z + 1.5), color:Lerp(DARK, 0.45), Metal)
	for x = -half + 6, half - 6, 9.5 do
		prop(Vector3.new(1.6, 0.5, 0.9), CFrame.new(x, 21.6, z + 3.2) * CFrame.Angles(0.7, 0, 0), rgb(255, 226, 180), Enum.Material.Neon)
		beam(Vector3.new(x, 20.5, z + 1), Vector3.new(x, 21.8, z + 3), 0.2, STEEL, Metal)
	end
	local light = Instance.new("SurfaceLight")
	light.Face, light.Color, light.Range, light.Brightness, light.Shadows = Enum.NormalId.Back, rgb(255, 214, 160), 22, 1.2, false
	light.Parent = board
	return board
end

-- A road lamp leaning over the kerb.
local function lamp(side: number, z: number)
	local x = side * (HALF + 3)
	post(1.8, 1, CFrame.new(x, 0, z), 0, CEMENT, Concrete)
	post(0.6, 17, CFrame.new(x, 0, z), 0.6, STEEL, Metal)
	beam(Vector3.new(x, 17.4, z), Vector3.new(x - side * 6, 18.6, z), 0.45, STEEL, Metal)
	local head = prop(Vector3.new(3, 0.5, 1.2), CFrame.new(x - side * 6.6, 18.5, z), DARK, Metal)
	prop(Vector3.new(2.4, 0.1, 0.9), CFrame.new(x - side * 6.6, 18.22, z), rgb(255, 210, 150), Enum.Material.Neon)
	local light = Instance.new("SpotLight")
	light.Face, light.Angle, light.Range, light.Brightness, light.Shadows = Enum.NormalId.Bottom, 118, 38, 3, false
	light.Color = rgb(255, 186, 120)
	light.Parent = head
end

-- Two pipes beside the road, over the pits and all.
local function pipeline(from: number, to: number)
	for z = from, to + 1, -120 do
		local long = math.min(120, z - to)
		alongZ(2.6, long, HALF + 13, 4.6, z - long / 2, rgb(116, 104, 96), Rust)
		alongZ(1.3, long, HALF + 15.6, 4, z - long / 2, rgb(150, 120, 60), Metal)
		alongZ(3.2, 0.7, HALF + 13, 4.6, z - long / 2, STEEL, Metal)
	end
end

local KINDS: { (x: number, z: number, side: number, random: Random) -> () } = {
	-- Basalt columns, the way they really crack.
	function(x, z, _, random)
		for i = 1, 11 do
			local angle, out = i * 2.4, math.sqrt(i) * 1.75
			local high = random:NextNumber(3, 6) + math.max(0, 9 - out * 1.7)
			local shade = random:NextNumber(0, 0.35)
			prop(Vector3.new(high, 3.1, 3.1), CFrame.new(x + math.cos(angle) * out, high / 2 - 1, z + math.sin(angle) * out) * CFrame.Angles(0, angle, math.pi / 2 + random:NextNumber(-0.05, 0.05)), rgb(58, 53, 55):Lerp(rgb(112, 100, 96), shade), Enum.Material.Basalt, Cylinder)
		end
	end,
	-- A storage tank with a ladder.
	function(x, z, side, random)
		local at = CFrame.new(x + side * 5, 0, z)
		local high = random:NextNumber(13, 18)
		post(13, 1, at, -0.2, CEMENT, Concrete)
		post(11.4, high, at, 0.6, rgb(134, 128, 120), Rust)
		for y = 3, high, 4.4 do
			post(11.7, 0.35, at, y, STEEL, Metal)
		end
		post(9, 0.9, at, high + 0.6, rgb(104, 100, 98), Metal)
		for _, b in { -0.8, 0.8 } do
			prop(Vector3.new(0.2, high + 2, 0.2), at * CFrame.new(-side * 6.1, high / 2 + 1, b), DARK, Metal)
		end
		for y = 1.5, high, 1.6 do
			prop(Vector3.new(0.15, 0.15, 1.6), at * CFrame.new(-side * 6.1, y, 0), DARK, Metal)
		end
	end,
	-- Containers, one on another.
	function(x, z, side, random)
		local colors = { rgb(120, 60, 46), rgb(62, 82, 96), rgb(128, 104, 58) }
		for level = 0, random:NextInteger(0, 1) do
			local at = CFrame.new(x + side * 3, 3.9 + level * 7.4, z + level) * CFrame.Angles(0, random:NextNumber(-0.12, 0.12), 0)
			local color = colors[random:NextInteger(1, 3)]
			prop(Vector3.new(7, 7.2, 17), at, color, Rust)
			for rib = -7.6, 7.6, 1.9 do
				prop(Vector3.new(7.3, 6.4, 0.5), at * CFrame.new(0, 0, rib), color:Lerp(DARK, 0.18), Rust)
			end
			for _, a in { -3.5, 3.5 } do
				prop(Vector3.new(0.6, 0.6, 17.4), at * CFrame.new(a, 3.5, 0), color:Lerp(DARK, 0.4), Metal)
			end
		end
	end,
	-- Barrels, some knocked over.
	function(x, z, _, random)
		for i = 1, 6 do
			local at = CFrame.new(x + random:NextNumber(-5, 5), 0, z + random:NextNumber(-5, 5))
			local color = if i % 3 == 0 then YELLOW else rgb(70, 74, 80)
			if i > 4 then
				prop(Vector3.new(4, 2.8, 2.8), at * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, random:NextNumber(0, 6), 0), color, Rust, Cylinder)
			else
				post(2.8, 4, at, 0.1, color, Rust)
				post(2.95, 0.2, at, 1.4, DARK, Metal)
				post(2.95, 0.2, at, 2.8, DARK, Metal)
			end
		end
	end,
	-- A steaming vent in the rock.
	function(x, z, _, random)
		local at = CFrame.new(x, 0, z)
		for i = 1, 9 do
			local angle = i * math.pi * 2 / 9
			local size = random:NextNumber(3, 5)
			prop(Vector3.new(size, size * 0.8, size * 1.1), at * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.5, 4) * CFrame.Angles(random:NextNumber(-0.5, 0.2), random:NextNumber(0, 3), random:NextNumber(-0.4, 0.4)), rgb(62, 55, 56), Enum.Material.Basalt)
		end
		local heart = post(6, 0.6, at, -0.1, LAVA_LIGHT, Enum.Material.CrackedLava)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = LAVA_LIGHT, 26, 3, false
		light.Parent = heart
		local steam = Instance.new("ParticleEmitter")
		steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		steam.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 150, 90)), ColorSequenceKeypoint.new(0.25, rgb(130, 108, 100)), ColorSequenceKeypoint.new(1, rgb(80, 72, 72)) })
		steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 10) })
		steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) })
		steam.EmissionDirection = Enum.NormalId.Right -- up, for a cylinder on its end
		steam.Lifetime, steam.Speed, steam.Rate = NumberRange.new(4, 6), NumberRange.new(5, 8), 5
		steam.SpreadAngle, steam.RotSpeed, steam.Rotation = Vector2.new(10, 10), NumberRange.new(-20, 20), NumberRange.new(0, 360)
		steam.LightInfluence = 0.4
		steam.Parent = heart
	end,
}

function Works.roadside(from: number, to: number, clear: (z: number, room: number) -> boolean, random: Random)
	pipeline(from - 78, to)
	for index = 0, (from - to) // 80 do
		local z = from - 24 - index * 80
		if z > to and clear(z, 6) then
			lamp(if index % 2 == 0 then -1 else 1, z)
		end
	end
	for z = from - 84, to, -30 do
		if clear(z, 4) then
			for _, x in { HALF + 11.6, HALF + 16.8 } do
				prop(Vector3.new(0.6, 5.6, 0.6), CFrame.new(x, 2.4, z), STEEL, Metal)
			end
			prop(Vector3.new(5.8, 0.5, 0.8), CFrame.new(HALF + 14.2, 3.1, z), STEEL, Metal)
		end
	end
	local last = 0
	for _, side in { -1, 1 } do
		local z = if side == 1 then from - 66 else from - 40
		while z > to do
			if clear(z, 18) then
				local kind = random:NextInteger(1, #KINDS)
				if kind == last then
					kind = kind % #KINDS + 1
				end
				last = kind
				KINDS[kind](side * (HALF + (if side == 1 then 27 else 14) + random:NextNumber(0, 7)), z, side, random)
			end
			z -= random:NextNumber(34, 52)
		end
	end
end

-- The shed behind the depot, and marks on its floor.
function Works.depot(house: CFrame, yard: CFrame, wide: number, long: number)
	local shell = rgb(112, 112, 116)
	prop(Vector3.new(24, 20, 56), house * CFrame.new(0, 10, 0), shell, Metal)
	for z = -27.3, 27.4, 2.1 do
		prop(Vector3.new(24.4, 19.6, 0.7), house * CFrame.new(0, 10, z), rgb(98, 99, 104), Metal)
	end
	prop(Vector3.new(24.6, 2.4, 56.6), house * CFrame.new(0, 1.2, 0), CEMENT, Concrete)
	wedge(Vector3.new(58, 4, 13), house * CFrame.new(-6.5, 22, 0) * CFrame.Angles(0, -math.pi / 2, 0), rgb(84, 78, 76), Rust)
	wedge(Vector3.new(58, 4, 13), house * CFrame.new(6.5, 22, 0) * CFrame.Angles(0, math.pi / 2, 0), rgb(84, 78, 76), Rust)
	for _, z in { -14, 14 } do
		post(3, 3.4, house * CFrame.new(0, 0, z), 23.4, STEEL, Metal)
		post(4, 0.6, house * CFrame.new(0, 0, z), 26.8, DARK, Metal)
	end
	for index, z in { -17, 0, 17 } do
		prop(Vector3.new(0.7, 14, 14), house * CFrame.new(-12.1, 7, z), DARK, Metal)
		for y = 1, 12.6, 1.3 do
			prop(Vector3.new(0.8, 1.12, 12.4), house * CFrame.new(-12.2, y, z), if index == 2 then rgb(150, 104, 52) else rgb(128, 126, 122), Metal)
		end
		local light = prop(Vector3.new(1, 0.5, 2.2), house * CFrame.new(-13, 15.4, z), rgb(255, 222, 170), Enum.Material.Neon)
		local shine = Instance.new("SpotLight")
		shine.Face, shine.Angle, shine.Range, shine.Brightness, shine.Shadows = Enum.NormalId.Bottom, 130, 30, 2, false
		shine.Color = rgb(255, 206, 150)
		shine.Parent = light
		for _, b in { -7.4, 7.4 } do
			post(0.9, 4, house * CFrame.new(-14.4, 0, z + b), 0, YELLOW, Metal)
		end
	end
	-- Slabs, and stripes round the edge.
	for x = -wide / 2 + 12, wide / 2 - 6, 12 do
		prop(Vector3.new(0.18, 0.03, long - 2), yard * CFrame.new(x, 0.055, 0), rgb(84, 80, 78), Concrete)
	end
	for z = -long / 2 + 13, long / 2 - 6, 13 do
		prop(Vector3.new(wide - 2, 0.03, 0.18), yard * CFrame.new(0, 0.055, z), rgb(84, 80, 78), Concrete)
	end
	for z = -long / 2 + 3, long / 2 - 1, 5 do
		for _, x in { -wide / 2 + 0.5, wide / 2 - 0.5 } do
			prop(Vector3.new(1.04, 0.94, 2.5), yard * CFrame.new(x, 0.45, z), DARK, Concrete)
		end
	end
end

Works.colors = { tar = TAR, cement = CEMENT, yellow = YELLOW, steel = STEEL }

return Works
