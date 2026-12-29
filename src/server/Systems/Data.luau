--!strict
-- Loads and saves player profiles. One server owns a profile at a time, so
-- hopping servers can't duplicate or lose anything.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Book = require(Shared:WaitForChild("Book"))
local Jobs = require(Shared:WaitForChild("Jobs"))
local Levels = require(Shared:WaitForChild("Levels"))
local Rules = require(Shared:WaitForChild("ShowroomRules"))

export type Profile = {
	version: number,
	layout: number, -- which order of levels its numbers are for
	cash: number,
	runs: number,
	gold: boolean, -- owns the gold van paint
	upgrades: { [string]: number },
	level: number, -- highest level bought
	fleet: { [string]: boolean }, -- vehicles bought, by id
	ride: string, -- the road vehicle in use
	boat: string,
	rocket: string, -- and the ones for the sea and for space
	safeRuns: number, -- deliveries in a row without losing anything
	stars: { [string]: number }, -- best stars, by level number as text
	best: { [string]: number }, -- most cash from one run, by level number
	daily: { day: number, streak: number },
	jobs: Jobs.State, -- how far they are with this hour's, today's and this week's
	showroom: Rules.Showroom, -- rare finds they kept
	book: Book.Found, -- every kind of cargo they have delivered
	starter: boolean, -- bought the starter pack
	receipts: { [string]: number }, -- Robux purchases already handed over, and when
}
type Store = { UpdateAsync: (any, string, (any) -> any) -> any }

local VERSION = 1
local LAYOUT = 2 -- 1 was before Pirate Cove and Slime Planet
local AUTOSAVE = 60
local LOCK_STALE = 180

local Data = {}
Data.saving = true -- false when progress can't be kept (an unpublished place)

local profiles: { [Player]: Profile } = {}
local real: { [Player]: Profile } = {} -- while testing, the save to keep instead
local store: Store? = nil
type Session = { id: string, writing: boolean, closing: boolean, missingCargo: boolean }
local sessions: { [Player]: Session } = {}

local function fresh(): Profile
	return { version = VERSION, layout = LAYOUT, cash = 0, runs = 0, gold = false, level = 1, upgrades = {}, fleet = {}, ride = "bicycle", boat = "raft", rocket = "buggy", safeRuns = 0, stars = {}, best = {}, daily = { day = 0, streak = 0 }, jobs = Jobs.fresh(), showroom = { items = {}, held = 0, since = 0 }, book = {}, starter = false, receipts = {} }
end

-- Moves what was saved by level number to where those levels are now. This has its own
-- number, not `version`, as a server still on the old code would write that one back.
local function relayout(data: any)
	if data.layout ~= nil then
		return
	end
	data.layout = LAYOUT
	if typeof(data.level) == "number" then
		data.level = Levels.moved(data.level)
	end
	for _, key in { "stars", "best" } do
		if typeof(data[key]) == "table" then
			local new = {}
			for old, value in data[key] do
				new[tostring(Levels.moved(tonumber(old) or 1))] = value
			end
			data[key] = new
		end
	end
end

-- Fills in anything an older save is missing.
local function complete(data: any): Profile
	relayout(data)
	local base: any = fresh()
	for key, value in base do
		if typeof(data[key]) ~= typeof(value) then
			data[key] = value
		end
	end
	for key, value in base.jobs do
		if typeof(data.jobs[key]) ~= typeof(value) then
			data.jobs[key] = value -- saved before there were hourly ones
		end
	end
	-- What was kept before there was a book belongs in it too.
	for _, piece in data.showroom.items do
		Book.add(data.book, piece.name, piece.rare)
	end
	data.version = VERSION
	return data
end

local function retry(fn: () -> any): (boolean, any)
	local pause = 1
	local ok, result = false, nil
	for attempt = 1, 4 do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`Saving: attempt {attempt} failed: {result}`)
		if attempt < 4 then
			task.wait(pause)
			pause *= 2
		end
	end
	return false, result
end

-- Takes ownership of a profile. Returns nil and a reason when it can't.
function Data.claim(from: Store, key: string, owner: string, now: number): (Profile?, string?)
	local busy = false
	local ok, saved = retry(function()
		return from:UpdateAsync(key, function(old: any)
			busy = false
			old = old or { profile = fresh() }
			if old.owner and old.owner ~= owner and now - (old.time or 0) < LOCK_STALE then
				busy = true
				return nil
			end
			old.owner = owner
			old.time = now
			old.profile = complete(old.profile)
			return old
		end)
	end)
	if not ok then
		return nil, "failed"
	elseif busy or not saved then
		return nil, "busy"
	end
	return saved.profile, nil
end

-- Only claim can take an unlocked record. The second result distinguishes lost
-- ownership from a temporary store failure.
function Data.write(to: Store, key: string, owner: string, now: number, profile: Profile, release: boolean): (boolean, boolean)
	local ok, saved = retry(function()
		return to:UpdateAsync(key, function(old: any)
			if not old or old.owner ~= owner then
				return nil
			end
			return { owner = if release then nil else owner, time = now, profile = profile }
		end)
	end)
	return ok and saved ~= nil, ok and saved == nil
