--!strict
-- What each vehicle looks like, as a list of parts around the middle of its
-- floor. The server builds the real thing from it and the shop draws icons.
local Meshes = require(script.Parent:WaitForChild("VehicleMeshes"))
local Parts = require(script.Parent:WaitForChild("VehicleParts"))
local Vehicles = require(script.Parent:WaitForChild("Vehicles"))

export type Piece = {
	name: string,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType,
	solid: boolean, -- cargo bumps into it
	clear: number,
}
type Build = {
	solid: (name: string, size: Vector3, at: Vector3 | CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?) -> Piece,
	trim: (size: Vector3, at: Vector3 | CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?) -> Piece,
	bar: (from: Vector3, to: Vector3, thick: number, color: Color3, material: Enum.Material?) -> Piece,
	W: number, L: number, front: number, back: number, wall: number, bed: number, bedLong: number, bedMid: number,
	paint: Color3, dark: Color3, wheel: number, drop: number, rack: { from: number, to: number, height: number }?,
}

local rgb, v = Color3.fromRGB, Vector3.new
local Smooth, Metal, Wood, Planks, Glass, Neon, Rust, Fabric = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Glass, Enum.Material.Neon, Enum.Material.CorrodedMetal, Enum.Material.Fabric
local Block, Ball, Cylinder, Wedge = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder, Enum.PartType.Wedge
local cream, ink, chrome, tyre = rgb(255, 244, 222), rgb(44, 36, 58), rgb(206, 214, 226), rgb(30, 30, 34)
local lamp, tail, glassy, plank, plank2, rust = rgb(255, 250, 214), rgb(255, 60, 50), rgb(170, 226, 250), rgb(176, 124, 78), rgb(158, 108, 66), rgb(150, 82, 48)
local GOLD, DARK_GOLD = rgb(255, 196, 46), rgb(206, 142, 20)
local TOP = 0.5 -- the floor's surface

local PAINT: { [string]: { Color3 } } = {
	bicycle = { rgb(70, 206, 156), rgb(44, 150, 112) },
	saloon = { rgb(226, 202, 118), rgb(180, 156, 84) },
	pickup = { rgb(250, 108, 36), rgb(196, 76, 24) },
	van = { rgb(38, 122, 240), rgb(26, 84, 180) },
	truck = { rgb(214, 44, 50), rgb(150, 28, 38) },
	raft = { rgb(168, 112, 66), rgb(132, 84, 50) },
	speedboat = { rgb(255, 255, 255), rgb(236, 40, 84) },
	ship = { rgb(38, 74, 138), rgb(196, 52, 46) },
	monster = { rgb(120, 206, 30), rgb(66, 40, 110) },
	hovercraft = { rgb(255, 150, 40), rgb(240, 240, 246) },
	buggy = { rgb(236, 240, 248), rgb(255, 150, 50) },
	shuttle = { rgb(248, 250, 255), rgb(236, 50, 70) },
	freighter = { rgb(116, 84, 226), rgb(66, 46, 140) },
	trolley = { rgb(214, 222, 234), rgb(255, 54, 84) },
	pirate = { rgb(150, 88, 46), rgb(96, 52, 30) },
	hover = { rgb(18, 150, 176), rgb(255, 122, 36) },
}

-- Walls round the cargo space, with a light rail along the top.
local function walls(b: Build, color: Color3, rail: Color3, material: Enum.Material?)
	for _, x in { -b.W / 2 + 0.25, b.W / 2 - 0.25 } do
		b.solid("Side", v(0.5, b.wall, b.bedLong), v(x, TOP + b.wall / 2, b.bedMid), color, material)
		b.trim(v(0.7, 0.3, b.bedLong), v(x, TOP + b.wall, b.bedMid), rail, material)
	end
	b.solid("Tailgate", v(b.W - 1, b.wall, 0.5), v(0, TOP + b.wall / 2, b.back - 0.25), color, material)
	b.trim(v(b.W, 0.3, 0.7), v(0, TOP + b.wall, b.back - 0.25), rail, material)
end

local function planks(b: Build)
	local count = math.floor((b.W - 1) / 2)
	for i = 1, count do
		b.trim(v(1.9, 0.08, b.bedLong - 0.6), v((i - (count + 1) / 2) * 2, TOP + 0.02, b.bedMid), if i % 2 == 0 then plank else plank2, Planks)
	end
end

-- A cab with a bonnet: `hood` and `roof` are heights above the floor, `nose` and
-- `roofAt` distances from the front. You can see in through the sides.
local function cab(b: Build, c: { hood: number, nose: number, roof: number, roofAt: number, narrow: number? })
	local W, front = b.W, b.front
	local noseW = W - (c.narrow or 0)
	b.solid("Bonnet", v(noseW, c.hood, c.nose), v(0, TOP + c.hood / 2, front + c.nose / 2), b.paint)
	b.trim(v(noseW * 0.6, c.hood * 0.5, 0.2), v(0, TOP + c.hood * 0.55, front - 0.05), ink)
	b.trim(v(noseW * 0.55, 0.2, 0.3), v(0, TOP + c.hood * 0.55, front - 0.1), chrome, Metal)
	b.solid("CabBack", v(W, c.roof, 0.5), v(0, TOP + c.roof / 2, b.bed - 0.25), b.dark)
	b.trim(v(W * 0.55, c.roof * 0.3, 0.56), v(0, TOP + c.roof * 0.72, b.bed - 0.25), glassy, Glass)
	b.solid("Roof", v(W, 0.5, b.bed - front - c.roofAt), v(0, TOP + c.roof + 0.25, (b.bed + front + c.roofAt) / 2), b.paint)
	local doorLong = b.bed - front - c.nose
	for _, x in { -1, 1 } do
		local side = x * (W / 2 - 0.25)
		b.solid("Door", v(0.5, c.hood, doorLong), v(side, TOP + c.hood / 2, front + c.nose + doorLong / 2), b.paint)
		b.trim(v(0.12, 0.25, 0.9), v(x * (W / 2 + 0.05), TOP + c.hood * 0.7, b.bed - 1.4), chrome, Metal)
		b.trim(v(0.4, 1.1, 0.8), v(x * (W / 2 + 0.6), TOP + c.hood + 0.8, front + c.nose + 0.5), ink)
		b.bar(v(side, TOP + c.hood, front + c.nose), v(side, TOP + c.roof, front + c.roofAt), 0.4, b.paint)
		b.trim(Vector3.one * 1.3, v(x * (noseW / 2 - 1), TOP + c.hood * 0.6, front - 0.05), lamp, Neon, Ball)
		b.trim(v(0.8, 0.7, 0.2), v(x * (W / 2 - 0.7), TOP + 0.7, b.back + 0.05), tail, Neon)
	end
	local low, high = v(0, TOP + c.hood, front + c.nose), v(0, TOP + c.roof, front + c.roofAt)
	b.trim(v(W - 0.9, 0.12, (high - low).Magnitude), CFrame.lookAt((low + high) / 2, high), glassy, Glass).clear = 0.6
	b.trim(v(noseW + 0.4, 0.7, 0.7), v(0, -b.drop, front - 0.2), chrome, Metal)
	b.trim(v(W + 0.4, 0.7, 0.7), v(0, 0, b.back + 0.2), chrome, Metal)
	b.trim(v(2.6, 0.9, 0.12), v(0, TOP + 0.7, b.back + 0.03), cream)
end

