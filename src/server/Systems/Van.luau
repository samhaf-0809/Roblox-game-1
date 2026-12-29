--!strict
-- Builds whatever is being driven and drives it from its VehicleSeat. The
-- front faces -Z. Boats and spaceships roll along on hidden wheels, which rides
-- the waves nicely and handles just like the rest.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Body = require(Shared:WaitForChild("VehicleBody"))
local Balance = require(Shared:WaitForChild("Balance"))
local Config = require(Shared:WaitForChild("Config"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Models = require(script.Parent:WaitForChild("Models"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))

export type Van = {
	vehicle: Vehicles.Vehicle,
	model: Model,
	chassis: Part,
	seat: VehicleSeat,
	bed: Cargo.Bed, -- where things can be put down in it
	contains: (position: Vector3) -> boolean,
	park: () -> (), -- fixed to the spot until someone drives off
	setOff: () -> (), -- nobody else can climb in, and nobody can stand in its way
	riders: () -> { Player }, -- friends aboard
	boost: (times: number) -> (), -- raises its top speed
	drop: () -> (), -- lets go of whatever it is caught on, so it falls
	stop: () -> (),
	destroy: () -> (),
}

local Van = {}

local FLOOR, TOP = 1, 0.5
local UP = Vector3.yAxis
local LIGHT = PhysicalProperties.new(0.1, 0.5, 0.1)

local function weld(to: BasePart, part: BasePart)
	local join = Instance.new("WeldConstraint")
	join.Part0 = to
	join.Part1 = part
	join.Parent = part
end

local function cosmetic(part: BasePart)
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
end

-- `base` is the middle of the lane it stands in. Only the owner drives, and
-- whoever `may` lets in can ride along.
-- `started` runs the moment someone drives, before the van moves.
function Van.create(vehicle: Vehicles.Vehicle, stats: Vehicles.Stats, gold: boolean, base: CFrame, parent: Instance, owner: Player, may: (Player) -> boolean, started: (Player) -> ()): Van
	stats = table.clone(stats) -- a boost only changes this one
	local radius = vehicle.wheel
	local width, length = vehicle.width, Body.length(vehicle, stats)
	local front, back = -length / 2, length / 2
	local bedFront = front + vehicle.bedFrom
	local origin = base * CFrame.new(0, radius + 1.2 + (vehicle.drop or 0), 0)

	local model = Instance.new("Model")
	model.Name = "Van"

	local chassis = Instance.new("Part")
	chassis.Name = "Chassis"
	chassis.Size = Vector3.new(width, FLOOR, length)
	chassis.CFrame = origin
	chassis.Color = Color3.fromRGB(60, 62, 70)
	chassis.Material = Enum.Material.Metal
	-- Heavy floor and light body keep it from rolling over.
	chassis.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0.1)
	if vehicle.bare then
		chassis.Transparency = 1
		chassis.CanCollide = false
		chassis.CanQuery = false
	elseif vehicle.covered then
		chassis.Transparency = 1
	end
	chassis.Parent = model
	model.PrimaryPart = chassis

	-- A slippery belly, so a long one slides off a crest instead of getting stuck on it.
	local belly = Instance.new("Part")
	belly.Name = "Belly"
	belly.Size = Vector3.new(width - 0.4, 0.2, length)
	belly.CFrame = origin * CFrame.new(0, -0.55, 0)
	belly.Color = chassis.Color
	belly.Transparency = chassis.Transparency
	belly.CustomPhysicalProperties = PhysicalProperties.new(0.1, 0, 0, 100, 1)
	weld(chassis, belly)
	belly.Parent = model

	-- With the Blender parts on, the plain blocks are only there for cargo to bump into.
	local detailed = Body.hasMeshes(vehicle) and Models.ready()
	local shell, designs = {}, {} :: { Body.Wheel }
	if detailed then
		shell, designs = Body.meshes(vehicle, stats, gold)
		for _, mesh in shell do
			local p = Models.make(mesh)
			p.CFrame = origin * mesh.at
			weld(chassis, p)
			p.Parent = model
		end
		chassis.Transparency = 1
		belly.Transparency = 1
	end

	for _, piece in Body.pieces(vehicle, stats, gold) do
		if detailed and not piece.solid then
			continue
		end
		local p = Instance.new("Part")
		p.Name = piece.name
		p.Shape = piece.shape
		p.Size = piece.size
		p.CFrame = origin * piece.at
		p.Color = piece.color
		p.Material = piece.material
		p.Transparency = if detailed then 1 else piece.clear
		p.CustomPhysicalProperties = LIGHT
		if not piece.solid then
			cosmetic(p)
		end
		weld(chassis, p)
		p.Parent = model
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(if vehicle.bare then 1 else 2.2, 0.6, if vehicle.bare then 1.4 else 2)
	seat.CFrame = origin * CFrame.new(vehicle.seat.X, TOP + vehicle.seat.Y, front + vehicle.seat.Z)
	seat.HeadsUpDisplay = false
	seat.CanTouch = false -- or walking into it sits you down
	seat.Color = Color3.fromRGB(40, 40, 46)
	seat.Transparency = if vehicle.bare or detailed then 1 else 0
	seat.CustomPhysicalProperties = LIGHT
	weld(chassis, seat)
	seat.Parent = model

	-- Friends sit next to the driver if there is a cab, and up on the walls.
	local places: { Seat } = {}
	local function addPlace(x: number, y: number, z: number)
		if #places >= Config.LANES - 1 then
			return
		end
		local place = Instance.new("Seat")
		place.Name = "RiderSeat"
		place.Size = Vector3.new(1.4, 0.4, 1.4)
		place.CFrame = origin * CFrame.new(x, y, z)
		place.Transparency = 1
		cosmetic(place)
		weld(chassis, place)
		place.Parent = model
		table.insert(places, place)
	end
	if math.abs(vehicle.seat.X) > 1 then
		addPlace(-vehicle.seat.X, TOP + vehicle.seat.Y, front + vehicle.seat.Z)
	end
	for _, z in { bedFront + 2, back - 2 } do
		addPlace(width / 2 - 0.25, TOP + stats.wallHeight + 0.2, z)
		addPlace(0.25 - width / 2, TOP + stats.wallHeight + 0.2, z)
	end

	-- The cab is awkward to climb into, so getting in is a button press.
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Get in"
	prompt.ObjectText = vehicle.name
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat
	prompt.Triggered:Connect(function(player: Player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.SeatPart then
			return
		elseif player == owner then
			if not seat.Occupant then
				seat:Sit(humanoid)
			end
		elseif may(player) then
			for _, place in places do
				if not place.Occupant then
					place:Sit(humanoid)
					return
				end
			end
		end
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant and Players:GetPlayerFromCharacter(occupant.Parent) ~= owner then
			occupant.Sit = false
		end
	end)

	local mass = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not p.Massless then
			mass += p:GetMass()
		end
	end
	local perWheel = mass / (#vehicle.axles * 2)
	local stiffness = perWheel * Config.GRAVITY / stats.springSag -- not the gravity of the moment, as events change it
	local damping = 2 * stats.springDamping * math.sqrt(stiffness * perWheel)

	local motors: { [CylindricalConstraint | HingeConstraint]: number } = {} -- and the radius of what each one turns
	local hubs: { { x: number, z: number, wheel: Part } } = {}
	local steering: { Attachment } = {}
	local springHeight = 3
	local tyre, hubcap = Body.wheelColors(vehicle, gold)

	local function addWheel(axle: Vehicles.Axle, side: number)
		local x, radius = Body.wheelAt(vehicle, axle)
		local hub = Vector3.new(side * x, Body.hubHeight(vehicle, axle), if axle.front then front + axle.front else back - (axle.back or 0))
		local hidden = vehicle.floats or axle.single or detailed or vehicle.fat ~= nil
		local wide = vehicle.fat or 1.3
		local wheel = Instance.new("Part")
		wheel.Name = "Wheel"
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Size = Vector3.new(wide, radius * 2, radius * 2)
		wheel.CFrame = origin * CFrame.new(hub)
		wheel.Color = tyre
		wheel.Material = Enum.Material.Rubber
		wheel.Transparency = if hidden then 1 else 0
		local grip = if vehicle.floats then 1.1 else 1.6
		wheel.CustomPhysicalProperties = PhysicalProperties.new(if vehicle.fat then 0.35 else 1, grip, 0, 100, 1) -- a fat one is mostly air
		wheel:SetAttribute("Grip", grip) -- what it goes back to after ice
		wheel.CollisionGroup = "Wheels" -- they reach up past the floor of some vehicles
		wheel.Parent = model
		table.insert(hubs, { x = hub.X, z = hub.Z, wheel = wheel })
		-- Without this a turned wheel jams against the body and stops it dead.
		for _, other in model:GetChildren() do
			if other:IsA("BasePart") and other.CanCollide and other.Name ~= "Wheel" then
				local ignore = Instance.new("NoCollisionConstraint")
				ignore.Part0 = wheel
				ignore.Part1 = other
				ignore.Parent = wheel
			end
		end

		-- The part you see: a hub cap, a big knobbly tyre, or a bike's thin front wheel between the hidden pair.
		local function face(size: Vector3, at: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?)
			local p = Instance.new("Part")
			p.Name = "Wheel"
			p.Shape = shape or Enum.PartType.Cylinder
			p.Size = size
			p.CFrame = wheel.CFrame * at
			p.Color = color
			p.Material = material
			cosmetic(p)
			weld(wheel, p)
			p.Parent = model
		end
		if vehicle.fat then
			for _, piece in Body.tyre(vehicle, axle, gold) do
				face(piece.size, piece.at, piece.color, piece.material, piece.shape)
			end
		elseif not hidden then
			face(Vector3.new(1.36, radius * 1.1, radius * 1.1), CFrame.identity, hubcap, Enum.Material.Metal)
		elseif axle.single and not detailed and side < 0 then
			face(Vector3.new(0.35, radius * 2, radius * 2), CFrame.new(x, 0, 0), tyre, Enum.Material.Rubber)
			face(Vector3.new(0.4, radius * 1.6, radius * 1.6), CFrame.new(x, 0, 0), hubcap, Enum.Material.Metal)
		end

		local axlePoint = Instance.new("Attachment")
		axlePoint.Parent = wheel

		-- X is the direction the suspension slides, Y is the axle.
		local mount = Instance.new("Attachment")
		mount.CFrame = CFrame.fromMatrix(hub, UP, Vector3.xAxis)
		mount.Parent = chassis

		local springTop = Instance.new("Attachment")
		springTop.Position = hub + UP * springHeight
		springTop.Parent = chassis

		local joint = Instance.new("CylindricalConstraint")
		joint.Attachment0 = mount
		joint.Attachment1 = axlePoint
		joint.InclinationAngle = 90
		joint.LimitsEnabled = true
		joint.LowerLimit = -1
		joint.UpperLimit = 1
		joint.AngularActuatorType = Enum.ActuatorType.Motor
		joint.MotorMaxTorque = Config.MOTOR_TORQUE
		joint.MotorMaxAngularAcceleration = 60
		joint.Parent = chassis
		motors[joint] = radius

		local spring = Instance.new("SpringConstraint")
		spring.Attachment0 = springTop
		spring.Attachment1 = axlePoint
		spring.FreeLength = springHeight + stats.springSag
		spring.Stiffness = stiffness
		spring.Damping = damping
		spring.Parent = chassis

		if axle.steers then
			table.insert(steering, mount)
		end
	end
	for _, axle in vehicle.axles do
		addWheel(axle, -1)
		addWheel(axle, 1)
	end

	-- Puts the Blender wheels on the ones that roll. One with nothing to go on
	-- (the back of the bike) just spins along.
	for _, design in designs do
		local rolling: Part? = nil
		for _, hub in hubs do
			if math.abs(hub.z - design.z) < 0.7 and (hub.x > 0) == (design.x > 0) then
				rolling = hub.wheel
			end
		end
		local middle = origin * CFrame.new(design.x, design.height - vehicle.wheel - 1 - (vehicle.drop or 0), design.z)
		if not rolling then
			local hub = Instance.new("Part")
			hub.Name = "Wheel"
			hub.Size = Vector3.new(0.4, 1, 1)
			hub.Transparency = 1
			hub.CFrame = middle
			hub.CustomPhysicalProperties = LIGHT
			cosmetic(hub)
			hub.Parent = model
			local hinge = Instance.new("HingeConstraint")
			local on, off = Instance.new("Attachment"), Instance.new("Attachment")
			on.CFrame, on.Parent, off.Parent = chassis.CFrame:ToObjectSpace(middle), chassis, hub
			hinge.Attachment0, hinge.Attachment1 = on, off
			hinge.ActuatorType = Enum.ActuatorType.Motor
			hinge.MotorMaxTorque = 1000
			hinge.Parent = chassis
			motors[hinge] = design.height
			rolling = hub
		end
		for _, mesh in design.meshes do
			local p = Models.make(mesh)
			p.CFrame = middle * mesh.at
			weld(rolling :: Part, p)
			p.Parent = model
		end
	end

	-- A boat throws up spray behind it, and a spaceship leaves a trail of fire.
	local wake: ParticleEmitter? = nil
	if vehicle.floats then
		local burning = vehicle.world == "space"
		local stern = Instance.new("Attachment")
		stern.Position = Vector3.new(0, -1.6, back + 1)
		stern.Parent = chassis
		local spray = Instance.new("ParticleEmitter")
		spray.Color = if burning then ColorSequence.new(Color3.fromRGB(150, 240, 255), Color3.fromRGB(255, 110, 200)) else ColorSequence.new(Color3.fromRGB(236, 250, 255))
		spray.Size = if burning then NumberSequence.new(2.4, 0.4) else NumberSequence.new(1.6, 4)
		spray.Transparency = NumberSequence.new(0.25, 1)
		spray.Lifetime = if burning then NumberRange.new(0.3, 0.6) else NumberRange.new(0.8, 1.4)
		spray.LightEmission = if burning then 0.9 else 0
		spray.Speed = NumberRange.new(5, 9)
		spray.SpreadAngle = if burning then Vector2.new(16, 16) else Vector2.new(60, 60)
		spray.Acceleration = if burning then Vector3.zero else Vector3.new(0, -9, 0)
		spray.Rate = 40
		spray.Enabled = false
		spray.Parent = stern
		wake = spray
	end

	-- Holds it level when it leaves a ramp, whichever way it is heading. Balance
	-- decides how firmly.
	local level = Instance.new("Attachment")
	level.CFrame = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, Vector3.zAxis)
	level.Parent = chassis
	local balance = Instance.new("AlignOrientation")
	balance.Mode = Enum.OrientationAlignmentMode.OneAttachment
	balance.AlignType = Enum.AlignType.PrimaryAxisParallel
	balance.Attachment0 = level
	balance.PrimaryAxis = Vector3.yAxis
	balance.Name = "Balance"
	local weight = mass * length * (vehicle.steady or 1)
	balance:SetAttribute("Weight", weight)
	balance.MaxTorque = weight * Config.BALANCE_ROAD
	balance.Responsiveness = 14
	balance.Parent = chassis

	model.Parent = parent

	local steer, speed, stopped = 0, 0, false
	local driving = false
	local connection = RunService.Heartbeat:Connect(function(dt)
		local occupied = seat.Occupant ~= nil and not stopped
		-- Steering and driving at once only reads as 0.7 of each, which is still full throttle.
		local throttle = if occupied then math.clamp(seat.ThrottleFloat / 0.7, -1, 1) else 0
		if not occupied then
			driving = false
		elseif throttle ~= 0 and not driving then
			driving = true
			chassis.Anchored = false
			local driver = Players:GetPlayerFromCharacter((seat.Occupant :: Humanoid).Parent)
			if driver then
				chassis:SetNetworkOwner(driver)
				started(driver)
			end
		end
		local target = throttle * (if throttle >= 0 then stats.topSpeed else Config.REVERSE_SPEED)
		-- Ease towards the target so setting off doesn't throw the load out.
		local slowing = math.abs(target) < math.abs(speed) or target * speed < 0
		local change = (if slowing then Config.BRAKING else stats.acceleration) * dt
		speed += math.clamp(target - speed, -change, change)
		for motor, size in motors do
			motor.AngularVelocity = -speed / size
		end
		Balance.step(model, parent:FindFirstChild("Cargo"), dt)
		if wake then
			wake.Enabled = math.abs(speed) > 6
		end
		local goal = if occupied then seat.SteerFloat else 0
		steer += (goal - steer) * math.min(1, dt * 8)
		-- Turn the wheels less at speed, or a tap would spin it round.
		local fast = math.clamp(math.abs(speed) / stats.topSpeed, 0, 1)
		local degrees = Config.STEER_DEGREES + (Config.FAST_STEER_DEGREES - Config.STEER_DEGREES) * fast
		local axleDirection = CFrame.Angles(0, -math.rad(degrees) * steer, 0) * Vector3.xAxis
		for _, mount in steering do
			mount.CFrame = CFrame.fromMatrix(mount.Position, UP, axleDirection)
		end
	end)

	local rack = vehicle.rack
	local highest = math.max(TOP + stats.wallHeight, if rack then rack.height + 0.8 else 0)
	return {
		vehicle = vehicle,
		model = model,
		chassis = chassis,
		seat = seat,
		bed = {
			model = model, frame = origin, width = width, back = back, top = origin.Y + highest,
			front = if rack then math.min(bedFront, front + rack.from) else bedFront,
		},
		contains = function(position: Vector3): boolean
			local p = chassis.CFrame:PointToObjectSpace(position)
			if math.abs(p.X) > width / 2 or p.Y > 16 then
				return false
			end
			if rack and p.Z >= front + rack.from and p.Z <= front + rack.to then
				return p.Y > rack.height
			end
			return p.Y > 0 and p.Z >= bedFront and p.Z <= back
		end,
		park = function()
			if not driving and not chassis.Anchored then
				chassis.Anchored = true
			end
			-- Something fixed in place that still has speed carries whatever lies on it
			-- along, like a conveyor belt. That happens if the driver gets out while rolling.
			if chassis.Anchored and (chassis.AssemblyLinearVelocity.Magnitude > 0 or chassis.AssemblyAngularVelocity.Magnitude > 0) then
				chassis.AssemblyLinearVelocity, chassis.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				speed = 0
			end
		end,
		setOff = function()
			prompt.Enabled = false
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") and p.CollisionGroup ~= "Wheels" then
					p.CollisionGroup = "Moving"
				end
			end
		end,
		riders = function(): { Player }
			local found = {}
			for _, place in places do
				local rider = place.Occupant and Players:GetPlayerFromCharacter(place.Occupant.Parent)
				if rider then
					table.insert(found, rider)
				end
			end
			return found
		end,
		boost = function(times: number)
			stats.topSpeed *= times
			stats.acceleration *= times
		end,
		drop = function()
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide = false
				end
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
