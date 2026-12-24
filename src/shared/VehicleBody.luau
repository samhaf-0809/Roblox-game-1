--!strict
-- What each vehicle looks like, as a list of parts around the middle of its
-- floor. The server builds the real thing from it and the shop draws icons.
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
	paint: Color3, dark: Color3, wheel: number,
}

local rgb, v = Color3.fromRGB, Vector3.new
local Smooth, Metal, Wood, Planks, Glass, Neon, Rust, Fabric = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.Glass, Enum.Material.Neon, Enum.Material.CorrodedMetal, Enum.Material.Fabric
local Block, Ball, Cylinder = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local cream, ink, chrome, tyre = rgb(255, 244, 222), rgb(44, 36, 58), rgb(206, 214, 226), rgb(30, 30, 34)
local lamp, tail, glassy, plank, plank2, rust = rgb(255, 250, 214), rgb(255, 60, 50), rgb(170, 226, 250), rgb(176, 124, 78), rgb(158, 108, 66), rgb(150, 82, 48)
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

local function lights(b: Build, height: number, size: number)
	for _, x in { -1, 1 } do
		b.trim(Vector3.one * size, v(x * (b.W / 2 - 1), TOP + height, b.front - 0.05), lamp, Neon, Ball)
		b.trim(v(0.8, 0.7, 0.2), v(x * (b.W / 2 - 0.7), TOP + 0.7, b.back + 0.05), tail, Neon)
	end
end

