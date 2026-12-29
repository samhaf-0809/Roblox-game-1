--!strict
-- Our own chunky 3D icons, built from parts and drawn inside ViewportFrames
-- with a thick black outline. No uploaded images needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("CargoCatalog"))
local Body = require(Shared:WaitForChild("VehicleBody"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))

local rgb = Color3.fromRGB

type Piece = { shape: string, size: Vector3, at: CFrame, color: Color3 }

local RED, DARKRED, GOLD, ORANGE = rgb(236, 52, 72), rgb(176, 26, 56), rgb(255, 196, 30), rgb(255, 132, 24)
local WHITE, CREAM, GREY, DARK = rgb(255, 255, 255), rgb(255, 232, 190), rgb(168, 178, 196), rgb(52, 54, 72)
local GREEN, LIME, BLUE, SKY = rgb(34, 160, 70), rgb(120, 226, 70), rgb(30, 110, 240), rgb(120, 214, 255)
local BROWN, TAN, PURPLE = rgb(128, 76, 44), rgb(214, 152, 92), rgb(150, 70, 240)

-- A block, ball or cylinder. Cylinders run left to right until turned.
local function p(shape: string, sx: number, sy: number, sz: number, x: number, y: number, z: number, color: Color3, rx: number?, ry: number?, rz: number?): Piece
	return { shape = shape, size = Vector3.new(sx, sy, sz), at = CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)), color = color }
end
local function van(body: Color3, trim: Color3): { Piece }
	return {
		p("Block", 3.4, 1.9, 2, -0.7, 0.5, 0, body), p("Block", 1.3, 1.2, 2, 1.6, 0.15, 0, body),
		p("Block", 0.5, 0.7, 1.7, 1.25, 0.95, 0, SKY, 0, 0, 25), p("Block", 0.7, 0.6, 2.06, 1.35, 0.42, 0, SKY),
		p("Block", 3.42, 0.35, 2.06, -0.7, 0.2, 0, trim), p("Block", 0.3, 0.3, 2.1, 2.2, -0.35, 0, GREY),
		p("Cylinder", 0.5, 1.2, 1.2, -1.4, -0.6, 0.85, DARK, 0, 90), p("Cylinder", 0.5, 1.2, 1.2, 1.4, -0.6, 0.85, DARK, 0, 90),
		p("Cylinder", 0.6, 0.55, 0.55, -1.4, -0.6, 0.85, WHITE, 0, 90), p("Cylinder", 0.6, 0.55, 0.55, 1.4, -0.6, 0.85, WHITE, 0, 90),
	}
end

