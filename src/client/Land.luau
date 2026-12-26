--!strict
--!native
--!optimize 2
-- Sculpts real terrain for levels that have it: rock between the lanes and in the
-- pits, and mountains round the map. The floor itself is flat and made of parts.
-- It is only ever on the screen of the player looking.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))

local Land = {}

local CELL, CHUNK = 4, 16 -- studs a cell, cells a chunk
local STREET, END = Config.STREET_Z, Config.END_Z
local LEFT, WIDE = Config.LANE_LEFT, Config.LANE_SPACING
local RIGHT = LEFT + Config.LANES * WIDE
local BUDGET = 0.006 -- seconds of each frame to spend on it
local NONE = -12 -- no terrain: the flat floor is ordinary parts, as terrain always bulges
local HOLE = -31 -- how deep the pits under bridges go

local noise = math.noise
local Material = Enum.Material
local Air, Basalt, Rock, Slate, Lava = Material.Air, Material.Basalt, Material.Rock, Material.Slate, Material.CrackedLava

type Ground = (x: number, z: number) -> (number, Enum.Material)
type Shape = { colors: { [Enum.Material]: Color3 }, beside: (level: number) -> Ground, around: Ground }

-- Sharp crests, from 0 to 1.
local function ridge(x: number, z: number, size: number, seed: number): number
	local total, share = 0, 0.55
	for i = 1, 4 do
		total += (1 - math.min(1, math.abs(noise(x / size, z / size, seed + i * 7.3)) * 2.4)) * share
		size *= 0.46
		share *= 0.5
	end
	return total
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function stone(x: number, z: number, height: number): Enum.Material
	local mix = noise(x / 37, height / 30, z / 37) + noise(x / 11, 4, z / 11) * 0.5
	return if mix > 0.22 then Rock elseif mix < -0.3 then Slate else Basalt
end

local PEAK = Vector3.new((LEFT + RIGHT) / 2 - 120, 0, END - 400)
local FLOWS = { 0.75, 1.2, 1.62, 1.95, 2.5 }

local function volcano(x: number, z: number): (number, boolean)
	local dx, dz = x - PEAK.X, z - PEAK.Z
	local out = math.sqrt(dx * dx + dz * dz)
	if out > 760 then
		return 0, false
	end
	local angle = math.atan2(dz, dx)
	local gully = math.abs(noise(math.cos(angle) * 5, math.sin(angle) * 5, out / 420))
	local height = 520 * math.exp(-out / 205) * (1 - gully * 0.5) * smooth((760 - out) / 260)
	height += (ridge(x, z, 90, 3) - 0.5) * 34 * smooth(out / 120)
	local molten = false
	if out < 62 then
		-- The crater, with a lake of lava in it.
		height = math.min(height, 372 + noise(angle * 2, 1, 5) * 16)
		if out < 50 then
			height, molten = 352, true
		end
	else
		height = math.min(height, 388 + noise(angle * 2, 1, 5) * 16)
		for index, flow in FLOWS do
			local bend = flow + noise(out / 95, index * 3.7, 1) * 0.3
			local off = math.abs(angle - bend) * out
			local long = 330 + index % 3 * 80
			if off < 5 + out * 0.022 and out < long then
				height -= 5
				molten = true
			end
		end
	end
	return height, molten
end

local Shapes: { [string]: Shape } = {}

Shapes.lava = {
	colors = {
		[Basalt] = Color3.fromRGB(112, 99, 95),
		[Rock] = Color3.fromRGB(128, 110, 102),
		[Slate] = Color3.fromRGB(114, 103, 100),
		[Lava] = Color3.fromRGB(255, 118, 40),
	},
	beside = function(level)
		local pits = {}
		for _, o in Levels.list[level].obstacles do
			if o.kind == "bridge" then
				table.insert(pits, { from = o.z, to = o.z - (o.length or 60) })
			end
		end
		return function(x, z)
			local off = math.abs(x)
			local wall = math.min(x - LEFT, LEFT + WIDE - x) -- how far to the next lane
			for _, pit in pits do
				if z < pit.from and z > pit.to then
					-- Broken rock down the sides, and lava along the bottom.
					local deep = math.min(pit.from - z, z - pit.to, (wall + 2) * 1.5) + noise(x / 9, z / 9, 6) * 5
					local rough = if off < 25 then 0 else ridge(x, z, 46, level) * 11
					local height = HOLE + rough + (1 - smooth(deep / 13)) * 24
					return height, stone(x, z, height)
				end
			end
			local crest = smooth((16 - wall) / 14) * smooth((-50 - z) / 20)
			if crest <= 0 then
				return NONE, Basalt
			end
			-- A wall of rock between this lane and the next.
			local height = NONE + crest * (18 + ridge(x, z, 46, level) * 13)
			return height, stone(x, z, height)
		end
	end,
	around = function(x, z)
		-- Cliffs rise right behind the walls of the map, and mountains behind them.
		local side = math.max(LEFT - x, x - RIGHT) - Config.HILLS + 6
		local cliff = math.max(side, z - (STREET + Config.HILLS) - 22)
		local ahead = END - z
		local height = NONE
		if cliff > 0 or ahead > 40 then
			local rough = ridge(x, z, 210, 1)
			if cliff > 0 then
				height += smooth(cliff / 24) * (32 + ridge(x, z, 48, 5) * 16)
				height += smooth((cliff - 26) / 90) * (16 + rough * 90)
			end
			if ahead > 40 then
				height += smooth((ahead - 40) / 330) * (52 + rough * 190)
			end
		end
		local cone, molten = volcano(x, z)
		if cone > math.max(height, 1) then
			height = cone
		else
			molten = false
		end
		local material = if molten then Lava elseif height > NONE then stone(x, z, height) else Basalt
		return height, material
	end,
}

