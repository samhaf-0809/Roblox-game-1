--!strict
-- How many times likelier rare finds are for a player. The server rolls with it and the
-- counter on the screen shows it, so what players read is what they get.
local Shared = script.Parent
local Book = require(Shared:WaitForChild("Book"))
local Config = require(Shared:WaitForChild("Config"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))

local Luck = {}

export type Parts = { charm: number, book: number, event: number }

-- What the entries in the collection book add, such as 1.04.
function Luck.book(found: Book.Found): number
	return 1 + math.floor(Book.filled(found) / Config.BOOK_LUCK) / 100
end

-- Everything that changes it, multiplied together, and each part on its own.
function Luck.of(upgrades: Upgrades.Levels, found: Book.Found, event: string?): (number, Parts)
	local _, charm = Upgrades.depot(upgrades)
	local kind = EventKinds.find(event)
	local parts = { charm = charm, book = Luck.book(found), event = if kind then kind.lucky else 1 }
	return parts.charm * parts.book * parts.event, parts
end

-- As players see it: 1.2 becomes "x1.2" and 3 becomes "x3".
function Luck.text(times: number): string
	return `x{math.floor(times * 100 + 0.5) / 100}`
end

return Luck
