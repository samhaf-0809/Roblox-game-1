--!strict
-- Every item: one simple solid shape for the physics, plus pieces to look at.

export type Piece = { size: Vector3, at: Vector3, color: Color3, shape: Enum.PartType, material: Enum.Material, upright: boolean?, clear: number? }
export type Def = {
	value: number,
	size: Vector3,
	shape: Enum.PartType,
	color: Color3,
	material: Enum.Material?,
	hidden: boolean?, -- only the pieces are drawn
	side: boolean?, -- its front is the +X side, not -Z
	risk: ("glass" | "bomb" | "chicken")?, -- "chicken" hops about
	noise: "squish"?, -- the sound it makes, if not the usual one for its risk
	pieces: { Piece }?,
	big: boolean?, -- takes two people to lift
}

local Block, Ball, Cylinder = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local Smooth, Wood, Metal, Glass, Neon = Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Glass, Enum.Material.Neon
local v = Vector3.new
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function box(size: Vector3, at: Vector3, color: Color3, material: Enum.Material?): Piece
	return { size = size, at = at, color = color, shape = Block, material = material or Smooth }
end
local function ball(diameter: number, at: Vector3, color: Color3, material: Enum.Material?): Piece
	return { size = v(diameter, diameter, diameter), at = at, color = color, shape = Ball, material = material or Smooth }
end
-- A cylinder standing up.
local function can(diameter: number, height: number, at: Vector3, color: Color3, material: Enum.Material?): Piece
	return { size = v(height, diameter, diameter), at = at, color = color, shape = Cylinder, material = material or Smooth, upright = true }
end
-- A cylinder lying along X.
local function rod(diameter: number, length: number, at: Vector3, color: Color3, material: Enum.Material?): Piece
	return { size = v(length, diameter, diameter), at = at, color = color, shape = Cylinder, material = material or Smooth }
end
local function clear(piece: Piece, amount: number): Piece
	piece.clear = amount
	return piece
end

local white, black, gold = rgb(245, 245, 245), rgb(35, 35, 42), rgb(255, 200, 50)
local red, blue, brown = rgb(214, 62, 58), rgb(66, 130, 230), rgb(140, 90, 50)

local function present(paper: Color3, ribbon: Color3): Def
	return {
		value = 160, size = v(2.8, 2.8, 2.8), shape = Block, color = paper,
		pieces = { box(v(0.5, 2.9, 2.9), v(0, 0, 0), ribbon), box(v(2.9, 2.9, 0.5), v(0, 0, 0), ribbon), ball(0.9, v(-0.4, 1.6, 0), ribbon), ball(0.9, v(0.4, 1.6, 0), ribbon) },
	}
end

local function bird(body: Color3, comb: Color3, material: Enum.Material?): { Piece }
	return {
		ball(2.4, v(0, -0.2, 0.2), body, material), ball(1.4, v(0, 1.1, -0.6), body, material),
		box(v(0.35, 0.3, 0.6), v(0, 1.1, -1.4), rgb(255, 160, 40)), box(v(0.25, 0.5, 0.8), v(0, 1.9, -0.6), comb),
		ball(0.25, v(-0.5, 1.3, -1.1), black), ball(0.25, v(0.5, 1.3, -1.1), black), box(v(0.3, 1.2, 1), v(0, 0.5, 1.4), body, material),
		box(v(0.2, 0.6, 0.2), v(-0.4, -1.5, 0), rgb(255, 160, 40)), box(v(0.2, 0.6, 0.2), v(0.4, -1.5, 0), rgb(255, 160, 40)),
	}
end

local function parrot(): { Piece }
	local pieces = bird(rgb(226, 52, 60), rgb(255, 206, 60))
	for _, side in { -1, 1 } do
		table.insert(pieces, box(v(0.35, 1.2, 1.7), v(side * 1.15, -0.1, 0.3), rgb(50, 130, 236)))
		table.insert(pieces, box(v(0.37, 0.5, 1.5), v(side * 1.15, 0.5, 0.2), rgb(255, 206, 60)))
	end
	return pieces
end

local function big(value: number, pieces: { Piece }): Def
	return { value = value, size = v(5, 5, 7), shape = Block, color = white, hidden = true, big = true, pieces = pieces }
end

