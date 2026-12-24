--!strict
-- The timed events everyone in a server gets together.

export type Kind = {
	id: string,
	name: string,
	icon: string,
	blurb: string,
	color: Color3,
	pay: number, -- what everything earned in a run is multiplied by
	lucky: number, -- how many times likelier rare finds are
	gravity: number, -- as a share of the usual
}

local rgb = Color3.fromRGB

local Kinds = {}

Kinds.list = {
	{ id = "gravity", name = "LOW GRAVITY", icon = "🌙", blurb = "1.5x cash, if you can hold on to it!", color = rgb(150, 92, 255), pay = 1.5, lucky = 1, gravity = 0.6 },
	{ id = "lucky", name = "LUCKY FINDS", icon = "🍀", blurb = "3x more rare finds at the depot!", color = rgb(16, 142, 176), pay = 1, lucky = 3, gravity = 1 },
	{ id = "rush", name = "CASH RUSH", icon = "💰", blurb = "Every run pays 2x cash!", color = rgb(255, 160, 24), pay = 2, lucky = 1, gravity = 1 },
} :: { Kind }

function Kinds.find(id: string?): Kind?
	for _, kind in Kinds.list do
		if kind.id == id then
			return kind
		end
	end
	return nil
end

return Kinds
