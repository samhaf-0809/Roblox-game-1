--!strict
-- Carrying cargo. The item follows the cursor on this player's own computer, so there is
-- no wait for the server; that only says who may pick up what, and where it was put down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WALL = 0.9 -- how far in from the edge of a bed its walls reach
local HOVER = 0.5 -- the gap under something being carried
local QUICK = 25 -- how closely it follows; more is stiffer
local HEAVY = 9 -- the same, for something two people are carrying
local AIM_EVERY = 0.08 -- seconds between telling the server where the second of them points
local SETTLE = 0.25 -- seconds it gets to arrive once let go of
local PATIENCE = 2 -- seconds to wait for the server's answer

type Load = {
	part: BasePart,
	lane: Instance,
	home: CFrame, -- where it was
	at: CFrame, -- where it is now
	lead: CFrame, -- it chases this, which chases the cursor, so it speeds up and slows down gently
	turn: CFrame,
	ray: Ray,
	drops: number, -- how often it will have been put down before this
	askedAt: number, -- when the server was last told something
	down: CFrame?, -- where it was let go of, until the server puts it there
	downAt: number,
	sent: boolean, -- the server has been told
}

local Carry = {}

local me = Players.LocalPlayer
local loads: { [BasePart]: Load } = {}
local current: Load? = nil
local helping: Load? = nil -- somebody else's, when this player has the other end
local aimedAt = 0
local drop: RemoteEvent
local aim: RemoteEvent

-- How far a thing this size reaches from its middle along X, Y and Z when turned like this.
local function reach(size: Vector3, turn: CFrame): Vector3
	local right, up, look = turn.RightVector, turn.UpVector, turn.LookVector
	return (right:Abs() * size.X + up:Abs() * size.Y + look:Abs() * size.Z) / 2
end

-- It floats just above where it would land. Pointing anywhere at the vehicle keeps it
-- inside the walls.
local function follow(load: Load): CFrame
	local origin, direction = load.ray.Origin, load.ray.Direction.Unit
	local ignore: { Instance } = { load.part.Parent :: Instance }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	local cargo = load.lane:FindFirstChild("Cargo")
	for _, model in if cargo then cargo:GetChildren() else {} do
		local part = model:IsA("Model") and model.PrimaryPart
		if part and part:GetAttribute("Holder") then
			table.insert(ignore, model)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local result = workspace:Raycast(origin, direction * 150, params)
	local point = if result then result.Position else origin + direction * 40 -- pointing at the sky
	local size = load.part.Size
	local half = reach(size, load.turn).Y
	local van = load.lane:FindFirstChild("Van")
	local frame = van and van:GetAttribute("BedFrame") :: CFrame?
	local top = point.Y
	local onVan = false
	if van and frame then
		local width, front, back = van:GetAttribute("BedWidth") :: number, van:GetAttribute("BedFront") :: number, van:GetAttribute("BedBack") :: number
		top = math.max(top, van:GetAttribute("BedTop") :: number)
		local inside = frame:PointToObjectSpace(point)
		if (result and result.Instance:IsDescendantOf(van)) or (math.abs(inside.X) < width / 2 and inside.Z > front and inside.Z < back) then
			onVan = true
			local around = reach(size, frame.Rotation:Inverse() * load.turn)
			-- Something too big for the bed goes in the middle of it.
			local sideways = math.max(0, width / 2 - WALL - around.X)
			local first, last = front + WALL + around.Z, back - WALL - around.Z
			local z = if first > last then (front + back) / 2 else math.clamp(inside.Z, first, last)
			point = frame:PointToWorldSpace(Vector3.new(math.clamp(inside.X, -sideways, sideways), inside.Y, z))
		end
	end
	if not onVan and result and direction.Y < 0 then
		-- Its middle, not its underside, goes on the cursor.
		local lift = math.min(half, (origin.Y - point.Y) / 2)
		point += direction * (lift / direction.Y)
	end
	params.RespectCanCollide = true
	top += half + 6
	local landing = workspace:Blockcast(CFrame.new(point.X, top, point.Z) * load.turn, size, Vector3.yAxis * -60, params)
	local height = if landing then top - landing.Distance else point.Y + half
	return CFrame.new(point.X, height + HOVER, point.Z) * load.turn
end

-- Two people carrying something pull it to halfway between where they point.
local function target(load: Load): CFrame
	local mine = follow(load)
	local theirs = load.part:GetAttribute("Aim") :: Vector3?
	if not theirs then
		return mine
	end
	local middle = mine.Position:Lerp(theirs, 0.5)
	return mine.Rotation + Vector3.new(middle.X, math.max(mine.Position.Y, theirs.Y), middle.Z)
end

-- Tells the server where it was put down.
local function put(load: Load)
	if load.down and not load.sent then
		load.sent = true
		load.askedAt = os.clock()
		drop:FireServer(load.down)
		if load.part.CollisionGroup == "Held" then
			load.part.CollisionGroup = "Loose" -- as the server will; until then it couldn't be picked up again
		end
	end
end

