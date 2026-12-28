--!strict
-- Everything you can drive, from a bicycle to a cargo ship. Lengths are in
-- studs and measured back from the front bumper.
local Upgrades = require(script.Parent:WaitForChild("Upgrades"))

-- Measured from the front or the back bumper. `x` is how far out the wheels are,
-- and a single one is drawn as one thin wheel in the middle.
export type Axle = { front: number?, back: number?, x: number?, radius: number?, steers: boolean?, single: boolean? }
export type Vehicle = {
	id: string,
	name: string,
	icon: string,
	blurb: string,
	price: number, -- 0 means everybody has it
	water: boolean?,
	color: Color3, -- its shop card
	width: number,
	length: number,
	bedFrom: number, -- where the space for cargo starts
	rack: { from: number, to: number, height: number }?, -- a second place for cargo
	topSpeed: number,
	acceleration: number,
	soft: number, -- how much the springs give; more is a calmer ride
	walls: number,
	rise: number?, -- how much of each "high walls" upgrade fits; all of it unless given
	stretch: number, -- how much each "longer bed" upgrade adds, compared to the van
	wheel: number, -- radius
	drop: number?, -- how much lower the wheels sit, for a floor above them
	axles: { Axle },
	seat: Vector3, -- X, height above the floor, and distance from the front
	items: number, -- roughly how many things fit
	bare: boolean?, -- no floor plate under the whole thing
}
export type Stats = Upgrades.Stats

local rgb = Color3.fromRGB
local Vehicles = {}

Vehicles.list = {
	{
		id = "bicycle", name = "Rusty Bike", icon = "🚲", blurb = "A crate on two wheels. Good luck.", price = 0, color = rgb(30, 206, 140),
		width = 6.3, length = 18.85, bedFrom = 9.45, topSpeed = 32, acceleration = 11, soft = 1.1, walls = 1.9, stretch = 0.5, wheel = 1.4,
		axles = { { front = 2.05, x = 1.4, radius = 2.05, steers = true, single = true }, { back = 4.6, x = 3.2 } }, seat = Vector3.new(0, 1.7, 5.9), items = 4, bare = true,
	},
	{
		id = "saloon", name = "Old Saloon", icon = "🚗", blurb = "Boot open, more on the roof.", price = 250, color = rgb(255, 204, 34),
		width = 8.2, length = 20.9, bedFrom = 14.3, rack = { from = 7.5, to = 13.2, height = 5.1 }, topSpeed = 42, acceleration = 12, soft = 1.15, walls = 2, stretch = 0.6, wheel = 1.55,
		axles = { { front = 3.6, x = 4.1, steers = true }, { back = 3.4, x = 4.1 } }, seat = Vector3.new(-1.7, 0, 9.7), items = 7,
	},
	{
		id = "pickup", name = "Pickup", icon = "🛻", blurb = "A proper bed and bouncy springs.", price = 1800, color = rgb(255, 146, 22),
		width = 8.8, length = 23.4, bedFrom = 9.9, topSpeed = 46, acceleration = 14, soft = 1, walls = 2.6, stretch = 0.8, wheel = 2.05,
		axles = { { front = 4.1, x = 4.75, steers = true }, { back = 4.2, x = 4.75 } }, seat = Vector3.new(-1.8, 0.5, 7.8), items = 8,
	},
	{
		id = "van", name = "Delivery Van", icon = "🚚", blurb = "Taller walls and a calmer ride.", price = 8000, color = rgb(24, 142, 255),
		width = 9.6, length = 22.8, bedFrom = 9.1, topSpeed = 50, acceleration = 14, soft = 1.15, walls = 5.8, stretch = 1, wheel = 1.95,
		axles = { { front = 4, x = 5.1, steers = true }, { back = 4.45, x = 5.1 } }, seat = Vector3.new(-1.8, 1.1, 7.5), items = 10,
	},
	{
		id = "truck", name = "Big Truck", icon = "🚛", blurb = "Six wheels. Fits a whole house.", price = 35000, color = rgb(255, 60, 84),
		width = 11.4, length = 32.7, bedFrom = 14.2, topSpeed = 50, acceleration = 12, soft = 1.35, walls = 5.2, stretch = 1.2, wheel = 2.3, drop = 1.27,
		axles = { { front = 4.6, x = 4.8, steers = true }, { back = 9.25, x = 4.8 }, { back = 4.45, x = 4.8 } }, seat = Vector3.new(-2.2, 0.9, 10.5), items = 14,
	},
	{
		id = "raft", name = "Log Raft", icon = "🪵", blurb = "Tiny. Big upgrades barely fit.", price = 0, water = true, color = rgb(196, 132, 76),
		width = 7.6, length = 14, bedFrom = 5, topSpeed = 38, acceleration = 11, soft = 1, walls = 1.1, rise = 0.3, stretch = 0.25, wheel = 2.2,
		axles = { { front = 2.4, steers = true }, { back = 2.4 } }, seat = Vector3.new(0, 1.1, 3), items = 4,
	},
	{
		id = "speedboat", name = "Speedboat", icon = "🚤", blurb = "Fast. Hold on to the cargo.", price = 300000, water = true, color = rgb(255, 60, 110),
		width = 9.6, length = 24, bedFrom = 9.4, topSpeed = 62, acceleration = 17, soft = 1.2, walls = 2, stretch = 1, wheel = 2.2,
		axles = { { front = 3, steers = true }, { back = 4 } }, seat = Vector3.new(0, 0.5, 7.4), items = 7,
	},
	{
		id = "ship", name = "Cargo Ship", icon = "🚢", blurb = "Slow to turn, room for everything.", price = 1800000, water = true, color = rgb(34, 104, 210),
		width = 12, length = 32, bedFrom = 9, topSpeed = 54, acceleration = 12, soft = 1.6, walls = 2.8, stretch = 1.4, wheel = 2.2,
		axles = { { front = 3, steers = true }, { back = 16 }, { back = 5 } }, seat = Vector3.new(0, 2.4, 5.4), items = 13,
	},
} :: { Vehicle }

function Vehicles.find(id: unknown): Vehicle?
	for _, vehicle in Vehicles.list do
		if vehicle.id == id then
			return vehicle
		end
	end
	return nil
end

function Vehicles.owns(fleet: { [string]: boolean }, vehicle: Vehicle): boolean
	return vehicle.price == 0 or fleet[vehicle.id] == true
end

-- The first one you'd buy next, or nil once you have them all.
function Vehicles.nextFor(fleet: { [string]: boolean }, water: boolean): Vehicle?
	for _, vehicle in Vehicles.list do
		if (vehicle.water == true) == water and not Vehicles.owns(fleet, vehicle) then
			return vehicle
		end
	end
	return nil
end

-- Garage upgrades carry over: they improve whatever you drive.
function Vehicles.stats(vehicle: Vehicle, levels: Upgrades.Levels): Stats
	local base, now = Upgrades.stats({}), Upgrades.stats(levels)
	return {
		topSpeed = vehicle.topSpeed * now.topSpeed / base.topSpeed,
		acceleration = vehicle.acceleration * now.acceleration / base.acceleration,
		springSag = now.springSag * vehicle.soft,
		springDamping = now.springDamping,
		wallHeight = vehicle.walls + (now.wallHeight - base.wallHeight) * (vehicle.rise or 1),
		bedExtra = now.bedExtra * vehicle.stretch,
	}
end

return Vehicles
