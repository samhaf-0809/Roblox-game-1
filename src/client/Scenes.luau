--!strict
-- The far-off land round the lanes, for each kind of level that has its own.
-- Only ever built on the screen of whoever is looking at it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Props = require(Shared:WaitForChild("Props"))

local rgb = Color3.fromRGB
local Basalt, Neon = Enum.Material.Basalt, Enum.Material.Neon

local LEFT = Config.LANE_LEFT - Config.HILLS
local RIGHT = Config.LANE_LEFT + Config.LANES * Config.LANE_SPACING + Config.HILLS
local BACK, FRONT = Config.STREET_Z + 180, Config.END_Z - 60

-- Rows of points that rise into a ridge, joined up with triangles.
local function mesh(rows: { { Vector3 } }, closed: boolean, paint: (row: number, height: number) -> Color3, material: Enum.Material)
	for row = 1, #rows - 1 do
		local low, high = rows[row], rows[row + 1]
		for i = 1, if closed then #low else #low - 1 do
			local j = i % #low + 1
			for _, corners in { { low[i], low[j], high[i] }, { high[i], low[j], high[j] } } do
				Props.triangle(corners[1], corners[2], corners[3], paint(row, (corners[1].Y + corners[2].Y + corners[3].Y) / 3), material)
			end
		end
	end
end

-- Hills all the way round, taller in some places than others.
local function hills(random: Random, height: number, low: Color3, high: Color3, material: Enum.Material)
	local rows: { { Vector3 } } = { {}, {}, {} }
	local function point(x: number, z: number, outX: number, outZ: number)
		local tall = height * random:NextNumber(0.45, 1)
		local out = Vector3.new(outX, 0, outZ).Unit
		local at = Vector3.new(x, -4, z)
		table.insert(rows[1], at + out * random:NextNumber(0, 24))
		table.insert(rows[2], at + out * random:NextNumber(70, 110) + Vector3.yAxis * tall * random:NextNumber(0.35, 0.6))
		table.insert(rows[3], at + out * random:NextNumber(170, 230) + Vector3.yAxis * tall)
	end
	local step = 105
	for z = BACK - step / 2, FRONT, -step do
		point(LEFT, z, -1, 0)
	end
	for x = LEFT + step / 2, RIGHT, step do
		point(x, FRONT, (x - (LEFT + RIGHT) / 2) / 900, -1)
	end
	for z = FRONT + step / 2, BACK, step do
		point(RIGHT, z, 1, 0)
	end
	for x = RIGHT - step / 2, LEFT, -step do
		point(x, BACK, (x - (LEFT + RIGHT) / 2) / 900, 1)
	end
	mesh(rows, true, function(_, at)
		return low:Lerp(high, math.clamp(at / height + random:NextNumber(-0.18, 0.18), 0, 1))
	end, material)
end

local function smoke(parent: Instance, color: Color3)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 120, 60)), ColorSequenceKeypoint.new(0.18, color), ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(), 0.35)) })
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 110), NumberSequenceKeypoint.new(1, 330) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(16, 22)
	emitter.Speed = NumberRange.new(26, 36)
	emitter.SpreadAngle = Vector2.new(9, 9)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-6, 6)
	emitter.Acceleration = Vector3.new(2.5, 0, 0)
	emitter.LightInfluence = 0
	emitter.Rate = 2
	emitter.Parent = parent
	emitter:Emit(8)
end

local LAVA, HOT = rgb(255, 92, 20), rgb(255, 150, 50)

local Scenes: { [string]: (middle: number) -> () } = {}

-- `middle` is the road the player is looking down.
function Scenes.lava(middle: number)
	local random = Random.new(11)
	hills(random, 210, rgb(58, 38, 74), rgb(126, 78, 122), Basalt)

	-- The volcano at the end of the road.
	local heart = Vector3.new(middle + 170, -4, FRONT - 230)
	local sides = 14
	local shape = { { 370, 0 }, { 262, 76 }, { 168, 190 }, { 98, 325 }, { 64, 385 } }
	local rows: { { Vector3 } } = {}
	for index, ring in shape do
		rows[index] = {}
		for i = 1, sides do
			local angle = (i + (index % 2) * 0.5) / sides * math.pi * 2
			local out = ring[1] * random:NextNumber(0.92, 1.08)
			rows[index][i] = heart + Vector3.new(math.cos(angle) * out, ring[2] * random:NextNumber(0.95, 1.05), math.sin(angle) * out)
		end
	end
	mesh(rows, true, function(row)
		return rgb(96, 58, 100):Lerp(rgb(184, 82, 84), math.clamp((row - 1) / 3 + random:NextNumber(-0.15, 0.15), 0, 1))
	end, Basalt)
	local crater = Props.post(120, 6, CFrame.new(heart), 370, HOT, Neon)
	smoke(crater, rgb(92, 50, 84))

	-- Lava running down the side that faces the road.
	for _, angle in { 1.15, 1.5, 1.72, 2.2 } do
		local last: Vector3? = nil
		for index = #shape, 1, -1 do
			local turn = angle + random:NextNumber(-0.09, 0.09)
			local out = shape[index][1] + 6
			local at = heart + Vector3.new(math.cos(turn) * out, shape[index][2] + 8, math.sin(turn) * out)
			if last then
				local long = (at - last).Magnitude
				Props.prop(Vector3.new(11 + (#shape - index) * 3.5, 9, long + 8), CFrame.lookAt((at + last) / 2, at), if index > 3 then HOT else LAVA, Neon)
			end
			last = at
		end
	end
	Props.shaft(heart + Vector3.yAxis * 362, heart + Vector3.new(30, 800, 0), 140, 470, rgb(255, 84, 30), 0.45)

	-- Rivers and lakes of lava on the empty land either side.
	for _, side in { { LEFT + 130, 1 }, { RIGHT - 130, 1 } } do
		local x, z = side[1], BACK - 160
		while z > FRONT do
			local nextX = side[1] + random:NextNumber(-46, 46)
			local from, to = Vector3.new(x, -0.4, z), Vector3.new(nextX, -0.4, z - 90)
			Props.prop(Vector3.new(random:NextNumber(20, 34), 0.8, (to - from).Magnitude + 16), CFrame.lookAt((from + to) / 2, to), LAVA, Neon)
			for _, edge in { -1, 1 } do
				Props.build.shard(CFrame.new(x + edge * random:NextNumber(24, 40), 0, z - random:NextNumber(0, 80)), random)
			end
			x, z = nextX, z - 90
		end
	end
end

return Scenes
