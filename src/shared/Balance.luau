--!strict
-- Lets the tyres slip on ice, and keeps a vehicle from diving off ramps: gentle on the road, firm as soon as its
-- front or back wheels have nothing under them. The driver's own computer runs
-- this for the vehicle it simulates, so it acts at once; the server runs it too.
local Config = require(script.Parent:WaitForChild("Config"))

local PUSH = 90 -- studs per second, every second

local Balance = {}

local grips: { [BasePart]: PhysicalProperties } = setmetatable({}, { __mode = "k" }) :: any -- what each wheel has off the ice

local function slip(wheel: BasePart, icy: boolean, grip: number)
	local usual = grips[wheel]
	if icy and not usual then
		usual = wheel.CurrentPhysicalProperties
		grips[wheel] = usual
		wheel.CustomPhysicalProperties = PhysicalProperties.new(usual.Density, grip, usual.Elasticity, usual.FrictionWeight, usual.ElasticityWeight)
	elseif usual and not icy then
		wheel.CustomPhysicalProperties = usual
		grips[wheel] = nil
	end
end

-- `van` is the vehicle's model, and `cargo` what to look past.
function Balance.step(van: Instance, cargo: Instance?, dt: number)
	local chassis = van:FindFirstChild("Chassis") :: BasePart?
	local hold = if chassis then chassis:FindFirstChild("Balance") :: AlignOrientation? else nil
	if not chassis or not hold or chassis.Anchored then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = if cargo then { van, cargo } else { van }
	params.RespectCanCollide = true
	local front, back = false, false
	local ice = {} -- which of the axles is on it
	local wheels = {}
	for _, wheel in van:GetChildren() do
		if wheel:IsA("BasePart") and wheel.Name == "Wheel" and wheel.CanCollide then
			local ahead = chassis.CFrame:PointToObjectSpace(wheel.Position).Z < 0
			wheels[wheel] = ahead
			if (if ahead then front else back) then
				continue -- the other one on this axle already has the road
			end
			local under = workspace:Raycast(wheel.Position, Vector3.yAxis * -(wheel.Size.Y / 2 + 0.9), params)
			if under then
				ice[ahead] = under.Instance.Name == "Ice"
				if ahead then
					front = true
				else
					back = true
				end
			end
		end
	end
	for wheel, ahead in wheels do
		slip(wheel, ice[ahead] == true, if ahead then Config.ICE_GRIP.front else Config.ICE_GRIP.back)
	end
	-- Held firmly level at a crawl, a long one would rest on the top of a ramp with its
	-- driving wheels in the air.
	local pace = math.clamp((chassis.AssemblyLinearVelocity.Magnitude - 8) / 16, 0, 1)
	local share = if front and back then Config.BALANCE_ROAD else Config.BALANCE_ROAD + (Config.BALANCE_AIR - Config.BALANCE_ROAD) * pace
	-- Still hung up on a ledge: help it off, whichever way the driver is trying to go.
	local seat = van:FindFirstChild("DriverSeat") :: VehicleSeat?
	local wanted = if seat then seat.ThrottleFloat else 0
	if not (front and back) and wanted ~= 0 and chassis.AssemblyLinearVelocity.Magnitude < 6 then
		local way = chassis.CFrame.LookVector * math.sign(wanted)
		chassis.AssemblyLinearVelocity += Vector3.new(way.X, 0.35, way.Z) * PUSH * dt
	end
	local torque = share * ((hold:GetAttribute("Weight") :: number?) or 0)
	if math.abs(hold.MaxTorque - torque) > 1 then
		hold.MaxTorque = torque
	end
end

return Balance
