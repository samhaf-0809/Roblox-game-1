--!strict
-- The sky of the space levels: planets, stars, comets, shooting stars, and the black hole
-- that lights the last level. Only this player's screen has it, always over the end of the
-- road they are on, so there is only ever one of each. It is a small sky that goes along
-- with the camera: slower computers leave out things that are really far away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Layout = require(Shared:WaitForChild("Layout"))
local Props = require(Shared:WaitForChild("Props"))
local Themes = require(Shared:WaitForChild("Themes"))

local rgb = Color3.fromRGB
local Smooth, Neon = Enum.Material.SmoothPlastic, Enum.Material.Neon
local Ball, Cylinder = Enum.PartType.Ball, Enum.PartType.Cylinder
local WHITE = Color3.new(1, 1, 1)
local AHEAD, SCALE = -2000, 1500 -- how far off the planets seem, and what their places are a share of
local DOME = 2300 -- the stars are this far away, all round
local SHRINK = 0.23 -- how much of that size and distance everything really has
local STARS, COMETS, SPARKS = 220, 3, 10
local WEDGES = 48 -- in each ring of light

local Space = {}

type Mover = (seconds: number) -> ()

local folder: Folder? = nil
local facing = CFrame.identity
-- Everything in it, and where that is around the camera.
local parts: { BasePart } = {}
local places: { CFrame } = {}
local movers: { Mover } = {}
local random = Random.new()

local function thing(size: Vector3, at: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType): Part
	local p = Props.prop(size * SHRINK, CFrame.identity, color, material, shape)
	p.CastShadow = false
	table.insert(parts, p)
	table.insert(places, at.Rotation + at.Position * SHRINK)
	return p
end

-- Moves the last thing added, or the one with this number.
local function put(index: number, at: CFrame)
	places[index] = at.Rotation + at.Position * SHRINK
end

-- Points spread evenly over a ball.
local function spread(i: number, count: number): Vector3
	local y = 1 - 2 * (i - 0.5) / count
	local out = math.sqrt(1 - y * y)
	return Vector3.new(math.cos(i * 2.4) * out, y, math.sin(i * 2.4) * out)
end

local function planet(p: Themes.Planet)
	local at = CFrame.new(p.x * SCALE, p.y * SCALE, AHEAD) * CFrame.Angles(0.45, 0, 0.3) -- turned, so a ring shows
	thing(Vector3.one * p.size, at, p.color, Smooth, Ball)
	if p.spots then
		for i = 1, 9 do
			local across = 0.36 + i % 3 * 0.11
			thing(Vector3.one * p.size * across, at + spread(i, 9) * p.size * (0.52 - across / 2), p.spots, Smooth, Ball)
		end
	end
	if p.ring then
		thing(Vector3.new(p.size * 0.02, p.size * 1.9, p.size * 1.9), at * CFrame.Angles(0, 0, math.pi / 2), p.ring, Smooth, Cylinder).Transparency = 0.25
	end
end

-- A flat ring of light round `at`, facing along its Z axis, that fades smoothly from its
-- inner edge to its outer one. It is made of thin wedges: only a beam can fade along itself.
local function disc(at: CFrame, inner: number, outer: number, color: ColorSequence, fade: NumberSequence)
	local middle = thing(Vector3.one, at, WHITE, Smooth, Ball)
	middle.Transparency = 1
	local wide = 2 * math.tan(math.pi / WEDGES) * SHRINK
	for i = 1, WEDGES do
		local turn = CFrame.Angles(0, 0, i / WEDGES * math.pi * 2)
		local from, to = Instance.new("Attachment"), Instance.new("Attachment")
		-- A beam runs along X here, and is as wide as Y.
		from.CFrame = turn * CFrame.new(inner * SHRINK, 0, 0)
		to.CFrame = turn * CFrame.new(outer * SHRINK, 0, 0)
		from.Parent, to.Parent = middle, middle
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = from, to
		beam.Width0, beam.Width1 = inner * wide, outer * wide
		beam.Color, beam.Transparency = color, fade
		beam.LightEmission, beam.LightInfluence, beam.Segments = 1, 0, 16
		beam.Brightness = 2.2
		beam.Parent = middle
	end
end

local function fades(points: { { number } }): NumberSequence
	local keys = {}
	for _, point in points do
		table.insert(keys, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keys)
end

