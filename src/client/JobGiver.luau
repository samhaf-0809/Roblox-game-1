--!strict
-- Somebody to get jobs from, standing on the pavement by your own depot with a "!"
-- overhead when there is cash to collect. Each screen builds only its owner's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Layout = require(Shared:WaitForChild("Layout"))
local Jobs = require(script.Parent:WaitForChild("Jobs"))
local Kit = require(script.Parent:WaitForChild("Kit"))
local Menus = require(script.Parent:WaitForChild("Menus"))

local C = Kit.color
local me = Players.LocalPlayer
local rgb = Color3.fromRGB

-- In lane coordinates: by the near corner of the depot, a few steps from where you arrive.
local SPOT = Vector3.new(17, 0.35, 30)
local FACING = Vector3.new(0, 0.35, 36) -- the spawn pad

local JobGiver = {}

local figure: Model
local mark: Frame
local ready: boolean? = nil
local say: (string) -> ()

-- Blocks in the shape of a Roblox character, facing its negative Z.
local function build(open: () -> ()): Model
	local model = Instance.new("Model")
	model.Name = "JobGiver"
	local function part(name: string, size: Vector3, at: Vector3, color: Color3): Part
		return Kit.make("Part", {
			Name = name, Size = size, CFrame = CFrame.new(at), Color = color, Material = Enum.Material.SmoothPlastic,
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
			Anchored = true, CanCollide = false, CanTouch = false,
		}, model) :: Part
	end
	local skin, shirt, trousers, cap = rgb(242, 199, 154), rgb(63, 111, 196), rgb(57, 50, 44), rgb(232, 120, 31)
	for _, side in { -1, 1 } do
		part("Leg", Vector3.new(1, 2, 1), Vector3.new(side * 0.5, 1, 0), trousers)
		part("Arm", Vector3.new(1, 2, 1), Vector3.new(side * 1.5, 3, 0), skin)
		part("Sleeve", Vector3.new(1.05, 0.8, 1.05), Vector3.new(side * 1.5, 3.62, 0), shirt)
	end
	local torso = part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), shirt)
	torso.CanCollide = true
	local head = part("Head", Vector3.new(1.25, 1.25, 1.25), Vector3.new(0, 4.65, 0), skin)
	head.Size = Vector3.new(2, 1, 1) -- the head mesh is shaped for this box
	Kit.make("SpecialMesh", { MeshType = Enum.MeshType.Head, Scale = Vector3.one * 1.25 }, head)
	Kit.make("Decal", { Face = Enum.NormalId.Front, Texture = "rbxasset://textures/face.png" }, head)
	part("Cap", Vector3.new(1.4, 0.45, 1.4), Vector3.new(0, 5.35, 0), cap)
	part("Peak", Vector3.new(1.1, 0.15, 0.6), Vector3.new(0, 5.2, -0.95), cap)
	part("Board", Vector3.new(1.1, 1.4, 0.15), Vector3.new(1.3, 2.7, -0.62), rgb(196, 110, 50))
	part("Paper", Vector3.new(0.9, 1.1, 0.05), Vector3.new(1.3, 2.65, -0.72), C.white)
	for row = 0, 2 do
		part("Line", Vector3.new(0.65, 0.09, 0.02), Vector3.new(1.3, 2.95 - row * 0.3, -0.76), C.ink)
	end
	model.PrimaryPart = torso
	torso.PivotOffset = CFrame.new(0, -3, 0) -- between the feet

	local tag = Kit.make("BillboardGui", { Size = UDim2.fromScale(5, 3.6), StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0), MaxDistance = 120 }, torso) :: BillboardGui
	mark = Kit.box(tag, UDim2.fromScale(0.34, 0.47), UDim2.fromScale(0.5, 0), C.red, { AnchorPoint = Vector2.new(0.5, 0), SizeConstraint = Enum.SizeConstraint.RelativeXY, Visible = false })
	Kit.make("UIAspectRatioConstraint", {}, mark)
	Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mark)
	-- No size limit on these: they grow and shrink with how near you are.
	for _, label in { Kit.text(mark, "!", 60, UDim2.fromScale(1, 1), UDim2.new()), Kit.text(tag, "JOBS", 60, UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.52), C.yellow) } do
		(label:FindFirstChildOfClass("UITextSizeConstraint") :: UITextSizeConstraint).MaxTextSize = 100
	end

	local prompt = Kit.make("ProximityPrompt", { ActionText = "See jobs", ObjectText = "Jobs", HoldDuration = 0, MaxActivationDistance = 10, RequiresLineOfSight = false }, torso) :: ProximityPrompt
	prompt.Triggered:Connect(function()
		open()
	end)
	return model
end

local function myLane(): number?
	local lanes = workspace:FindFirstChild("Lanes")
	for index = 1, Config.LANES do
		local lane = lanes and lanes:FindFirstChild(`Lane{index}`)
		if lane and lane:GetAttribute("Owner") == me.UserId then
			return index
		end
	end
	return nil
end

function JobGiver.setProfile(profile: Menus.Profile)
	local now = Jobs.anyReady(profile.jobs)
	mark.Visible = now
	if now and ready == false then
		say("Job done! Collect your cash at your depot")
	end
	ready = now
end

function JobGiver.start(open: () -> (), notice: (string) -> ())
	say = notice
	figure = build(open)
	task.spawn(function()
		while true do
			local index = myLane()
			if index then
				local base = Layout.base(index)
				figure:PivotTo(base * CFrame.lookAt(SPOT, FACING))
			end
			figure.Parent = if index then workspace else nil
			task.wait(if index then 2 else 0.5)
		end
	end)
end

return JobGiver