local LOOK: { [string]: (Build) -> () } = {
	bicycle = function(b)
		b.solid("Floor", v(b.W, 0.4, b.bedLong), v(0, TOP - 0.2, b.bedMid), plank2, Planks)
		walls(b, plank, plank2, Planks)
		b.solid("CrateFront", v(b.W, b.wall, 0.5), v(0, TOP + b.wall / 2, b.bed + 0.25), plank, Planks)
		for _, x in { -b.W / 2 - 0.02, b.W / 2 + 0.02 } do
			for _, z in { b.bed + 0.5, b.back - 0.5 } do
				b.trim(v(0.12, b.wall + 0.2, 0.5), v(x, TOP + b.wall / 2, z), chrome, Metal)
			end
		end
		local rear, fore, big = v(0, -0.35, b.front + 7.25), v(0, -0.35, b.front + 2.05), 4.1
		local crank, saddle, head = v(0, -0.65, b.front + 5), v(0, 1.9, b.front + 5.9), v(0, 2.2, b.front + 2.9)
		for _, line in { { rear, crank }, { rear, saddle }, { crank, saddle }, { crank, head }, { saddle, head }, { fore, head } } do
			b.bar(line[1], line[2], 0.32, b.paint, Metal)
		end
		b.bar(crank, v(0, -0.2, b.bed), 0.25, chrome, Metal)
		b.trim(v(0.35, big, big), rear, tyre, Enum.Material.Rubber, Cylinder)
		b.trim(v(0.4, big * 0.8, big * 0.8), rear, chrome, Metal, Cylinder)
		b.trim(v(0.7, 1, 1), crank, chrome, Metal, Cylinder)
		b.trim(v(1.5, 0.25, 0.6), crank + v(0, -0.5, 0), ink)
		b.trim(v(1.1, 0.35, 1.6), saddle + v(0, 0.2, 0.2), rgb(110, 66, 42), Fabric)
		b.bar(head, head + v(0, 0.9, 0.2), 0.28, chrome, Metal)
		b.trim(v(3.2, 0.26, 0.26), head + v(0, 0.95, 0.2), chrome, Metal)
		for _, x in { -1.5, 1.5 } do
			b.trim(v(0.7, 0.4, 0.4), head + v(x, 0.95, 0.35), b.dark)
		end
		b.trim(Vector3.one * 0.5, head + v(0.8, 1.2, 0.2), rgb(255, 204, 60), Metal, Ball)
		-- A wicker basket and a lamp that is mostly tape.
		b.trim(v(1.9, 1.1, 1.3), head + v(0, 0.2, -1), rgb(206, 156, 92), Planks)
		b.trim(Vector3.one * 0.7, head + v(0, -0.6, -0.7), lamp, Neon, Ball)
		b.trim(v(0.14, 4.4, 0.14), v(b.W / 2 - 0.2, TOP + 2.2, b.back - 0.3), chrome, Metal)
		b.trim(v(0.1, 1, 1.6), v(b.W / 2 - 0.2, TOP + 3.9, b.back - 1.1), rgb(255, 120, 30), Fabric)
	end,

	saloon = function(b)
		local W, front = b.W, b.front
		walls(b, b.paint, b.dark)
		cab(b, { hood = 1.8, nose = 6, roof = 3.5, roofAt = 7.6 })
		-- One door came from a different car.
		b.trim(v(0.12, 1.7, 4), v(W / 2 + 0.03, TOP + 0.9, front + 9), rgb(104, 176, 216))
		b.trim(v(2.6, 0.16, 1.8), v(1.6, TOP + 1.8, front + 2.4), rust, Rust)
		-- The roof rack, which holds cargo too.
		local rack = b.rack :: { from: number, to: number, height: number }
		local long, middle = rack.to - rack.from, front + (rack.from + rack.to) / 2
		b.solid("Rack", v(W - 1, 0.3, long), v(0, rack.height - 0.15, middle), chrome, Metal)
		for _, x in { -1, 1 } do
			b.solid("Rail", v(0.3, 1.3, long), v(x * (W / 2 - 0.6), rack.height + 0.65, middle), chrome, Metal)
			b.solid("Rail", v(W - 1, 1.3, 0.3), v(0, rack.height + 0.65, middle + x * (long / 2 - 0.15)), chrome, Metal)
		end
	end,

	pickup = function(b)
		walls(b, b.paint, chrome)
		planks(b)
		cab(b, { hood = 2.1, nose = 5.1, roof = 4.4, roofAt = 6.6 })
		for i = -2, 2 do
			b.trim(Vector3.one * 0.6, v(i * 1.4, TOP + 5, b.front + 7), rgb(255, 200, 60), Neon, Ball)
		end
	end,

	van = function(b)
		walls(b, b.paint, cream)
		planks(b)
		cab(b, { hood = 2.6, nose = 4.6, roof = 5.4, roofAt = 7.2 })
		for _, x in { -1, 1 } do
			b.trim(v(0.1, 0.5, b.L - 0.4), v(x * (b.W / 2 + 0.03), TOP + 1.4, 0), cream)
		end
	end,

	truck = function(b)
		local W, front = b.W, b.front
		walls(b, plank, plank2, Planks)
		planks(b)
		-- Ribs down the sides of the bed.
		for i = 1, math.floor(b.bedLong / 3) do
			for _, x in { -1, 1 } do
				b.trim(v(0.2, b.wall, 0.4), v(x * (W / 2 + 0.05), TOP + b.wall / 2, b.bed + i * 3 - 1), b.paint)
			end
		end
		cab(b, { hood = 2, nose = 7.4, roof = 5.8, roofAt = 8.8, narrow = 3.4 })
		for _, x in { -1, 1 } do
			b.trim(v(8.5, 0.8, 0.8), CFrame.new(x * (W / 2 - 0.6), TOP + 4.6, b.bed - 1) * CFrame.Angles(0, 0, math.pi / 2), chrome, Metal, Cylinder)
			b.trim(v(1.6, 1.4, 3), v(x * (W / 2 - 1), -1, front + 10), chrome, Metal)
		end
		b.trim(v(W * 0.5, 0.8, b.L - 2), v(0, -0.8, 1), ink, Metal)
		for i = -2, 2 do
			b.trim(Vector3.one * 0.6, v(i * 1.8, TOP + 6.5, front + 9.4), rgb(255, 170, 40), Neon, Ball)
		end
	end,

	raft = function(b)
		local W, front = b.W, b.front
		for i = 0, 5 do
			local x = (i - 2.5) * (W / 6)
			b.trim(v(b.L + (i % 3) * 0.7, W / 6, W / 6), CFrame.new(x, TOP - W / 12, 0) * CFrame.Angles(0, math.pi / 2, 0), if i % 2 == 0 then b.paint else b.dark, Wood, Cylinder)
		end
		walls(b, plank, plank2, Planks)
		for _, z in { b.bed - 0.6, b.bedMid, b.back - 1 } do
			b.trim(v(W + 0.3, 0.3, 0.7), v(0, TOP + 0.03, z), rgb(226, 206, 160), Fabric)
		end
		b.solid("CrateFront", v(W, b.wall, 0.4), v(0, TOP + b.wall / 2, b.bed + 0.2), plank, Planks)
		b.solid("Stool", v(2, 1, 1.6), v(0, TOP + 0.5, front + 3), rgb(206, 156, 92), Planks)
		-- A pirate flag, and barrels to help it float.
		b.trim(v(0.35, 9, 0.35), v(W / 2 - 0.7, TOP + 4.5, b.bed - 0.6), plank2, Wood)
		b.trim(v(0.12, 2.2, 3.4), v(W / 2 - 0.7, TOP + 7.6, b.bed + 1.2), ink, Fabric)
		b.trim(Vector3.one * 1.1, v(W / 2 - 0.7, TOP + 7.8, b.bed + 1.2), cream, Smooth, Ball)
		for _, x in { -1, 1 } do
			for _, z in { front + 2.6, b.back - 2.6 } do
				b.trim(v(3.6, 2.6, 2.6), CFrame.new(x * (W / 2 + 0.8), -1.3, z) * CFrame.Angles(0, math.pi / 2, 0), if z < 0 then rgb(236, 80, 60) else rgb(40, 140, 220), Metal, Cylinder)
			end
		end
		b.trim(Vector3.one, v(-W / 2 + 0.8, TOP + 0.9, front + 0.9), lamp, Neon, Ball)
	end,

	speedboat = function(b)
		local W, front = b.W, b.front
		local red = b.dark
		walls(b, b.paint, red)
		planks(b)
		-- A square turned on its corner makes the pointed bow.
		local nose = W / math.sqrt(2)
		b.trim(v(nose, 1.8, nose), CFrame.new(0, TOP + 0.4, front + 1.4) * CFrame.Angles(0, math.pi / 4, 0), b.paint)
		b.trim(v(nose - 0.8, 0.2, nose - 0.8), CFrame.new(0, TOP + 1.36, front + 1.4) * CFrame.Angles(0, math.pi / 4, 0), red)
		b.trim(v(nose, 2.4, nose), CFrame.new(0, -1.5, front + 1.9) * CFrame.Angles(0, math.pi / 4, 0), red)
		b.trim(v(W, 2.4, b.L - 2), v(0, -1.5, 1), red)
		for _, x in { -1, 1 } do
			b.solid("Gunwale", v(0.5, 1.8, 8), v(x * (W / 2 - 0.25), TOP + 0.9, front + 5.4), b.paint)
			b.trim(v(0.12, 0.5, b.L - 3), v(x * (W / 2 + 0.05), TOP + 0.4, 1), rgb(24, 162, 255))
			-- Two outboard motors.
			b.trim(v(1.5, 2, 1.6), v(x * 1.8, TOP + 1.7, b.back + 0.9), ink)
			b.trim(v(1.6, 0.4, 1.7), v(x * 1.8, TOP + 2.2, b.back + 0.9), red)
			b.trim(v(0.5, 3, 0.7), v(x * 1.8, TOP - 0.8, b.back + 1), chrome, Metal)
		end
		b.solid("Dash", v(W - 1, 1.6, 0.8), v(0, TOP + 0.8, front + 4.8), ink)
		b.trim(v(W - 1.4, 2, 0.14), CFrame.new(0, TOP + 2.5, front + 4.7) * CFrame.Angles(0.45, 0, 0), rgb(120, 210, 250), Glass).clear = 0.45
		b.solid("CabBack", v(W - 1, 2.8, 0.6), v(0, TOP + 1.4, b.bed - 0.3), red)
		b.trim(Vector3.one * 0.8, v(-1.6, TOP + 1.6, front - 2.4), lamp, Neon, Ball)
		b.trim(Vector3.one * 0.8, v(1.6, TOP + 1.6, front - 2.4), lamp, Neon, Ball)
	end,

	ship = function(b)
		local W, front = b.W, b.front
		walls(b, b.paint, cream)
		planks(b)
		local nose = W / math.sqrt(2)
		b.trim(v(nose, 3.2, nose), CFrame.new(0, TOP + 1, front + 1.6) * CFrame.Angles(0, math.pi / 4, 0), b.paint)
		b.trim(v(nose + 0.2, 0.4, nose + 0.2), CFrame.new(0, TOP + 2.7, front + 1.6) * CFrame.Angles(0, math.pi / 4, 0), cream)
		b.trim(v(nose, 2.4, nose), CFrame.new(0, -1.6, front + 2) * CFrame.Angles(0, math.pi / 4, 0), b.dark)
		b.trim(v(W, 2.4, b.L - 2), v(0, -1.6, 1), b.dark)
		-- The wheelhouse.
		b.solid("House", v(W - 1.6, 2.2, 7), v(0, TOP + 1.1, b.bed - 3.6), cream)
		for _, x in { -1, 1 } do
			b.solid("Gunwale", v(0.5, 2.4, 9), v(x * (W / 2 - 0.25), TOP + 1.2, front + 5), b.paint)
			for _, z in { b.bed - 6.8, b.bed - 0.5 } do
				b.solid("Pillar", v(0.6, 5, 0.6), v(x * (W / 2 - 1.2), TOP + 4.6, z), cream)
			end
			b.trim(v(0.3, 2.2, 2.2), v(x * (W / 2 + 0.1), TOP + 0.6, b.bedMid), rgb(255, 122, 48), Smooth, Cylinder)
			b.trim(v(0.36, 1.2, 1.2), v(x * (W / 2 + 0.1), TOP + 0.6, b.bedMid), cream, Smooth, Cylinder)
			b.trim(Vector3.one, v(x * 2.4, TOP + 2.6, front - 1.2), lamp, Neon, Ball)
		end
		b.solid("CabBack", v(W - 1.6, 5, 0.4), v(0, TOP + 4.6, b.bed - 0.3), cream)
		b.trim(v(5, 1.8, 0.5), v(0, TOP + 5.2, b.bed - 0.3), glassy, Glass)
		b.trim(v(W - 3, 2.6, 0.14), v(0, TOP + 5.2, b.bed - 6.8), glassy, Glass).clear = 0.6
		b.solid("Roof", v(W - 0.8, 0.5, 7.6), v(0, TOP + 7.2, b.bed - 3.6), b.dark)
		b.trim(v(3, 2, 2), CFrame.new(1.8, TOP + 8.8, b.bed - 2.4) * CFrame.Angles(0, 0, math.pi / 2), b.dark, Metal, Cylinder)
		b.trim(v(0.7, 2.04, 2.04), CFrame.new(1.8, TOP + 9.4, b.bed - 2.4) * CFrame.Angles(0, 0, math.pi / 2), ink, Metal, Cylinder)
		b.trim(v(0.25, 4, 0.25), v(-2.4, TOP + 9.4, b.bed - 3), chrome, Metal)
		b.trim(Vector3.one * 0.8, v(-2.4, TOP + 11.4, b.bed - 3), tail, Neon, Ball)
	end,

	monster = function(b)
		local W, front = b.W, b.front
		local yellow, orange, red = rgb(255, 214, 50), rgb(255, 120, 30), rgb(236, 50, 60)
		walls(b, b.paint, b.dark)
		planks(b)
		cab(b, { hood = 2.4, nose = 5.8, roof = 4.6, roofAt = 7 })
		local hub = -1 - b.drop
		local axles = { front + 4.6, b.back - 5 }

		-- A lick of flame pointing back: two wedges that meet in a point.
		local function flame(x: number, y: number, z: number, long: number, tall: number, color: Color3)
			for _, up in { 1, -1 } do
				b.trim(v(0.12, tall / 2, long), CFrame.new(x, y + up * tall / 4, z + long / 2) * CFrame.Angles(0, math.pi, if up > 0 then 0 else math.pi), color, Smooth, Wedge)
			end
		end
		for _, x in { -1, 1 } do
			-- Dark arches behind the tyres, with the flames blowing back over them.
			for _, z in axles do
				b.trim(v(0.12, 2.3, 5.2), v(x * (W / 2 + 0.01), 0.65, z), ink)
				for _, way in { -1, 1 } do
					b.trim(v(0.12, 2.3, 1.9), CFrame.new(x * (W / 2 + 0.01), 0.65, z + way * 3.55) * CFrame.Angles(0, if way > 0 then math.pi else 0, 0), ink, Smooth, Wedge)
				end
			end
			local side = x * (W / 2 + 0.07)
			b.trim(v(0.12, 1.3, 1.6), v(side, TOP + 1.65, front + 0.85), orange)
			flame(side, TOP + 1.95, front + 1.65, 7.2, 0.7, orange)
			flame(side, TOP + 1.3, front + 1.65, 4.6, 0.6, orange)
			flame(side + x * 0.05, TOP + 1.65, front + 0.3, 4.8, 0.7, yellow)
			flame(side, TOP + b.wall * 0.66, b.bed + 0.6, b.bedLong * 0.7, 1.3, orange)
			flame(side + x * 0.05, TOP + b.wall * 0.66, b.bed + 0.6, b.bedLong * 0.42, 0.7, yellow)

			-- The roll bar behind the cab, and a fat exhaust standing up each side of it.
			local post = x * (W / 2 - 0.5)
			b.bar(v(post, TOP + b.wall, b.bed + 0.4), v(post, TOP + 6.6, b.bed + 0.4), 0.5, chrome, Metal)
			b.bar(v(post, TOP + 6.6, b.bed + 0.4), v(post, TOP + b.wall, b.bed + 5), 0.5, chrome, Metal)
			local pipe = CFrame.new(x * (W / 2 + 0.6), TOP + 3.9, b.bed + 0.3) * CFrame.Angles(0, 0, math.pi / 2)
			b.trim(v(6.4, 0.9, 0.9), pipe, chrome, Metal, Cylinder)
			b.trim(v(6.5, 0.6, 0.6), pipe, ink, Smooth, Cylinder)

			-- The frame it stands on, with two springs and a pair of arms to each wheel.
			b.bar(v(x * 2.1, -1.5, front + 1.6), v(x * 2.1, -1.5, b.back - 1.6), 0.55, yellow)
			for _, z in axles do
				for _, away in { -1.3, 1.3 } do
					b.bar(v(x * 2.4, -0.6, z + away), v(x * 4.3, hub, z + away * 0.3), 0.75, red)
					b.bar(v(x * 2.8, -1.1, z + away * 1.05), v(x * 3.9, hub + 0.5, z + away * 0.5), 0.35, chrome, Metal)
				end
				local inward = if z < 0 then 4.6 else -4.6
				b.bar(v(x * 4, hub, z), v(x * 2.1, -1.6, z + inward), 0.4, yellow)
			end
			b.trim(v(0.9, 2, 1.1), v(x * 1.3, TOP + 3.2, front + 3), chrome, Metal)
		end
		for _, z in axles do
			b.trim(v(9.6, 0.8, 0.8), v(0, hub, z), chrome, Metal, Cylinder)
			b.trim(Vector3.one * 2, v(0, hub, z), ink, Smooth, Ball)
			b.trim(v(4.6, 0.5, 0.5), v(0, -1.5, z), yellow)
		end
		b.bar(v(0, hub + 0.2, axles[1]), v(0, hub + 0.2, axles[2]), 0.45, chrome, Metal)

		b.bar(v(-W / 2 + 0.5, TOP + 6.6, b.bed + 0.4), v(W / 2 - 0.5, TOP + 6.6, b.bed + 0.4), 0.5, chrome, Metal)
		for i = -1.5, 1.5 do
			local at = v(i * 2, TOP + 7.3, b.bed + 0.3)
			b.trim(v(0.9, 1.4, 1.4), CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0), ink, Smooth, Cylinder)
			b.trim(v(0.2, 1.1, 1.1), CFrame.new(at - v(0, 0, 0.5)) * CFrame.Angles(0, math.pi / 2, 0), lamp, Neon, Cylinder)
		end
		-- An engine too big for its bonnet.
		b.trim(v(3.4, 1.2, 2.8), v(0, TOP + 2.8, front + 3), ink, Metal)
		b.trim(v(2.2, 1, 2), v(0, TOP + 4.2, front + 3), red)
		b.trim(v(1.8, 0.6, 0.12), v(0, TOP + 4.25, front + 1.96), ink)

		-- Its face: a mouthful of teeth, and frowning over the headlamps.
		b.trim(v(W * 0.62, 1.5, 0.16), v(0, TOP + 1.05, front - 0.12), ink)
		for i = -2.5, 2.5 do
			for _, up in { 1, -1 } do
				for _, half in { 1, -1 } do
					b.trim(v(0.16, 0.6, 0.42), CFrame.new(i * 0.95 + half * 0.21, TOP + 1.05 + up * 0.44, front - 0.2) * CFrame.Angles(0, half * math.pi / 2, 0) * CFrame.Angles(if up > 0 then math.pi else 0, 0, 0), cream, Smooth, Wedge)
				end
			end
		end
		for _, x in { -1, 1 } do
			b.trim(v(2.6, 0.5, 0.5), CFrame.new(x * (W / 2 - 1.2), TOP + 2.25, front - 0.45) * CFrame.Angles(0, 0, x * 0.35), b.dark)
		end
	end,

	hovercraft = function(b)
		local W, front, L = b.W, b.front, b.L
		walls(b, b.paint, b.dark)
		planks(b)
		-- The fat black cushion it floats on.
		for _, x in { -1, 1 } do
			b.trim(v(L - 1, 3.4, 3.4), CFrame.new(x * (W / 2 - 0.4), -1.5, 0) * CFrame.Angles(0, math.pi / 2, 0), ink, Smooth, Cylinder)
			b.trim(Vector3.one * 3.4, v(x * (W / 2 - 0.4), -1.5, front + 0.5), ink, Smooth, Ball)
			b.solid("Gunwale", v(0.5, 2, b.bed - front), v(x * (W / 2 - 0.25), TOP + 1, (b.bed + front) / 2), b.paint)
			-- Fans up on posts behind each side, clear of the tailgate.
			local fan = v(x * (W / 2 - 2.6), TOP + b.wall + 3.4, b.back - 0.9)
			b.trim(v(1.7, 5.6, 5.6), CFrame.new(fan) * CFrame.Angles(0, math.pi / 2, 0), b.dark, Smooth, Cylinder)
			b.trim(v(1.76, 4.8, 4.8), CFrame.new(fan) * CFrame.Angles(0, math.pi / 2, 0), ink, Smooth, Cylinder)
			for i = 0, 1 do
				b.trim(v(0.7, 4.6, 1.9), CFrame.new(fan) * CFrame.Angles(0, 0, i * math.pi / 2 + 0.4), chrome, Metal)
			end
			b.bar(v(x * (W / 2 - 0.4), TOP + b.wall, b.back - 0.9), v(x * (W / 2 - 0.4), TOP + b.wall + 3, b.back - 0.9), 0.6, chrome, Metal)
			b.trim(Vector3.one, v(x * 3.6, TOP + 1, front - 0.6), lamp, Neon, Ball)
		end
		b.trim(v(3.4, W - 0.8, 3.4), CFrame.new(0, -1.5, front + 0.5) * CFrame.Angles(0, 0, 0), ink)
		b.solid("Bow", v(W - 1, 1.6, 0.6), v(0, TOP + 0.8, front + 0.3), b.paint)
		-- The cabin.
		b.solid("CabBack", v(W - 1.4, 5.4, 0.4), v(0, TOP + 2.7, b.bed - 0.25), b.dark)
		b.solid("Dash", v(W - 2, 2, 0.6), v(0, TOP + 1, front + 2.6), b.dark)
		b.trim(v(W - 2.2, 3, 0.14), CFrame.new(0, TOP + 3.6, front + 2.9) * CFrame.Angles(0.2, 0, 0), glassy, Glass).clear = 0.6
		b.solid("Roof", v(W - 1, 0.5, b.bed - front - 2.4), v(0, TOP + 5.6, (b.bed + front + 2.4) / 2), b.paint)
		b.trim(v(0.25, 2.6, 0.25), v(-3, TOP + 7, b.bed - 2), chrome, Metal)
		b.trim(Vector3.one * 0.8, v(-3, TOP + 8.4, b.bed - 2), tail, Neon, Ball)
	end,

	buggy = function(b)
		local W, front = b.W, b.front
		local foil = rgb(255, 200, 70)
		walls(b, b.paint, b.dark)
		planks(b)
		b.solid("CrateFront", v(W, b.wall, 0.4), v(0, TOP + b.wall / 2, b.bed + 0.2), b.paint)
		b.trim(v(W - 1.6, 0.9, b.L - 1), v(0, -0.6, 0), foil, Metal)
		b.solid("Bow", v(W - 1.6, 1, 2.2), v(0, TOP + 0.5, front + 1.3), b.paint)
		b.trim(v(W - 2.6, 0.5, 0.3), v(0, TOP + 0.5, front + 0.1), b.dark)
		b.solid("Stool", v(2.2, 0.8, 2), v(0, TOP + 0.4, front + 5), ink)
		b.solid("SeatBack", v(2.2, 2.4, 0.4), v(0, TOP + 1.6, front + 6.3), b.dark)
		-- The cage, open all round.
		for _, x in { -1, 1 } do
			local side = x * (W / 2 - 0.5)
			b.bar(v(side, TOP, front + 2.4), v(side, TOP + 4.6, front + 3.6), 0.35, chrome, Metal)
			b.bar(v(side, TOP + 4.6, front + 3.6), v(side, TOP + 4.6, b.bed), 0.35, chrome, Metal)
			b.bar(v(side, TOP + 4.6, b.bed), v(side, TOP, b.bed), 0.35, chrome, Metal)
			b.trim(Vector3.one * 1.1, v(x * 2, TOP + 0.9, front), lamp, Neon, Ball)
			b.trim(v(1.5, 0.5, 4.2), v(x * (W / 2 + 0.7), 1.5, front + 3), b.dark) -- mudguards
			b.trim(v(1.5, 0.5, 4.2), v(x * (W / 2 + 0.7), 1.5, b.back - 3), b.dark)
		end
		for _, z in { front + 3.6, b.bed } do
			b.bar(v(-W / 2 + 0.5, TOP + 4.6, z), v(W / 2 - 0.5, TOP + 4.6, z), 0.35, chrome, Metal)
		end
		-- A dish that talks to home, and a flag.
		b.trim(v(0.3, 2, 0.3), v(-1.8, TOP + 5.6, b.bed - 0.6), chrome, Metal)
		b.trim(v(0.4, 3.4, 3.4), CFrame.new(-1.8, TOP + 7, b.bed - 0.8) * CFrame.Angles(0, 0.5, 0) * CFrame.Angles(0, 0, 0.9), b.paint, Smooth, Cylinder)
		b.trim(Vector3.one * 0.7, v(-2.4, TOP + 7.6, b.bed - 1.2), tail, Neon, Ball)
		b.trim(v(0.2, 5, 0.2), v(W / 2 - 0.4, TOP + 2.5, b.back - 0.4), chrome, Metal)
		b.trim(v(0.1, 1.3, 2), v(W / 2 - 0.4, TOP + 4.3, b.back - 1.4), rgb(80, 200, 255), Fabric)
	end,

	shuttle = function(b)
		local W, front, L = b.W, b.front, b.L
		local red = b.dark
		walls(b, b.paint, red)
		planks(b)
		b.trim(v(W, 2, L - 3), v(0, -1.1, 1.5), ink)
		-- The nose gets narrower in steps, with a red tip.
		for i = 0, 3 do
			b.trim(v(W - i * 2.2, 3.6 - i * 0.6, 1.7), v(0, TOP - 0.1 - i * 0.2, front + 1.4 - i * 1.6), if i == 3 then red else b.paint)
		end
		for _, x in { -1, 1 } do
			b.solid("Gunwale", v(0.5, 2.2, b.bed - front - 1), v(x * (W / 2 - 0.25), TOP + 1.1, (b.bed + front + 1) / 2), b.paint)
			-- Swept wings with a light at each tip, a tail fin, and a rocket under each.
			for i = 0, 3 do
				b.trim(v(1.7, 0.5, 9 - i * 1.7), v(x * (W / 2 + 0.7 + i * 1.5), -0.5, b.back - 4 + i * 0.7), if i == 3 then red else b.paint)
			end
			b.trim(Vector3.one * 0.8, v(x * (W / 2 + 6), -0.4, b.back - 1), if x < 0 then tail else rgb(90, 255, 140), Neon, Ball)
			b.trim(v(0.5, 4.4, 3.4), CFrame.new(x * (W / 2), TOP + b.wall + 1.6, b.back - 1.4) * CFrame.Angles(-0.35, 0, 0), red)
			b.trim(v(6, 2.6, 2.6), CFrame.new(x * (W / 2 + 1.5), 0, b.back - 1.6) * CFrame.Angles(0, math.pi / 2, 0), chrome, Metal, Cylinder)
			b.trim(v(0.5, 2.9, 2.9), CFrame.new(x * (W / 2 + 1.5), 0, b.back + 1.4) * CFrame.Angles(0, math.pi / 2, 0), ink, Metal, Cylinder)
			b.trim(v(0.6, 2, 2), CFrame.new(x * (W / 2 + 1.5), 0, b.back + 1.5) * CFrame.Angles(0, math.pi / 2, 0), rgb(120, 230, 255), Neon, Cylinder)
			b.trim(v(0.12, 0.6, L - 5), v(x * (W / 2 + 0.05), TOP + 0.6, 1.5), red)
		end
		b.solid("Dash", v(W - 1, 2, 0.8), v(0, TOP + 1, front + 4.2), ink)
		b.trim(v(W - 1.4, 0.14, 4.4), CFrame.new(0, TOP + 3.7, front + 5) * CFrame.Angles(0.72, 0, 0), rgb(120, 210, 250), Glass).clear = 0.5
		b.solid("CabBack", v(W - 1, 4.8, 0.6), v(0, TOP + 2.4, b.bed - 0.3), b.paint)
		b.solid("Roof", v(W - 1, 0.5, 4), v(0, TOP + 5, b.bed - 2), red)
	end,

	freighter = function(b)
		local W, front, L = b.W, b.front, b.L
		local glow = rgb(90, 240, 255)
		walls(b, b.paint, b.dark)
		planks(b)
		b.trim(v(W, 2.4, L - 1), v(0, -1.3, 0.5), b.dark)
		for i = 0, 2 do
			b.trim(v(W - 1 - i * 2.6, 3.4 - i * 0.7, 1.8), v(0, TOP - 0.2 - i * 0.2, front + 0.8 - i * 1.6), if i == 2 then b.dark else b.paint)
		end
		-- The bridge, with a window all the way round the front.
		b.solid("House", v(W - 1, 2, 2.6), v(0, TOP + 1, front + 2.6), b.paint)
		b.solid("CabBack", v(W, 6.4, 0.5), v(0, TOP + 3.2, b.bed - 0.3), b.paint)
		b.trim(v(W * 0.5, 1.6, 0.56), v(0, TOP + 5, b.bed - 0.3), glassy, Glass)
		b.trim(v(W - 1.4, 3.6, 0.14), CFrame.new(0, TOP + 3.9, front + 3.2) * CFrame.Angles(0.3, 0, 0), glassy, Glass).clear = 0.6
		b.solid("Roof", v(W, 0.6, b.bed - front - 3), v(0, TOP + 6.2, (b.bed + front + 3) / 2), b.dark)
		for _, x in { -1, 1 } do
			b.solid("Door", v(0.5, 2.4, b.bed - front - 1.4), v(x * (W / 2 - 0.25), TOP + 1.2, (b.bed + front + 1.4) / 2), b.paint)
			-- Lit stripes, ribs and a pod with an engine down each side.
			b.trim(v(0.14, 0.45, L - 3), v(x * (W / 2 + 0.05), TOP + 0.5, 1), glow, Neon)
			for i = 1, math.floor(b.bedLong / 5) do
				b.trim(v(0.4, b.wall, 0.8), v(x * (W / 2 + 0.1), TOP + b.wall / 2, b.bed + i * 5 - 2), b.dark)
			end
			local pod = v(x * (W / 2 + 1.5), -0.7, 4)
			b.trim(v(L * 0.5, 2.8, 2.8), CFrame.new(pod) * CFrame.Angles(0, math.pi / 2, 0), rgb(214, 220, 238), Metal, Cylinder)
			b.trim(Vector3.one * 2.8, pod - v(0, 0, L * 0.25), rgb(255, 150, 60), Smooth, Ball)
			b.trim(v(0.5, 3.2, 3.2), CFrame.new(pod + v(0, 0, L * 0.25)) * CFrame.Angles(0, math.pi / 2, 0), ink, Metal, Cylinder)
			b.trim(v(0.6, 2.2, 2.2), CFrame.new(pod + v(0, 0, L * 0.25 + 0.1)) * CFrame.Angles(0, math.pi / 2, 0), glow, Neon, Cylinder)
			b.trim(Vector3.one, v(x * 3, TOP + 0.6, front - 1), lamp, Neon, Ball)
			b.trim(v(0.25, 3, 0.25), v(x * 3.6, TOP + 8, b.bed - 1.4), chrome, Metal)
			b.trim(Vector3.one * 0.8, v(x * 3.6, TOP + 9.6, b.bed - 1.4), tail, Neon, Ball)
		end
	end,

	-- A shopping trolley pulled along by its handle, with whoever drives in the baby seat.
	trolley = function(b)
		local W, front = b.W, b.front
		local wire, red = b.paint, b.dark
		local tall = b.wall
		-- What cargo bumps into can't be seen. The wires can.
		for _, x in { -1, 1 } do
			b.solid("Side", v(0.4, tall, b.bedLong), v(x * (W / 2 - 0.2), TOP + tall / 2, b.bedMid), wire).clear = 1
		end
		b.solid("Tailgate", v(W, tall, 0.4), v(0, TOP + tall / 2, b.back - 0.2), wire).clear = 1
		b.solid("CrateFront", v(W, tall, 0.4), v(0, TOP + tall / 2, b.bed + 0.2), wire).clear = 1
		local rows, posts = math.max(2, math.floor(tall / 1.3)), math.max(6, math.floor(b.bedLong / 2))
		for i = 0, rows do
			local y, thick = TOP + tall * i / rows, if i == rows then 0.5 else 0.24
			local color = if i == rows then red else wire
			for _, x in { -1, 1 } do
				b.trim(v(thick, thick, b.bedLong), v(x * (W / 2 - 0.2), y, b.bedMid), color, Metal)
			end
			for _, z in { b.bed + 0.2, b.back - 0.2 } do
				b.trim(v(W, thick, thick), v(0, y, z), color, Metal)
			end
		end
		for i = 0, posts do
			for _, x in { -1, 1 } do
				b.trim(v(0.22, tall, 0.22), v(x * (W / 2 - 0.2), TOP + tall / 2, b.bed + 0.2 + (b.bedLong - 0.4) * i / posts), wire, Metal)
			end
		end
		for i = 1, 4 do
			for _, z in { b.bed + 0.2, b.back - 0.2 } do
				b.trim(v(0.22, tall, 0.22), v((i - 2.5) * W / 5, TOP + tall / 2, z), wire, Metal)
			end
		end
		b.trim(v(W * 0.62, math.min(1.9, tall * 0.6), 0.16), v(0, TOP + tall * 0.5, b.back + 0.06), red)
		b.trim(v(W * 0.5, math.min(0.8, tall * 0.26), 0.2), v(0, TOP + tall * 0.5, b.back + 0.08), cream)

		-- The baby seat, and the big red handle in front of it.
		b.solid("Stool", v(3.4, 1, 2.6), v(0, TOP + 0.5, front + 4.6), red)
		b.solid("SeatBack", v(3.4, 2.6, 0.4), v(0, TOP + 1.8, front + 6.1), red)
		local grip = v(0, TOP + 3.1, front + 0.5)
		for _, x in { -1, 1 } do
			b.bar(v(x * (W / 2 - 0.4), TOP + tall, b.bed + 0.2), v(x * (W / 2 - 0.4), grip.Y, grip.Z), 0.42, wire, Metal)
			b.bar(v(x * (W / 2 - 0.4), TOP, front + 2.6), v(x * (W / 2 - 0.4), grip.Y, grip.Z), 0.42, wire, Metal)
			b.trim(Vector3.one * 1.1, v(x * (W / 2 - 0.3), grip.Y, grip.Z), ink, Smooth, Ball)
			b.trim(Vector3.one, v(x * 3, TOP + 0.2, front - 0.1), lamp, Neon, Ball)
			b.trim(v(0.9, 0.7, 0.2), v(x * (W / 2 - 1), TOP + 0.4, b.back + 0.1), tail, Neon)
		end
		b.trim(v(W - 0.6, 0.95, 0.95), grip, red, Smooth, Cylinder)
		b.trim(v(1.7, 1, 1), grip, cream, Smooth, Cylinder)
		-- The coin slot.
		b.trim(v(1.2, 1.5, 0.8), v(W / 2 - 1.9, grip.Y + 0.1, grip.Z + 0.2), rgb(255, 204, 34))
		b.trim(v(0.12, 0.9, 0.5), v(W / 2 - 1.9, grip.Y + 0.9, grip.Z + 0.2), GOLD, Metal)

		-- The frame, down to a fork over each wheel.
		b.trim(v(W, 0.9, b.L), v(0, 0.02, 0), rgb(150, 160, 178), Metal)
		for _, x in { -1, 1 } do
			b.bar(v(x * 3.4, -0.9, front + 1), v(x * 3.4, -0.9, b.back - 1), 0.5, red)
			for _, z in { front + 3, b.back - 3 } do
				b.trim(v(1.8, 0.4, 2), v(x * 4.3, -0.75, z), wire, Metal)
			end
		end
	end,

	pirate = function(b)
		local W, front = b.W, b.front
		local gold, sail = rgb(255, 200, 60), rgb(40, 34, 46)
		walls(b, b.paint, gold, Planks)
		planks(b)
		-- The hull, getting narrower towards the bow, with a gold line along it.
		b.trim(v(W, 2.4, b.L - 2), v(0, -1.6, 1), b.dark, Wood)
		local nose = W / math.sqrt(2)
		b.trim(v(nose, 3.6, nose), CFrame.new(0, TOP + 1.2, front + 1.6) * CFrame.Angles(0, math.pi / 4, 0), b.paint, Planks)
		b.trim(v(nose + 0.25, 0.45, nose + 0.25), CFrame.new(0, TOP + 2.9, front + 1.6) * CFrame.Angles(0, math.pi / 4, 0), gold)
		b.trim(v(nose - 0.8, 0.3, nose - 0.8), CFrame.new(0, TOP + 3.05, front + 1.6) * CFrame.Angles(0, math.pi / 4, 0), plank, Planks)
		b.trim(v(nose, 2.4, nose), CFrame.new(0, -1.6, front + 2) * CFrame.Angles(0, math.pi / 4, 0), b.dark, Wood)
		b.bar(v(0, TOP + 2.8, front - 4), v(0, TOP + 5.4, front - 11), 0.7, b.dark, Wood)
		b.trim(Vector3.one * 1.1, v(0, TOP + 5.5, front - 11.2), gold, Smooth, Ball)
		-- A skull on the bow.
		b.trim(Vector3.one * 2.4, v(0, TOP + 1.8, front - 4.7), cream, Smooth, Ball)
		b.trim(v(1.3, 1, 1.2), v(0, TOP + 0.6, front - 5), cream)
		-- The captain's deck, with a ship's wheel.
		b.solid("House", v(W - 1.2, 1.9, 7.4), v(0, TOP + 0.95, b.bed - 4.4), b.dark, Planks)
		b.solid("CabBack", v(W - 0.6, 3.6, 0.5), v(0, TOP + 1.8, b.bed - 0.3), b.paint, Planks)
		b.trim(v(0.5, 2, 0.5), v(0, TOP + 2.8, front + 4), b.dark, Wood)
		b.trim(v(0.3, 2.6, 2.6), CFrame.new(0, TOP + 3.8, front + 3.8) * CFrame.Angles(0, math.pi / 2, 0), gold, Wood, Cylinder)
		b.trim(v(0.36, 1.8, 1.8), CFrame.new(0, TOP + 3.8, front + 3.8) * CFrame.Angles(0, math.pi / 2, 0), b.dark, Wood, Cylinder)
		for i = 0, 3 do
			b.trim(v(0.25, 3.8, 0.25), CFrame.new(0, TOP + 3.8, front + 3.8) * CFrame.Angles(0, 0, i * math.pi / 4), gold, Wood)
		end
		for _, x in { -1, 1 } do
			b.solid("Gunwale", v(0.5, 2.8, 9.4), v(x * (W / 2 - 0.25), TOP + 1.4, front + 6.2), b.paint, Planks)
			b.trim(v(0.7, 0.4, 9.4), v(x * (W / 2 - 0.25), TOP + 2.9, front + 6.2), gold)
			b.trim(v(0.2, 0.5, b.L - 3), v(x * (W / 2 + 0.05), TOP - 0.1, 1), gold)
			b.trim(Vector3.one * 0.7, v(x * 0.5, TOP + 1.95, front - 5.6), ink, Smooth, Ball) -- the skull's eyes
			-- Cannons out of the sides, and a lantern at each back corner.
			for i = 0, 2 do
				local z = b.bed + 2.5 + i * (b.bedLong - 5) / 2
				b.trim(v(0.3, 1.7, 1.7), v(x * (W / 2 + 0.05), TOP + 1.2, z), gold)
				b.trim(v(2.6, 1, 1), v(x * (W / 2 + 0.9), TOP + 1.2, z), ink, Metal, Cylinder)
				b.trim(v(0.5, 1.3, 1.3), v(x * (W / 2 + 2.1), TOP + 1.2, z), ink, Metal, Cylinder)
			end
			b.trim(v(0.3, 2.4, 0.3), v(x * (W / 2 - 0.3), TOP + b.wall + 1.2, b.back - 0.3), b.dark, Wood)
			b.trim(v(1, 1.3, 1), v(x * (W / 2 - 0.3), TOP + b.wall + 2.8, b.back - 0.3), lamp, Neon)
			b.trim(v(1.3, 0.3, 1.3), v(x * (W / 2 - 0.3), TOP + b.wall + 3.6, b.back - 0.3), gold)
			-- Ropes up to the crow's nest.
			b.bar(v(x * (W / 2 - 0.3), TOP + 3, b.bed - 0.6), v(0, TOP + 14.4, b.bed - 0.8), 0.16, rgb(226, 206, 160), Fabric)
		end
		-- The mast, with a skull and crossbones on the sail. High, so the road shows underneath.
		local mast = b.bed - 0.8
		b.trim(v(0.9, 17, 0.9), v(0, TOP + 8.5, mast), b.dark, Wood)
		b.trim(v(W + 1.6, 0.6, 0.6), v(0, TOP + 14, mast - 0.5), b.dark, Wood)
		b.trim(v(W, 0.5, 0.5), v(0, TOP + 7.6, mast - 0.7), b.dark, Wood)
		b.trim(v(W + 0.4, 6, 0.3), v(0, TOP + 10.8, mast - 0.8), sail, Fabric)
		for _, side in { -1, 1 } do
			local at = mast - 0.8 + side * 0.25
			b.trim(v(0.2, 2.8, 2.8), CFrame.new(0, TOP + 11.6, at) * CFrame.Angles(0, math.pi / 2, 0), cream, Smooth, Cylinder)
			b.trim(v(1.5, 1, 0.16), v(0, TOP + 10.1, at), cream)
			for _, x in { -1, 1 } do
				b.trim(v(0.2, 0.8, 0.8), CFrame.new(x * 0.6, TOP + 11.5, at + side * 0.06) * CFrame.Angles(0, math.pi / 2, 0), sail, Smooth, Cylinder)
				b.trim(v(5, 0.45, 0.14), CFrame.new(0, TOP + 9.4, at) * CFrame.Angles(0, 0, x * 0.4), cream)
			end
		end
		b.trim(v(1.2, 2.8, 2.8), CFrame.new(0, TOP + 15, mast) * CFrame.Angles(0, 0, math.pi / 2), b.paint, Planks, Cylinder)
		b.trim(v(0.12, 1.5, 2.8), v(0, TOP + 17.2, mast + 1.6), rgb(236, 44, 60), Fabric)
	end,

	-- A rocket on its side, held up by four glowing rings.
	hover = function(b)
		local W, front, L = b.W, b.front, b.L
		local cream2, glow = rgb(255, 246, 226), rgb(90, 240, 255)
		local flat = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder along the rocket
		walls(b, b.paint, cream2)
		planks(b)
		b.trim(v(L - 6, W * 0.62, W * 0.62), CFrame.new(0, -0.9, 2) * flat, b.paint, Smooth, Cylinder)
		-- The nose, round and getting narrower, with an orange tip.
		for i = 0, 11 do
			local across = 9.6 * math.sqrt(1 - (i / 12.6) ^ 2)
			b.trim(v(0.8, across, across), CFrame.new(0, TOP + 0.6, front + 3 - i * 0.66) * flat, if i >= 8 then b.dark elseif i < 2 then cream2 else b.paint, Smooth, Cylinder)
		end
		b.trim(Vector3.one * 2.4, v(0, TOP + 0.6, front - 4.6), b.dark, Smooth, Ball)
		b.bar(v(0, TOP + 0.6, front - 5), v(0, TOP + 0.6, front - 8), 0.35, chrome, Metal)
		b.trim(Vector3.one * 0.9, v(0, TOP + 0.6, front - 8.2), tail, Neon, Ball)
		-- The cockpit, under a glass bubble.
		b.solid("Dash", v(W - 1.4, 1.8, 0.8), v(0, TOP + 0.9, front + 4.6), ink)
		b.solid("CabBack", v(W, 5, 0.6), v(0, TOP + 2.5, b.bed - 0.3), b.paint)
		b.trim(v(W - 0.8, 0.5, 0.7), v(0, TOP + 5.1, b.bed - 0.3), cream2)
		b.trim(v(W - 1.8, 7.4, 8.4), v(0, TOP + 1.8, front + 7.4), glassy, Glass, Ball).clear = 0.72
		for _, x in { -1, 1 } do
			b.solid("Gunwale", v(0.5, 1.9, b.bed - front - 3), v(x * (W / 2 - 0.25), TOP + 0.95, (b.bed + front + 3) / 2), b.paint)
			b.trim(v(0.14, 0.7, L - 5), v(x * (W / 2 + 0.04), TOP + 0.7, 1.5), b.dark)
			-- Portholes along the hold.
			for i = 0, 2 do
				local z = b.bed + 3 + i * (b.bedLong - 6) / 2
				b.trim(v(0.3, 1.9, 1.9), v(x * (W / 2 + 0.05), TOP + b.wall * 0.62 + 0.3, z), cream2, Smooth, Cylinder)
				b.trim(v(0.36, 1.3, 1.3), v(x * (W / 2 + 0.05), TOP + b.wall * 0.62 + 0.3, z), glow, Neon, Cylinder)
			end
			-- Swept fins, standing up and sticking out.
			for i = 0, 3 do
				b.trim(v(0.6, 1.4, 6.4 - i * 1.1), v(x * (W / 2 - 0.2), TOP + b.wall + 0.7 + i * 1.3, b.back - 2.4 + i * 0.75), if i == 3 then cream2 else b.dark)
				b.trim(v(1.2, 0.6, 6.8 - i * 1.2), v(x * (W / 2 + 0.6 + i * 1.1), -0.4, b.back - 2.8 + i * 0.7), if i == 3 then cream2 else b.dark)
			end
			-- The rings it floats on.
			for _, z in { front + 5, b.back - 7 } do
				local at = CFrame.new(x * (W / 2 + 0.6), -1.9, z) * CFrame.Angles(0, 0, math.pi / 2)
				b.bar(v(x * (W / 2 - 1), -0.6, z), v(x * (W / 2 + 0.6), -1.5, z), 0.9, cream2)
				b.trim(v(0.9, 4.2, 4.2), at, cream2, Smooth, Cylinder)
				b.trim(v(0.5, 3.6, 3.6), at + v(0, -0.35, 0), glow, Neon, Cylinder)
			end
			b.trim(v(1.6, 3, 3), CFrame.new(x * 2.6, -0.4, b.back + 0.6) * flat, ink, Metal, Cylinder)
			b.trim(v(1.8, 2.2, 2.2), CFrame.new(x * 2.6, -0.4, b.back + 0.7) * flat, rgb(255, 190, 70), Neon, Cylinder)
			b.trim(Vector3.one * 0.9, v(x * 3, TOP - 0.8, front + 0.4), lamp, Neon, Ball)
		end
	end,
}

