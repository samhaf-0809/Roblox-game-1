--!strict
-- What the place leaves on its roads: snow against the kerbs, sand blown across,
-- cracks with lava in them. Only looks: wheels and feet go straight through. It is laid along
-- the Z axis of wherever Props.into points, on the lanes' roads by the server and on
-- the shared road by each player's own screen.
local Props = require(script.Parent:WaitForChild("Props"))

local rgb = Color3.fromRGB
local Smooth, Neon = Enum.Material.SmoothPlastic, Enum.Material.Neon

export type Kind = "snow" | "sand" | "beach" | "straw" | "cracks" | "puddles" | "moondust" | "reddust" | "stardust" | "slime"
export type Free = (z: number, reach: number) -> boolean

-- A low mound: a ball squashed flat and sunk halfway in.
local function mound(size: Vector3, at: CFrame, color: Color3): Part
	local p = Props.prop(size, at, color)
	p.CastShadow = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Heaps along both kerbs, `gap` apart, of different sizes so they look blown there.
local function heaps(random: Random, width: number, from: number, to: number, free: Free, gap: number, color: Color3, high: number)
	for _, side in { -1, 1 } do
		local z = from - random:NextNumber(4, gap)
		while z > to + 10 do
			local long = random:NextNumber(12, 24)
			if free(z, long / 2) then
				local size = Vector3.new(random:NextNumber(4, 9), random:NextNumber(0.5, 1) * high, long)
				mound(size, CFrame.new(side * (width / 2 - 0.8), 0, z) * CFrame.Angles(0, side * random:NextNumber(-0.12, 0.2), 0), color)
			end
			z -= gap * random:NextNumber(0.6, 1.5)
		end
	end
end