local terrain = workspace.Terrain
local around = "" -- whose mountains are up, or going up
local working = false
local lanes: { [number]: string } = {} -- what each lane's strip is, or will be

-- Only once, as changing a colour makes the engine redraw all the terrain.
for _, any in Shapes do
	for material, color in any.colors do
		terrain:SetMaterialColor(material, color)
	end
end

function Land.busy(): boolean
	return working
end

function Land.has(theme: string): boolean
	return Shapes[theme] ~= nil
end


-- Molten rock running down the volcano. Terrain lava hardly glows, so bright
-- strips lie along the middle of each flow.
local flows = Instance.new("Folder")
flows.Name = "Flows"
flows.Parent = workspace

local function pour(theme: string)
	if theme ~= "lava" then
		return
	end
	local function strip(from: Vector3, to: Vector3, wide: number)
		local part = Instance.new("Part")
		part.Size = Vector3.new(wide, 3, (to - from).Magnitude + 2)
		part.CFrame = CFrame.lookAt((from + to) / 2, to)
		part.Color, part.Material = Color3.fromRGB(255, 96, 28), Enum.Material.Neon
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Parent = flows
	end
	for index, flow in FLOWS do
		local last: Vector3? = nil
		for out = 60, 330 + index % 3 * 80, 15 do
			local angle = flow + noise(out / 95, index * 3.7, 1) * 0.3 + noise(out / 22, index, 9) * 3 / out
			local x, z = PEAK.X + math.cos(angle) * out, PEAK.Z + math.sin(angle) * out
			local at = Vector3.new(x, (volcano(x, z)) + 3.5, z)
			if last then
				strip(last, at, (3 + out * 0.012) * (1 + noise(out / 17, index, 4)))
			end
			last = at
		end
	end
	local heart = Instance.new("Part")
	heart.Size = Vector3.one
	heart.Position = PEAK + Vector3.new(0, 372, 0)
	heart.Transparency = 1
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch = true, false, false, false
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 50)),
		ColorSequenceKeypoint.new(0.18, Color3.fromRGB(120, 78, 66)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 52, 54)),
	})
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 45), NumberSequenceKeypoint.new(1, 170) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime, smoke.Speed, smoke.Rate = NumberRange.new(14, 18), NumberRange.new(20, 28), 4
	smoke.SpreadAngle, smoke.RotSpeed, smoke.Rotation = Vector2.new(12, 12), NumberRange.new(-6, 6), NumberRange.new(0, 360)
	smoke.Acceleration = Vector3.new(2.5, 0, 0)
	smoke.LightInfluence = 0.5
	smoke.Parent = heart
	heart.Parent = flows
	smoke:Emit(12)
end

type Piece = { lane: number, x: number, z: number, wide: number, long: number, ground: Ground, middle: number }

-- Most rows of cells are all rock or all air, so those are made once and shared.
local FULL, EMPTY, SKY = table.create(CHUNK, 1), table.create(CHUNK, 0), table.create(CHUNK, Air)
local SOLID = table.create(CHUNK, Basalt)