local models: { [string]: { Piece } } = {
	friends = {
		p("Block", 2, 2, 1.2, 0.95, -1, -0.8, PURPLE), p("Ball", 1.7, 1.7, 1.7, 0.95, 0.85, -0.8, CREAM),
		p("Block", 2.2, 2.1, 1.3, -0.75, -1.1, 0.5, BLUE), p("Ball", 1.9, 1.9, 1.9, -0.75, 0.85, 0.5, CREAM),
		p("Ball", 0.3, 0.42, 0.3, -1.1, 0.95, 1.4, DARK), p("Ball", 0.3, 0.42, 0.3, -0.4, 0.95, 1.4, DARK),
	},
	gift = {
		p("Block", 3, 2.2, 3, 0, -0.6, 0, RED), p("Block", 3.5, 0.8, 3.5, 0, 0.8, 0, RED),
		p("Block", 0.8, 2.22, 3.06, 0, -0.6, 0, GOLD), p("Block", 3.06, 2.22, 0.8, 0, -0.6, 0, GOLD),
		p("Block", 0.85, 0.86, 3.58, 0, 0.82, 0, GOLD), p("Block", 3.58, 0.86, 0.85, 0, 0.82, 0, GOLD),
		p("Block", 1.5, 0.8, 0.6, -0.85, 1.75, 0, ORANGE, 0, 0, -32), p("Block", 1.5, 0.8, 0.6, 0.85, 1.75, 0, ORANGE, 0, 0, 32),
		p("Ball", 0.9, 0.9, 0.9, 0, 1.5, 0.1, GOLD),
	},
	clipboard = {
		p("Block", 3.4, 4.2, 0.5, 0, -0.2, 0, BROWN), p("Block", 2.8, 3.4, 0.5, 0, -0.35, 0.2, WHITE), p("Block", 1.7, 0.7, 0.8, 0, 1.75, 0.2, GREY), p("Cylinder", 0.6, 0.8, 0.8, 0, 2.2, 0.1, GREY, 0, 90),
		p("Block", 1.2, 0.35, 0.3, 0.55, 0.55, 0.4, DARK), p("Block", 1.2, 0.35, 0.3, 0.55, -0.45, 0.4, DARK), p("Block", 1.2, 0.35, 0.3, 0.55, -1.45, 0.4, DARK),
		p("Block", 0.6, 0.6, 0.4, -0.75, 0.55, 0.4, GREEN), p("Block", 0.6, 0.6, 0.4, -0.75, -0.45, 0.4, GREEN), p("Block", 0.6, 0.6, 0.4, -0.75, -1.45, 0.4, RED),
	},
	calendar = {
		p("Block", 3.6, 3.4, 0.7, 0, 0, 0, WHITE), p("Block", 3.62, 1, 0.76, 0, 1.4, 0, RED),
		p("Block", 0.35, 0.9, 0.95, -0.9, 1.9, 0, GREY), p("Block", 0.35, 0.9, 0.95, 0.9, 1.9, 0, GREY),
		p("Block", 0.6, 0.55, 0.8, -1, 0.25, 0, GREY), p("Block", 0.6, 0.55, 0.8, 0, 0.25, 0, GREY), p("Block", 0.6, 0.55, 0.8, 1, 0.25, 0, GREY),
		p("Block", 0.6, 0.55, 0.8, -1, -0.8, 0, GREY), p("Block", 0.95, 0.9, 0.86, 0.3, -0.85, 0, ORANGE),
	},
	crown = {
		p("Cylinder", 0.9, 3.6, 3.6, 0, -1.1, 0, GOLD, 0, 0, 90), p("Cylinder", 0.35, 3.8, 3.8, 0, -1.6, 0, ORANGE, 0, 0, 90),
		p("Block", 1.1, 2.2, 0.6, 0, 0.1, 1.4, GOLD, 0, 0, 45), p("Block", 1.1, 1.9, 0.6, -1.35, 0, 0.7, GOLD, 0, -50, 14), p("Block", 1.1, 1.9, 0.6, 1.35, 0, 0.7, GOLD, 0, 50, -14),
		p("Ball", 0.85, 0.85, 0.85, 0, 1.35, 1.4, RED), p("Ball", 0.75, 0.75, 0.75, -1.7, 1.2, 0.7, SKY), p("Ball", 0.75, 0.75, 0.75, 1.7, 1.2, 0.7, LIME),
		p("Ball", 0.7, 0.8, 0.5, 0, -1.05, 1.75, RED), p("Ball", 0.5, 0.6, 0.5, -1.05, -1.05, 1.45, SKY), p("Ball", 0.5, 0.6, 0.5, 1.05, -1.05, 1.45, SKY),
	},
	bag = {
		p("Block", 3.4, 3, 1.8, 0, -0.7, 0, GREEN), p("Block", 3.44, 0.5, 1.84, 0, 0.75, 0, LIME),
		p("Block", 0.35, 1.3, 0.35, -0.85, 1.4, 0, CREAM), p("Block", 0.35, 1.3, 0.35, 0.85, 1.4, 0, CREAM), p("Block", 2.05, 0.35, 0.35, 0, 2.05, 0, CREAM),
		p("Block", 1.3, 1.3, 0.4, 0, -0.75, 0.85, WHITE, 0, 0, 15), p("Block", 0.5, 0.5, 0.5, 0, -0.75, 0.9, GREEN, 0, 0, 15),
	},
	map = {
		p("Block", 1.5, 3, 0.25, -1.35, 0, 0, LIME, 0, 28), p("Block", 1.5, 3, 0.25, 0, 0, 0, CREAM, 0, -28), p("Block", 1.5, 3, 0.25, 1.35, 0, 0, LIME, 0, 28),
		p("Block", 0.9, 0.3, 0.32, -1.35, -0.8, 0, BLUE, 0, 28, 20), p("Block", 0.9, 0.3, 0.32, 0, -0.3, 0, BLUE, 0, -28, 30),
		p("Ball", 1.3, 1.3, 1.3, 1, 1.4, 0.7, RED), p("Block", 0.35, 1.2, 0.35, 1, 0.5, 0.7, DARKRED), p("Ball", 0.55, 0.55, 0.55, 1.05, 1.5, 1.2, WHITE),
	},
	wrench = {
		p("Block", 0.95, 3, 0.6, 0, -0.5, 0, GREY, 0, 0, -40), p("Block", 0.5, 1.9, 0.68, -0.08, -0.6, 0, RED, 0, 0, -40),
		p("Block", 1.9, 0.8, 0.7, 1.15, 0.87, 0, GREY, 0, 0, -40),
		p("Block", 0.65, 1.2, 0.7, 1.05, 1.95, 0, GREY, 0, 0, -40), p("Block", 0.65, 1.2, 0.7, 2.1, 1.05, 0, GREY, 0, 0, -40),
	},
	cash = {
		p("Block", 3.6, 0.55, 2, 0, -0.75, 0, GREEN), p("Block", 3.6, 0.55, 2, 0.15, -0.1, 0.05, LIME, 0, 5), p("Block", 3.6, 0.55, 2, -0.05, 0.55, 0, GREEN, 0, -4),
		p("Block", 0.85, 1.95, 2.12, 0, -0.08, 0, CREAM), p("Cylinder", 0.14, 1.2, 1.2, 0, 0.92, 0, GOLD, 0, 0, 90),
	},
	coins = {
		p("Cylinder", 0.5, 2, 2, -0.8, -1, 0, ORANGE, 0, 0, 90), p("Cylinder", 0.5, 2, 2, -0.7, -0.45, 0, GOLD, 0, 0, 90), p("Cylinder", 0.5, 2, 2, -0.85, 0.1, 0, ORANGE, 0, 0, 90),
		p("Cylinder", 0.5, 2, 2, -0.75, 0.65, 0, GOLD, 0, 0, 90), p("Cylinder", 0.5, 2, 2, 1.2, -1, 0.4, ORANGE, 0, 0, 90), p("Cylinder", 0.5, 2, 2, 1.3, -0.45, 0.4, GOLD, 0, 0, 90),
	},
	bolt = {
		p("Block", 1.5, 2.4, 0.8, 0.1, 1, 0, GOLD, 0, 0, -26), p("Block", 1.15, 2, 0.8, 0.3, -0.75, 0, GOLD, 0, 0, -26), p("Block", 0.6, 1.4, 0.8, -0.3, -1.9, 0, GOLD, 0, 0, -26),
	},
	spring = {
		p("Cylinder", 0.45, 2.6, 2.6, 0, 1.6, 0, DARK, 0, 0, 90), p("Cylinder", 0.35, 2, 2, 0, 1.05, 0, RED, 0, 0, 100), p("Cylinder", 0.35, 2, 2, 0, 0.4, 0, RED, 0, 0, 100),
		p("Cylinder", 0.35, 2, 2, 0, -0.25, 0, RED, 0, 0, 100), p("Cylinder", 0.35, 2, 2, 0, -0.9, 0, RED, 0, 0, 100), p("Cylinder", 3, 0.8, 0.8, 0, 0, 0, GREY, 0, 0, 90),
		p("Cylinder", 0.45, 2.6, 2.6, 0, -1.5, 0, DARK, 0, 0, 90),
	},
	wall = {
		p("Block", 1.7, 0.85, 1.1, -0.9, -1, 0, ORANGE), p("Block", 1.7, 0.85, 1.1, 0.9, -1, 0, RED), p("Block", 0.8, 0.85, 1.1, -1.35, -0.05, 0, RED),
		p("Block", 1.7, 0.85, 1.1, 0, -0.05, 0, ORANGE), p("Block", 0.8, 0.85, 1.1, 1.35, -0.05, 0, RED), p("Block", 1.7, 0.85, 1.1, -0.9, 0.9, 0, ORANGE), p("Block", 1.7, 0.85, 1.1, 0.9, 0.9, 0, RED),
	},
	arrows = {
		p("Block", 3, 0.8, 0.8, 0, 0, 0, GOLD), p("Block", 0.75, 1.9, 0.82, 1.55, 0.55, 0, GOLD, 0, 0, 45), p("Block", 0.75, 1.9, 0.82, 1.55, -0.55, 0, GOLD, 0, 0, -45),
		p("Block", 0.75, 1.9, 0.82, -1.55, 0.55, 0, GOLD, 0, 0, -45), p("Block", 0.75, 1.9, 0.82, -1.55, -0.55, 0, GOLD, 0, 0, 45),
	},
	house = {
		p("Block", 2.8, 2, 2.4, 0, -0.7, 0, CREAM), p("Block", 2.5, 0.5, 2.9, -0.85, 0.95, 0, RED, 0, 0, 42), p("Block", 2.5, 0.5, 2.9, 0.85, 0.95, 0, RED, 0, 0, -42),
		p("Block", 1.7, 1.7, 2.3, 0, 0.3, 0, CREAM, 0, 0, 45), p("Block", 0.8, 1.3, 0.2, -0.5, -1.05, 1.2, BROWN), p("Block", 0.8, 0.8, 0.2, 0.7, -0.6, 1.2, SKY),
	},
	tractor = {
		p("Block", 2.4, 1.1, 1.4, 0.7, 0, 0, GREEN), p("Block", 1.5, 1.1, 1.6, -1, 0, 0, GREEN), p("Block", 1.2, 1.2, 1.4, -1, 1.1, 0, SKY), p("Block", 1.7, 0.3, 1.8, -1, 1.85, 0, GREEN),
		p("Block", 0.3, 1.2, 0.3, 1.2, 1, 0, DARK), p("Cylinder", 0.6, 2.2, 2.2, -1, -0.6, 0.95, DARK, 0, 90), p("Cylinder", 0.7, 1.1, 1.1, -1, -0.6, 0.95, GOLD, 0, 90),
		p("Cylinder", 0.5, 1.4, 1.4, 1.4, -0.95, 0.85, DARK, 0, 90), p("Cylinder", 0.6, 0.7, 0.7, 1.4, -0.95, 0.85, GOLD, 0, 90),
	},
	snowman = {
		p("Ball", 2.6, 2.6, 2.6, 0, -1.2, 0, WHITE), p("Ball", 1.9, 1.9, 1.9, 0, 0.6, 0, WHITE), p("Cylinder", 0.25, 2, 2, 0, 1.35, 0, DARK, 0, 0, 90), p("Cylinder", 1.1, 1.3, 1.3, 0, 1.9, 0, DARK, 0, 0, 90),
		p("Cylinder", 0.45, 1.9, 1.9, 0, -0.15, 0, RED, 0, 0, 90), p("Block", 0.3, 0.3, 1, 0.1, 0.6, 1.2, ORANGE), p("Ball", 0.3, 0.3, 0.3, -0.35, 0.9, 0.85, DARK), p("Ball", 0.3, 0.3, 0.3, 0.45, 0.9, 0.8, DARK),
	},
	dynamite = {
		p("Cylinder", 3, 1.1, 1.1, -1, -0.4, 0, RED, 0, 0, 90), p("Cylinder", 3, 1.1, 1.1, 1, -0.4, 0, RED, 0, 0, 90), p("Cylinder", 3, 1.1, 1.1, 0, -0.4, 0.5, RED, 0, 0, 90),
		p("Block", 3.2, 0.6, 1.5, 0, -0.4, 0.4, DARK), p("Block", 0.25, 1, 0.25, 0.15, 1.5, 0.5, CREAM, 0, 0, -20), p("Ball", 0.9, 0.9, 0.9, 0.4, 2.1, 0.5, GOLD),
	},
	volcano = {
		p("Cylinder", 0.7, 4.4, 4.4, 0, -1.6, 0, BROWN, 0, 0, 90), p("Cylinder", 0.7, 3.8, 3.8, 0, -1, 0, BROWN, 0, 0, 90), p("Cylinder", 0.7, 3.2, 3.2, 0, -0.4, 0, BROWN, 0, 0, 90), p("Cylinder", 0.7, 2.6, 2.6, 0, 0.2, 0, BROWN, 0, 0, 90),
		p("Cylinder", 0.7, 2.2, 2.2, 0, 0.7, 0, ORANGE, 0, 0, 90), p("Block", 0.6, 1.5, 0.5, 0.45, 0, 1.25, ORANGE, -24), p("Block", 0.5, 0.9, 0.5, -0.45, 0.3, 1.15, ORANGE, -24),
		p("Ball", 1.1, 1.1, 1.1, 0.1, 1.5, 0, GOLD), p("Ball", 0.8, 0.8, 0.8, -0.8, 2.1, 0, RED), p("Ball", 0.8, 0.8, 0.8, 0.9, 2.3, 0, ORANGE),
	},
	lock = {
		p("Block", 2.8, 2.2, 1.2, 0, -0.7, 0, GOLD), p("Block", 0.5, 1.6, 0.6, -0.8, 1, 0, GREY), p("Block", 0.5, 1.6, 0.6, 0.8, 1, 0, GREY), p("Block", 2.1, 0.5, 0.6, 0, 1.8, 0, GREY),
		p("Cylinder", 0.3, 0.8, 0.8, 0, -0.5, 0.55, DARK, 0, 90), p("Block", 0.35, 0.9, 0.3, 0, -0.95, 0.55, DARK),
	},
	stand = {
		p("Block", 2.6, 1.5, 2.6, 0, -1.4, 0, WHITE), p("Block", 3, 0.4, 3, 0, -0.6, 0, GOLD), p("Block", 3, 0.4, 3, 0, -2.1, 0, PURPLE),
		p("Ball", 2.1, 2.1, 2.1, 0, 0.7, 0, SKY), p("Ball", 0.8, 0.8, 0.8, -0.5, 1.2, 0.6, WHITE),
	},
	book = {
		p("Block", 3.4, 4, 0.5, 0, 0, -0.55, PURPLE), p("Block", 3.1, 3.7, 0.9, 0.1, 0, 0, CREAM), p("Block", 3.4, 4, 0.5, 0, 0, 0.55, PURPLE), p("Block", 0.6, 4, 1.6, -1.6, 0, 0, RED),
		p("Block", 1.3, 1.3, 0.4, 0.3, 0.4, 0.75, GOLD), p("Block", 1.3, 1.3, 0.4, 0.3, 0.4, 0.75, GOLD, 0, 0, 45),
	},
	trophy = {
		p("Cylinder", 1.6, 2.4, 2.4, 0, 0.9, 0, GOLD, 0, 0, 90), p("Ball", 2.3, 2.3, 2.3, 0, 0.2, 0, GOLD), p("Cylinder", 0.3, 2.7, 2.7, 0, 1.7, 0, ORANGE, 0, 0, 90),
		p("Block", 4, 0.4, 0.5, 0, 1.2, 0, ORANGE), p("Block", 0.4, 1.2, 0.5, -1.85, 0.7, 0, ORANGE), p("Block", 0.4, 1.2, 0.5, 1.85, 0.7, 0, ORANGE), p("Block", 3.4, 0.4, 0.5, 0, 0.15, 0, ORANGE),
		p("Cylinder", 1, 0.7, 0.7, 0, -1.2, 0, ORANGE, 0, 0, 90), p("Block", 2.2, 0.7, 1.8, 0, -1.9, 0, BROWN),
	},
	box = {
		p("Block", 3, 2.4, 2.6, 0, 0, 0, TAN), p("Block", 0.7, 2.44, 2.66, 0, 0, 0, CREAM), p("Block", 0.9, 0.7, 0.1, -0.85, -0.6, 1.32, BROWN),
	},
	flag = {
		p("Block", 0.35, 4, 0.35, -1.5, 0, 0, GREY), p("Block", 1, 0.75, 0.3, -0.8, 1.5, 0, DARK), p("Block", 1, 0.75, 0.3, 0.2, 1.5, 0, WHITE), p("Block", 1, 0.75, 0.3, 1.2, 1.5, 0, DARK),
		p("Block", 1, 0.75, 0.3, -0.8, 0.75, 0, WHITE), p("Block", 1, 0.75, 0.3, 0.2, 0.75, 0, DARK), p("Block", 1, 0.75, 0.3, 1.2, 0.75, 0, WHITE),
	},
	anchor = {
		p("Block", 0.6, 3.6, 0.7, 0, 0, 0, SKY), p("Block", 2.2, 0.55, 0.7, 0, 1, 0, SKY), p("Block", 0.6, 1.5, 0.7, -1.3, -1.3, 0, SKY, 0, 0, 28), p("Block", 0.6, 1.5, 0.7, 1.3, -1.3, 0, SKY, 0, 0, -28),
		p("Block", 2.4, 0.65, 0.7, 0, -1.75, 0, SKY), p("Ball", 1.1, 1.1, 1.1, 0, 2, 0, GOLD),
	},
	shark = {
		p("Block", 3.6, 1.5, 1.4, 0, 0, 0, GREY), p("Block", 1.2, 1.1, 1.2, 2, 0.1, 0, GREY), p("Block", 2.8, 0.6, 1.44, 0.5, -0.55, 0, WHITE), p("Block", 1, 1.5, 0.4, 0, 1.2, 0, GREY, 0, 0, 24),
		p("Block", 0.6, 1.4, 0.35, -2.1, 0.7, 0, GREY, 0, 0, 30), p("Block", 0.6, 1.2, 0.35, -2.1, -0.4, 0, GREY, 0, 0, -30), p("Ball", 0.4, 0.4, 0.4, 1.9, 0.4, 0.6, DARK), p("Block", 1.1, 0.25, 1.24, 2, -0.2, 0, RED),
	},
	storm = {
		p("Ball", 2, 2, 2, -1.1, 0.8, 0, GREY), p("Ball", 2.6, 2.6, 2.6, 0.2, 1.1, 0, WHITE), p("Ball", 1.9, 1.9, 1.9, 1.5, 0.8, 0, GREY), p("Block", 3.2, 1, 1.6, 0.2, 0.3, 0, GREY),
		p("Block", 0.7, 1.4, 0.6, 0.4, -0.8, 0, GOLD, 0, 0, -26), p("Block", 0.6, 1.4, 0.6, 0.1, -1.8, 0, GOLD, 0, 0, -26),
	},
	moon = {
		p("Ball", 3.8, 3.8, 3.8, 0, 0, 0, rgb(206, 212, 228)), p("Ball", 1.2, 1.2, 1.2, -0.8, 0.7, 1.3, rgb(150, 158, 182)), p("Ball", 0.9, 0.9, 0.9, 0.8, -0.6, 1.4, rgb(150, 158, 182)), p("Ball", 0.7, 0.7, 0.7, 0.7, 1.1, 1.2, rgb(150, 158, 182)),
		p("Block", 0.18, 1.8, 0.18, 0.2, 2.5, 0, WHITE), p("Block", 1.2, 0.8, 0.15, 0.8, 3, 0, RED),
	},
	planet = {
		p("Ball", 3.2, 3.2, 3.2, 0, 0, 0, rgb(236, 96, 58)), p("Cylinder", 0.25, 5.6, 5.6, 0, 0, 0, GOLD, 24, 0, 74), p("Ball", 0.8, 0.8, 0.8, -0.6, 0.8, 1.2, rgb(180, 60, 40)),
		p("Ball", 0.9, 0.9, 0.9, 2, 1.9, 0, WHITE),
	},
	skull = {
		p("Ball", 3.6, 3.3, 3, 0, -0.1, 0, WHITE), p("Block", 1.9, 1.3, 1.8, 0, -1.8, 0.4, WHITE), p("Ball", 1, 1.1, 0.8, -0.8, -0.4, 1.25, DARK), p("Ball", 1, 1.1, 0.8, 0.8, -0.4, 1.25, DARK),
		p("Block", 0.2, 0.7, 0.3, -0.35, -2.1, 1.3, DARK), p("Block", 0.2, 0.7, 0.3, 0.35, -2.1, 1.3, DARK), p("Block", 0.4, 0.4, 0.4, 0, -1.1, 1.4, DARK, 0, 0, 45),
		p("Block", 5, 0.6, 2.4, 0, 1.1, 0, DARK), p("Block", 3.2, 1.6, 2, 0, 1.9, 0, DARK), p("Block", 3.24, 0.4, 2.1, 0, 1.6, 0, RED), p("Ball", 0.8, 0.8, 0.5, 0, 2.1, 1, GOLD),
	},
	slime = {
		p("Ball", 3.8, 3.6, 3.4, 0, 0, 0, LIME), p("Cylinder", 0.8, 4.6, 4, 0, -1.5, 0, LIME, 0, 0, 90), p("Ball", 0.9, 0.9, 0.6, 1, 1.3, 1, rgb(210, 255, 170)),
		p("Ball", 1.1, 1.2, 0.8, -0.8, 0.3, 1.5, WHITE), p("Ball", 1.1, 1.2, 0.8, 0.8, 0.3, 1.5, WHITE), p("Ball", 0.55, 0.65, 0.5, -0.7, 0.25, 1.85, DARK), p("Ball", 0.55, 0.65, 0.5, 0.7, 0.25, 1.85, DARK),
		p("Block", 1.2, 0.35, 0.4, 0, -0.75, 1.7, GREEN), p("Ball", 0.8, 0.8, 0.8, -2.1, 1.6, 0, LIME), p("Ball", 0.5, 0.5, 0.5, 2.2, 0.9, 0, LIME),
	},
	galaxy = {
		p("Cylinder", 0.3, 5.4, 5.4, 0, 0, 0, PURPLE, 24, 0, 74), p("Cylinder", 0.4, 4.2, 4.2, 0, 0, 0, rgb(255, 120, 220), 24, 0, 74), p("Ball", 2.4, 2.4, 2.4, 0, 0, 0, rgb(20, 12, 34)),
		p("Ball", 0.6, 0.6, 0.6, -1.9, 1.7, 0, GOLD), p("Ball", 0.5, 0.5, 0.5, 2, -1.6, 0.4, SKY), p("Ball", 0.45, 0.45, 0.45, 1.3, 2, 0, WHITE),
	},
	van = van(ORANGE, WHITE),
	goldvan = van(GOLD, WHITE),
	clover = {
		p("Ball", 1.7, 1.7, 1, -0.75, 1.15, 0, LIME), p("Ball", 1.7, 1.7, 1, 0.75, 1.15, 0, LIME), p("Ball", 1.7, 1.7, 1, -0.75, -0.25, 0, LIME), p("Ball", 1.7, 1.7, 1, 0.75, -0.25, 0, LIME),
		p("Block", 1.3, 1.3, 0.9, 0, 0.45, 0, GREEN, 0, 0, 45), p("Block", 0.45, 1.7, 0.5, 0.35, -1.6, 0, GREEN, 0, 0, 22),
	},
	stopwatch = {
		p("Cylinder", 0.8, 3.4, 3.4, 0, -0.3, 0, ORANGE, 0, 90), p("Cylinder", 0.9, 2.6, 2.6, 0, -0.3, 0, WHITE, 0, 90),
		p("Block", 0.7, 0.7, 0.7, 0, 1.65, 0, DARK), p("Block", 1.3, 0.4, 0.8, 0, 2.05, 0, ORANGE), p("Block", 0.7, 0.4, 0.6, 1.45, 1.15, 0, DARK, 0, 0, -45),
		p("Block", 0.3, 1.2, 1.1, 0, 0.2, 0, DARK), p("Block", 0.95, 0.3, 1.1, 0.35, -0.3, 0, RED),
	},
}