end

local function keyOf(player: Player): string
	return `player_{player.UserId}`
end

function Data.get(player: Player): Profile?
	return profiles[player]
end

function Data.load(player: Player): Profile?
	if not store then
		profiles[player] = fresh()
		return profiles[player]
	end
	-- A rejoin on this very server must not reuse the previous claim.
	local id = HttpService:GenerateGUID(false)
	for attempt = 1, 5 do
		if not player.Parent then
			return nil
		end
		local profile, problem = Data.claim(store, keyOf(player), id, os.time())
		if profile then
			if not player.Parent then
				Data.write(store, keyOf(player), id, os.time(), profile, true)
				return nil
			end
			Rules.settle(profile.showroom, os.time(), true) -- everything since the last save was time away
			sessions[player] = { id = id, writing = false, closing = false, missingCargo = false }
			profiles[player] = profile
			return profile
		end
		if problem == "failed" then
			break
		end
		task.wait(3)
	end
	-- Playing on with an empty profile would overwrite the real one.
	player:Kick("Your save couldn't be loaded, so we stopped to keep it safe. Please rejoin in a minute.")
	return nil
end

local function copy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local new = {}
	for key, inner in value do
		new[key] = copy(inner)
	end
	return new
end

-- From here until `restore`, or until they leave, nothing they do is kept.
function Data.test(player: Player)
	local profile = profiles[player]
	if profile and not real[player] then
		real[player] = copy(profile)
	end
end

-- The one that gets saved, whatever they are trying out.
function Data.real(player: Player): Profile?
	return real[player] or profiles[player]
end

function Data.isTesting(player: Player): boolean
	return real[player] ~= nil
end

function Data.restore(player: Player)
	if real[player] and profiles[player] then
		profiles[player] = real[player]
	end
	real[player] = nil
end

-- A brand new profile, only ever while testing.
function Data.reset(player: Player)
	if real[player] and profiles[player] then
		profiles[player] = fresh()
	end
end

-- A disconnect with all cargo intact keeps the streak. Track the last
-- observed load separately so a momentary bounce never changes live pay.
function Data.setMissingCargo(player: Player, missing: boolean)
	local session = sessions[player]
	if session and not real[player] and not session.closing then
		session.missingCargo = missing
	end
end

local function save(player: Player, release: boolean): boolean
	local session, target = sessions[player], store
	if not session or not target then
		if release then
			profiles[player], real[player] = nil, nil
		end
		return false
	end
	-- PlayerRemoving and BindToClose may overlap. Wait for the first release.
	if session.closing then
		while release and sessions[player] == session do
			task.wait()
		end
		return false
	end
	session.closing = release
	while session.writing do
		task.wait()
	end
	local profile = Data.real(player)
	if not profile or sessions[player] ~= session or (session.closing and not release) then
		return false
	end
	session.writing = true
	Rules.settle(profile.showroom, os.time(), false)
	local snapshot = copy(profile)
	if release and session.missingCargo then
		snapshot.safeRuns = 0
	end
	local kept, lost = Data.write(target, keyOf(player), session.id, os.time(), snapshot, release)
	if release then
		-- Keep the final snapshot during short outages. Never retry a lost claim.
		for attempt = 1, 3 do
			if kept or lost then
				break
			end
			task.wait(attempt * 2)
			kept, lost = Data.write(target, keyOf(player), session.id, os.time(), snapshot, true)
		end
		if not kept then
			warn(`Final save unconfirmed for {keyOf(player)}`)
		end
	end
	session.writing = false
	if release or lost then
		sessions[player], profiles[player], real[player] = nil, nil, nil
		if lost and player.Parent and not release then
			player:Kick("Your save session ended. Please rejoin to protect your progress.")
		end
	end
	return kept
end

-- Without waiting for the next autosave. False if it couldn't be kept.
function Data.saveNow(player: Player): boolean
	return save(player, false)
end

function Data.start()
	if game.PlaceId == 0 then
		Data.saving = false -- never published, so Roblox has nowhere to save
	else
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore("PackTheVan_v1")
		end)
		if ok then
			store = result :: any
		end
		if RunService:IsStudio() then
			local allowed = ok and pcall(function()
				(result :: any):GetAsync("studio_check")
			end)
			if not allowed then
				store = nil
			end
		elseif not ok then
			error("Data stores are unavailable: " .. tostring(result))
		end
		Data.saving = store ~= nil
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player, true)
	end)
	game:BindToClose(function()
		local waiting = 0
		for player in table.clone(profiles) do
			waiting += 1
			task.spawn(function()
				save(player, true)
				waiting -= 1
			end)
		end
		local started = os.clock()
		while waiting > 0 and os.clock() - started < 25 do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in table.clone(profiles) do
				task.spawn(save, player, false)
				task.wait(0.5)
			end
		end
	end)
end

return Data
