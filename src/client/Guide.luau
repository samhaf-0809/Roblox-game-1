--!strict
-- Shows a new player what to do: an arrow over the next thing to grab, then the
-- bed to drop it in, then the seat. It stops for good once a run has earned a star.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Vehicles = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Vehicles"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Lane = require(script.Parent:WaitForChild("Lane"))
local Menus = require(script.Parent:WaitForChild("Menus"))

local ENOUGH = 3 -- things aboard before it says to drive
local TRIES = 3 -- it gives up after this many runs, star or not
local SMALL = 4.5 -- the widest thing it points at: anything bigger is awkward on a bike

local C = Kit.color
local me = Players.LocalPlayer
local Guide = {}

local wanted = false
local banner: Frame
local words: TextLabel
local arrow: Model
local glow: Highlight
local target: BasePart? = nil
local drivingSince = 0

-- Whether this player still needs showing.
function Guide.needed(profile: Menus.Profile): boolean
	return profile.runs < TRIES and profile.level == 1 and (profile.stars["1"] or 0) == 0
end

function Guide.setProfile(profile: Menus.Profile)
	wanted = Guide.needed(profile)
end

-- Points down, with its flat face along Z.
local function buildArrow(): Model
	local model = Instance.new("Model")
	model.Name = "GuideArrow"
	local function part(class: string, size: Vector3, at: CFrame): BasePart
		return Kit.make(class, {
			Size = size, CFrame = at, Color = C.yellow, Material = Enum.Material.Neon,
			Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		}, model)
	end
	model.PrimaryPart = part("Part", Vector3.new(0.9, 2.2, 1.3), CFrame.new(0, 3.1, 0))
	local flip = CFrame.Angles(0, 0, math.pi)
	part("WedgePart", Vector3.new(0.9, 2, 1.6), CFrame.new(0, 1, -0.8) * flip)
	part("WedgePart", Vector3.new(0.9, 2, 1.6), CFrame.new(0, 1, 0.8) * CFrame.Angles(0, math.pi, 0) * flip)
	model.WorldPivot = CFrame.new()
	Kit.make("Highlight", { FillTransparency = 1, OutlineColor = C.ink, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, model)
	return model
end

-- Something small that isn't aboard yet, and the same one until it is.
local function choose(cargo: Instance, chassis: BasePart, width: number, bedFront: number): BasePart?
	local function waiting(part: BasePart): boolean
		local at = chassis.CFrame:PointToObjectSpace(part.Position)
		return part.Anchored or math.abs(at.X) > width / 2 or at.Z < bedFront
	end
	if target and target:IsDescendantOf(cargo) and waiting(target) then
		return target
	end
	local best, nearest = nil, math.huge
	for _, model in cargo:GetChildren() do
		local part = model:IsA("Model") and model.PrimaryPart
		if part and waiting(part) then
			local size = part.Size
			local far = (part.Position - chassis.Position).Magnitude + (if math.max(size.X, size.Z) > SMALL then 1000 else 0)
			if far < nearest then
				best, nearest = part, far
			end
		end
	end
	return best
end

local function held(cargo: Instance): BasePart?
	for _, model in cargo:GetChildren() do
		local part = model:IsA("Model") and model.PrimaryPart
		if part and part.CollisionGroup == "Held" then
			return part
		end
	end
	return nil
end

local function say(text: string)
	if words.Text ~= text then
		words.Text = text
		Kit.pop(banner, 0.8)
	end
end

-- What to say, where the arrow goes and what glows.
local function step(): (string?, Vector3?, Instance?)
	local phase = Lane.get("Phase")
	local chassis = Lane.chassis()
	local van = chassis and chassis.Parent
	local cargo = van and van.Parent and van.Parent:FindFirstChild("Cargo")
	local vehicle = Vehicles.find(Lane.get("Vehicle"))
	local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
	local seat = van and van:FindFirstChild("DriverSeat") :: BasePart?
	if not Lane.isMine() or not chassis or not cargo or not vehicle or not humanoid or not seat then
		return nil
	end
	local input = UserInputService.PreferredInput
	local touch, pad = input == Enum.PreferredInput.Touch, input == Enum.PreferredInput.Gamepad
	if phase == "Driving" then
		if drivingSince == 0 then
			drivingSince = os.clock()
		end
		local since = os.clock() - drivingSince
		if since < 5 then
			return if touch or pad then "Steer with the stick. Get to the flag!" else "Steer with A and D. Get to the flag!"
		elseif since < 10 then
			return "Slow down for bumps, or your cargo flies out!"
		end
		return nil
	end
	drivingSince = 0
	if phase ~= "Packing" then
		return nil
	end
	local loaded = Lane.get("LoadCount") or 0
	if humanoid.SeatPart == seat then
		if loaded == 0 then
			return "You've got no cargo! Jump out and load some"
		end
		return if touch then "Push the stick forward to drive!" elseif pad then "Hold the right trigger to drive!" else "Hold W to drive!"
	end
	local bedFront = vehicle.bedFrom - vehicle.length / 2
	if held(cargo) then
		return `Now drop it in the {if vehicle.id == "bicycle" then "crate" else "back"}!`, chassis.CFrame:PointToWorldSpace(Vector3.new(0, 6, (bedFront + vehicle.length / 2) / 2)), van
	end
	if loaded >= ENOUGH then
		return if touch then "All loaded! Walk here and tap Get in" elseif pad then "All loaded! Walk here and press X" else "All loaded! Walk here and press E", seat.Position + Vector3.yAxis * 5, van
	end
	target = choose(cargo, chassis, vehicle.width, bedFront)
	if not target then
		return nil
	end
	local verb = if touch then "Press and hold" elseif pad then "Point at this and hold" else "Click and hold"
	local text = if loaded == 0 then `{verb} the {string.lower(target.Parent.Name)}` else `{loaded} of {ENOUGH} loaded! Grab the {string.lower(target.Parent.Name)}`
	return text, target.Position + Vector3.yAxis * (math.max(target.Size.X, target.Size.Y, target.Size.Z) / 2 + 3.4), target.Parent
end

function Guide.start(gui: ScreenGui)
	-- Above the notices. It is popped, which sets its scale, so a holder does the fitting.
	local holder = Kit.box(gui, UDim2.fromOffset(520, 56), UDim2.new(0.5, 0, 1, -170), C.ink, { AnchorPoint = Vector2.new(0.5, 1), Name = "Guide", BackgroundTransparency = 1, ZIndex = 4 })
	Kit.fit(gui, holder, 1000, 600)
	if Kit.phone then
		holder.AnchorPoint = Vector2.new(0.5, 0)
		local function place()
			local offset = gui:GetAttribute("GuideOffset")
			holder.Position = UDim2.new(0.5, if offset then 0 else -20, 0, offset or (if gui.AbsoluteSize.Y > 450 then 40 else 4))
		end
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		gui:GetAttributeChangedSignal("GuideOffset"):Connect(place)
		place()
	end
	banner = Kit.box(holder, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), C.blue, { AnchorPoint = Vector2.new(0.5, 0.5), Visible = false })
	Kit.round(banner, 12)
	Kit.outline(banner, 5)
	words = Kit.text(banner, "", 27, UDim2.new(1, -28, 1, -12), UDim2.fromOffset(14, 6), C.white)
	arrow = buildArrow()
	glow = Kit.make("Highlight", { FillTransparency = 0.75, FillColor = C.yellow, OutlineColor = C.yellow, DepthMode = Enum.HighlightDepthMode.Occluded, Enabled = false }, gui)

	RunService.RenderStepped:Connect(function()
		local text, at, shine = nil, nil, nil
		if wanted and not Menus.openName then
			text, at, shine = step()
		end
		banner.Visible = text ~= nil and not (Kit.phone and gui:GetAttribute("Notice")) -- they share a spot there
		if text then
			say(text)
		end
		glow.Adornee, glow.Enabled = shine, shine ~= nil
		arrow.Parent = if at then workspace else nil
		if at then
			local eye = workspace.CurrentCamera.CFrame.Position
			local flat = Vector3.new(eye.X - at.X, 0, eye.Z - at.Z)
			local facing = if flat.Magnitude > 0.1 then CFrame.lookAlong(at, flat) else CFrame.new(at)
			local size = math.clamp((eye - at).Magnitude / 34, 0.8, 2)
			arrow:ScaleTo(size)
			arrow:PivotTo(facing * CFrame.new(0, math.abs(math.sin(os.clock() * 4)) * 1.4, 0) * CFrame.Angles(0, math.pi / 2, 0))
		end
	end)
end

return Guide
