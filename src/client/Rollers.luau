--!strict
-- Moves the things that cross the roads, and lets a high jump over the barriers. Every screen works out where they are from the
-- shared clock, so nothing is sent, and whoever drives a vehicle also decides whether it
-- was hit: their computer is the one moving it. Going straight through and giving one
-- shove, instead of being solid, means nothing can ever be pinned against the kerb.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Props = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Props"))
local Effects = require(script.Parent:WaitForChild("Effects"))

local SEEN = 700 -- further off than this they stand still
local KEEPS = 0.55 -- the share of its speed a vehicle has left,
local ASIDE, UP = 17, 26 -- and how fast it is thrown sideways and up
local TURNING = 0.5 -- how near the ends it starts turning round; higher is earlier and slower
local SAFE_SECONDS = 1.5 -- before the same vehicle can be hit again
local CLEARS = 2.5 -- how high the wheels must be to go over a barrier
local NEAR = 2.5 -- studs from a barrier that still count as going over it

local Rollers = {}

local hitAt = 0

-- Pieces can arrive after the rest has begun to move, so each one carries its own place
-- in the obstacle instead of being moved from wherever it happens to be.
local function move(model: Model, to: CFrame)
	local parts, goals = {}, {}
	for _, piece in model:GetChildren() do
		local place = piece:GetAttribute("Place") :: CFrame?
		if place then
			table.insert(parts, piece :: BasePart)
			table.insert(goals, to * place)
		end
	end
	workspace:BulkMoveTo(parts, goals, Enum.BulkMoveMode.FireCFrameChanged)
end

local function mine(): BasePart?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "DriverSeat" then
		return nil
	end
	return (seat.Parent :: Instance):FindFirstChild("Chassis") :: BasePart?
end

-- Where it is at `now`: across the road from -1 to 1, which way it is going, and which way
-- it faces, which swings from 1 to -1 and back at the ends.
function Rollers.at(now: number, seconds: number): (number, number, number)
	local angle = now % seconds / seconds * math.pi * 2
	local going = math.cos(angle)
	return math.sin(angle), if going >= 0 then 1 else -1, math.sin(math.clamp(going / TURNING, -1, 1) * math.pi / 2)
end

-- A barrier is only solid to a vehicle that is down on the road. One that comes in high
-- enough passes over, and it stays open until they are well clear, so nothing ends up
-- perched on top.
local function barriers(chassis: BasePart)
	local lowest = math.huge
	for _, wheel in (chassis.Parent :: Instance):GetChildren() do
		if wheel:IsA("BasePart") and wheel.Name == "Wheel" and wheel.CanCollide then
			lowest = math.min(lowest, wheel.Position.Y - wheel.Size.Y / 2)
		end
	end
	for _, tagged in CollectionService:GetTagged("Barrier") do
		local wall = tagged :: BasePart
		if (wall.Position - chassis.Position).Magnitude > 150 then
			continue
		end
		local at = wall.CFrame:ToObjectSpace(chassis.CFrame)
		local half = chassis.Size / 2
		local across = math.abs(at.RightVector.X) * half.X + math.abs(at.LookVector.X) * half.Z
		local along = math.abs(at.RightVector.Z) * half.X + math.abs(at.LookVector.Z) * half.Z
		local over = math.abs(at.X) < wall.Size.X / 2 + across + NEAR and math.abs(at.Z) < wall.Size.Z / 2 + along + NEAR
		local high = lowest - (wall.Position.Y - wall.Size.Y / 2) > CLEARS
		local solid = not (high or (over and not wall.CanCollide))
		if wall.CanCollide ~= solid then
			wall.CanCollide = solid
		end
	end
end

local function step()
	local eye = workspace.CurrentCamera.CFrame.Position
	local now = workspace:GetServerTimeNow()
	local chassis = mine()
	if chassis then
		barriers(chassis)
	end
	for _, tagged in CollectionService:GetTagged("Roller") do
		local model = tagged :: Model
		local home = model:GetAttribute("Home") :: CFrame?
		if not home or (home.Position - eye).Magnitude > SEEN then
			continue
		end
		local across, way, facing = Rollers.at(now, model:GetAttribute("Seconds") :: number)
		local x = across * (model:GetAttribute("Reach") :: number)
		local turn = if model:GetAttribute("Rolls") then CFrame.Angles(0, 0, -x / Props.ROLLER) else CFrame.Angles(0, -facing * math.pi / 2, 0)
		local place = home * CFrame.new(x, 0, 0)
		move(model, place * turn)
		if chassis and os.clock() - hitAt > SAFE_SECONDS then
			local seen = chassis.CFrame:PointToObjectSpace(place.Position)
			local half = chassis.Size / 2
			local nearest = Vector3.new(math.clamp(seen.X, -half.X, half.X), math.clamp(seen.Y, -1, 2), math.clamp(seen.Z, -half.Z, half.Z))
			if (nearest - seen).Magnitude < Props.ROLLER * 0.9 then
				hitAt = os.clock()
				chassis.AssemblyLinearVelocity = chassis.AssemblyLinearVelocity * KEEPS + home.RightVector * way * ASIDE + Vector3.yAxis * UP
				Effects.play("bonk", place.Position)
			end
		end
	end
end

function Rollers.start()
	RunService.PreSimulation:Connect(step)
end

return Rollers
