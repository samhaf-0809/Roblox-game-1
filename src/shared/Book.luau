--!strict
-- The collection book: a page for each level, listing the cargo first met there.
-- Each thing can be found four ways, and finding a whole page of one kind raises
-- all pay for good. The server fills it in; the client draws it by the same rules.
local Config = require(script.Parent:WaitForChild("Config"))
local Catalog = require(script.Parent:WaitForChild("CargoCatalog"))
local Levels = require(script.Parent:WaitForChild("Levels"))

export type Found = { [string]: number } -- by cargo name, the kinds found added together
export type Kind = { id: string, name: string, bit: number, times: number, boost: number }

local Book = {}

Book.kinds = { { id = "normal", name = "NORMAL", bit = 1, times = 1, boost = Config.BOOK_BOOST.normal } } :: { Kind }
for index, id in { "golden", "giant", "rainbow" } do
	local times = 1
	for _, rare in Config.RARE do
		if rare.kind == id then
			times = rare.times
		end
	end
	table.insert(Book.kinds, { id = id, name = string.upper(id), bit = 2 ^ index, times = times, boost = (Config.BOOK_BOOST :: any)[id] })
end

Book.pages = {} :: { { string } }
Book.total = 0 -- everything there is to find
local pageOf: { [string]: number } = {}
for index, level in Levels.list do
	local page = {}
	for _, names in { level.always, level.cargo } do
		for _, name in names do
			if not pageOf[name] then
				pageOf[name] = index
				table.insert(page, name)
			end
		end
	end
	Book.pages[index] = page
	Book.total += #page * #Book.kinds
end

function Book.has(found: Found, name: string, kind: Kind): boolean
	return bit32.btest(found[name] or 0, kind.bit)
end

-- How many of a page are found, as one kind.
function Book.count(found: Found, page: number, kind: Kind): number
	local count = 0
	for _, name in Book.pages[page] do
		if Book.has(found, name, kind) then
			count += 1
		end
	end
	return count
end

-- How many entries are found in the whole book.
function Book.filled(found: Found): number
	local count = 0
	for page in Book.pages do
		for _, kind in Book.kinds do
			count += Book.count(found, page, kind)
		end
	end
	return count
end

function Book.isFull(found: Found, page: number, kind: Kind): boolean
	return Book.count(found, page, kind) == #Book.pages[page]
end

-- What the finished pages do to all pay, such as 1.06.
function Book.boost(found: Found): number
	local percent = 0
	for page in Book.pages do
		for _, kind in Book.kinds do
			if Book.isFull(found, page, kind) then
				percent += kind.boost
			end
		end
	end
	return 1 + percent / 100
end

local function counts(kind: Kind, rare: string?): boolean
	return kind.id == "normal" or (rare ~= nil and string.find(rare, kind.id, 1, true) ~= nil)
end

-- Whether delivering this would write anything new in.
function Book.isNew(found: Found, name: string, rare: string?): boolean
	if not pageOf[name] then
		return false
	end
	for _, kind in Book.kinds do
		if counts(kind, rare) and not Book.has(found, name, kind) then
			return true
		end
	end
	return false
end

-- Writes one thing in, and returns the kinds that were new. Something that is two
-- kinds of rare at once counts for both, and anything rare counts as normal too.
function Book.add(found: Found, name: string, rare: string?): { Kind }
	local new = {}
	if not pageOf[name] then
		return new
	end
	for _, kind in Book.kinds do
		if counts(kind, rare) and not Book.has(found, name, kind) then
			found[name] = (found[name] or 0) + kind.bit
			table.insert(new, kind)
		end
	end
	return new
end

function Book.page(name: string): number?
	return pageOf[name]
end

-- Paid once, the first time something is delivered that way: what it is worth.
function Book.reward(name: string, kind: Kind): number
	return Catalog[name].value * kind.times
end

return Book