local Catalog: { [string]: Def } = {
	-- Maple Street
	["Sofa"] = {
		value = 110, size = v(7, 2.6, 3), shape = Block, color = red, hidden = true,
		pieces = {
			box(v(7, 1.1, 3), v(0, -0.75, 0), rgb(180, 50, 48)), box(v(7, 2.6, 0.9), v(0, 0, 1.05), red),
			box(v(0.9, 2, 3), v(-3.05, -0.3, 0), red), box(v(0.9, 2, 3), v(3.05, -0.3, 0), red),
			box(v(2.5, 0.5, 2), v(-1.3, 0.05, -0.4), rgb(236, 104, 92)), box(v(2.5, 0.5, 2), v(1.3, 0.05, -0.4), rgb(236, 104, 92)),
		},
	},
	["Fridge"] = {
		value = 120, size = v(3, 6, 3), shape = Block, color = rgb(225, 234, 240),
		pieces = { box(v(3.05, 0.12, 3.05), v(0, 1, 0), rgb(130, 140, 150)), box(v(0.2, 1.4, 0.25), v(1, 2, -1.6), rgb(120, 130, 140), Metal), box(v(0.2, 2, 0.25), v(1, -0.6, -1.6), rgb(120, 130, 140), Metal), box(v(0.7, 0.7, 0.1), v(-0.6, 2, -1.53), gold) },
	},
	["Telly"] = {
		value = 130, size = v(4.6, 3, 0.8), shape = Block, color = black, risk = "glass",
		pieces = { box(v(4.2, 2.5, 0.1), v(0, 0.05, -0.4), rgb(90, 200, 240), Neon) },
	},
	["Fish tank"] = {
		value = 160, size = v(3.6, 2.6, 2.4), shape = Block, color = blue, hidden = true, risk = "glass",
		pieces = {
			clear(box(v(3.6, 2.4, 2.4), v(0, 0, 0), rgb(150, 215, 255), Glass), 0.55), box(v(3.5, 0.4, 2.3), v(0, -1, 0), rgb(235, 205, 140), Enum.Material.Sand),
			box(v(3.7, 0.25, 2.5), v(0, 1.2, 0), black), ball(0.8, v(-0.7, 0.1, 0), rgb(255, 130, 40)), box(v(0.5, 0.5, 0.1), v(-0.1, 0.1, 0), rgb(255, 130, 40)), box(v(0.3, 1.2, 0.3), v(1.1, -0.4, 0.4), rgb(60, 180, 90)),
		},
	},
	["Beach ball"] = {
		value = 60, size = v(3.4, 3.4, 3.4), shape = Ball, color = rgb(255, 214, 70),
		pieces = { can(3.1, 0.6, v(0, 0.8, 0), red), can(3.1, 0.6, v(0, -0.8, 0), blue), can(1, 3.42, v(0, 0, 0), white) },
	},
	["Bowling ball"] = {
		value = 80, size = v(2, 2, 2), shape = Ball, color = rgb(84, 52, 168),
		pieces = { ball(0.35, v(-0.25, 0.85, -0.3), black), ball(0.35, v(0.25, 0.85, -0.3), black), ball(0.35, v(0, 0.9, 0.2), black) },
	},
	["Washing machine"] = {
		value = 110, size = v(3.2, 3.6, 3), shape = Block, color = white, side = true,
		pieces = { { size = v(0.2, 2.1, 2.1), at = v(1.6, -0.3, 0), color = rgb(150, 160, 170), shape = Cylinder, material = Metal }, { size = v(0.3, 1.6, 1.6), at = v(1.6, -0.3, 0), color = rgb(90, 180, 230), shape = Cylinder, material = Glass }, box(v(0.1, 0.5, 2.6), v(1.6, 1.4, 0), rgb(180, 190, 200)) },
	},
	["Rolled rug"] = {
		value = 70, size = v(7, 1.6, 1.6), shape = Cylinder, color = rgb(70, 160, 140), material = Enum.Material.Fabric,
		pieces = { rod(1.66, 0.5, v(-2.4, 0, 0), gold), rod(1.66, 0.5, v(2.4, 0, 0), gold), rod(0.7, 7.05, v(0, 0, 0), rgb(236, 224, 190)) },
	},
	["Moving box"] = {
		value = 40, size = v(3, 3, 3), shape = Block, color = rgb(208, 166, 112), material = Enum.Material.Cardboard,
		pieces = { box(v(0.6, 3.04, 3.04), v(0, 0, 0), rgb(236, 208, 150)) },
	},
	["Tall lamp"] = {
		value = 120, size = v(1.8, 6.4, 1.8), shape = Block, color = gold, hidden = true, risk = "glass",
		pieces = { can(1.8, 0.4, v(0, -3, 0), black), can(0.3, 5, v(0, -0.6, 0), gold, Metal), can(1.9, 1.7, v(0, 2.3, 0), rgb(255, 238, 170), Neon) },
	},

	-- Farm Lane
	["Hay bale"] = { value = 100, size = v(4, 3, 3), shape = Cylinder, color = rgb(232, 196, 96), material = Enum.Material.Grass, pieces = { rod(3.06, 0.3, v(-1.1, 0, 0), brown), rod(3.06, 0.3, v(1.1, 0, 0), brown) } },
	["Milk churn"] = { value = 140, size = v(2.2, 3.8, 2.2), shape = Block, color = white, hidden = true, pieces = { can(2.2, 2.6, v(0, -0.6, 0), rgb(190, 200, 210), Metal), can(1.4, 0.8, v(0, 1.1, 0), rgb(190, 200, 210), Metal), can(1.7, 0.4, v(0, 1.7, 0), rgb(150, 160, 172), Metal) } },
	["Pumpkin"] = { value = 110, size = v(3, 3, 3), shape = Ball, color = rgb(244, 130, 40), pieces = { can(0.5, 0.8, v(0, 1.6, 0), rgb(70, 130, 60)), box(v(0.5, 0.5, 0.2), v(-0.6, 0.3, -1.38), black), box(v(0.5, 0.5, 0.2), v(0.6, 0.3, -1.38), black), box(v(1.4, 0.25, 0.2), v(0, -0.4, -1.42), black) } },
	["Egg crate"] = {
		value = 200, size = v(3.4, 1.8, 2.4), shape = Block, color = brown, hidden = true, risk = "glass",
		pieces = { box(v(3.4, 1, 2.4), v(0, -0.4, 0), rgb(176, 124, 76), Wood), ball(0.9, v(-1, 0.3, -0.5), white), ball(0.9, v(0, 0.3, -0.5), rgb(248, 226, 196)), ball(0.9, v(1, 0.3, -0.5), white), ball(0.9, v(-1, 0.3, 0.5), rgb(248, 226, 196)), ball(0.9, v(0, 0.3, 0.5), white), ball(0.9, v(1, 0.3, 0.5), rgb(248, 226, 196)) },
	},
	["Apple crate"] = {
		value = 120, size = v(3.2, 2.2, 2.6), shape = Block, color = brown, hidden = true,
		pieces = { box(v(3.2, 1.6, 2.6), v(0, -0.3, 0), rgb(190, 136, 82), Wood), ball(1, v(-0.9, 0.6, -0.5), red), ball(1, v(0.1, 0.6, -0.6), rgb(120, 190, 70)), ball(1, v(1, 0.6, -0.3), red), ball(1, v(-0.5, 0.6, 0.6), red), ball(1, v(0.6, 0.6, 0.6), red) },
	},
	["Scarecrow"] = { value = 150, size = v(4, 5.6, 1.2), shape = Block, color = brown, hidden = true, pieces = { box(v(0.4, 5.6, 0.4), v(0, 0, 0), brown, Wood), box(v(4, 0.9, 0.9), v(0, 0.8, 0), blue), box(v(1.6, 2, 1), v(0, 0, 0), blue), ball(1.4, v(0, 1.9, 0), rgb(236, 206, 140)), can(2, 0.2, v(0, 2.4, 0), brown), can(1.2, 0.7, v(0, 2.6, 0), brown) } },
	["Barrel"] = { value = 100, size = v(3.6, 2.8, 2.8), shape = Cylinder, color = rgb(158, 104, 58), material = Wood, pieces = { rod(2.9, 0.25, v(-1.1, 0, 0), rgb(90, 95, 105), Metal), rod(2.9, 0.25, v(1.1, 0, 0), rgb(90, 95, 105), Metal) } },
	["Beehive"] = { value = 170, size = v(2.8, 3.2, 2.8), shape = Block, color = gold, hidden = true, pieces = { can(2.8, 0.9, v(0, -1.1, 0), rgb(240, 186, 70)), can(2.5, 0.9, v(0, -0.2, 0), rgb(252, 204, 92)), can(1.9, 0.9, v(0, 0.7, 0), rgb(240, 186, 70)), can(1, 0.5, v(0, 1.35, 0), rgb(252, 204, 92)), ball(0.7, v(0, -0.9, -1.2), black) } },
	["Chicken"] = { value = 260, size = v(2.4, 3.6, 2.8), shape = Block, color = white, hidden = true, risk = "chicken", pieces = bird(white, red) },

	-- Frosty Pass
	["Red present"] = present(red, gold),
	["Blue present"] = present(blue, white),
	["Snow globe"] = { value = 300, size = v(3, 3.8, 3), shape = Block, color = white, hidden = true, risk = "glass", pieces = { can(2.8, 0.9, v(0, -1.4, 0), brown, Wood), clear(ball(3, v(0, 0.4, 0), rgb(200, 235, 255), Glass), 0.6), can(2.3, 0.3, v(0, -0.5, 0), white), can(1, 1.2, v(0, 0.2, 0), rgb(50, 150, 80)) } },
	["Ice swan"] = { value = 280, size = v(3.4, 3.6, 2), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { ball(2, v(-0.3, -0.7, 0), rgb(176, 228, 255), Glass), box(v(2.4, 0.5, 2), v(0, -1.5, 0), rgb(176, 228, 255), Glass), box(v(0.5, 2.4, 0.5), v(1, 0.4, 0), rgb(176, 228, 255), Glass), box(v(1.1, 0.5, 0.5), v(1.2, 1.5, 0), rgb(176, 228, 255), Glass), box(v(1.6, 1, 0.3), v(-0.9, 0.3, 0), rgb(210, 240, 255), Glass) } },
	["Christmas tree"] = { value = 220, size = v(3, 5.6, 3), shape = Block, color = brown, hidden = true, pieces = { can(0.7, 1, v(0, -2.3, 0), brown, Wood), can(3, 1.2, v(0, -1.3, 0), rgb(44, 130, 70)), can(2.3, 1.2, v(0, -0.1, 0), rgb(54, 150, 80)), can(1.5, 1.2, v(0, 1.1, 0), rgb(44, 130, 70)), ball(0.8, v(0, 2.2, 0), gold, Neon), ball(0.5, v(1.1, -0.8, -0.9), red), ball(0.5, v(-0.8, 0.3, -0.9), blue), ball(0.5, v(0.5, 1.2, -0.6), gold) } },
	["Penguin"] = { value = 210, size = v(2.4, 3.8, 2.2), shape = Block, color = black, hidden = true, pieces = { can(2.3, 2.6, v(0, -0.5, 0), black), can(1.6, 2.2, v(0, -0.6, -0.45), white), ball(2, v(0, 1, 0), black), box(v(0.5, 0.3, 0.7), v(0, 0.9, -1.1), rgb(255, 160, 40)), ball(0.4, v(-0.4, 1.3, -0.85), white), ball(0.4, v(0.4, 1.3, -0.85), white) } },
	["Sled"] = { value = 180, size = v(5.4, 1.4, 2.4), shape = Block, color = red, hidden = true, pieces = { box(v(5.2, 0.35, 2.2), v(0, 0.4, 0), red, Wood), box(v(5.4, 0.25, 0.25), v(0, -0.55, -0.9), rgb(150, 160, 170), Metal), box(v(5.4, 0.25, 0.25), v(0, -0.55, 0.9), rgb(150, 160, 170), Metal), box(v(0.3, 0.8, 2), v(-1.6, -0.1, 0), brown), box(v(0.3, 0.8, 2), v(1.6, -0.1, 0), brown) } },
	["Giant snowball"] = { value = 140, size = v(3.6, 3.6, 3.6), shape = Ball, color = rgb(240, 248, 255), material = Enum.Material.Snow },

	-- Dynamite Canyon
	["Dynamite"] = {
		value = 420, size = v(2.6, 3.2, 2.6), shape = Block, color = red, hidden = true, risk = "bomb",
		pieces = { can(1.2, 2.6, v(-0.6, -0.3, -0.6), red), can(1.2, 2.6, v(0.6, -0.3, -0.6), red), can(1.2, 2.6, v(-0.6, -0.3, 0.6), red), can(1.2, 2.6, v(0.6, -0.3, 0.6), red), box(v(2.6, 0.5, 2.6), v(0, -0.3, 0), black), can(0.2, 0.8, v(0, 1.2, 0), brown), ball(0.4, v(0, 1.6, 0), gold, Neon) },
	},
	["Gold crate"] = { value = 320, size = v(3, 2.2, 2.4), shape = Block, color = brown, hidden = true, pieces = { box(v(3, 1.5, 2.4), v(0, -0.35, 0), brown, Wood), box(v(1.2, 0.5, 2), v(-0.7, 0.5, 0), gold, Metal), box(v(1.2, 0.5, 2), v(0.7, 0.5, 0), gold, Metal), box(v(1.2, 0.5, 2), v(0, 0.9, 0), gold, Metal) } },
	["Cactus"] = { value = 200, size = v(3, 5, 1.8), shape = Block, color = brown, hidden = true, pieces = { can(1.8, 1.3, v(0, -1.85, 0), rgb(200, 104, 62)), can(1.2, 3.6, v(0, 0.5, 0), rgb(72, 160, 84)), box(v(3, 0.6, 0.6), v(0, 0.3, 0), rgb(72, 160, 84)), can(0.6, 1.4, v(-1.2, 0.9, 0), rgb(72, 160, 84)), can(0.6, 1.8, v(1.2, 1, 0), rgb(72, 160, 84)), ball(0.7, v(0, 2.3, 0), rgb(250, 120, 170)) } },
	["Dino egg"] = { value = 380, size = v(2.6, 2.6, 2.6), shape = Ball, color = rgb(150, 214, 160), risk = "glass", pieces = { ball(0.8, v(0.7, 0.6, -0.7), rgb(80, 160, 100)), ball(0.7, v(-0.8, 0.2, -0.7), rgb(80, 160, 100)), ball(0.8, v(0.2, -0.6, 0.9), rgb(80, 160, 100)), ball(0.6, v(-0.2, 1, 0.4), rgb(80, 160, 100)) } },
	["Wagon wheel"] = { value = 210, size = v(0.9, 4.4, 4.4), shape = Cylinder, color = brown, material = Wood, pieces = { rod(3.6, 0.94, v(0, 0, 0), rgb(214, 160, 100), Wood), box(v(1, 0.5, 3.8), v(0, 0, 0), brown), box(v(1, 3.8, 0.5), v(0, 0, 0), brown), rod(1, 1.1, v(0, 0, 0), black) } },
	["Safe"] = { value = 360, size = v(2.8, 2.8, 2.8), shape = Block, color = rgb(96, 106, 122), material = Metal, pieces = { box(v(2.2, 2.2, 0.15), v(0, 0, -1.4), rgb(126, 138, 156), Metal), ball(0.8, v(0.2, 0, -1.45), gold, Metal) } },
	["Dino skull"] = { value = 280, size = v(3, 2.6, 4), shape = Block, color = white, hidden = true, pieces = { box(v(2.6, 2, 2), v(0, 0.2, 0.9), rgb(238, 226, 200)), box(v(2, 1.2, 2.2), v(0, 0, -0.9), rgb(238, 226, 200)), box(v(1.8, 0.4, 2.2), v(0, -1, -0.7), rgb(220, 206, 178)), ball(0.8, v(-1.1, 0.5, 0.5), black), ball(0.8, v(1.1, 0.5, 0.5), black) } },
	["Water jug"] = { value = 240, size = v(2.2, 3.4, 2.2), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { clear(can(2.2, 2.6, v(0, -0.4, 0), rgb(120, 200, 255), Glass), 0.35), can(1, 0.8, v(0, 1.2, 0), rgb(170, 225, 255), Glass) } },

	-- Lava Lab
	["Mini nuke"] = { value = 800, size = v(5, 2.4, 2.4), shape = Cylinder, color = rgb(110, 134, 84), material = Metal, risk = "bomb", pieces = { ball(2.4, v(-2.4, 0, 0), rgb(230, 190, 50)), box(v(1.2, 3, 0.2), v(2.2, 0, 0), rgb(80, 100, 62)), box(v(1.2, 0.2, 3), v(2.2, 0, 0), rgb(80, 100, 62)), rod(2.46, 0.5, v(-0.6, 0, 0), rgb(230, 190, 50)) } },
	["Robo chicken"] = { value = 700, size = v(2.4, 3.6, 2.8), shape = Block, color = white, hidden = true, risk = "chicken", pieces = bird(rgb(160, 176, 196), rgb(80, 240, 255), Metal) },
	["Disco ball"] = { value = 520, size = v(3, 3, 3), shape = Ball, color = rgb(214, 224, 250), material = Enum.Material.DiamondPlate, risk = "glass", pieces = { can(0.5, 0.5, v(0, 1.6, 0), black), can(3.02, 0.12, v(0, 0, 0), rgb(255, 110, 220), Neon) } },
	["Golden statue"] = { value = 560, size = v(2.4, 5.2, 2.4), shape = Block, color = gold, hidden = true, pieces = { box(v(2.4, 0.8, 2.4), v(0, -2.2, 0), black), box(v(1.4, 2.2, 0.9), v(0, 0.2, 0), gold, Metal), box(v(0.6, 1.1, 0.8), v(-0.35, -1.3, 0), gold, Metal), box(v(0.6, 1.1, 0.8), v(0.35, -1.3, 0), gold, Metal), ball(1.2, v(0, 1.8, 0), gold, Metal), box(v(0.5, 1.8, 0.6), v(-0.95, 1, 0), gold, Metal), box(v(0.5, 1.8, 0.6), v(0.95, 1, 0), gold, Metal) } },
	["Arcade machine"] = { value = 480, size = v(2.8, 5.6, 2.6), shape = Block, color = rgb(110, 60, 200), pieces = { box(v(2.3, 1.7, 0.15), v(0, 1, -1.28), rgb(80, 250, 190), Neon), box(v(2.8, 0.7, 0.2), v(0, 2.4, -1.3), rgb(255, 90, 160), Neon), box(v(2.4, 0.3, 0.9), v(0, -0.3, -1.6), black), ball(0.4, v(-0.6, 0.1, -1.6), red), ball(0.3, v(0.4, -0.1, -1.6), gold) } },
	["Lava lamp"] = { value = 460, size = v(1.8, 4.6, 1.8), shape = Block, color = red, hidden = true, risk = "glass", pieces = { can(1.8, 1, v(0, -1.8, 0), rgb(90, 95, 110), Metal), clear(can(1.4, 2.8, v(0, 0.1, 0), rgb(255, 110, 70), Glass), 0.3), ball(0.9, v(0, -0.4, 0), gold, Neon), ball(0.6, v(0.1, 0.8, 0), gold, Neon), can(1.1, 0.7, v(0, 1.85, 0), rgb(90, 95, 110), Metal) } },
	["Piano"] = { value = 620, size = v(6, 4, 2.4), shape = Block, color = rgb(44, 32, 36), pieces = { box(v(5.6, 0.3, 1), v(0, -0.2, -1.6), white), box(v(5.6, 0.32, 0.4), v(0, -0.15, -1.4), black), box(v(6, 0.3, 1.2), v(0, -0.5, -1.6), rgb(44, 32, 36)) } },
	["Crystal"] = { value = 600, size = v(2.4, 4.4, 2.4), shape = Block, color = rgb(190, 110, 255), hidden = true, risk = "glass", pieces = { box(v(1.3, 4.4, 1.3), v(0, 0, 0), rgb(196, 120, 255), Neon), box(v(0.9, 2.6, 0.9), v(-0.8, -0.9, 0.3), rgb(150, 90, 240), Glass), box(v(0.9, 3, 0.9), v(0.7, -0.7, -0.4), rgb(220, 160, 255), Glass) } },

	-- At sea
	["Rubber duck"] = { value = 1500, size = v(3.4, 3.8, 4.2), shape = Block, color = gold, hidden = true, pieces = { ball(3.4, v(0, -0.3, 0.3), rgb(255, 214, 50)), ball(2.2, v(0, 1.4, -0.9), rgb(255, 214, 50)), box(v(1, 0.4, 0.9), v(0, 1.2, -2), rgb(255, 130, 40)), ball(0.4, v(-0.6, 1.8, -1.8), black), ball(0.4, v(0.6, 1.8, -1.8), black), box(v(1.4, 1, 0.8), v(0, 0.3, 1.9), rgb(255, 214, 50)) } },
	["Treasure chest"] = { value = 3300, size = v(4, 3, 2.8), shape = Block, color = brown, hidden = true, pieces = { box(v(4, 1.8, 2.8), v(0, -0.6, 0), brown, Wood), rod(2.6, 4, v(0, 0.3, 0), rgb(158, 104, 58), Wood), box(v(0.4, 2, 2.9), v(-1.3, -0.55, 0), gold, Metal), box(v(0.4, 2, 2.9), v(1.3, -0.55, 0), gold, Metal), box(v(0.8, 0.9, 0.3), v(0, 0, -1.45), gold, Metal) } },
	["Anchor"] = { value = 2000, size = v(3.8, 5, 1), shape = Block, color = black, hidden = true, pieces = { box(v(0.7, 4.4, 0.7), v(0, 0, 0), rgb(82, 92, 112), Metal), box(v(2.6, 0.5, 0.6), v(0, 1.3, 0), rgb(82, 92, 112), Metal), box(v(3.8, 0.7, 0.8), v(0, -2.1, 0), rgb(82, 92, 112), Metal), box(v(0.7, 1.3, 0.8), v(-1.5, -1.4, 0), rgb(82, 92, 112), Metal), box(v(0.7, 1.3, 0.8), v(1.5, -1.4, 0), rgb(82, 92, 112), Metal), ball(1.1, v(0, 2.1, 0), rgb(82, 92, 112), Metal) } },
	["Fish crate"] = { value = 1400, size = v(3.6, 2.4, 2.6), shape = Block, color = blue, hidden = true, pieces = { box(v(3.6, 1.6, 2.6), v(0, -0.4, 0), rgb(70, 160, 220), Wood), box(v(2.6, 0.7, 0.6), v(0, 0.6, -0.6), rgb(190, 206, 220)), box(v(2.6, 0.7, 0.6), v(0.3, 0.6, 0.5), rgb(255, 150, 110)), box(v(0.5, 1, 0.3), v(-1.4, 0.7, -0.6), rgb(190, 206, 220)) } },
	["Ship's wheel"] = { value = 1900, size = v(0.9, 4.4, 4.4), shape = Cylinder, color = brown, material = Wood, pieces = { rod(3.4, 0.94, v(0, 0, 0), rgb(214, 160, 100), Wood), box(v(0.8, 0.4, 5.2), v(0, 0, 0), brown), box(v(0.8, 5.2, 0.4), v(0, 0, 0), brown), rod(1.1, 1.1, v(0, 0, 0), gold, Metal) } },
	["Shark tank"] = { value = 4800, size = v(6, 3.4, 3), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { clear(box(v(6, 3.2, 3), v(0, 0, 0), rgb(110, 200, 255), Glass), 0.55), box(v(6.1, 0.3, 3.1), v(0, 1.6, 0), black), box(v(6.1, 0.4, 3.1), v(0, -1.5, 0), black), box(v(3.4, 1.1, 1), v(0, 0, 0), rgb(110, 128, 156)), box(v(0.9, 0.9, 0.2), v(0, 0.9, 0), rgb(110, 128, 156)), box(v(0.5, 1.6, 0.2), v(-1.9, 0.1, 0), rgb(110, 128, 156)), box(v(1, 0.3, 1.04), v(1.2, -0.3, 0), white), ball(0.3, v(1.2, 0.2, -0.5), black) } },
	["Pearl"] = { value = 2900, size = v(2.6, 2.6, 2.6), shape = Ball, color = rgb(250, 236, 246), risk = "glass" },
	["Deckchair"] = { value = 1300, size = v(3, 3, 4), shape = Block, color = red, hidden = true, pieces = { box(v(2.8, 0.3, 2.4), v(0, -0.5, -0.6), red, Enum.Material.Fabric), box(v(2.8, 2.6, 0.3), v(0, 0.4, 0.9), white, Enum.Material.Fabric), box(v(3, 0.3, 0.3), v(0, 1.4, 0.9), brown, Wood), box(v(0.3, 1.2, 3.6), v(-1.35, -0.9, 0), brown, Wood), box(v(0.3, 1.2, 3.6), v(1.35, -0.9, 0), brown, Wood) } },
	["Cannon"] = { value = 2600, size = v(5, 2.8, 2.6), shape = Block, color = black, hidden = true, pieces = { rod(1.8, 5, v(0, 0.4, 0), rgb(60, 64, 80), Metal), rod(2.1, 0.5, v(-2.2, 0.4, 0), rgb(60, 64, 80), Metal), rod(2, 0.4, v(0.6, 0.4, 0), gold, Metal), box(v(3.2, 0.8, 2), v(0.6, -0.8, 0), brown, Wood), box(v(1.2, 1.2, 0.4), v(1.4, -0.8, -1.1), rgb(158, 104, 58), Wood), box(v(1.2, 1.2, 0.4), v(1.4, -0.8, 1.1), rgb(158, 104, 58), Wood) } },
	["Octopus"] = { value = 5300, size = v(3.4, 3.2, 3.4), shape = Block, color = rgb(230, 90, 160), hidden = true, risk = "chicken", noise = "squish", pieces = { ball(2.8, v(0, 0.2, 0), rgb(236, 96, 164)), ball(0.7, v(-0.6, 0.5, -1.2), white), ball(0.7, v(0.6, 0.5, -1.2), white), ball(0.35, v(-0.6, 0.5, -1.5), black), ball(0.35, v(0.6, 0.5, -1.5), black), box(v(3.4, 0.5, 0.6), v(0, -1.3, -0.8), rgb(206, 70, 140)), box(v(3.4, 0.5, 0.6), v(0, -1.3, 0.8), rgb(206, 70, 140)), box(v(0.6, 0.5, 3.4), v(-0.6, -1.35, 0), rgb(236, 96, 164)), box(v(0.6, 0.5, 3.4), v(0.6, -1.35, 0), rgb(236, 96, 164)) } },
	["Mermaid statue"] = { value = 5700, size = v(2.6, 5.4, 2.6), shape = Block, color = gold, hidden = true, pieces = { can(2.6, 0.8, v(0, -2.3, 0), rgb(120, 130, 146), Enum.Material.Slate), can(1.5, 2.2, v(0, -0.9, 0), rgb(50, 190, 160), Metal), box(v(2.4, 0.5, 0.8), v(0.3, -1.7, 0), rgb(50, 190, 160), Metal), box(v(1.3, 1.5, 0.8), v(0, 0.8, 0), gold, Metal), ball(1.2, v(0, 2, 0), gold, Metal), box(v(1.4, 1.8, 0.5), v(0, 1.4, 0.5), rgb(236, 90, 70), Metal) } },
	["Diving helmet"] = { value = 4200, size = v(3, 3.2, 3), shape = Block, color = gold, hidden = true, pieces = { ball(3, v(0, 0.2, 0), rgb(206, 140, 70), Metal), can(3, 0.7, v(0, -1.25, 0), rgb(176, 112, 50), Metal), box(v(1.4, 1.4, 0.3), v(0, 0.3, -1.4), rgb(120, 210, 240), Glass), box(v(0.3, 1, 1), v(-1.45, 0.3, 0), rgb(120, 210, 240), Glass), box(v(0.3, 1, 1), v(1.45, 0.3, 0), rgb(120, 210, 240), Glass) } },
	["Giant clam"] = { value = 4600, size = v(4.4, 2.6, 3.4), shape = Block, color = rgb(190, 120, 200), hidden = true, risk = "glass", pieces = { box(v(4.4, 0.9, 3.4), v(0, -0.8, 0), rgb(180, 120, 210)), box(v(3.6, 0.3, 2.8), v(0, -0.3, 0), rgb(255, 180, 210)), box(v(4.4, 2.2, 0.8), v(0, 0.2, 1.3), rgb(180, 120, 210)), ball(1.3, v(0, 0.4, -0.1), white, Neon) } },
	["Parrot"] = { value = 7000, size = v(2.4, 3.6, 2.8), shape = Block, color = red, hidden = true, risk = "chicken", pieces = parrot() },
	["Powder keg"] = { value = 7800, size = v(3, 3.8, 3), shape = Block, color = brown, hidden = true, risk = "bomb", pieces = { can(2.6, 3.2, v(0, -0.3, 0), rgb(150, 92, 52), Wood), can(3, 1.4, v(0, -0.3, 0), rgb(168, 106, 60), Wood), can(2.8, 0.3, v(0, 0.9, 0), rgb(70, 74, 90), Metal), can(2.8, 0.3, v(0, -1.5, 0), rgb(70, 74, 90), Metal), box(v(1.2, 1.2, 0.2), v(0, -0.3, -1.45), white), ball(0.3, v(-0.25, -0.15, -1.55), black), ball(0.3, v(0.25, -0.15, -1.55), black), can(0.2, 0.6, v(0, 1.5, 0), white), ball(0.5, v(0, 1.75, 0), rgb(255, 150, 40), Neon) } },
	["Pirate hat"] = { value = 3800, size = v(4.4, 2.4, 2.8), shape = Block, color = black, hidden = true, pieces = { box(v(4.4, 0.4, 2.8), v(0, -1, 0), rgb(48, 42, 58)), can(2.4, 1.7, v(0, -0.1, 0), rgb(48, 42, 58)), box(v(4, 1.8, 0.4), v(0, 0, -1.2), rgb(60, 52, 72)), box(v(4.4, 0.25, 0.5), v(0, 0.95, -1.2), gold), ball(1, v(0, 0.15, -1.3), white), box(v(0.6, 0.4, 0.4), v(0, -0.4, -1.45), white), ball(0.26, v(-0.2, 0.2, -1.75), black), ball(0.26, v(0.2, 0.2, -1.75), black) } },
	["Treasure map"] = { value = 3600, size = v(5, 1.8, 3.4), shape = Block, color = rgb(238, 210, 150), hidden = true, pieces = { box(v(4.6, 0.3, 2.6), v(0, -0.7, 0), rgb(240, 214, 156)), rod(1.3, 5, v(0, -0.2, 1.05), rgb(224, 190, 126)), rod(1, 5, v(0, -0.35, -1.2), rgb(224, 190, 126)), rod(0.6, 5.1, v(0, -0.2, 1.05), rgb(180, 140, 84)), rod(0.5, 5.1, v(0, -0.35, -1.2), rgb(180, 140, 84)), box(v(1.3, 0.14, 0.4), v(1, -0.5, -0.1), red), box(v(0.4, 0.14, 1.2), v(1, -0.5, -0.1), red), box(v(0.6, 0.14, 0.3), v(-0.2, -0.5, 0), brown), box(v(0.6, 0.14, 0.3), v(-1.4, -0.5, -0.2), brown) } },
	["Crystal skull"] = { value = 4900, size = v(3, 3.2, 3.2), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { ball(3, v(0, 0.2, 0.1), rgb(150, 236, 250), Glass), box(v(1.7, 1, 1.6), v(0, -1.1, -0.6), rgb(176, 244, 255), Glass), ball(0.9, v(-0.6, 0.2, -1.1), rgb(40, 60, 110)), ball(0.9, v(0.6, 0.2, -1.1), rgb(40, 60, 110)), ball(0.4, v(-0.6, 0.2, -1.5), rgb(120, 250, 255), Neon), ball(0.4, v(0.6, 0.2, -1.5), rgb(120, 250, 255), Neon) } },
	["Ship in a bottle"] = { value = 5400, size = v(5, 2.6, 2.4), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { clear(rod(2.3, 3.6, v(-0.6, 0.1, 0), rgb(170, 226, 240), Glass), 0.55), clear(rod(1, 1.2, v(1.6, 0.1, 0), rgb(170, 226, 240), Glass), 0.4), rod(0.8, 0.5, v(2.3, 0.1, 0), brown, Wood), box(v(2.2, 0.5, 0.7), v(-0.6, -0.4, 0), rgb(150, 92, 52), Wood), box(v(0.15, 1.3, 0.15), v(-0.6, 0.3, 0), brown), box(v(1.1, 0.8, 0.1), v(-0.6, 0.4, 0), white), box(v(0.5, 0.4, 2.2), v(-1.6, -1.1, 0), brown, Wood), box(v(0.5, 0.4, 2.2), v(0.6, -1.1, 0), brown, Wood) } },
	["Pile of gold"] = { value = 6000, size = v(3.8, 2.2, 3.8), shape = Block, color = gold, hidden = true, pieces = { can(3.8, 0.7, v(0, -0.75, 0), rgb(236, 176, 40), Metal), can(3, 0.7, v(0.1, -0.1, 0), gold, Metal), can(1.9, 0.6, v(-0.1, 0.5, 0.1), rgb(236, 176, 40), Metal), ball(0.8, v(1.1, 0.4, -0.7), rgb(230, 60, 90), Neon), ball(0.7, v(-1.1, 0.4, -0.8), rgb(70, 220, 140), Neon), can(0.9, 0.3, v(0, 0.95, 0), rgb(255, 224, 110), Metal) } },
	["Pirate flag"] = { value = 4000, size = v(3.8, 6, 1), shape = Block, color = black, hidden = true, pieces = { box(v(0.35, 6, 0.35), v(-1.6, 0, 0), brown, Wood), box(v(3.2, 2.3, 0.2), v(0.2, 1.7, 0), rgb(44, 40, 54), Enum.Material.Fabric), ball(1.1, v(0.2, 1.9, 0), white), box(v(0.6, 0.4, 0.9), v(0.2, 1.3, 0), white), ball(0.3, v(-0.05, 1.95, -0.5), black), ball(0.3, v(0.45, 1.95, -0.5), black), box(v(1.4, 0.4, 1), v(-1.2, -2.8, 0), brown, Wood) } },
	["Lightning jar"] = { value = 9200, size = v(2.6, 4, 2.6), shape = Block, color = gold, hidden = true, risk = "glass", pieces = { clear(can(2.6, 3.2, v(0, -0.4, 0), rgb(170, 200, 255), Glass), 0.5), can(2, 0.7, v(0, 1.6, 0), brown, Wood), box(v(0.5, 1.6, 0.4), v(0.2, 0.2, 0), rgb(255, 240, 90), Neon), box(v(0.5, 1.4, 0.4), v(-0.2, -1, 0), rgb(255, 240, 90), Neon) } },
	["Sea mine"] = { value = 10100, size = v(3.6, 3.6, 3.6), shape = Ball, color = rgb(52, 58, 72), material = Metal, risk = "bomb", pieces = { can(0.6, 4.6, v(0, 0, 0), rgb(120, 130, 146), Metal), rod(0.6, 4.6, v(0, 0, 0), rgb(120, 130, 146), Metal), box(v(0.6, 0.6, 4.6), v(0, 0, 0), rgb(120, 130, 146), Metal), can(3.64, 0.4, v(0, 0, 0), red) } },
	["Golden trident"] = { value = 7900, size = v(3, 6.4, 1), shape = Block, color = gold, hidden = true, pieces = { box(v(0.5, 6, 0.5), v(0, 0, 0), gold, Metal), box(v(3, 0.5, 0.6), v(0, 1.2, 0), gold, Metal), box(v(0.5, 1.9, 0.5), v(-1.25, 2.1, 0), gold, Metal), box(v(0.5, 1.9, 0.5), v(1.25, 2.1, 0), gold, Metal), ball(0.8, v(0, 1.2, 0), rgb(60, 200, 230), Neon) } },

	-- In space
	["Little alien"] = { value = 20000, size = v(2.4, 4, 2.4), shape = Block, color = rgb(110, 226, 110), hidden = true, risk = "chicken", noise = "squish", pieces = { can(1.7, 1.8, v(0, -0.9, 0), rgb(96, 206, 100)), ball(2.4, v(0, 0.7, 0), rgb(120, 236, 116)), ball(0.8, v(-0.55, 0.8, -0.95), black), ball(0.8, v(0.55, 0.8, -0.95), black), box(v(0.15, 0.8, 0.15), v(-0.5, 1.9, 0), rgb(96, 206, 100)), box(v(0.15, 0.8, 0.15), v(0.5, 1.9, 0), rgb(96, 206, 100)), ball(0.4, v(-0.5, 2, 0), rgb(255, 130, 220), Neon), ball(0.4, v(0.5, 2, 0), rgb(255, 130, 220), Neon), box(v(0.6, 0.4, 0.9), v(-0.5, -1.8, -0.2), rgb(96, 206, 100)), box(v(0.6, 0.4, 0.9), v(0.5, -1.8, -0.2), rgb(96, 206, 100)) } },
	["Moon rock"] = { value = 11000, size = v(3.2, 2.8, 3), shape = Block, color = rgb(170, 176, 196), material = Enum.Material.Slate, pieces = { ball(1.2, v(-0.9, 1, -0.6), rgb(120, 126, 150)), ball(1, v(0.9, 0.4, -1.3), rgb(120, 126, 150)), ball(1.1, v(1.2, 0.9, 0.7), rgb(196, 202, 218)) } },
	["Moon cheese"] = { value = 10000, size = v(3.6, 2.2, 3), shape = Block, color = rgb(255, 214, 84), pieces = { ball(1, v(-1, 0.9, -0.8), rgb(230, 178, 50)), ball(0.8, v(0.6, 1, 0.5), rgb(230, 178, 50)), ball(1, v(0.9, 0, -1.3), rgb(230, 178, 50)), ball(0.8, v(-0.6, -0.4, -1.4), rgb(230, 178, 50)) } },
	["Space helmet"] = { value = 14000, size = v(3, 3, 3), shape = Block, color = white, hidden = true, pieces = { ball(3, v(0, 0.1, 0), white), box(v(2.2, 1.4, 0.6), v(0, 0.3, -1.25), rgb(255, 180, 60), Glass), can(2.6, 0.5, v(0, -1.25, 0), rgb(255, 120, 50)), box(v(0.4, 1, 1), v(-1.5, 0.2, 0), rgb(150, 160, 180)), box(v(0.4, 1, 1), v(1.5, 0.2, 0), rgb(150, 160, 180)) } },
	["Telescope"] = { value = 15000, size = v(5.4, 3.4, 2.4), shape = Block, color = blue, hidden = true, pieces = { rod(1.7, 3.4, v(-0.8, 0.7, 0), rgb(70, 110, 220)), rod(1.3, 2, v(1.6, 0.7, 0), white), rod(2, 0.4, v(-2.5, 0.7, 0), gold, Metal), box(v(0.5, 2, 0.5), v(0, -0.7, 0), rgb(90, 95, 110), Metal), box(v(3, 0.4, 2.2), v(0, -1.5, 0), rgb(90, 95, 110), Metal) } },
	["Satellite"] = { value = 19000, size = v(6.6, 2.6, 2.4), shape = Block, color = gold, hidden = true, pieces = { box(v(2, 2, 2), v(0, 0, 0), gold, Metal), box(v(2.1, 0.25, 2.1), v(-2.2, 0, 0), rgb(50, 90, 210)), box(v(2.1, 0.25, 2.1), v(2.2, 0, 0), rgb(50, 90, 210)), box(v(0.2, 0.3, 2.2), v(-2.2, 0, 0), white), box(v(0.2, 0.3, 2.2), v(2.2, 0, 0), white), can(1.6, 0.3, v(0, 1.15, 0), white), ball(0.5, v(0, 1.2, 0), red, Neon) } },
	["Oxygen tank"] = { value = 18000, size = v(4.6, 2.2, 2.2), shape = Cylinder, color = rgb(90, 200, 255), material = Metal, risk = "bomb", pieces = { ball(2.2, v(-2.2, 0, 0), rgb(90, 200, 255), Metal), rod(2.26, 0.6, v(0.4, 0, 0), white), rod(0.9, 0.8, v(2.5, 0, 0), rgb(255, 200, 50), Metal) } },
	["Moon flag"] = { value = 9000, size = v(3.4, 6, 1), shape = Block, color = white, hidden = true, pieces = { box(v(0.35, 6, 0.35), v(-1.4, 0, 0), rgb(206, 214, 226), Metal), box(v(2.9, 1.9, 0.2), v(0.2, 1.9, 0), rgb(60, 130, 250), Enum.Material.Fabric), ball(1.1, v(0.2, 1.9, 0), gold), box(v(1.6, 0.4, 1), v(-1.2, -2.8, 0), rgb(150, 156, 176)) } },
	["Robot"] = { value = 17000, size = v(3, 5, 2.4), shape = Block, color = white, hidden = true, pieces = { box(v(2.2, 2.2, 1.8), v(0, -0.3, 0), rgb(214, 222, 238), Metal), box(v(1.8, 1.4, 1.6), v(0, 1.6, 0), rgb(236, 240, 250), Metal), box(v(1.3, 0.5, 0.2), v(0, 1.7, -0.85), rgb(70, 240, 255), Neon), box(v(0.5, 1.8, 0.7), v(-1.3, -0.3, 0), rgb(255, 140, 50)), box(v(0.5, 1.8, 0.7), v(1.3, -0.3, 0), rgb(255, 140, 50)), box(v(0.7, 1, 1), v(-0.6, -1.9, 0), rgb(90, 96, 116)), box(v(0.7, 1, 1), v(0.6, -1.9, 0), rgb(90, 96, 116)), ball(0.5, v(0, 2.5, 0), red, Neon), ball(0.6, v(0.5, 0, -0.9), gold, Neon) } },
	["Jar of stars"] = { value = 21000, size = v(2.6, 3.8, 2.6), shape = Block, color = gold, hidden = true, risk = "glass", pieces = { clear(can(2.6, 3, v(0, -0.4, 0), rgb(190, 220, 255), Glass), 0.55), can(2, 0.7, v(0, 1.45, 0), rgb(130, 80, 220)), ball(0.7, v(-0.5, -1, 0), gold, Neon), ball(0.6, v(0.5, -0.4, -0.3), rgb(255, 150, 230), Neon), ball(0.7, v(-0.2, 0.3, 0.3), rgb(130, 240, 255), Neon), ball(0.5, v(0.4, -1.4, 0.4), gold, Neon) } },
	["Martian egg"] = { value = 31000, size = v(2.8, 2.8, 2.8), shape = Ball, color = rgb(170, 90, 220), risk = "glass", pieces = { ball(0.9, v(0.8, 0.6, -0.8), rgb(120, 255, 150), Neon), ball(0.8, v(-0.9, 0.2, -0.8), rgb(120, 255, 150), Neon), ball(0.9, v(0.2, -0.7, 1), rgb(120, 255, 150), Neon), ball(0.7, v(-0.2, 1.1, 0.4), rgb(120, 255, 150), Neon) } },
	["Ray gun"] = { value = 27000, size = v(5, 3, 1.6), shape = Block, color = red, hidden = true, pieces = { rod(1.5, 2.8, v(0.4, 0.6, 0), rgb(236, 60, 80)), rod(0.8, 1.6, v(-1.6, 0.6, 0), rgb(214, 222, 238), Metal), ball(1, v(-2.2, 0.6, 0), rgb(100, 255, 140), Neon), rod(2, 0.3, v(-0.9, 0.6, 0), gold, Metal), rod(1.9, 0.3, v(-0.2, 0.6, 0), gold, Metal), box(v(0.9, 2, 0.8), v(1.3, -0.7, 0), black), ball(1.2, v(1.8, 0.6, 0), rgb(236, 60, 80)) } },
	["Mars rover"] = { value = 36000, size = v(5, 3.6, 3.4), shape = Block, color = white, hidden = true, pieces = { box(v(4.4, 1.1, 2.2), v(0, -0.2, 0), rgb(240, 242, 250)), box(v(4.6, 0.25, 2.8), v(0, 0.5, 0), rgb(50, 80, 180)), box(v(0.4, 1.4, 0.4), v(-1.6, 1, 0), rgb(150, 160, 180), Metal), box(v(0.8, 0.6, 1.2), v(-1.7, 1.5, 0), white), ball(0.4, v(-2.1, 1.5, -0.3), black), ball(0.4, v(-2.1, 1.5, 0.3), black), ball(1.4, v(-1.7, -1.1, -1.2), black), ball(1.4, v(0, -1.1, -1.2), black), ball(1.4, v(1.7, -1.1, -1.2), black), ball(1.4, v(-1.7, -1.1, 1.2), black), ball(1.4, v(0, -1.1, 1.2), black), ball(1.4, v(1.7, -1.1, 1.2), black) } },
	["Red crystal"] = { value = 28000, size = v(2.6, 4.4, 2.6), shape = Block, color = red, hidden = true, risk = "glass", pieces = { box(v(1.3, 4.4, 1.3), v(0, 0, 0), rgb(255, 70, 90), Neon), box(v(0.9, 2.6, 0.9), v(-0.8, -0.9, 0.3), rgb(214, 40, 80), Glass), box(v(0.9, 3, 0.9), v(0.8, -0.7, -0.4), rgb(255, 140, 140), Glass) } },
	["Plasma ball"] = { value = 33000, size = v(3, 3.8, 3), shape = Block, color = black, hidden = true, risk = "glass", pieces = { can(2.6, 1, v(0, -1.4, 0), black), clear(ball(3, v(0, 0.4, 0), rgb(214, 160, 255), Glass), 0.6), ball(1, v(0, 0.3, 0), rgb(255, 110, 240), Neon), box(v(0.2, 2.4, 0.2), v(0, 0.4, 0), rgb(130, 220, 255), Neon), box(v(2.4, 0.2, 0.2), v(0, 0.4, 0), rgb(130, 220, 255), Neon), box(v(0.2, 0.2, 2.4), v(0, 0.4, 0), rgb(130, 220, 255), Neon) } },
	["Alien plant"] = { value = 24000, size = v(3, 4.8, 3), shape = Block, color = brown, hidden = true, pieces = { can(2.2, 1.4, v(0, -1.7, 0), rgb(236, 120, 60)), can(0.5, 2.4, v(0, 0, 0), rgb(130, 80, 190)), ball(2, v(0, 1.3, 0), rgb(110, 240, 140)), ball(0.9, v(0, 1.3, -0.8), white), ball(0.45, v(0, 1.3, -1.2), black), ball(0.9, v(-1.1, 0.2, 0), rgb(255, 120, 220), Neon), ball(0.9, v(1.1, -0.1, 0), rgb(255, 120, 220), Neon) } },
	["Baby slime"] = { value = 40000, size = v(3, 3, 3), shape = Block, color = rgb(120, 236, 76), hidden = true, risk = "chicken", noise = "squish", pieces = { ball(2.9, v(0, 0, 0), rgb(124, 238, 80)), can(3, 0.6, v(0, -1.2, 0), rgb(110, 222, 68)), ball(0.8, v(-0.55, 0.4, -1.15), white), ball(0.8, v(0.55, 0.4, -1.15), white), ball(0.45, v(-0.55, 0.4, -1.45), black), ball(0.45, v(0.55, 0.4, -1.45), black), box(v(0.8, 0.25, 0.3), v(0, -0.3, -1.4), rgb(36, 90, 44)), ball(0.6, v(0.5, 1.2, 0.3), rgb(200, 255, 160)) } },
	["Slime bomb"] = { value = 44000, size = v(3.2, 3.8, 3.2), shape = Block, color = rgb(120, 236, 76), hidden = true, risk = "bomb", pieces = { ball(3.2, v(0, -0.3, 0), rgb(56, 60, 78), Metal), can(3.24, 0.6, v(0, -0.3, 0), rgb(140, 255, 80), Neon), can(1.1, 0.6, v(0, 1.3, 0), rgb(110, 116, 140), Metal), can(0.2, 0.5, v(0, 1.6, 0), white), ball(0.5, v(0, 1.7, 0), rgb(160, 255, 90), Neon) } },
	["Slime jar"] = { value = 34000, size = v(2.6, 3.8, 2.6), shape = Block, color = rgb(120, 236, 76), hidden = true, risk = "glass", pieces = { clear(can(2.6, 3, v(0, -0.4, 0), rgb(210, 250, 230), Glass), 0.55), can(2.3, 1.9, v(0, -0.85, 0), rgb(130, 244, 80)), can(2, 0.7, v(0, 1.45, 0), rgb(255, 120, 190)), ball(0.6, v(-0.4, 0.3, -0.3), rgb(180, 255, 130)), ball(0.4, v(0.4, 0.6, 0.2), rgb(180, 255, 130)) } },
	["Goo blaster"] = { value = 36000, size = v(5.2, 3, 2), shape = Block, color = rgb(150, 90, 240), hidden = true, pieces = { rod(1.3, 3.4, v(-0.2, 0.2, 0), rgb(160, 96, 250)), rod(1.8, 0.7, v(-2.2, 0.2, 0), rgb(255, 210, 60)), rod(1.1, 0.4, v(-2.5, 0.2, 0), rgb(140, 255, 80), Neon), can(1.4, 1.5, v(0.6, 0.75, 0), rgb(130, 244, 80), Glass), box(v(0.9, 1.7, 0.8), v(1.5, -0.65, 0), black), box(v(0.7, 1.1, 0.7), v(-0.9, -0.8, 0), rgb(255, 210, 60)), box(v(1.2, 1, 1), v(2, 0.2, 0), rgb(120, 70, 200)) } },
	["Glowshroom"] = { value = 30000, size = v(3.6, 3.8, 3.6), shape = Block, color = rgb(196, 104, 255), hidden = true, pieces = { can(1.2, 2.4, v(0, -0.7, 0), rgb(230, 242, 210)), can(3.6, 0.9, v(0, 0.6, 0), rgb(200, 110, 255)), can(2.7, 0.7, v(0, 1.3, 0), rgb(214, 132, 255)), can(3.2, 0.2, v(0, 0.1, 0), rgb(150, 255, 210), Neon), ball(0.7, v(-0.9, 1.1, -0.9), rgb(255, 250, 220)), ball(0.7, v(1, 1.1, -0.6), rgb(255, 250, 220)), ball(0.6, v(0.1, 1.55, 0.2), rgb(255, 250, 220)), can(0.7, 1, v(1.1, -1.4, 0.4), rgb(230, 242, 210)), ball(1.1, v(1.1, -0.8, 0.4), rgb(255, 120, 200)) } },
	["Slime crown"] = { value = 43000, size = v(3.4, 2.8, 3.4), shape = Block, color = gold, hidden = true, pieces = { can(3.3, 1, v(0, -0.2, 0), gold, Metal), box(v(0.8, 1.4, 0.4), v(0, 0.7, -1.45), gold, Metal), box(v(0.8, 1.4, 0.4), v(0, 0.7, 1.45), gold, Metal), box(v(0.4, 1.4, 0.8), v(-1.45, 0.7, 0), gold, Metal), box(v(0.4, 1.4, 0.8), v(1.45, 0.7, 0), gold, Metal), can(3.4, 0.7, v(0, -1.05, 0), rgb(124, 238, 80)), ball(2.2, v(0, 0.1, 0), rgb(124, 238, 80)), ball(0.6, v(0, 0, -1.6), rgb(255, 90, 200), Neon) } },
	["Alien frog"] = { value = 38000, size = v(3.4, 3, 3.4), shape = Block, color = rgb(70, 190, 120), hidden = true, pieces = { ball(2.6, v(0, -0.2, 0.2), rgb(74, 196, 124)), box(v(2.2, 0.25, 0.4), v(0, -0.4, -1.15), rgb(30, 90, 60)), ball(1, v(-0.9, 1, -0.5), white), ball(1, v(0, 1.2, -0.6), white), ball(1, v(0.9, 1, -0.5), white), ball(0.5, v(-0.9, 1, -0.95), black), ball(0.5, v(0, 1.2, -1.05), black), ball(0.5, v(0.9, 1, -0.95), black), box(v(0.9, 0.5, 2.6), v(-1.25, -1.2, 0), rgb(56, 164, 100)), box(v(0.9, 0.5, 2.6), v(1.25, -1.2, 0), rgb(56, 164, 100)) } },
	["Goo beaker"] = { value = 33000, size = v(3, 4, 3), shape = Block, color = rgb(255, 110, 200), hidden = true, risk = "glass", pieces = { clear(can(3, 1.8, v(0, -1, 0), rgb(214, 240, 255), Glass), 0.5), clear(can(1.3, 1.8, v(0, 0.8, 0), rgb(214, 240, 255), Glass), 0.5), can(2.7, 1.3, v(0, -1.2, 0), rgb(255, 110, 210), Neon), ball(0.7, v(-0.2, 0.3, 0), rgb(255, 170, 230)), ball(0.5, v(0.2, 1, 0), rgb(255, 170, 230)), ball(0.8, v(0, 1.6, 0), rgb(255, 170, 230)) } },
	["Jelly fossil"] = { value = 40000, size = v(3.2, 3.2, 3.2), shape = Block, color = rgb(120, 236, 76), hidden = true, pieces = { clear(box(v(3.2, 3.2, 3.2), v(0, 0, 0), rgb(130, 244, 90), Glass), 0.5), box(v(0.35, 2.2, 0.35), v(0, 0, 0), rgb(246, 238, 214)), box(v(1.8, 0.3, 0.3), v(0, 0.5, 0), rgb(246, 238, 214)), box(v(1.4, 0.3, 0.3), v(0, -0.1, 0), rgb(246, 238, 214)), box(v(1, 0.3, 0.3), v(0, -0.7, 0), rgb(246, 238, 214)), ball(0.9, v(0, 1, -0.1), rgb(246, 238, 214)) } },
	["Tiny black hole"] = { value = 64000, size = v(3.6, 3.6, 3.6), shape = Block, color = black, hidden = true, risk = "bomb", pieces = { ball(2, v(0, 0.2, 0), rgb(8, 4, 16)), can(3.6, 0.2, v(0, 0.2, 0), rgb(255, 150, 60), Neon), can(2.8, 0.26, v(0, 0.2, 0), rgb(255, 224, 160), Neon), can(2.4, 0.5, v(0, -1.55, 0), rgb(110, 116, 140), Metal), can(0.6, 0.8, v(0, -1, 0), rgb(110, 116, 140), Metal), box(v(0.3, 3.4, 0.3), v(-1.65, 0, 0), rgb(110, 116, 140), Metal), box(v(0.3, 3.4, 0.3), v(1.65, 0, 0), rgb(110, 116, 140), Metal) } },
	["Unstable core"] = { value = 56000, size = v(3, 4.4, 3), shape = Block, color = blue, hidden = true, risk = "bomb", pieces = { can(3, 0.7, v(0, -1.85, 0), rgb(90, 96, 116), Metal), can(3, 0.7, v(0, 1.85, 0), rgb(90, 96, 116), Metal), clear(can(2.4, 3, v(0, 0, 0), rgb(130, 255, 220), Glass), 0.5), ball(1.7, v(0, 0, 0), rgb(110, 255, 190), Neon), box(v(0.4, 3.2, 0.4), v(-1.2, 0, -0.6), rgb(255, 200, 50), Metal), box(v(0.4, 3.2, 0.4), v(1.2, 0, -0.6), rgb(255, 200, 50), Metal) } },
	["Fallen star"] = { value = 45000, size = v(3.4, 3.4, 3.4), shape = Block, color = gold, hidden = true, pieces = { ball(2.2, v(0, 0, 0), rgb(255, 226, 90), Neon), box(v(3.4, 0.9, 0.9), v(0, 0, 0), rgb(255, 206, 60), Neon), box(v(0.9, 3.4, 0.9), v(0, 0, 0), rgb(255, 206, 60), Neon), box(v(0.9, 0.9, 3.4), v(0, 0, 0), rgb(255, 206, 60), Neon), ball(0.4, v(-0.4, 0.3, -1.05), black), ball(0.4, v(0.4, 0.3, -1.05), black) } },
	["Cosmic crown"] = { value = 50000, size = v(3.4, 2.6, 3.4), shape = Block, color = gold, hidden = true, pieces = { can(3.4, 1.1, v(0, -0.7, 0), gold, Metal), can(2.6, 1.2, v(0, -0.6, 0), rgb(130, 60, 220)), box(v(0.7, 1.8, 0.4), v(0, 0.3, -1.5), gold, Metal), box(v(0.7, 1.8, 0.4), v(0, 0.3, 1.5), gold, Metal), box(v(0.4, 1.8, 0.7), v(-1.5, 0.3, 0), gold, Metal), box(v(0.4, 1.8, 0.7), v(1.5, 0.3, 0), gold, Metal), ball(0.7, v(0, 1, -1.5), rgb(255, 80, 200), Neon), ball(0.7, v(0, 1, 1.5), rgb(90, 230, 255), Neon), ball(0.7, v(-1.5, 1, 0), rgb(120, 255, 150), Neon), ball(0.7, v(1.5, 1, 0), rgb(120, 255, 150), Neon) } },
	["Time machine"] = { value = 72000, size = v(3.4, 6, 3.4), shape = Block, color = rgb(50, 90, 220), pieces = { box(v(3.7, 0.5, 3.7), v(0, 2.8, 0), rgb(36, 60, 160)), box(v(3.7, 0.5, 3.7), v(0, -2.8, 0), rgb(36, 60, 160)), box(v(2.4, 1.2, 0.2), v(0, 1.5, -1.7), rgb(255, 240, 170), Neon), rod(1.6, 0.2, v(0, 0, 0), white), box(v(2.4, 2.6, 0.2), v(0, -0.8, -1.7), rgb(70, 120, 250)), ball(0.4, v(0.8, -0.6, -1.85), gold, Metal), ball(0.8, v(0, 3.1, 0), rgb(130, 240, 255), Neon) } },
	["Pocket planet"] = { value = 53000, size = v(4.4, 3, 4.4), shape = Block, color = blue, hidden = true, risk = "glass", pieces = { ball(3, v(0, 0, 0), rgb(255, 150, 90)), can(4.4, 0.2, v(0, 0, 0), rgb(255, 226, 170)), ball(1.2, v(-0.6, 0.7, -0.8), rgb(230, 110, 70)), ball(1, v(0.7, -0.6, -0.9), rgb(230, 110, 70)) } },

	-- Big deliveries: one for each level, all the same size so they go in anything.
	-- They are worth as much as the level's first star.
	["Hot tub"] = big(300, {
		can(5, 2.6, v(0, -1.2, -1), rgb(150, 96, 58), Wood), can(5, 2.6, v(0, -1.2, 1), rgb(150, 96, 58), Wood), can(4.3, 0.2, v(0, 0.12, -1), rgb(90, 205, 250), Neon), can(4.3, 0.2, v(0, 0.12, 1), rgb(90, 205, 250), Neon),
		ball(0.9, v(-1, 0.3, -1.4), white), ball(0.7, v(0.9, 0.3, 0.5), white), ball(0.8, v(-0.4, 0.3, 1.6), white), ball(1, v(1, 0.7, -1.5), gold), ball(0.6, v(1, 1.3, -1.8), gold), box(v(0.4, 0.2, 0.4), v(1, 1.25, -2.2), rgb(255, 130, 40)),
	}),
	["Prize cow"] = big(500, {
		box(v(3, 2.6, 4.4), v(0, 0.2, 0.7), white), box(v(3.1, 1.3, 1.4), v(0, 0.8, 1.6), black), box(v(3.1, 1.2, 1), v(0, -0.2, -0.3), black), box(v(2.2, 2, 1.8), v(0, 1.4, -2.2), white), box(v(2.3, 0.9, 0.9), v(0, 0.8, -3), rgb(255, 170, 180)),
		ball(0.4, v(-0.7, 1.8, -3.1), black), ball(0.4, v(0.7, 1.8, -3.1), black), box(v(4, 0.5, 0.6), v(0, 2, -1.8), black), box(v(0.7, 1.5, 0.7), v(-1.1, -1.75, -1), white), box(v(0.7, 1.5, 0.7), v(1.1, -1.75, -1), white),
		box(v(0.7, 1.5, 0.7), v(-1.1, -1.75, 2.4), white), box(v(0.7, 1.5, 0.7), v(1.1, -1.75, 2.4), white), ball(1, v(0, 0.2, -3), blue),
	}),
	["Ice castle"] = big(900, {
		box(v(4.6, 2.6, 6.6), v(0, -1.2, 0), rgb(176, 228, 255)), can(1.6, 4, v(-1.7, -0.5, -2.7), rgb(206, 240, 255)), can(1.6, 4, v(1.7, -0.5, -2.7), rgb(206, 240, 255)), can(1.6, 4, v(-1.7, -0.5, 2.7), rgb(206, 240, 255)), can(1.6, 4, v(1.7, -0.5, 2.7), rgb(206, 240, 255)),
		can(2.2, 2, v(0, 1, 0), rgb(150, 214, 255)), can(1.2, 0.5, v(0, 2.2, 0), white), box(v(1.4, 1.7, 0.2), v(0, -1.6, -3.3), rgb(80, 150, 230)), can(1.7, 0.4, v(-1.7, 1.6, -2.7), white), can(1.7, 0.4, v(1.7, 1.6, -2.7), white), can(1.7, 0.4, v(-1.7, 1.6, 2.7), white), can(1.7, 0.4, v(1.7, 1.6, 2.7), white),
	}),
	["Stagecoach"] = big(2800, {
		box(v(3.4, 2.8, 4), v(0, 0.4, 0.5), red), box(v(3.8, 0.4, 4.6), v(0, 2, 0.5), brown, Wood), box(v(3.5, 0.3, 4.1), v(0, 0.1, 0.5), gold), box(v(3.5, 1.2, 1.1), v(0, 1, 0.5), rgb(90, 200, 240)), box(v(3, 0.4, 2), v(0, -0.6, -2.4), brown, Wood), box(v(3, 1, 0.4), v(0, 0, -1.6), brown, Wood),
		rod(2.4, 0.5, v(-2, -1.3, 2), gold), rod(2.4, 0.5, v(2, -1.3, 2), gold), rod(2, 0.5, v(-2, -1.5, -2), gold), rod(2, 0.5, v(2, -1.5, -2), gold), rod(0.8, 4.7, v(0, -1.3, 2), brown), rod(0.8, 4.7, v(0, -1.5, -2), brown),
	}),
	["Doomsday machine"] = big(8000, {
		box(v(4.8, 1.2, 6.8), v(0, -1.9, 0), rgb(70, 76, 96), Metal), box(v(4, 2.4, 2), v(0, -0.2, 2), rgb(120, 70, 210)), box(v(3.2, 1.2, 0.2), v(0, 0, 0.95), rgb(80, 250, 190), Neon), can(2.2, 2.4, v(0, -0.2, -1.4), rgb(100, 108, 130), Metal), ball(2.2, v(0, 1.2, -1.4), rgb(255, 90, 60), Neon),
		can(0.3, 1.2, v(-1.4, 1.6, 2), rgb(210, 216, 230), Metal), can(0.3, 1.2, v(1.4, 1.6, 2), rgb(210, 216, 230), Metal), ball(0.6, v(-1.4, 2.2, 2), rgb(255, 230, 80), Neon), ball(0.6, v(1.4, 2.2, 2), rgb(255, 230, 80), Neon), box(v(4.9, 0.4, 6.9), v(0, -1.9, 0), gold),
	}),
	["Submarine"] = big(15000, {
		box(v(3.4, 3, 4.4), v(0, -0.6, 0), rgb(255, 206, 50)), ball(3.4, v(0, -0.6, -1.8), rgb(255, 206, 50)), ball(3.4, v(0, -0.6, 1.6), rgb(255, 206, 50)), can(1.8, 1.6, v(0, 1.4, 0.2), rgb(236, 170, 40)), can(0.35, 1, v(0, 2, 0.6), black), box(v(0.35, 0.35, 0.8), v(0, 2.3, 0.4), black),
		rod(1.2, 3.6, v(0, -0.4, -1.1), white), rod(0.9, 3.7, v(0, -0.4, -1.1), rgb(90, 200, 240)), rod(1.2, 3.6, v(0, -0.4, 0.7), white), rod(0.9, 3.7, v(0, -0.4, 0.7), rgb(90, 200, 240)), box(v(3, 0.4, 0.4), v(0, -0.6, 3.2), red), box(v(0.4, 3, 0.4), v(0, -0.6, 3.2), red),
	}),
	["Baby whale"] = big(28000, {
		ball(4.6, v(0, -0.2, -0.9), rgb(80, 140, 230)), box(v(3.4, 2.8, 3), v(0, -0.3, 0.9), rgb(80, 140, 230)), box(v(2, 1.6, 1.4), v(0, 0, 2.6), rgb(80, 140, 230)), box(v(4.6, 0.5, 1.4), v(0, 0.9, 2.8), rgb(60, 112, 200)), box(v(3.2, 0.9, 3.8), v(0, -2, -0.4), rgb(224, 236, 250)),
		ball(0.7, v(-1.5, 0.5, -2.4), white), ball(0.7, v(1.5, 0.5, -2.4), white), ball(0.4, v(-1.6, 0.5, -2.7), black), ball(0.4, v(1.6, 0.5, -2.7), black), box(v(4.9, 0.4, 1.3), v(0, -1.2, -0.2), rgb(60, 112, 200)), can(0.4, 0.8, v(0, 2, -0.9), rgb(150, 225, 255), Neon),
	}),
	["Kraken statue"] = big(55000, {
		box(v(4.8, 0.8, 6.8), v(0, -2.1, 0), rgb(110, 116, 132), Enum.Material.Slate), ball(3.6, v(0, 0.6, 0.4), rgb(236, 176, 60), Metal), ball(0.9, v(-0.9, 0.9, -1.2), white), ball(0.9, v(0.9, 0.9, -1.2), white), ball(0.5, v(-0.9, 0.9, -1.6), black), ball(0.5, v(0.9, 0.9, -1.6), black),
		box(v(0.8, 0.8, 2.6), v(-1.6, -1.3, -1.8), gold, Metal), box(v(0.8, 0.8, 2.6), v(1.6, -1.3, -1.8), gold, Metal), box(v(0.8, 0.8, 2.6), v(-1.6, -1.3, 2), gold, Metal), box(v(0.8, 0.8, 2.6), v(1.6, -1.3, 2), gold, Metal), box(v(0.8, 1.8, 0.8), v(-1.6, -0.5, -2.8), gold, Metal), box(v(0.8, 1.8, 0.8), v(1.6, -0.5, -2.8), gold, Metal),
	}),
	["Storm machine"] = big(80000, {
		box(v(4.8, 1.4, 6.8), v(0, -1.8, 0), rgb(76, 84, 130), Metal), can(1.6, 1.4, v(0, -0.4, 0), rgb(150, 160, 190), Metal), ball(2.6, v(-0.9, 1, -0.8), rgb(196, 204, 226)), ball(2.8, v(0.8, 1, 0.4), rgb(214, 220, 238)), ball(2.2, v(-0.6, 1, 1.4), rgb(180, 190, 216)),
		box(v(0.5, 1.4, 0.3), v(-1.4, -0.6, -2), rgb(255, 226, 70), Neon), box(v(0.5, 1.2, 0.3), v(-1.1, -1, -2.2), rgb(255, 226, 70), Neon), box(v(0.5, 1.4, 0.3), v(1.5, -0.6, 2), rgb(255, 226, 70), Neon), box(v(3, 0.7, 0.2), v(0, -1.7, -3.4), rgb(80, 220, 255), Neon),
	}),
	["Space capsule"] = big(130000, {
		can(4.8, 1, v(0, -1.9, 0), rgb(90, 96, 116), Metal), can(4.4, 1.4, v(0, -0.8, 0), white), can(3.4, 1.2, v(0, 0.5, 0), white), can(2.2, 1, v(0, 1.6, 0), rgb(255, 120, 50)), box(v(1.4, 1.4, 0.4), v(0, 0.1, -1.9), rgb(90, 200, 240)), can(4.5, 0.4, v(0, -1.3, 0), rgb(255, 120, 50)),
		box(v(3, 0.25, 1.8), v(0, -0.6, 2.6), rgb(50, 90, 210)), box(v(3, 0.25, 1.8), v(0, -0.6, -2.6), rgb(50, 90, 210)),
	}),
	["Crashed saucer"] = big(220000, {
		can(5, 0.8, v(0, -0.6, -1), rgb(180, 190, 214), Metal), can(5, 0.8, v(0, -0.6, 1), rgb(180, 190, 214), Metal), can(3.4, 0.8, v(0, -1.4, 0), rgb(120, 130, 160), Metal), can(3, 0.6, v(0, 0.1, 0), rgb(120, 130, 160), Metal), clear(ball(3, v(0, 0.8, 0), rgb(140, 255, 180), Glass), 0.45),
		ball(1.2, v(0, 0.8, 0), rgb(110, 226, 110)), ball(0.3, v(-0.3, 1, -0.6), black), ball(0.3, v(0.3, 1, -0.6), black), ball(0.7, v(-1.8, -0.6, -2.2), rgb(255, 90, 160), Neon), ball(0.7, v(1.8, -0.6, -2.2), rgb(255, 226, 80), Neon), ball(0.7, v(-1.8, -0.6, 2.2), rgb(80, 230, 255), Neon), ball(0.7, v(1.8, -0.6, 2.2), rgb(255, 90, 160), Neon),
		can(1, 0.8, v(0, -2.1, -1.6), rgb(90, 96, 116), Metal), can(1, 0.8, v(0, -2.1, 1.6), rgb(90, 96, 116), Metal),
	}),
	["King slime"] = big(400000, {
		can(5, 1.6, v(0, -1.7, -0.9), rgb(110, 222, 68)), can(5, 1.6, v(0, -1.7, 0.9), rgb(110, 222, 68)), ball(4.4, v(0, -0.4, 0), rgb(130, 244, 84)), ball(0.9, v(-0.9, 0.1, -1.9), white), ball(0.9, v(0.9, 0.1, -1.9), white), ball(0.5, v(-0.9, 0.1, -2.3), black), ball(0.5, v(0.9, 0.1, -2.3), black), box(v(1.4, 0.3, 0.3), v(0, -0.8, -2.2), rgb(40, 90, 30)),
		can(2.4, 0.6, v(0, 1.7, 0), gold, Metal), box(v(0.5, 0.8, 0.4), v(0, 2.1, -1), gold, Metal), box(v(0.5, 0.8, 0.4), v(-0.9, 2.1, 0.5), gold, Metal), box(v(0.5, 0.8, 0.4), v(0.9, 2.1, 0.5), gold, Metal),
	}),
	["Star engine"] = big(600000, {
		box(v(4.8, 0.8, 6.8), v(0, -2.1, 0), rgb(50, 44, 80), Metal), can(3, 0.6, v(0, -1.4, 0), rgb(130, 60, 220)), ball(2.8, v(0, 0.3, 0), rgb(255, 226, 90), Neon), box(v(0.7, 4, 0.7), v(-2, -0.2, -2.6), rgb(130, 60, 220)), box(v(0.7, 4, 0.7), v(2, -0.2, -2.6), rgb(130, 60, 220)), box(v(0.7, 4, 0.7), v(-2, -0.2, 2.6), rgb(130, 60, 220)), box(v(0.7, 4, 0.7), v(2, -0.2, 2.6), rgb(130, 60, 220)),
		box(v(4.8, 0.6, 0.8), v(0, 2, -2.6), gold, Metal), box(v(4.8, 0.6, 0.8), v(0, 2, 2.6), gold, Metal), rod(0.4, 4.6, v(0, 0.3, 0), rgb(90, 230, 255), Neon),
	}),
}

return Catalog
