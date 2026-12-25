--!strict
-- Sculpts real terrain for levels that have it: rock beside every such road, and
-- mountains round the map of the player looking. It is only ever on this screen.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Levels = require(Shared:WaitForChild("Levels"))

local Land = {}

local CELL, CHUNK = 4, 32 -- studs a cell, cells a chunk
local STREET, END = Config.STREET_Z, Config.END_Z
local LEFT, WIDE = Config.LANE_LEFT, Config.LANE_SPACING
local RIGHT = LEFT + Config.LANES * WIDE
local BUDGET = 0.006 -- seconds of each frame to spend on it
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
		local finish = -Levels.list[level].length - 150
		return function(x, z)
			local off = math.abs(x)
			local wall = math.min(x - LEFT, LEFT + WIDE - x) -- how far to the next lane
			local rough = ridge(x, z, 46, level)
			local height = 0.1 + math.abs(noise(x / 13, z / 13, 2)) * 1.1
			height += smooth((off - 30) / 45) * (1 + rough * 11)
			height += smooth((22 - wall) / 20) * (5 + rough * 13)
			-- Level ground for the depot, the showroom and the street.
			local flat = math.max(if x > 0 and x < 108 then smooth((z + 58) / 22) else 0, if x < 0 then smooth((z + 48) / 22) else 0, smooth((z - 6) / 12))
			-- The lane's own floor shows there, so the rock stays well under it.
			height += (-6 - height) * smooth(flat * 2.5)
			local material = stone(x, z, height)
			-- Rises gradually, because far-off terrain is drawn too roughly to
			-- keep to a narrow gap and would lie across the road.
			height = -8 + (height + 8) * smooth((off - 23) / 15)
			if off < 25 and z > finish then
				height = -36 -- under the road, out of the way of its reflections
			elseif flat < 0.1 and off > 34 and wall > 24 and math.abs(noise(x / 60, z / 60, 12)) < 0.06 then
				height, material = math.min(height, 0.6), Lava
			end
			for _, pit in pits do
				local deep = math.min(pit.from - z, z - pit.to) + noise(x / 9, z / 9, 6) * 4
				local inside = (if off < 25 then 1 else smooth((deep + 2) / 5)) * smooth((wall - 4) / 7)
				if pit.from > z and pit.to < z and inside > 0 then
					height += (HOLE + (if off < 25 then 0 else rough * 11) - height) * inside
					material = if material == Lava then Basalt else material
				end
			end
			return height, material
		end
	end,
	around = function(x, z)
		local outX = math.max(LEFT - x, x - RIGHT, 0)
		local out = math.max(outX, END - z, z - (STREET + 90))
		local rough = ridge(x, z, 210, 1)
		local height = 0.4 + math.abs(noise(x / 15, z / 15, 2)) * 1.6 + ridge(x, z, 60, 5) * 5 * smooth(out / 40)
		local free = out <= 0 -- a lane nobody has
		if free then
			height += ridge(x, z, 52, 8) ^ 2 * 15 * smooth((STREET - 50 - z) / 40)
		end
		height += smooth((out - 40) / 330) * (40 + rough * 190)
		-- The street runs on into the hills on both sides.
		local street = 1 - smooth((math.abs(z - (STREET + 24)) - 23) / 16)
		if outX < Config.HILLS + 12 then
			height += (-0.4 - height) * street
			if z > STREET - 2 and z < STREET + 46 then
				height = -6 -- the pavement shows instead
			end
		end
		if z > STREET - 14 and z < STREET + 60 and outX <= 0 then
			height = math.min(height, -0.3)
		end
		local cone, molten = volcano(x, z)
		if cone > math.max(height, 1) then
			height = cone
		else
			molten = false
		end
		local material = if molten then Lava else stone(x, z, height)
		if not molten and height < 13 and street < 0.05 and (not free or z < STREET - 60) and math.abs(noise(x / 150, z / 150, 21)) < 0.045 then
			height, material = 0.2, Lava
		end
		return height, material
	end,
}

local terrain = workspace.Terrain
local around = "" -- whose mountains are up
local lanes: { [number]: string } = {} -- what each lane's strip was sculpted as
local job = 0

function Land.has(theme: string): boolean
	return Shapes[theme] ~= nil
end

-- The top of the ground, for standing things on it.
function Land.top(theme: string, x: number, z: number): number
	local height = Shapes[theme].around(x, z)
	return height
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

