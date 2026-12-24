--!strict
-- Builds the van and drives it from its VehicleSeat. The front faces -Z.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

export type Van = {
	model: Model,
	chassis: Part,
	seat: VehicleSeat,
	carryHeight: number, -- just above the walls
	contains: (position: Vector3) -> boolean,
	park: () -> (), -- fixed to the spot until someone drives off
	stop: () -> (),
	destroy: () -> (),
}

local Van = {}

local WIDTH, BASE_LENGTH, FLOOR = 9, 20, 1
local CAB_LENGTH = 6
local UP = Vector3.yAxis

function Van.create(stats: Upgrades.Stats, gold: boolean): Van
	local wall = stats.wallHeight
	local radius = Config.WHEEL_RADIUS
	local LENGTH = BASE_LENGTH + stats.bedExtra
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

	-- Trim is only for looks: it weighs nothing and touches nothing.
	local function trim(size: Vector3, offset: Vector3, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
		local p = body("Trim", size, offset, color)
		if shape then
			p.Shape = shape
			p.Size = size
		end
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		return p
	end

	local paint = if gold then Color3.fromRGB(255, 196, 46) else Color3.fromRGB(255, 122, 48)
	local dark = if gold then Color3.fromRGB(206, 142, 20) else Color3.fromRGB(206, 84, 28)
	local cream, ink, chrome = Color3.fromRGB(255, 244, 222), Color3.fromRGB(44, 36, 58), Color3.fromRGB(206, 214, 226)
	local top = FLOOR / 2
	local front = -LENGTH / 2
	local bedFront = front + CAB_LENGTH
	local bedLength = LENGTH - CAB_LENGTH
	local bedMiddle = bedFront + bedLength / 2
	local side = WIDTH / 2

	for _, x in { -side + 0.25, side - 0.25 } do
		body("Side", Vector3.new(0.5, wall, bedLength), Vector3.new(x, top + wall / 2, bedMiddle), paint)
		local out = math.sign(x)
		trim(Vector3.new(0.7, 0.35, bedLength), Vector3.new(x, top + wall, bedMiddle), cream)
		trim(Vector3.new(0.1, 0.5, LENGTH - 0.4), Vector3.new(out * (side + 0.03), top + 0.6, 0), cream)
		body("Door", Vector3.new(0.5, 2.6, CAB_LENGTH - 1.5), Vector3.new(x, top + 1.3, front + 1.5 + (CAB_LENGTH - 1.5) / 2), paint)
		trim(Vector3.new(0.12, 0.25, 0.9), Vector3.new(out * (side + 0.05), top + 2, front + 4.6), chrome, Enum.Material.Metal)
		body("Pillar", Vector3.new(0.5, 5.6, 0.5), Vector3.new(x, top + 2.8, front + 1.75), paint)
		trim(Vector3.new(0.4, 1.1, 0.8), Vector3.new(out * (side + 0.6), top + 3.2, front + 2), ink)
		-- Lights, front and back.
		trim(Vector3.new(0.3, 1.3, 1.3), Vector3.new(x * 0.78, top + 0.9, front - 0.1), Color3.fromRGB(255, 250, 214), Enum.Material.Neon, Enum.PartType.Ball)
		trim(Vector3.new(0.8, 0.7, 0.2), Vector3.new(x * 0.86, top + 0.7, LENGTH / 2 + 0.05), Color3.fromRGB(255, 60, 50), Enum.Material.Neon)
	end
	body("Tailgate", Vector3.new(WIDTH - 1, wall, 0.5), Vector3.new(0, top + wall / 2, LENGTH / 2 - 0.25), dark)
	trim(Vector3.new(WIDTH, 0.35, 0.7), Vector3.new(0, top + wall, LENGTH / 2 - 0.25), cream)
	trim(Vector3.new(2.6, 0.9, 0.12), Vector3.new(0, top + 0.7, LENGTH / 2 + 0.03), cream)
	body("CabBack", Vector3.new(WIDTH, 5.6, 0.5), Vector3.new(0, top + 2.8, bedFront - 0.25), dark)
	trim(Vector3.new(5, 1.7, 0.56), Vector3.new(0, top + 4, bedFront - 0.25), Color3.fromRGB(150, 216, 244), Enum.Material.Glass)
	body("Bonnet", Vector3.new(WIDTH, 2.4, 1.6), Vector3.new(0, top + 1.2, front + 0.8), paint)
	trim(Vector3.new(4, 0.9, 0.2), Vector3.new(0, top + 0.9, front - 0.05), ink)
	trim(Vector3.new(WIDTH + 0.4, 0.7, 0.7), Vector3.new(0, 0, front - 0.2), chrome, Enum.Material.Metal)
	trim(Vector3.new(WIDTH + 0.4, 0.7, 0.7), Vector3.new(0, 0, LENGTH / 2 + 0.2), chrome, Enum.Material.Metal)
	local glass = trim(Vector3.new(WIDTH - 1, 3, 0.15), Vector3.new(0, top + 3.9, front + 1.7), Color3.fromRGB(170, 226, 250), Enum.Material.Glass)
	glass.Transparency = 0.6
	body("Roof", Vector3.new(WIDTH + 0.2, 0.5, CAB_LENGTH - 1), Vector3.new(0, top + 5.8, front + 1.2 + (CAB_LENGTH - 1) / 2), cream)
	trim(Vector3.new(3, 0.6, 1.2), Vector3.new(0, top + 6.3, front + 3.8), Color3.fromRGB(255, 196, 50), Enum.Material.Neon)
	-- Planks on the bed floor.
	for i = 0, 3 do
		trim(Vector3.new(1.9, 0.08, bedLength - 0.6), Vector3.new(-3 + i * 2, top + 0.02, bedMiddle), if i % 2 == 0 then Color3.fromRGB(176, 124, 78) else Color3.fromRGB(158, 108, 66), Enum.Material.WoodPlanks)
	end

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
		if p:IsA("BasePart") and not p.Massless then
			mass += p:GetMass()
		end
	end
	local perWheel = mass / 4
	local stiffness = perWheel * workspace.Gravity / stats.springSag
	local damping = 2 * stats.springDamping * math.sqrt(stiffness * perWheel)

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
			if other:IsA("BasePart") and other.CanCollide and other.Name ~= "Wheel" then
				local ignore = Instance.new("NoCollisionConstraint")
				ignore.Part0 = wheel
				ignore.Part1 = other
				ignore.Parent = wheel
			end
		end

		local cap = Instance.new("Part")
		cap.Name = "Wheel"
		cap.Shape = Enum.PartType.Cylinder
		cap.Size = Vector3.new(1.36, radius * 1.1, radius * 1.1)
		cap.CFrame = wheel.CFrame
		cap.Color = if gold then Color3.fromRGB(255, 224, 120) else Color3.fromRGB(226, 230, 238)
		cap.Material = Enum.Material.Metal
		cap.CanCollide = false
		cap.CanTouch = false
		cap.CanQuery = false
		cap.Massless = true
		local bolt = Instance.new("WeldConstraint")
		bolt.Part0 = wheel
		bolt.Part1 = cap
		bolt.Parent = cap
		cap.Parent = model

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
		joint.MotorMaxTorque = Config.MOTOR_TORQUE
		joint.MotorMaxAngularAcceleration = 60
		joint.Parent = chassis
		table.insert(motors, joint)

		local spring = Instance.new("SpringConstraint")
		spring.Attachment0 = springTop
		spring.Attachment1 = axle
		spring.FreeLength = springHeight + stats.springSag
		spring.Stiffness = stiffness
		spring.Damping = damping
		spring.Parent = chassis

		if spot.front then
			table.insert(steering, mount)
		end
	end

	model.Parent = workspace

	local steer, speed, stopped = 0, 0, false
	local driving = false
	local connection = RunService.Heartbeat:Connect(function(dt)
		local occupied = seat.Occupant ~= nil and not stopped
		local throttle = if occupied then seat.ThrottleFloat else 0
		if not occupied then
			driving = false
		elseif throttle ~= 0 and not driving then
			driving = true
			if chassis.Anchored then
				chassis.Anchored = false
				local driver = Players:GetPlayerFromCharacter((seat.Occupant :: Humanoid).Parent)
				if driver then
					chassis:SetNetworkOwner(driver)
				end
			end
		end
		local target = throttle * (if throttle >= 0 then stats.topSpeed else Config.REVERSE_SPEED)
		-- Ease towards the target so setting off doesn't throw the load out.
		local slowing = math.abs(target) < math.abs(speed) or target * speed < 0
		local change = (if slowing then Config.BRAKING else stats.acceleration) * dt
		speed += math.clamp(target - speed, -change, change)
		for _, motor in motors do
			motor.AngularVelocity = -speed / radius
		end
		local goal = if occupied then seat.SteerFloat else 0
		steer += (goal - steer) * math.min(1, dt * 8)
		-- Turn the wheels less at speed, or a tap would spin the van.
		local fast = math.clamp(math.abs(speed) / stats.topSpeed, 0, 1)
		local degrees = Config.STEER_DEGREES + (Config.FAST_STEER_DEGREES - Config.STEER_DEGREES) * fast
		local axleDirection = CFrame.Angles(0, -math.rad(degrees) * steer, 0) * Vector3.xAxis
		for _, mount in steering do
			mount.CFrame = CFrame.fromMatrix(mount.Position, UP, axleDirection)
		end
	end)

	return {
		model = model,
		chassis = chassis,
		seat = seat,
		carryHeight = origin.Y + top + wall + 0.5,
		contains = function(position: Vector3): boolean
			local p = chassis.CFrame:PointToObjectSpace(position)
			return math.abs(p.X) <= WIDTH / 2 and p.Z >= bedFront and p.Z <= LENGTH / 2 and p.Y > 0 and p.Y < 14
		end,
		park = function()
			if not driving and not chassis.Anchored then
				chassis.Anchored = true
			end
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
