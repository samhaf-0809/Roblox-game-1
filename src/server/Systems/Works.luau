--!strict
-- The look of an industrial road: worn asphalt, concrete barriers, steel
-- bridges, pipes and lamps. World.luau still builds everything you can bump into.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Props = require(Shared:WaitForChild("Props"))

local Works = {}

local part, prop, post, wedge, put = Props.part, Props.prop, Props.post, Props.wedge, Props.put
local rgb = Color3.fromRGB
local Concrete, Metal, Rust = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.CorrodedMetal
local Cylinder = Enum.PartType.Cylinder

local HALF = Config.ROAD_WIDTH / 2
local YELLOW = rgb(206, 152, 44)
local STONE = Color3.new(2.4, 2.3, 2.3) -- lifts the dark rock models out of the gloom
local LAVA_LIGHT = rgb(255, 106, 34)
local CEMENT, STEEL, DARK, RUST = rgb(134, 128, 122), rgb(96, 98, 104), rgb(42, 42, 46), rgb(122, 78, 56)

-- Lays a model end to end from one place to another, stretched a little to fit.
local function run(from: number, to: number, step: number, place: (z: number, stretch: Vector3) -> ())
	local count = math.max(1, math.round((from - to) / step))
	local long = (from - to) / count
	for i = 1, count do
		place(from - (i - 0.5) * long, Vector3.new(1, 1, long / step))
	end
end

-- Asphalt with puddles you can see into: Reflect.luau puts what they mirror below.
function Works.surface(from: number, to: number, random: Random)
	run(from, to, 40, function(z, stretch)
		put(if random:NextNumber() < 0.5 then "roadA" else "roadB", CFrame.new(0, 0.015, z) * CFrame.Angles(0, if random:NextNumber() < 0.5 then math.pi else 0, 0), stretch)
	end)
end

-- Concrete edging where there is no barrier, up to the street.
function Works.edging(from: number, to: number)
	for _, side in { -1, 1 } do
		prop(Vector3.new(2.4, 0.6, from - to), CFrame.new(side * 20.5, -0.24, (from + to) / 2), CEMENT, Concrete)
	end
end

-- Concrete barriers down both sides, dressing the kerbs.
function Works.barrier(from: number, to: number)
	for _, side in { -1, 1 } do
		run(from, to, 14, function(z, stretch)
			put("barrier", CFrame.new(side * HALF, 0, z), stretch)
			prop(Vector3.new(0.12, 0.3, 0.5), CFrame.new(side * (HALF - 0.66), 2.9, z - 2), rgb(255, 140, 50), Enum.Material.Neon)
		end)
	end
end

function Works.bridge(from: number, to: number, width: number)
	local long = from - to
	for z = from - 5, to + 2, -10 do
		prop(Vector3.new(width, 0.05, 0.35), CFrame.new(0, 0.015, z), DARK, Metal)
		prop(Vector3.new(width - 1, 1.2, 0.9), CFrame.new(0, -1.7, z), RUST, Rust)
	end
	for _, side in { -1, 1 } do
		run(from, to, 10, function(z, stretch)
			put("girder", CFrame.new(side * (width / 2 + 0.1), 0, z), stretch)
		end)
	end
	local legs = math.max(1, long // 34)
	for i = 1, legs do
		put("pier", CFrame.new(0, 0, from - long * i / (legs + 1)), Vector3.new(width / 20, 1, 1))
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

-- A steel gantry. Returns the board for World to write on.
function Works.gantry(z: number, color: Color3): BasePart
	local half = HALF + 3.6
	put("gantry", CFrame.new(0, 0, z))
	for _, x in { -half, half } do
		part("Post", Vector3.new(3.6, 21, 3.6), CFrame.new(x, 10.5, z), STEEL).Transparency = 1
	end
	local board = part("Board", Vector3.new(half * 2 - 4, 5.8, 0.3), CFrame.new(0, 17.3, z + 1.5), color:Lerp(DARK, 0.45), Metal)
	for _, x in { -15, -5, 5, 15 } do
		prop(Vector3.new(1.4, 0.08, 0.6), CFrame.new(x, 21.66, z + 3.35) * CFrame.Angles(-0.6, 0, 0), rgb(255, 226, 180), Enum.Material.Neon)
	end
	local light = Instance.new("SurfaceLight")
	light.Face, light.Color, light.Range, light.Brightness, light.Shadows = Enum.NormalId.Back, rgb(255, 214, 160), 22, 1.2, false
	light.Parent = board
	return board
end

-- A road lamp leaning over the kerb.
local function lamp(side: number, z: number)
	local x = side * (HALF + 3)
	put("lamppost", CFrame.new(x, 0, z) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0))
	local head = prop(Vector3.new(2.4, 0.1, 0.9), CFrame.new(x - side * 6.7, 18.56, z), rgb(255, 210, 150), Enum.Material.Neon)
	local light = Instance.new("SpotLight")
	light.Face, light.Angle, light.Range, light.Brightness, light.Shadows = Enum.NormalId.Bottom, 118, 38, 3, false
	light.Color = rgb(255, 186, 120)
	light.Parent = head
end

local KINDS: { (x: number, z: number, side: number, random: Random) -> () } = {
	function(x, z, _, random)
		put("basalt", CFrame.new(x, 0, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0), Vector3.one * random:NextNumber(0.8, 1.15), STONE)
	end,
	function(x, z, side)
		put("tank", CFrame.new(x + side * 6, -0.3, z) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0))
	end,
	-- Containers, one on another.
	function(x, z, side, random)
		local tints = { Color3.new(2, 2, 2), Color3.new(1.2, 1.7, 2), Color3.new(1.8, 2, 1.35) }
		for level = 0, random:NextInteger(0, 1) do
			local turn = random:NextNumber(-0.12, 0.12) + random:NextInteger(0, 1) * math.pi
			put("container", CFrame.new(x + side * 3, level * 7.4 - 0.2, z + level) * CFrame.Angles(0, turn, 0), nil, tints[random:NextInteger(1, 3)])
		end
	end,
	-- Barrels, some knocked over.
	function(x, z, _, random)
		for i = 1, 6 do
			local at = CFrame.new(x + random:NextNumber(-5, 5), 0, z + random:NextNumber(-5, 5)) * CFrame.Angles(0, random:NextNumber(0, 6), 0)
			put("barrel", if i > 4 then at * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.pi / 2) else at, nil, if i % 3 == 0 then Color3.new(0.9, 1.2, 2.1) else Color3.new(2, 2, 2))
		end
	end,
	function(x, z, _, random)
		put("rocks", CFrame.new(x, 0, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0), Vector3.one * random:NextNumber(0.9, 1.5), STONE)
	end,
	function(x, z, _, random)
		put(if random:NextNumber() < 0.5 then "rockA" else "rockB", CFrame.new(x, -0.6, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0), Vector3.one * random:NextNumber(0.9, 1.6), STONE)
	end,
	-- A steaming vent in the rock.
	function(x, z, _, random)
		put("ventring", CFrame.new(x, 0, z) * CFrame.Angles(0, random:NextNumber(0, 6), 0), nil, STONE)
		local at = CFrame.new(x, 0, z)
		local heart = post(5, 0.6, at, -0.1, LAVA_LIGHT, Enum.Material.CrackedLava)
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
	run(from - 78, to, 30, function(z, stretch)
		put("pipes", CFrame.new(HALF + 13, 0, z), stretch)
	end)
	for index = 0, (from - to) // 80 do
		local z = from - 24 - index * 80
		if z > to and clear(z, 6) then
			lamp(if index % 2 == 0 then -1 else 1, z)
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

return Works