local function sculpt(piece: Piece)
	local wide, long, middle, ground = piece.wide, piece.long, piece.middle, piece.ground
	local tops, kinds = table.create(wide), table.create(wide)
	local low, high = math.huge, -math.huge
	for i = 1, wide do
		local top, kind = table.create(long), table.create(long)
		for k = 1, long do
			local height, material = ground(piece.x + (i - 0.5) * CELL - middle, piece.z + (k - 0.5) * CELL)
			top[k], kind[k] = height, material
			low, high = math.min(low, height), math.max(high, height)
		end
		tops[i], kinds[i] = top, kind
	end
	if high <= NONE then
		return
	end
	local bottom = (math.floor(low / CELL) - 2) * CELL
	local tall = math.ceil((high - bottom) / CELL) + 1
	local materials, filled = table.create(wide), table.create(wide)
	for i = 1, wide do
		local top, kind = tops[i], kinds[i]
		local layers, amounts = table.create(tall), table.create(tall)
		local least, most = math.huge, -math.huge
		for k = 1, long do
			least, most = math.min(least, top[k]), math.max(most, top[k])
		end
		for j = 1, tall do
			local y = bottom + (j - 1) * CELL
			if long == CHUNK and y >= most then
				layers[j], amounts[j] = SKY, EMPTY
			elseif long == CHUNK and y + CELL * 3 <= least then
				layers[j], amounts[j] = SOLID, FULL -- too deep to be seen
			else
				local row, amount = table.create(long), table.create(long)
				for k = 1, long do
					local full = math.clamp((top[k] - y) / CELL, 0, 1)
					amount[k] = full
					row[k] = if full > 0 then kind[k] else Air
				end
				layers[j], amounts[j] = row, amount
			end
		end
		materials[i], filled[i] = layers, amounts
	end
	local corner = Vector3.new(piece.x, bottom, piece.z)
	terrain:WriteVoxels(Region3.new(corner, corner + Vector3.new(wide, tall, long) * CELL), CELL, materials, filled)
end

local function wipe(x1: number, x2: number, z1: number, z2: number)
	terrain:FillBlock(CFrame.new((x1 + x2) / 2, 200, (z1 + z2) / 2), Vector3.new(x2 - x1, 600, z2 - z1), Air)
end

local queue: { Piece } = {} -- still to be sculpted, nearest last

local function pieces(lane: number, x1: number, x2: number, z1: number, z2: number, ground: Ground, middle: number)
	local step = CHUNK * CELL
	for x = x1, x2 - 1, step do
		for z = z1, z2 - 1, step do
			table.insert(queue, { lane = lane, x = x, z = z, wide = math.ceil((math.min(x + step, x2) - x) / CELL), long = math.ceil((math.min(z + step, z2) - z) / CELL), ground = ground, middle = middle })
		end
	end
end

-- Lanes start and end on odd studs, so strips are cut where the cells are.
local function snap(value: number): number
	return math.round(value / CELL) * CELL
end

local function work()
	working = true
	local started = os.clock()
	while #queue > 0 do
		sculpt(table.remove(queue) :: Piece)
		if os.clock() - started > BUDGET then
			task.wait()
			started = os.clock()
		end
	end
	working = false
	if #flows:GetChildren() == 0 then
		pour(around)
	end
end

-- `levels` is each lane's level by lane number, or 0 for a free one. Only what has
-- changed is sculpted, nearest to `middle` first, a little every frame.
function Land.show(theme: string, levels: { number }, middle: number)
	local shape = Shapes[theme]
	local top, bottom = snap(STREET), snap(END)
	local fresh = around ~= theme
	if fresh then
		around = theme
		table.clear(queue)
		table.clear(lanes)
		flows:ClearAllChildren()
		terrain:Clear()
	end
	for index, level in levels do
		local own = Shapes[if level > 0 then Levels.list[level].theme else ""]
		local wanted = if own then `level {level}` else "none"
		if (lanes[index] or "none") ~= wanted then
			local road = (index - 1) * WIDE
			local x1, x2 = snap(road + LEFT), snap(road + LEFT + WIDE)
			for i = #queue, 1, -1 do
				if queue[i].lane == index then
					table.remove(queue, i)
				end
			end
			if lanes[index] then
				wipe(x1, x2, bottom, top)
			end
			if own then
				pieces(index, x1, x2, bottom, top, own.beside(level), road)
			end
		end
		lanes[index] = wanted
	end
	if shape and fresh then
		local x1, x2 = snap(LEFT), snap(RIGHT)
		pieces(0, x1, x2, top, top + 192, shape.around, 0)
		pieces(0, x1 - 128, x1, bottom, top + 192, shape.around, 0)
		pieces(0, x2, x2 + 128, bottom, top + 192, shape.around, 0)
		-- Only as far as the peaks, since nobody ever sees behind them.
		pieces(0, x1 - 256, x2 + 256, bottom - 448, bottom, shape.around, 0)
	end
	local eye = Vector3.new(middle, 0, -100)
	local function far(piece: Piece): number
		return (Vector3.new(piece.x + 32, 0, piece.z + 32) - eye).Magnitude
	end
	table.sort(queue, function(a, b)
		return far(a) > far(b)
	end)
	if not working then
		task.spawn(work)
	end
end

return Land
