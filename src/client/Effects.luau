--!strict
-- Sounds, sparks and camera shake. Nothing here affects the game.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))

local Effects = {}

local shake = 0

local function burst(position: Vector3, color: Color3, count: number, speed: number)
	local at = Kit.make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = position }, workspace)
	local emitter = Kit.make("ParticleEmitter", {
		Enabled = false,
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(0.7, 0),
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(speed * 0.5, speed),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0),
		LightEmission = 0.4,
	}, at)
	emitter:Emit(count)
	task.delay(1.5, function()
		at:Destroy()
	end)
end

function Effects.play(kind: string, position: Vector3)
	if (workspace.CurrentCamera.CFrame.Position - position).Magnitude > Config.LANE_SPACING * 0.75 then
		return -- somebody else's lane
	end
	local pitch = 0.92 + math.random() * 0.16
	if kind == "glass" then
		Kit.play("glass", pitch)
		burst(position, Color3.fromRGB(196, 232, 255), 40, 22)
		shake = 0.25
	elseif kind == "bomb" then
		Kit.play("boom", pitch)
		burst(position, Color3.fromRGB(255, 150, 50), 70, 46)
		shake = 1
	elseif kind == "bonk" then -- something rolled into the vehicle
		Kit.play("boom", pitch * 1.7)
		burst(position, Color3.fromRGB(255, 220, 120), 40, 34)
		shake = 0.8
	elseif kind == "power" then
		Kit.play("win")
		burst(position, Color3.fromRGB(255, 230, 90), 60, 34)
	elseif kind == "chicken" then
		Kit.play("chicken", pitch)
		burst(position, Color3.fromRGB(255, 255, 255), 10, 9)
	elseif kind == "squish" then
		Kit.play("squish", pitch * 1.3)
		burst(position, Color3.fromRGB(120, 200, 255), 14, 12)
	end
end

function Effects.start(onSpeed: (number) -> ())
	Kit.make("Sound", { SoundId = Config.SOUNDS.music, Looped = true, Volume = 0.14, Name = "Music" }, SoundService):Play()
	local engine = Kit.make("Sound", { SoundId = Config.SOUNDS.engine, Looped = true, Volume = 0, Name = "Engine" }, SoundService)
	engine:Play()

	RunService.RenderStepped:Connect(function(dt)
		local camera = workspace.CurrentCamera
		local chassis = Lane.chassis()
		local driving = Lane.get("Phase") == "Driving"
		local speed = if chassis then chassis.AssemblyLinearVelocity.Magnitude else 0
		engine.Volume = if driving then 0.22 else 0
		engine.PlaybackSpeed = 0.7 + math.min(speed, 100) / 75
		onSpeed(speed)
		for _, glow in CollectionService:GetTagged("Rainbow") do
			(glow :: Highlight).FillColor = Color3.fromHSV(os.clock() * 0.6 % 1, 0.75, 1)
		end

		local humanoid = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
		local riding = driving and humanoid ~= nil and humanoid.SeatPart ~= nil
		local view = 70 + (if riding then math.min(speed, 80) * 0.18 else 0)
		camera.FieldOfView += (view - camera.FieldOfView) * math.min(1, dt * 4)
		if shake > 0.01 then
			local n = shake * 0.03
			camera.CFrame *= CFrame.Angles((math.random() - 0.5) * n, (math.random() - 0.5) * n, 0)
			shake *= math.exp(-dt * 5)
		end
	end)
end

return Effects
