--!strict
-- Builds the van and drives it from its VehicleSeat. The front faces -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

export type Van = {
	model: Model,
	chassis: Part,
	seat: VehicleSeat,
	contains: (position: Vector3) -> boolean,
	stop: () -> (),
	destroy: () -> (),
}

local Van = {}

local WIDTH, LENGTH, FLOOR = 9, 20, 1
local CAB_LENGTH = 6
local UP = Vector3.yAxis

function Van.create(): Van
	local tune = Config.VAN
	local wall = tune.bedWallHeight
	local radius = tune.wheelRadius
	local origin = CFrame.new(0, radius + 1.2, 0)

	local model = Instance.new("Model")
	model.Name = "Van"

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(WIDTH, FLOOR, LENGTH)
	chassis.CFrame = origin
	chassis.Color = Color3.fromRGB(60, 62, 70)
	chassis.Material = Enum.Material.Metal
	-- Heavy floor and light body keep the van from rolling over.
	chassis.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0.1)
	chassis.Parent = model
	model.PrimaryPart = chassis

	local function body(name: string, size: Vector3, offset: Vector3, color: Color3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = origin * CFrame.new(offset)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.5, 0.1)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = chassis
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
		return p
	end

	local paint = Color3.fromRGB(240, 120, 60)
	local top = FLOOR / 2
	local bedFront = -LENGTH / 2 + CAB_LENGTH
	local bedLength = LENGTH - CAB_LENGTH
	local bedMiddle = bedFront + bedLength / 2
	for _, x in { -WIDTH / 2 + 0.25, WIDTH / 2 - 0.25 } do
		body("Side", Vector3.new(0.5, wall, bedLength), Vector3.new(x, top + wall / 2, bedMiddle), paint)
	end
	body("Tailgate", Vector3.new(WIDTH - 1, wall, 0.5), Vector3.new(0, top + wall / 2, LENGTH / 2 - 0.25), paint)
	body("CabBack", Vector3.new(WIDTH, 5.5, 0.5), Vector3.new(0, top + 2.75, bedFront - 0.25), paint)
	body("Bonnet", Vector3.new(WIDTH, 2, 1.5), Vector3.new(0, top + 1, -LENGTH / 2 + 0.75), paint)
	for _, x in { -WIDTH / 2 + 0.25, WIDTH / 2 - 0.25 } do
		body("Pillar", Vector3.new(0.5, 5.5, 0.5), Vector3.new(x, top + 2.75, -LENGTH / 2 + 1.25), paint)
	end
	body("Roof", Vector3.new(WIDTH, 0.4, CAB_LENGTH), Vector3.new(0, top + 5.7, -LENGTH / 2 + CAB_LENGTH / 2), paint)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2.5, 0.6, 2)
	seat.CFrame = origin * CFrame.new(0, top + 0.3, bedFront - 2)
	seat.HeadsUpDisplay = false
	seat.Color = Color3.fromRGB(40, 40, 46)
	seat.CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.5, 0.1)
	local seatWeld = Instance.new("WeldConstraint")
	seatWeld.Part0 = chassis
	seatWeld.Part1 = seat
	seatWeld.Parent = seat
	seat.Parent = model

	-- The cab is awkward to climb into, so getting in is a button press.
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Drive"
	prompt.ObjectText = "Van"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	prompt.Triggered:Connect(function(player: Player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and not seat.Occupant then
			seat:Sit(humanoid)
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = seat.Occupant == nil
	end)

	local mass = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			mass += p:GetMass()
		end
	end
	local perWheel = mass / 4
	local stiffness = perWheel * workspace.Gravity / tune.springSag
	local damping = 2 * tune.springDamping * math.sqrt(stiffness * perWheel)

	local motors: { CylindricalConstraint } = {}
	local steering: { Attachment } = {}
	local springHeight = 3

	for _, spot in {
		{ x = -1, z = -LENGTH / 2 + 3.5, front = true },
		{ x = 1, z = -LENGTH / 2 + 3.5, front = true },
		{ x = -1, z = LENGTH / 2 - 4, front = false },
		{ x = 1, z = LENGTH / 2 - 4, front = false },
	} do
		local hub = Vector3.new(spot.x * (WIDTH / 2 + 0.85), -1, spot.z)
		local wheel = Instance.new("Part")
		wheel.Name = "Wheel"
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Size = Vector3.new(1.3, radius * 2, radius * 2)
		wheel.CFrame = origin * CFrame.new(hub)
		wheel.Color = Color3.fromRGB(30, 30, 34)
		wheel.Material = Enum.Material.Rubber
		wheel.CustomPhysicalProperties = PhysicalProperties.new(1, 1.6, 0, 100, 1)
		wheel.Parent = model
		-- Without this a turned wheel jams against the body and stops the van dead.
		for _, other in model:GetChildren() do
			if other:IsA("BasePart") and other.Name ~= "Wheel" then
				local ignore = Instance.new("NoCollisionConstraint")
				ignore.Part0 = wheel
				ignore.Part1 = other
				ignore.Parent = wheel
			end
		end

		local axle = Instance.new("Attachment")
		axle.Parent = wheel

		-- X is the direction the suspension slides, Y is the axle.
		local mount = Instance.new("Attachment")
		mount.CFrame = CFrame.fromMatrix(hub, UP, Vector3.xAxis)
		mount.Parent = chassis

		local springTop = Instance.new("Attachment")
		springTop.Position = hub + UP * springHeight
		springTop.Parent = chassis

		local joint = Instance.new("CylindricalConstraint")
		joint.Attachment0 = mount
		joint.Attachment1 = axle
		joint.InclinationAngle = 90
		joint.LimitsEnabled = true
		joint.LowerLimit = -1
		joint.UpperLimit = 1
		joint.AngularActuatorType = Enum.ActuatorType.Motor
		joint.MotorMaxTorque = tune.motorTorque
		joint.MotorMaxAngularAcceleration = 60
		joint.Parent = chassis
		table.insert(motors, joint)

		local spring = Instance.new("SpringConstraint")
		spring.Attachment0 = springTop
		spring.Attachment1 = axle
		spring.FreeLength = springHeight + tune.springSag
		spring.Stiffness = stiffness
		spring.Damping = damping
		spring.Parent = chassis

		if spot.front then
			table.insert(steering, mount)
		end
	end

	model.Parent = workspace

	local steer, speed, stopped = 0, 0, false
	local connection = RunService.Heartbeat:Connect(function(dt)
		local occupied = seat.Occupant ~= nil and not stopped
		local throttle = if occupied then seat.ThrottleFloat else 0
		local target = throttle * (if throttle >= 0 then tune.topSpeed else tune.reverseSpeed)
		-- Ease towards the target so setting off doesn't throw the load out.
		local slowing = math.abs(target) < math.abs(speed) or target * speed < 0
		local change = (if slowing then tune.braking else tune.acceleration) * dt
		speed += math.clamp(target - speed, -change, change)
		for _, motor in motors do
			motor.AngularVelocity = -speed / radius
		end
		local goal = if occupied then seat.SteerFloat else 0
		steer += (goal - steer) * math.min(1, dt * 8)
		-- Turn the wheels less at speed, or a tap would spin the van.
		local fast = math.clamp(math.abs(speed) / tune.topSpeed, 0, 1)
		local degrees = tune.maxSteerDegrees + (tune.fastSteerDegrees - tune.maxSteerDegrees) * fast
		local axleDirection = CFrame.Angles(0, -math.rad(degrees) * steer, 0) * Vector3.xAxis
		for _, mount in steering do
			mount.CFrame = CFrame.fromMatrix(mount.Position, UP, axleDirection)
		end
	end)

	return {
		model = model,
		chassis = chassis,
		seat = seat,
		contains = function(position: Vector3): boolean
			local p = chassis.CFrame:PointToObjectSpace(position)
			return math.abs(p.X) <= WIDTH / 2 and p.Z >= bedFront and p.Z <= LENGTH / 2 and p.Y > 0 and p.Y < 14
		end,
		stop = function()
			stopped = true
		end,
		destroy = function()
			connection:Disconnect()
			model:Destroy()
		end,
	}
end

return Van