-- A black ball with light bent all the way round it, and a flat ring of burning gas that
-- passes in front. Lumps in the gas go round.
local function blackHole(p: Themes.Planet)
	local place = Vector3.new(p.x * SCALE, p.y * SCALE, AHEAD)
	local at = CFrame.lookAt(place, Vector3.new(0, 20, -200))
	local ring = p.ring or WHITE
	local burning = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 246, 214)), ColorSequenceKeypoint.new(0.35, rgb(255, 200, 84)), ColorSequenceKeypoint.new(1, ring) })
	thing(Vector3.one * p.size, at, p.color, Neon, Ball)
	-- In front of the ball and starting inside its edge, so that is soft too.
	disc(at * CFrame.new(0, 0, -p.size * 0.3), p.size * 0.4, p.size * 1.4, burning, fades({ { 0, 1 }, { 0.09, 0 }, { 0.2, 0.1 }, { 0.34, 0.6 }, { 0.6, 0.88 }, { 1, 1 } }))
	local flat = at * CFrame.Angles(0.11, 0, 0.12)
	disc(flat * CFrame.Angles(math.pi / 2, 0, 0), p.size * 0.62, p.size * 1.95, burning, fades({ { 0, 1 }, { 0.12, 0 }, { 0.45, 0.05 }, { 0.75, 0.6 }, { 1, 1 } }))
	for i = 1, SPARKS do
		local out = p.size * (1.2 + i / SPARKS * 0.65)
		thing(Vector3.one * p.size * (0.015 + i % 3 * 0.008), flat, WHITE, Neon, Ball)
		local lump = #parts
		local start, speed = i * 2.4, 0.5 * (p.size * 1.2 / out) ^ 1.5 -- the nearer ones go faster
		table.insert(movers, function(seconds)
			put(lump, flat * CFrame.Angles(0, start + seconds * speed, 0) * CFrame.new(out, 0, 0))
		end)
	end
end

-- A bright head with a tail that fades out behind it, along +Z.
local function streak(size: number, tail: number, color: Color3)
	local head = thing(Vector3.one * size, CFrame.identity, color:Lerp(WHITE, 0.6), Neon, Ball)
	local from, to = Instance.new("Attachment"), Instance.new("Attachment")
	to.Position = Vector3.new(0, 0, tail * SHRINK)
	from.Parent, to.Parent = head, head
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	beam.FaceCamera = true
	beam.Width0, beam.Width1 = size * SHRINK, size * SHRINK * 0.15
	beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.5), color)
	beam.Transparency = NumberSequence.new(0.1, 1)
	beam.LightEmission, beam.LightInfluence, beam.Segments = 1, 0, 1
	beam.Parent = head
end

local TAILS = { rgb(120, 220, 255), rgb(150, 255, 200), rgb(255, 190, 120) }

local function comet(index: number)
	streak(24, 460, TAILS[index])
	local head = #parts
	local long = 70 + index * 17 -- seconds to cross
	local way = if index % 2 == 0 then -1 else 1
	local high = 500 + index * 260
	table.insert(movers, function(seconds)
		local share = (seconds / long + index * 0.37) % 1
		local x = way * (share * 2 - 1) * 2400
		local now = Vector3.new(x, high + 260 * math.sin(share * math.pi), AHEAD)
		local slope = way * 260 * math.pi * math.cos(share * math.pi) / 4800
		put(head, CFrame.lookAt(now, now + Vector3.new(way, slope * way, 0)))
	end)
end

-- A shooting star waits out of sight, then crosses part of the sky.
local function shooter()
	streak(9, 420, WHITE)
	local head = #parts
	local starts, took = 0, 0
	local from, along = Vector3.zero, Vector3.xAxis
	table.insert(movers, function(seconds)
		if seconds > starts + took then
			starts, took = seconds + random:NextNumber(0.6, 4), random:NextNumber(0.5, 0.9)
			from = Vector3.new(random:NextNumber(-1500, 1500), random:NextNumber(900, 1700), AHEAD)
			along = Vector3.new(if random:NextNumber() < 0.5 then -1 else 1, -random:NextNumber(0.25, 0.8), 0).Unit
		end
		if seconds < starts then
			put(head, CFrame.new(0, -4000, 0))
		else
			put(head, CFrame.lookAlong(from + along * (seconds - starts) * 1500, along))
		end
	end)
end

-- `far` is true on the far side of the shared road, where everything faces the other way.
function Space.show(planets: { Themes.Planet }?, far: boolean)
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(movers)
	table.clear(parts)
	table.clear(places)
	if not planets then
		return
	end
	local made = Instance.new("Folder")
	made.Name = "Space"
	facing = Layout.sides[if far then 2 else 1].Rotation
	Props.into(CFrame.identity, made)
	for _, each in planets do
		if each.hole then
			blackHole(each)
		else
			planet(each)
		end
	end
	local colors = { WHITE, rgb(190, 220, 255), rgb(255, 230, 180), WHITE }
	local scatter = Random.new(8) -- the same stars every time
	for i = 1, STARS do
		local up, turn = scatter:NextNumber(0.08, 1), scatter:NextNumber(0, math.pi * 2)
		local out = math.sqrt(1 - up * up)
		local size = if i % 9 == 0 then 15 else 6 + i % 4
		thing(Vector3.one * size, CFrame.new(Vector3.new(math.cos(turn) * out, up, math.sin(turn) * out) * DOME), colors[i % 4 + 1], Neon, Ball)
	end
	for index = 1, COMETS do
		comet(index)
	end
	for _ = 1, 2 do
		shooter()
	end
	made.Parent = workspace
	folder = made
end

RunService.RenderStepped:Connect(function()
	if not folder then
		return
	end
	local now = os.clock()
	for _, move in movers do
		move(now)
	end
	local middle = facing + workspace.CurrentCamera.CFrame.Position
	local at = table.create(#places)
	for index, place in places do
		at[index] = middle * place
	end
	workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
end)

return Space
