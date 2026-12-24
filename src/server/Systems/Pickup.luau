--!strict
-- Puts a power-up on the road, on a clear stretch off to one side or in the middle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Powerups = require(Shared:WaitForChild("Powerups"))
local Levels = require(Shared:WaitForChild("Levels"))

export type Pickup = { kind: Powerups.Kind, x: number, z: number, model: Model }

local Pickup = {}

local CLEAR = 16 -- studs it keeps from anything on the road

local function isClear(level: Levels.Level, z: number): boolean
	for _, o in level.obstacles do
		if z < o.z + CLEAR and z > o.z - (o.length or 0) - CLEAR then
			return false
		end
	end
	return true
end

function Pickup.place(kind: Powerups.Kind, level: Levels.Level, base: CFrame, parent: Instance, random: Random): Pickup
	local z = -level.length * 0.3
	for _ = 1, 60 do
		local try = -level.length * random:NextNumber(0.2, 0.6)
		if isClear(level, try) then
			z = try
			break
		end
	end
	local x = random:NextInteger(-1, 1) * 9

	local model = Instance.new("Model")
	model.Name = "Powerup"
	local function piece(shape: Enum.PartType, size: Vector3, cframe: CFrame, transparency: number): Part
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.CFrame = base * cframe
		p.Color = kind.color
		p.Material = Enum.Material.Neon
		p.Transparency = transparency
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = model
		return p
	end
	local ball = piece(Enum.PartType.Ball, Vector3.one * 5, CFrame.new(x, 5, z), 0.1)
	-- A tall beam, so it can be seen in time to steer for it.
	piece(Enum.PartType.Cylinder, Vector3.new(70, 3, 3), CFrame.new(x, 35, z) * CFrame.Angles(0, 0, math.pi / 2), 0.7)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromScale(16, 4)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	sign.MaxDistance = 500
	sign.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = kind.name
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	text.Parent = sign
	local outline = Instance.new("UIStroke")
	outline.Thickness = 3
	outline.Parent = text
	sign.Parent = ball
	model.Parent = parent
	return { kind = kind, x = x, z = z, model = model }
end

return Pickup