local Body = {}

function Body.length(vehicle: Vehicles.Vehicle, stats: Vehicles.Stats): number
	return vehicle.length + stats.bedExtra
end

-- How far out an axle's wheels are, and their radius.
function Body.wheelAt(vehicle: Vehicles.Vehicle, axle: Vehicles.Axle): (number, number)
	return axle.x or vehicle.width / 2 + 0.85, axle.radius or vehicle.wheel
end

-- The middle of its wheels, compared to the middle of the chassis.
function Body.hubHeight(vehicle: Vehicles.Vehicle, axle: Vehicles.Axle): number
	local _, radius = Body.wheelAt(vehicle, axle)
	return radius - vehicle.wheel - 1 - (vehicle.drop or 0)
end

function Body.wheelColors(vehicle: Vehicles.Vehicle, gold: boolean): (Color3, Color3)
	return tyre, if gold then rgb(255, 224, 120) elseif vehicle.id == "saloon" then rgb(150, 110, 84) else rgb(226, 230, 238)
end

-- A big knobbly tyre, around the middle of its wheel: X is the axle.
function Body.tyre(vehicle: Vehicles.Vehicle, axle: Vehicles.Axle, gold: boolean): { Piece }
	local _, radius = Body.wheelAt(vehicle, axle)
	local wide = vehicle.fat or 1.3
	local list: { Piece } = {}
	local function add(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
		table.insert(list, { name = "Wheel", size = size, at = at, color = color, material = material or Smooth, shape = shape or Block, solid = false, clear = 0 })
	end
	local rim = if gold then GOLD else rgb(255, 214, 50)
	add(v(wide * 0.92, radius * 1.86, radius * 1.86), CFrame.identity, tyre, Enum.Material.Rubber, Cylinder)
	add(v(wide * 0.94, radius * 1.2, radius * 1.2), CFrame.identity, rim, Smooth, Cylinder)
	add(v(wide * 0.96, radius * 0.94, radius * 0.94), CFrame.identity, ink, Smooth, Cylinder)
	for i = 0, 2 do
		add(v(wide * 0.98, radius * 1.1, radius * 0.17), CFrame.Angles(i * math.pi / 3, 0, 0), rim)
	end
	add(v(wide * 1.08, radius * 0.36, radius * 0.36), CFrame.identity, chrome, Metal, Cylinder)
	-- Two rows of knobs, one half a step behind the other.
	local knobs = 11
	for i = 0, knobs * 2 - 1 do
		local side = if i % 2 == 0 then 1 else -1
		add(v(wide * 0.52, radius * 0.16, radius * 0.27), CFrame.Angles(i * math.pi / knobs, 0, 0) * CFrame.new(side * wide * 0.24, radius * 0.92, 0) * CFrame.Angles(0, side * 0.3, 0), rgb(44, 44, 50), Enum.Material.Rubber)
	end
	return list
end

function Body.pieces(vehicle: Vehicles.Vehicle, stats: Vehicles.Stats, gold: boolean): { Piece }
	local list: { Piece } = {}
	local function add(name: string, size: Vector3, at: Vector3 | CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, solid: boolean): Piece
		local piece: Piece = {
			name = name, size = size, at = if typeof(at) == "CFrame" then at else CFrame.new(at :: Vector3), color = color,
			material = material or Smooth, shape = shape or Block, solid = solid, clear = 0,
		}
		table.insert(list, piece)
		return piece
	end
	local long = Body.length(vehicle, stats)
	local bed = -long / 2 + vehicle.bedFrom
	local colors = PAINT[vehicle.id]
	LOOK[vehicle.id]({
		solid = function(name, size, at, color, material, shape)
			return add(name, size, at, color, material, shape, true)
		end,
		trim = function(size, at, color, material, shape)
			return add("Trim", size, at, color, material, shape, false)
		end,
		bar = function(from, to, thick, color, material)
			return add("Trim", v(thick, thick, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), color, material, Block, false)
		end,
		W = vehicle.width, L = long, front = -long / 2, back = long / 2, wall = stats.wallHeight,
		bed = bed, bedLong = long / 2 - bed, bedMid = (long / 2 + bed) / 2, wheel = vehicle.wheel,
		drop = vehicle.drop or 0, rack = vehicle.rack, paint = if gold then GOLD else colors[1], dark = if gold then DARK_GOLD else colors[2],
	})
	return list
end

-- Colours of the Blender parts. The ones in PAINTED turn gold with the gold paint.
local STUFF: { [string]: { any } } = {
	Tyre = { rgb(42, 38, 48), Enum.Material.Rubber }, Ink = { rgb(51, 41, 63) }, Chrome = { rgb(211, 218, 230), Metal }, Steel = { rgb(141, 147, 163), Metal },
	Cream = { rgb(255, 241, 214) }, Glass = { rgb(143, 211, 242), Glass, 0.55 }, Lamp = { rgb(255, 243, 184), Neon }, Tail = { rgb(255, 70, 56), Neon }, Amber = { rgb(255, 176, 46), Neon },
	Wood = { rgb(201, 138, 79), Wood }, WoodDark = { rgb(165, 108, 59), Wood }, Rust = { rgb(169, 85, 44), Rust }, Seat = { rgb(91, 70, 54), Fabric }, Tape = { rgb(185, 189, 198) },
	BikeMint = { rgb(86, 199, 166) }, Flag = { rgb(255, 138, 51), Fabric }, SaloonSand = { rgb(217, 190, 124) }, SaloonDoor = { rgb(111, 168, 201) }, PickupOrange = { rgb(255, 122, 48) },
	PickupDark = { rgb(206, 84, 28) }, VanBlue = { rgb(63, 155, 255) }, TruckRed = { rgb(238, 69, 64) }, TruckDark = { rgb(185, 43, 50) },
}
local PAINTED: { [string]: Color3 } = {
	BikeMint = GOLD, SaloonSand = GOLD, PickupOrange = GOLD, PickupDark = DARK_GOLD, VanBlue = GOLD, TruckRed = GOLD, TruckDark = DARK_GOLD,
}

export type Mesh = { mesh: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, clear: number }
export type Wheel = { x: number, z: number, height: number, meshes: { Mesh } } -- `z` from the middle of the chassis, `height` above the ground

-- True once every part of it has been uploaded.
function Body.hasMeshes(vehicle: Vehicles.Vehicle): boolean
	local design = Parts[vehicle.id]
	return design ~= nil and Meshes[design.parts[1].mesh] ~= nil
end

-- The detailed Blender parts, stretched to fit the bed and wall upgrades. The
-- body is around the middle of the chassis, and each wheel around its own hub.
function Body.meshes(vehicle: Vehicles.Vehicle, stats: Vehicles.Stats, gold: boolean): ({ Mesh }, { Wheel })
	local design = Parts[vehicle.id]
	local longer, taller = Body.length(vehicle, stats) - design.length, stats.wallHeight - design.walls
	local front = -Body.length(vehicle, stats) / 2
	local long, tall = design.to - design.from, design.high - design.low
	local floor = vehicle.wheel + 1.5 + (vehicle.drop or 0)
	local function paint(part: Parts.Part, size: Vector3, at: Vector3): Mesh
		local stuff = STUFF[part.mat]
		return {
			-- Uploading turned every part back to front, so this turns them round again.
			mesh = part.mesh, size = size, at = CFrame.new(at) * CFrame.Angles(0, math.pi, 0), clear = stuff[3] or 0,
			color = if gold and PAINTED[part.mat] then PAINTED[part.mat] else stuff[1], material = stuff[2] or Smooth,
		}
	end
	local body: { Mesh } = {}
	for _, part in design.parts do
		local size, at = part.size, part.at
		if string.find(part.zone, "^Mid") then
			local times = (long + longer) / long
			size, at = v(size.X, size.Y, size.Z * times), v(at.X, at.Y, design.from + (at.Z - design.from) * times)
		elseif string.find(part.zone, "^Rear") then
			at += v(0, 0, longer)
		end
		if string.find(part.zone, "Wall$") then
			local times = (tall + taller) / tall
			size, at = v(size.X, size.Y * times, size.Z), v(at.X, design.low + (at.Y - design.low) * times, at.Z)
		elseif string.find(part.zone, "Cap$") then
			at += v(0, taller, 0)
		end
		table.insert(body, paint(part, size, at + v(0, TOP - floor, front)))
	end
	local wheels: { Wheel } = {}
	for _, wheel in design.wheels do
		local meshes = {}
		for _, part in wheel.parts do
			table.insert(meshes, paint(part, part.size, part.at))
		end
		local z = wheel.at.Z + (if wheel.at.Z > design.to then longer else 0)
		table.insert(wheels, { x = wheel.at.X, z = front + z, height = wheel.at.Y, meshes = meshes })
	end
	return body, wheels
end

return Body