local LAY: { [Kind]: (random: Random, width: number, from: number, to: number, free: Free) -> () } = {
	snow = function(random, width, from, to, free)
		heaps(random, width, from, to, free, 19, rgb(248, 251, 255), 1.7)
		for z = from - 10, to + 10, -26 do
			if free(z, 8) then
				local size = Vector3.new(random:NextNumber(5, 11), 0.24, random:NextNumber(6, 14))
				mound(size, CFrame.new(random:NextNumber(-0.32, 0.32) * width, 0, z) * CFrame.Angles(0, random:NextNumber(0, 3), 0), rgb(240, 246, 255))
			end
		end
	end,
	-- Long thin trails that bend across the road the way the wind went.
	sand = function(random, width, from, to, free)
		heaps(random, width, from, to, free, 26, rgb(232, 172, 112), 1.3)
		for z = from - 8, to + 14, -17 do
			if free(z, 14) then
				local at = CFrame.new(-0.42 * width, 0, z + random:NextNumber(-4, 4)) * CFrame.Angles(0, random:NextNumber(-1.35, -0.95), 0)
				local links = random:NextInteger(3, 5)
				for i = 1, links do
					local long = random:NextNumber(9, 13)
					local thick = random:NextNumber(1, 2.2) * math.sin(math.pi * i / (links + 1)) + 0.3
					mound(Vector3.new(thick, 0.2, long), at * CFrame.new(0, 0, -long * 0.4), rgb(240, 188, 128)).Transparency = 0.2
					at *= CFrame.new(0, 0, -long * 0.7) * CFrame.Angles(0, random:NextNumber(-0.28, 0.28), 0)
				end
			end
		end
	end,
	beach = function(random, width, from, to, free)
		heaps(random, width, from, to, free, 34, rgb(250, 224, 164), 1.2)
	end,
	-- Muddy wheel tracks, with straw that fell off a cart.
	straw = function(random, width, from, to, free)
		for z = from - 12, to + 12, -24 do
			if free(z, 12) then
				for _, x in { -3.4, 3.4 } do
					Props.prop(Vector3.new(1.7, 0.05, 24), CFrame.new(x, 0, z), rgb(122, 88, 58), Enum.Material.Ground)
				end
			end
		end
		for z = from - 6, to + 6, -15 do
			if free(z, 4) then
				local x = random:NextNumber(-0.42, 0.42) * width
				for _ = 1, random:NextInteger(4, 7) do
					Props.prop(Vector3.new(0.28, 0.1, random:NextNumber(1.6, 3)), CFrame.new(x + random:NextNumber(-2, 2), 0.07, z + random:NextNumber(-2, 2)) * CFrame.Angles(0, random:NextNumber(0, 3), 0), rgb(244, 208, 96))
				end
			end
		end
	end,
	cracks = function(random, width, from, to, free)
		for z = from - 14, to + 20, -38 do
			if free(z, 12) then
				local side = if random:NextNumber() < 0.5 then -1 else 1
				local at = CFrame.new(side * (width / 2 - 1), 0, z) * CFrame.Angles(0, side * (math.pi / 2 - random:NextNumber(-0.5, 0.5)), 0)
				local links = random:NextInteger(3, 5)
				for i = 1, links do
					local long, wide = random:NextNumber(3, 5), 1.5 * (1 - i / (links + 1.5))
					Props.prop(Vector3.new(wide + 0.7, 0.05, long + 0.7), at * CFrame.new(0, 0, -long / 2), rgb(62, 48, 58))
					Props.prop(Vector3.new(wide, 0.09, long), at * CFrame.new(0, 0, -long / 2), rgb(255, 122, 40), Neon)
					at *= CFrame.new(0, 0, -long) * CFrame.Angles(0, random:NextNumber(-0.8, 0.8), 0)
				end
			end
		end
	end,
	-- With little craters in it.
	moondust = function(random, width, from, to, free)
		heaps(random, width, from, to, free, 24, rgb(206, 210, 224), 1.3)
		for z = from - 12, to + 12, -34 do
			if free(z, 6) then
				local across = random:NextNumber(4, 8)
				local at = CFrame.new(random:NextNumber(-0.34, 0.34) * width, 0, z)
				mound(Vector3.new(across + 2, 0.2, across + 2), at, rgb(150, 156, 180))
				mound(Vector3.new(across, 0.28, across), at, rgb(82, 88, 110))
			end
		end
	end,
	reddust = function(random, width, from, to, free)
		heaps(random, width, from, to, free, 22, rgb(224, 114, 72), 1.4)
	end,
	stardust = function(random, width, from, to, free)
		for z = from - 6, to + 6, -9 do
			if free(z, 2) then
				local size = random:NextNumber(0.3, 0.8)
				local at = CFrame.new(random:NextNumber(-0.44, 0.44) * width, 0.03, z) * CFrame.Angles(0, random:NextNumber(0, 3), 0)
				Props.prop(Vector3.new(size, 0.05, size), at, if random:NextNumber() < 0.5 then rgb(120, 230, 255) else rgb(255, 160, 240), Neon)
			end
		end
	end,
	slime = function(random, width, from, to, free)
		for z = from - 8, to + 8, -18 do
			if free(z, 6) then
				-- One big splat with drops round it.
				local at = CFrame.new(random:NextNumber(-0.42, 0.42) * width, 0, z)
				local size, color = random:NextNumber(3, 7), if random:NextNumber() < 0.75 then rgb(128, 236, 76) else rgb(206, 130, 255)
				mound(Vector3.new(size, 0.3, size * random:NextNumber(0.8, 1.4)), at, color).Reflectance = 0.1
				for i = 1, 3 do
					local drop = random:NextNumber(0.9, 2)
					mound(Vector3.new(drop, 0.3, drop), at * CFrame.Angles(0, i * 2.1 + random:NextNumber(0, 1), 0) * CFrame.new(size * 0.55 + 1.2, 0, 0), color)
				end
			end
		end
	end,
	puddles = function(random, width, from, to, free)
		for z = from - 12, to + 12, -30 do
			if free(z, 8) then
				local at = CFrame.new(random:NextNumber(-0.36, 0.36) * width, 0, z) * CFrame.Angles(0, random:NextNumber(0, 3), 0)
				for i = 0, 1 do
					local size = Vector3.new(random:NextNumber(5, 9), 0.1, random:NextNumber(8, 13)) * (1 - i * 0.35)
					mound(size, at * CFrame.new(i * 4, 0, i * 4), rgb(120, 146, 196)).Reflectance = 0.35
				end
			end
		end
	end,
}

local Dressing = {}

-- From `from` down to `to` along Z, wherever `free` says nothing else is in the way.
function Dressing.lay(kind: Kind, random: Random, width: number, from: number, to: number, free: Free?)
	LAY[kind](random, width, from, to, free or function()
		return true
	end)
end

return Dressing