type Piece = { x: number, z: number, wide: number, long: number, ground: Ground, middle: number }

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
	local bottom = (math.floor(low / CELL) - 2) * CELL
	local tall = math.ceil((high - bottom) / CELL) + 1
	local materials, filled = table.create(wide), table.create(wide)
	for i = 1, wide do
		local top, kind = tops[i], kinds[i]
		local layers, amounts = table.create(tall), table.create(tall)
		for j = 1, tall do
			local y = bottom + (j - 1) * CELL
			local row, amount = table.create(long), table.create(long)
			for k = 1, long do
				local full = math.clamp((top[k] - y) / CELL, 0, 1)
				amount[k] = full
				row[k] = if full > 0 then kind[k] else Air
			end
			layers[j], amounts[j] = row, amount
		end
		materials[i], filled[i] = layers, amounts
	end
	local corner = Vector3.new(piece.x, bottom, piece.z)
	terrain:WriteVoxels(Region3.new(corner, corner + Vector3.new(wide, tall, long) * CELL), CELL, materials, filled)
end

local function wipe(x1: number, x2: number, z1: number, z2: number)
	terrain:FillBlock(CFrame.new((x1 + x2) / 2, 200, (z1 + z2) / 2), Vector3.new(x2 - x1, 600, z2 - z1), Air)
end

local function pieces(list: { Piece }, x1: number, x2: number, z1: number, z2: number, ground: Ground, middle: number)
	local step = CHUNK * CELL
	for x = x1, x2 - 1, step do
		for z = z1, z2 - 1, step do
			table.insert(list, { x = x, z = z, wide = math.ceil((math.min(x + step, x2) - x) / CELL), long = math.ceil((math.min(z + step, z2) - z) / CELL), ground = ground, middle = middle })
		end
	end
end

-- Lanes start and end on odd studs, so strips are cut where the cells are.
local function snap(value: number): number
	return math.round(value / CELL) * CELL
end

-- `themes` is each lane's level by lane number, or 0 for a free one. Nearest
-- pieces to `middle` come first; it stops early if it is asked for again.
function Land.show(theme: string, levels: { number }, middle: number)
	job += 1
	local mine = job
	local shape = Shapes[theme]
	local list: { Piece } = {}
	local top, bottom = snap(STREET), snap(END)
	if around ~= theme then
		terrain:Clear()
		flows:ClearAllChildren()
		around = ""
		table.clear(lanes)
	end
	for index, level in levels do
		local own = Shapes[if level > 0 then Levels.list[level].theme else ""]
		local wanted = if own then `level {level}` elseif level == 0 and shape then `free {theme}` else "none"
		if lanes[index] ~= wanted then
			local road = (index - 1) * WIDE
			local x1, x2 = snap(road + LEFT), snap(road + LEFT + WIDE)
			if lanes[index] then
				wipe(x1, x2, bottom, top)
			end
			lanes[index] = "unfinished"
			if wanted ~= "none" then
				pieces(list, x1, x2, bottom, top, if own then own.beside(level) else (shape :: Shape).around, if own then road else 0)
			end
		end
	end
	if shape and around ~= theme then
		local x1, x2 = snap(LEFT), snap(RIGHT)
		pieces(list, x1, x2, top, top + 320, shape.around, 0)
		pieces(list, x1 - 420, x1, bottom, top + 320, shape.around, 0)
		pieces(list, x2, x2 + 420, bottom, top + 320, shape.around, 0)
		pieces(list, x1 - 420, x2 + 420, bottom - 800, bottom, shape.around, 0)
	end
	for _, any in Shapes do
		for material, color in any.colors do
			terrain:SetMaterialColor(material, color)
		end
	end
	local eye = Vector3.new(middle, 0, -100)
	local function far(piece: Piece): number
		return (Vector3.new(piece.x + 64, 0, piece.z + 64) - eye).Magnitude
	end
	table.sort(list, function(a, b)
		return far(a) < far(b)
	end)
	local started = os.clock()
	for _, piece in list do
		sculpt(piece)
		if os.clock() - started > BUDGET then
			task.wait()
			if job ~= mine then
				-- Whatever was half done is done again by the newer call.
				return
			end
			started = os.clock()
		end
	end
	if around ~= theme then
		pour(theme)
	end
	around = theme
	for index, level in levels do
		local own = Shapes[if level > 0 then Levels.list[level].theme else ""]
		lanes[index] = if own then `level {level}` elseif level == 0 and shape then `free {theme}` else "none"
	end
end
return Land