local Icons = {}

-- Which icon stands for each level theme and each garage upgrade.
Icons.theme = { suburb = "house", farm = "tractor", snow = "snowman", canyon = "dynamite", lava = "volcano", magma = "volcano", harbour = "anchor", shark = "shark", pirate = "skull", storm = "storm", moon = "moon", mars = "planet", slime = "slime", void = "galaxy" } :: { [string]: string }
Icons.upgrade = { engine = "bolt", suspension = "spring", walls = "wall", bed = "arrows", luck = "clover", swaps = "stopwatch" } :: { [string]: string }

-- A picture of some cargo, for the showroom and the collection book.
function Icons.cargo(name: string, rare: string): string?
	local def = Catalog[name]
	if not def then
		return nil
	end
	local key = `cargo_{name}_{rare}`
	if not models[key] then
		local pieces: { Piece } = {}
		local tint = if string.find(rare, "golden") then rgb(255, 205, 60) else nil
		local turn = CFrame.Angles(0, math.rad(if def.side then -90 else 180), 0) -- its front to the camera
		local function add(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3)
			if string.find(rare, "rainbow") then
				tint = Color3.fromHSV(#pieces * 0.17 % 1, 0.75, 1)
			end
			table.insert(pieces, { shape = shape.Name, size = size, at = turn * at, color = if tint then color:Lerp(tint, 0.6) else color })
		end
		if not def.hidden then
			add(def.shape, def.size, CFrame.identity, def.color)
		end
		for _, piece in def.pieces or {} do
			if (piece.clear or 0) > 0.4 then
				continue -- or a glass tank would hide its fish
			end
			add(piece.shape, piece.size, CFrame.new(piece.at) * (if piece.upright then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity), piece.color)
		end
		models[key] = pieces
	end
	return key
end

-- A picture of the real vehicle, seen from its front corner.
function Icons.vehicle(vehicle: Vehicles.Vehicle): string
	local name = "vehicle_" .. vehicle.id
	if not models[name] then
		local pieces: { Piece } = {}
		local turn = CFrame.Angles(0, -math.pi / 2, 0) -- its front faces -Z
		local stats = Vehicles.stats(vehicle, {})
		for _, piece in Body.pieces(vehicle, stats, false) do
			if piece.clear >= 1 then
				continue -- only there for cargo to bump into
			end
			table.insert(pieces, { shape = piece.shape.Name, size = piece.size, at = turn * piece.at, color = piece.color })
		end
		if not vehicle.floats then
			local tyre, cap = Body.wheelColors(vehicle, false)
			local long = Body.length(vehicle, stats)
			for _, axle in vehicle.axles do
				local z = if axle.front then axle.front - long / 2 else long / 2 - (axle.back or 0)
				local x, radius = Body.wheelAt(vehicle, axle)
				for _, side in if axle.single then { 0 } else { -1, 1 } do
					local at = turn * CFrame.new(side * x, Body.hubHeight(vehicle, axle), z)
					if vehicle.fat then
						for _, piece in Body.tyre(vehicle, axle, false) do
							table.insert(pieces, { shape = piece.shape.Name, size = piece.size, at = at * piece.at, color = piece.color })
						end
						continue
					end
					local thin = if axle.single then 0.35 else 1.3
					table.insert(pieces, { shape = "Cylinder", size = Vector3.new(thin, radius * 2, radius * 2), at = at, color = tyre })
					table.insert(pieces, { shape = "Cylinder", size = Vector3.new(thin + 0.1, radius * 1.2, radius * 1.2), at = at, color = cap })
				end
			end
		end
		models[name] = pieces
	end
	return name
end

function Icons.has(name: string?): boolean
	return name ~= nil and models[name] ~= nil
end

local VIEW = CFrame.lookAt(Vector3.zero, Vector3.new(-0.42, -0.42, -1)) -- from the right, a little above

function Icons.make(name: string): ViewportFrame
	local pieces = models[name]
	-- Measure the model as the camera sees it, so every icon fills its frame.
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, piece in pieces do
		local at = piece.at
		for _, x in { -0.5, 0.5 } do
			for _, y in { -0.5, 0.5 } do
				for _, z in { -0.5, 0.5 } do
					local seen = VIEW:PointToObjectSpace(at * (piece.size * Vector3.new(x, y, z)))
					low, high = low:Min(seen), high:Max(seen)
				end
			end
		end
	end
	local half = math.max(high.X - low.X, high.Y - low.Y) / 2
	local line = half * 0.1

	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(208, 208, 216)
	frame.LightColor = Color3.fromRGB(190, 186, 176)
	frame.LightDirection = Vector3.new(0.5, -1, -0.6)
	for _, piece in pieces do
		local at = piece.at
		-- The outline is a fatter black copy standing behind the model.
		for _, outline in { false, true } do
			local part = Instance.new("Part")
			part.Shape = (Enum.PartType :: any)[piece.shape]
			part.Material = Enum.Material.SmoothPlastic
			part.Anchored = true
			part.Size = if outline then piece.size + Vector3.one * line * 2 else piece.size
			part.Color = if outline then Color3.new(0, 0, 0) else piece.color
			part.CFrame = if outline then at + VIEW.LookVector * (high.Z - low.Z + line * 4) else at
			part.Parent = frame
		end
	end
	-- A very narrow lens far away, so the outline copy doesn't look smaller.
	local camera = Instance.new("Camera")
	camera.FieldOfView = 1
	local middle = VIEW * ((low + high) / 2)
	camera.CFrame = VIEW.Rotation + (middle - VIEW.LookVector * (half + line * 1.2) / math.tan(math.rad(0.5)))
	camera.Parent = frame
	frame.CurrentCamera = camera
	return frame
end

return Icons
