--!strict
-- What blows through the air of some levels. It is only made round this player's
-- camera, so it costs the same however big the map is.
local RunService = game:GetService("RunService")

export type Kind = "snow" | "sand" | "embers" | "rain" | "stardust" | "bubbles" | "moondust" | "redsand"

local rgb = Color3.fromRGB
local SOFT = "rbxasset://textures/particles/smoke_main.dds"

-- Some come with a second thing in the air.
local ALSO: { [string]: string } = { embers = "ash", bubbles = "slime", redsand = "redspecks", stardust = "nebula" }

type Look = {
	size: Vector3, -- of the space it starts in,
	above: number, -- which is this far over the camera, or over the ground
	ground: boolean?,
	face: Enum.NormalId, -- the way it sets off
	set: { [string]: any },
}

local function fade(least: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, least), NumberSequenceKeypoint.new(0.75, least), NumberSequenceKeypoint.new(1, 1) })
end

local LOOKS: { [string]: Look } = {
	ash = {
		size = Vector3.new(100, 1, 100), above = 24, face = Enum.NormalId.Bottom,
		set = { Rate = 60, Lifetime = NumberRange.new(7, 9), Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0.8, 0, 0.3), Size = NumberSequence.new(0.28), Color = ColorSequence.new(rgb(150, 138, 146)), Transparency = fade(0.15), LightInfluence = 0.4 },
	},
	snow = {
		size = Vector3.new(90, 1, 90), above = 26, face = Enum.NormalId.Bottom,
		set = { Rate = 110, Lifetime = NumberRange.new(5, 6), Speed = NumberRange.new(6, 10), SpreadAngle = Vector2.new(25, 25), Acceleration = Vector3.new(1.2, 0, 0.6), Size = NumberSequence.new(0.42), Color = ColorSequence.new(Color3.new(1, 1, 1)), Transparency = fade(0.1), LightInfluence = 0.3 },
	},
	sand = {
		size = Vector3.new(1, 5, 130), above = 3, ground = true, face = Enum.NormalId.Right,
		set = { Rate = 9, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(20, 30), SpreadAngle = Vector2.new(3, 6), Size = NumberSequence.new(3, 7), Color = ColorSequence.new(rgb(244, 196, 140)), Transparency = fade(0.72), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.4), LightInfluence = 0.6 },
	},
	embers = {
		size = Vector3.new(90, 1, 90), above = 0, ground = true, face = Enum.NormalId.Top,
		set = { Rate = 22, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(30, 30), Size = NumberSequence.new(0.45, 0.1), Color = ColorSequence.new(rgb(255, 150, 50)), Transparency = fade(0), LightEmission = 0.8, LightInfluence = 0 },
	},
	bubbles = {
		size = Vector3.new(90, 1, 90), above = 0, ground = true, face = Enum.NormalId.Top,
		set = { Rate = 16, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(16, 16), Size = NumberSequence.new(0.35, 0.9), Color = ColorSequence.new(rgb(176, 255, 110)), Transparency = fade(0.25), LightEmission = 0.4, LightInfluence = 0 },
	},
	moondust = {
		size = Vector3.new(100, 24, 100), above = 4, face = Enum.NormalId.Top,
		set = { Rate = 40, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.26), Color = ColorSequence.new(rgb(224, 230, 246)), Transparency = fade(0.2), LightEmission = 0.4, LightInfluence = 0 },
	},
	redsand = {
		size = Vector3.new(1, 5, 130), above = 3, ground = true, face = Enum.NormalId.Right,
		set = { Rate = 12, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(20, 30), SpreadAngle = Vector2.new(3, 6), Size = NumberSequence.new(3, 8), Color = ColorSequence.new(rgb(236, 124, 78)), Transparency = fade(0.74), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.4), LightInfluence = 0.3 },
	},
	redspecks = {
		size = Vector3.new(100, 26, 100), above = 4, face = Enum.NormalId.Right,
		set = { Rate = 40, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(25, 25), Size = NumberSequence.new(0.26), Color = ColorSequence.new(rgb(255, 160, 104)), Transparency = fade(0.15), LightEmission = 0.3, LightInfluence = 0 },
	},
	nebula = {
		size = Vector3.new(130, 14, 100), above = 6, face = Enum.NormalId.Top,
		set = { Rate = 5, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Size = NumberSequence.new(10, 18), Color = ColorSequence.new(rgb(176, 84, 255)), Transparency = fade(0.9), LightEmission = 0.5, LightInfluence = 0 },
	},
	slime = { -- a drizzle, thicker and slower than rain
		size = Vector3.new(90, 1, 90), above = 30, face = Enum.NormalId.Bottom,
		set = { Rate = 32, Lifetime = NumberRange.new(1.2, 1.5), Speed = NumberRange.new(32, 42), SpreadAngle = Vector2.new(2, 2), Size = NumberSequence.new(0.7), Color = ColorSequence.new(rgb(130, 255, 80)), Transparency = NumberSequence.new(0.25), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-1.5), LightEmission = 0.25, LightInfluence = 0 },
	},
	stardust = {
		size = Vector3.new(110, 40, 110), above = 14, face = Enum.NormalId.Top,
		set = { Rate = 45, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.35), Color = ColorSequence.new(rgb(150, 230, 255), rgb(255, 150, 240)), Transparency = fade(0.1), LightEmission = 1, LightInfluence = 0 },
	},
	rain = {
		size = Vector3.new(90, 1, 90), above = 34, face = Enum.NormalId.Bottom,
		set = { Rate = 320, Lifetime = NumberRange.new(0.7, 0.9), Speed = NumberRange.new(75, 90), SpreadAngle = Vector2.new(3, 3), Size = NumberSequence.new(1.1), Color = ColorSequence.new(rgb(225, 235, 255)), Transparency = NumberSequence.new(0.1), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-2.2), LightInfluence = 0 },
	},
}

local Weather = {}

local clouds: { { part: Part, look: Look } } = {}

local function add(look: Look)
	local p = Instance.new("Part")
	p.Name = "Weather"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = look.size
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = SOFT
	emitter.EmissionDirection = look.face
	for key, value in look.set do
		(emitter :: any)[key] = value
	end
	emitter.Parent = p
	p.Parent = workspace
	table.insert(clouds, { part = p, look = look })
end

function Weather.show(kind: Kind?)
	for _, cloud in clouds do
		cloud.part:Destroy()
	end
	table.clear(clouds)
	if kind then
		add(LOOKS[kind])
		if ALSO[kind] then
			add(LOOKS[ALSO[kind]])
		end
	end
end

RunService.Heartbeat:Connect(function()
	local camera = workspace.CurrentCamera.CFrame
	local ahead = camera.LookVector * Vector3.new(60, 0, 60)
	for _, cloud in clouds do
		-- Kept in front, as anything right by the camera looks huge. Sand crosses
		-- the view, so it starts off to one side.
		local look = cloud.look
		local at = camera.Position + ahead - (if look.face == Enum.NormalId.Right then Vector3.xAxis * 60 else Vector3.zero)
		cloud.part.CFrame = CFrame.new(at.X, if look.ground then look.above else at.Y + look.above, at.Z)
	end
end)

return Weather