local function step(dt: number)
	local other = helping
	if other then
		if not other.part:IsDescendantOf(workspace) or (other.part:GetAttribute("Drops") or 0) > other.drops then
			helping = nil -- the other one let go
		elseif os.clock() - aimedAt > AIM_EVERY then
			aimedAt = os.clock()
			aim:FireServer(follow(other).Position)
		end
	end
	for part, load in loads do
		if not part:IsDescendantOf(workspace) or (part:GetAttribute("Drops") or 0) > load.drops then
			loads[part] = nil -- gone, or put down
		elseif part:GetAttribute("Helper") == me.UserId and part:GetAttribute("Holder") ~= me.UserId then
			-- Both grabbed it at once and the other one was first, so this is the helping end.
			loads[part] = nil
			if current == load then
				current, helping = nil, load
			elseif not load.sent then
				drop:FireServer()
			end
		elseif part:GetAttribute("Holder") ~= me.UserId and os.clock() - load.askedAt > PATIENCE then
			part.CFrame = load.home -- the server said no
			loads[part] = nil
		elseif part:GetAttribute("Big") and not part:GetAttribute("Helper") then
			if load.down then -- gave up before anyone took the other end
				load.down = part.CFrame
				put(load)
			end
		else
			local goal = load.down or target(load)
			local share = 1 - math.exp(-dt * (if part:GetAttribute("Big") then HEAVY else QUICK))
			load.lead = load.lead:Lerp(goal, share)
			load.at = load.at:Lerp(load.lead, share)
			-- It glides the last bit into place before the server takes over.
			if load.down and ((load.at.Position - goal.Position).Magnitude < 0.1 or os.clock() - load.downAt > SETTLE) then
				put(load)
			end
			part.CFrame = load.at
			if not part.Anchored then
				part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				local hold, steady = part:FindFirstChildOfClass("AlignPosition"), part:FindFirstChildOfClass("AlignOrientation")
				if hold and steady then
					hold.Position, steady.CFrame = load.at.Position, load.turn -- holds it up between frames
				end
			end
		end
		if loads[part] == nil and current == load then
			current = nil
		end
	end
end

-- A quarter turn, tipping over as well so every side can face down.
function Carry.rotate()
	if current then
		current.turn = CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0) * current.turn
	end
end

function Carry.start()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local grab = remotes:WaitForChild("GrabCargo") :: RemoteEvent
	drop = remotes:WaitForChild("DropCargo") :: RemoteEvent
	aim = remotes:WaitForChild("AimCargo") :: RemoteEvent

	local function letGo()
		local load = current
		if load then
			current = nil
			load.down, load.downAt = target(load), os.clock()
		end
	end

	local function attach(detector: Instance)
		local part = detector.Parent
		local model = part and part.Parent
		local lane = model and model:FindFirstAncestorOfClass("Folder") and (model.Parent :: Instance).Parent
		if not detector:IsA("DragDetector") or not part or not part:IsA("BasePart") or not lane then
			return
		end
		detector:SetPermissionPolicyFunction(function(player: Player?): boolean
			return player == me and (lane:GetAttribute("Owner") == me.UserId or lane:GetAttribute(`Friend{me.UserId}`) == true or part:GetAttribute("Big") == true)
		end)
		detector:SetDragStyleFunction(function(): CFrame?
			return nil -- `step` moves it
		end)
		detector.DragStart:Connect(function(_, ray: Ray)
			letGo()
			for _, load in loads do
				put(load) -- the server hears about the last thing before this one
			end
			local holder = part:GetAttribute("Holder")
			local taken = holder and holder ~= me.UserId
			if taken and (not part:GetAttribute("Big") or part:GetAttribute("Helper")) then
				return -- somebody else has it
			end
			-- Picked up again before the server has heard that it was put down.
			local before = loads[part]
			local drops = if before then before.drops + 1 else part:GetAttribute("Drops") or 0
			local load: Load = { part = part, lane = lane, home = part.CFrame, at = part.CFrame, lead = part.CFrame, downAt = 0, sent = false, turn = part.CFrame.Rotation, ray = ray, drops = drops, askedAt = os.clock() }
			if taken then
				helping = load
			else
				loads[part], current = load, load
			end
			grab:FireServer(model)
		end)
		detector.DragContinue:Connect(function(_, ray: Ray)
			if current and current.part == part then
				current.ray = ray
			elseif helping and helping.part == part then
				helping.ray = ray
			end
		end)
		detector.DragEnd:Connect(function()
			if current and current.part == part then
				letGo()
			elseif helping and helping.part == part then
				helping = nil
				drop:FireServer()
			elseif part:GetAttribute("Holder") == me.UserId and not loads[part] then
				drop:FireServer() -- the other one let go just as this one took hold
			end
		end)
	end

	local lanes = workspace:WaitForChild("Lanes")
	lanes.DescendantAdded:Connect(attach)
	for _, instance in lanes:GetDescendants() do
		attach(instance)
	end
	RunService:BindToRenderStep("Carry", Enum.RenderPriority.Camera.Value + 1, step)
end

return Carry
