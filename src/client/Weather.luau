--!strict
-- What blows through the air of some levels. It is only made round this player's
-- camera, so it costs the same however big the map is.
local RunService = game:GetService("RunService")

export type Kind = "snow" | "sand" | "embers" | "rain" | "stardust"

local rgb = Color3.fromRGB
local SOFT = "rbxasset://textures/particles/smoke_main.dds"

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

local LOOKS: { [Kind]: Look } = {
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
	stardust = {
		size = Vector3.new(110, 40, 110), above = 14, face = Enum.NormalId.Top,
		set = { Rate = 26, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.35), Color = ColorSequence.new(rgb(150, 230, 255), rgb(255, 150, 240)), Transparency = fade(0.1), LightEmission = 1, LightInfluence = 0 },
	},
	rain = {
		size = Vector3.new(90, 1, 90), above = 34, face = Enum.NormalId.Bottom,
		set = { Rate = 320, Lifetime = NumberRange.new(0.7, 0.9), Speed = NumberRange.new(75, 90), SpreadAngle = Vector2.new(3, 3), Size = NumberSequence.new(1.1), Color = ColorSequence.new(rgb(225, 235, 255)), Transparency = NumberSequence.new(0.1), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-2.2), LightInfluence = 0 },
	},
}

local Weather = {}

local cloud: Part? = nil
local look: Look? = nil

function Weather.show(kind: Kind?)
	if cloud then
		cloud:Destroy()
		cloud = nil
	end
	look = if kind then LOOKS[kind] else nil
	if not look then
		return
	end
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
	cloud = p
end

RunService.Heartbeat:Connect(function()
	if cloud and look then
		local camera = workspace.CurrentCamera.CFrame
		local ahead = camera.LookVector * Vector3.new(60, 0, 60)
		-- Kept in front, as anything right by the camera looks huge. Sand crosses
		-- the view, so it starts off to one side.
		local at = camera.Position + ahead - (if look.face == Enum.NormalId.Right then Vector3.xAxis * 60 else Vector3.zero)
		cloud.CFrame = CFrame.new(at.X, if look.ground then look.above else at.Y + look.above, at.Z)
	end
end)

return Weather
