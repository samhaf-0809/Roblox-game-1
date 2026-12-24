--!strict
-- Rare pick-ups on the road. Driving through one lasts until the end of that run.

export type Kind = {
	id: string,
	name: string,
	color: Color3,
	pay: number, -- what the run's pay is multiplied by
	speed: number, -- and the vehicle's top speed
}

local Powerups = {}

Powerups.list = {
	{ id = "cash", name = "1.1x CASH", color = Color3.fromRGB(90, 235, 80), pay = 1.1, speed = 1 },
	{ id = "speed", name = "1.5x SPEED", color = Color3.fromRGB(60, 190, 255), pay = 1, speed = 1.5 },
} :: { Kind }

function Powerups.find(id: unknown): Kind?
	for _, kind in Powerups.list do
		if kind.id == id then
			return kind
		end
	end
	return nil
end

return Powerups