local function bumpers(b: Build)
	b.trim(v(b.W + 0.4, 0.7, 0.7), v(0, 0, b.front - 0.2), chrome, Metal)
	b.trim(v(b.W + 0.4, 0.7, 0.7), v(0, 0, b.back + 0.2), chrome, Metal)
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
		local rear, fore = v(0, -1, b.bed - 1.9), v(0, -1, b.front + 1.6)
		local crank, saddle, head = v(0, -0.7, b.bed - 4), v(0, 1.7, b.bed - 3.3), v(0, 2, b.front + 2.5)
		for _, line in { { rear, crank }, { rear, saddle }, { crank, saddle }, { crank, head }, { saddle, head }, { fore, head } } do
			b.bar(line[1], line[2], 0.32, b.paint, Metal)
		end
		b.bar(crank, v(0, -0.2, b.bed), 0.25, chrome, Metal)
		b.trim(v(0.35, b.wheel * 2, b.wheel * 2), rear, tyre, Enum.Material.Rubber, Cylinder)
		b.trim(v(0.4, b.wheel * 1.6, b.wheel * 1.6), rear, chrome, Metal, Cylinder)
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
		b.solid("Bonnet", v(W, 2, 6), v(0, TOP + 1, front + 3), b.paint)
		b.trim(v(W - 1.4, 0.14, 5), v(0, TOP + 2.04, front + 3.2), b.dark)
		b.trim(v(2.6, 0.16, 1.8), v(1.6, TOP + 2.06, front + 2.4), rust, Rust)
		b.trim(v(4, 0.8, 0.2), v(0, TOP + 0.9, front - 0.05), ink)
		for _, x in { -1, 1 } do
			-- One door came from a different car.
			b.solid("Door", v(0.5, 2.2, 6.4), v(x * (W / 2 - 0.25), TOP + 1.1, front + 9.2), if x == 1 then rgb(104, 176, 216) else b.paint)
			b.trim(v(0.12, 0.25, 0.9), v(x * (W / 2 + 0.05), TOP + 1.7, front + 11), chrome, Metal)
			b.trim(v(0.1, 0.7, 2.4), v(x * (W / 2 + 0.03), TOP + 0.4, front + 3 + x), rust, Rust)
			for _, z in { 6.3, 9.3, 12.3 } do
				b.solid("Pillar", v(0.4, 2.8, 0.4), v(x * (W / 2 - 0.35), TOP + 3.4, front + z), b.dark)
			end
			-- Roof rack rails.
			b.solid("Rail", v(0.3, 0.8, 6.4), v(x * (W / 2 - 0.2), TOP + 5.6, front + 9.3), chrome, Metal)
		end
		b.solid("CabBack", v(W, 2.4, 0.4), v(0, TOP + 1.2, b.bed - 0.2), b.dark)
		b.solid("Roof", v(W, 0.4, 6.6), v(0, TOP + 5, front + 9.3), b.paint)
		for _, z in { 6.2, 12.4 } do
			b.solid("Rail", v(W, 0.8, 0.3), v(0, TOP + 5.6, front + z), chrome, Metal)
		end
		b.trim(v(1.6, 0.1, 2), v(-1.8, TOP + 5.22, front + 8), rust, Rust)
		b.trim(v(W - 0.8, 2.6, 0.12), v(0, TOP + 3.4, front + 6.2), glassy, Glass).clear = 0.6
		b.trim(v(W - 0.8, 2.4, 0.12), v(0, TOP + 3.5, front + 12.4), glassy, Glass).clear = 0.6
		lights(b, 1, 1.2)
		b.trim(v(1.5, 0.35, 0.14), CFrame.new(W / 2 - 1, TOP + 1, front - 0.66) * CFrame.Angles(0, 0, 0.7), rgb(185, 189, 198))
		b.trim(v(1.5, 0.35, 0.14), CFrame.new(W / 2 - 1, TOP + 1, front - 0.66) * CFrame.Angles(0, 0, -0.7), rgb(185, 189, 198))
		b.trim(v(W + 0.4, 0.6, 0.6), CFrame.new(0, 0, front - 0.2) * CFrame.Angles(0, 0, 0.05), chrome, Rust)
		b.trim(v(W + 0.2, 0.6, 0.6), CFrame.new(0, 0, b.back + 0.2), chrome, Metal)
		b.trim(v(1.2, 0.4, 0.4), CFrame.new(-W / 2 + 1.6, -0.6, b.back + 0.3) * CFrame.Angles(0, math.pi / 2, 0), ink, Metal, Cylinder)
	end,

	pickup = function(b)
		local W, front = b.W, b.front
		walls(b, b.paint, chrome)
		planks(b)
		b.solid("Bonnet", v(W, 2.6, 4), v(0, TOP + 1.3, front + 2), b.paint)
		b.trim(v(3, 0.4, 2.6), v(0, TOP + 2.7, front + 2.2), b.dark)
		b.trim(v(5, 1.3, 0.2), v(0, TOP + 1.3, front - 0.05), ink)
		b.trim(v(4.4, 0.2, 0.3), v(0, TOP + 1.3, front - 0.1), chrome, Metal)
		for _, x in { -1, 1 } do
			b.solid("Door", v(0.5, 2.8, 4.6), v(x * (W / 2 - 0.25), TOP + 1.4, front + 6.4), b.paint)
			b.trim(v(0.12, 0.6, b.L - 1), v(x * (W / 2 + 0.03), TOP + 0.9, 0), cream)
			b.trim(v(0.12, 0.25, 0.9), v(x * (W / 2 + 0.05), TOP + 2.2, front + 7.8), chrome, Metal)
			b.solid("Pillar", v(0.45, 3, 0.45), v(x * (W / 2 - 0.3), TOP + 4.2, front + 4.4), b.paint)
			b.trim(v(0.4, 1.1, 0.8), v(x * (W / 2 + 0.6), TOP + 3.4, front + 4.8), ink)
			-- Wheel arches.
			for _, z in { front + 3.6, b.back - 4.4 } do
				b.trim(v(0.7, 0.4, 5), v(x * (W / 2 + 0.3), TOP + 1.5, z), b.dark)
			end
			b.trim(Vector3.one * 0.8, v(x * 1.2, TOP + 6.4, front + 6.4), rgb(255, 200, 60), Neon, Ball)
		end
		b.solid("CabBack", v(W, 5.4, 0.5), v(0, TOP + 2.7, b.bed - 0.25), b.dark)
		b.trim(v(5, 1.6, 0.56), v(0, TOP + 4, b.bed - 0.25), glassy, Glass)
		b.solid("Roof", v(W, 0.5, 5), v(0, TOP + 5.6, front + 6.5), b.paint)
		b.trim(v(5, 0.3, 0.4), v(0, TOP + 6.1, front + 6.4), ink)
		b.trim(v(W - 0.8, 2.8, 0.15), v(0, TOP + 4, front + 4.3), glassy, Glass).clear = 0.6
		lights(b, 1.4, 1.3)
		bumpers(b)
	end,

	van = function(b)
		local W, front = b.W, b.front
		walls(b, b.paint, cream)
		planks(b)
		for _, x in { -1, 1 } do
			local side = x * (W / 2 - 0.25)
			b.trim(v(0.1, 0.5, b.L - 0.4), v(x * (W / 2 + 0.03), TOP + 0.6, 0), cream)
			b.solid("Door", v(0.5, 2.6, 4.5), v(side, TOP + 1.3, front + 3.75), b.paint)
			b.trim(v(0.12, 0.25, 0.9), v(x * (W / 2 + 0.05), TOP + 2, front + 4.6), chrome, Metal)
			b.solid("Pillar", v(0.5, 5.6, 0.5), v(side, TOP + 2.8, front + 1.75), b.paint)
			b.trim(v(0.4, 1.1, 0.8), v(x * (W / 2 + 0.6), TOP + 3.2, front + 2), ink)
		end
		b.solid("CabBack", v(W, 5.6, 0.5), v(0, TOP + 2.8, b.bed - 0.25), b.dark)
		b.trim(v(5, 1.7, 0.56), v(0, TOP + 4, b.bed - 0.25), rgb(150, 216, 244), Glass)
		b.solid("Bonnet", v(W, 2.4, 1.6), v(0, TOP + 1.2, front + 0.8), b.paint)
		b.trim(v(4, 0.9, 0.2), v(0, TOP + 0.9, front - 0.05), ink)
		b.trim(v(W - 1, 3, 0.15), v(0, TOP + 3.9, front + 1.7), glassy, Glass).clear = 0.6
		b.solid("Roof", v(W + 0.2, 0.5, 5), v(0, TOP + 5.8, front + 3.7), cream)
		b.trim(v(3, 0.6, 1.2), v(0, TOP + 6.3, front + 3.8), rgb(255, 196, 50), Neon)
		lights(b, 0.9, 1.3)
		bumpers(b)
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
		b.solid("Bonnet", v(W, 3.6, 2), v(0, TOP + 1.8, front + 1), b.paint)
		b.trim(v(6, 2.2, 0.2), v(0, TOP + 1.8, front - 0.05), ink)
		for i = 0, 3 do
			b.trim(v(5.8, 0.2, 0.3), v(0, TOP + 1 + i * 0.55, front - 0.1), chrome, Metal)
		end
		for _, x in { -1, 1 } do
			local side = x * (W / 2 - 0.25)
			b.solid("Door", v(0.5, 3.8, 5.6), v(side, TOP + 1.9, front + 4.8), b.paint)
			b.trim(v(0.12, 0.7, 7), v(x * (W / 2 + 0.03), TOP + 1.2, front + 3.6), cream)
			b.solid("Pillar", v(0.5, 3.6, 0.5), v(side, TOP + 5.4, front + 2.2), b.paint)
			b.trim(v(0.5, 1.8, 0.9), v(x * (W / 2 + 0.7), TOP + 4.8, front + 2.4), ink)
			b.trim(v(8.5, 0.8, 0.8), CFrame.new(x * (W / 2 - 0.6), TOP + 5, b.bed - 0.7) * CFrame.Angles(0, 0, math.pi / 2), chrome, Metal, Cylinder)
			b.trim(v(1.4, 0.35, 1.6), v(x * (W / 2 + 0.4), TOP - 0.6, front + 5.4), chrome, Metal)
			b.trim(Vector3.one * 0.7, v(x * 2.4, TOP + 7.8, front + 2.6), rgb(255, 170, 40), Neon, Ball)
		end
		b.trim(Vector3.one * 0.7, v(0, TOP + 7.8, front + 2.6), rgb(255, 170, 40), Neon, Ball)
		b.solid("CabBack", v(W, 7.2, 0.5), v(0, TOP + 3.6, b.bed - 0.25), b.dark)
		b.solid("Roof", v(W, 0.6, 6), v(0, TOP + 7.4, front + 5), b.paint)
		b.trim(v(W - 1, 1.6, 0.9), CFrame.new(0, TOP + 8.4, front + 6) * CFrame.Angles(0.5, 0, 0), cream)
		b.trim(v(W - 1, 3.2, 0.15), v(0, TOP + 5.4, front + 2.1), glassy, Glass).clear = 0.6
		lights(b, 0.9, 1.5)
		bumpers(b)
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
		b.solid("Stool", v(2, 1, 1.6), v(0, TOP + 0.5, front + 3.4), rgb(206, 156, 92), Planks)
		-- A pirate flag, and barrels to help it float.
		b.trim(v(0.35, 9, 0.35), v(W / 2 - 0.7, TOP + 4.5, b.bed - 0.6), plank2, Wood)
		b.trim(v(0.12, 2.2, 3.4), v(W / 2 - 0.7, TOP + 7.6, b.bed + 1.2), ink, Fabric)
		b.trim(Vector3.one * 1.1, v(W / 2 - 0.7, TOP + 7.8, b.bed + 1.2), cream, Smooth, Ball)
		for _, x in { -1, 1 } do
			for _, z in { front + 3, b.back - 3 } do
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
}

local Body = {}

function Body.length(vehicle: Vehicles.Vehicle, stats: Vehicles.Stats): number
	return vehicle.length + stats.bedExtra
end

function Body.wheelColors(vehicle: Vehicles.Vehicle, gold: boolean): (Color3, Color3)
	return tyre, if gold then rgb(255, 224, 120) elseif vehicle.id == "saloon" then rgb(150, 110, 84) else rgb(226, 230, 238)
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
		paint = if gold then rgb(255, 196, 46) else colors[1], dark = if gold then rgb(206, 142, 20) else colors[2],
	})
	return list
end

return Body
