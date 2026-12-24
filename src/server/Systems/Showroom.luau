--!strict
-- Rare finds a player kept. They stand beside the road in their lane and earn
-- cash, even while the player is away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("ShowroomRules"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Data = require(script.Parent:WaitForChild("Data"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local World = require(script.Parent:WaitForChild("World"))

export type Find = { piece: Rules.Piece, cost: number }

local Showroom = {}

local rooms: { [Player]: { folder: Folder, base: CFrame } } = {}
local offers: { [Player]: { [number]: Find } } = {} -- what they may keep from their last run
local waiting: { [Player]: number } = {} -- the one to put in as soon as there is a space

-- Banks what has been earned so far, before anything about it changes.
local function settle(show: Rules.Showroom)
	local now = os.time()
	show.held = Rules.waiting(show.held, Rules.rate(show.items), show.since, now)
	show.since = now
end

local function collect(player: Player)
	local profile = Data.get(player)
	if not profile then
		return
	end
	settle(profile.showroom)
	local cash = math.floor(profile.showroom.held)
	if cash > 0 then
		profile.showroom.held -= cash
		profile.cash += cash
		Progress.send(player)
	end
end

-- Puts everything on its stand again.
local function show(player: Player)
	local room, profile = rooms[player], Data.get(player)
	if not room or not profile then
		return
	end
	local items = profile.showroom.items
	local plaques = {}
	for index = 1, Config.SHOW_SLOTS do
		local piece = items[index]
		plaques[index] = if piece then `{string.upper(piece.rare)} {piece.name}` else "Empty"
	end
	local pad, stands = World.showroom(room.base, room.folder, player.DisplayName, plaques)
	for index, piece in items do
		local model = Cargo.exhibit(piece.name, piece.rare)
		if model and stands[index] then
			-- A giant one is meant to look it, but it still has to fit.
			local _, size = model:GetBoundingBox()
			local most = if string.find(piece.rare, "giant") then 8 else 5.5
			model:ScaleTo(math.min(1, most / math.max(size.X, size.Y, size.Z)))
			local middle, fitted = model:GetBoundingBox()
			local home = stands[index] * CFrame.new(0, fitted.Y / 2 + 0.5, 0) * middle:ToObjectSpace(model:GetPivot())
			model:PivotTo(home)
			model:SetAttribute("Home", home)
			model:AddTag("Exhibit") -- clients turn it slowly
			model.Parent = pad.Parent
		end
	end
	pad:SetAttribute("Held", profile.showroom.held)
	pad:SetAttribute("Rate", Rules.rate(items))
	pad:SetAttribute("Since", profile.showroom.since)
	pad:AddTag("ShowroomPad")
	local last = 0
	pad.Touched:Connect(function(hit)
		if os.clock() - last > 1 and hit.Parent and Players:GetPlayerFromCharacter(hit.Parent) == player then
			last = os.clock()
			collect(player)
			pad:SetAttribute("Held", profile.showroom.held)
			pad:SetAttribute("Since", profile.showroom.since)
		end
	end)
end

function Showroom.open(player: Player, folder: Folder, base: CFrame)
	rooms[player] = { folder = folder, base = base }
	local profile = Data.get(player)
	if profile then
		if profile.showroom.since == 0 then
			profile.showroom.since = os.time()
		end
		settle(profile.showroom)
		if profile.showroom.held >= 1 then
			Progress.notice(player, `Your showroom has ${math.floor(profile.showroom.held)} waiting for you!`)
		end
	end
	show(player)
end

-- Their profile was swapped for another one.
function Showroom.refresh(player: Player)
	offers[player], waiting[player] = nil, nil
	show(player)
end

function Showroom.close(player: Player)
	local room = rooms[player]
	local built = room and room.folder:FindFirstChild("Showroom")
	if built then
		built:Destroy()
	end
	rooms[player], offers[player], waiting[player] = nil, nil, nil
end

-- What a run brought in, by its place in the results.
function Showroom.offer(player: Player, finds: { [number]: Find })
	offers[player], waiting[player] = finds, nil
	player:SetAttribute("Kept", "") -- the results screen reads which ones went in
end

local function keep(player: Player, choice: unknown)
	local profile = Data.get(player)
	local find = if typeof(choice) == "number" and offers[player] then offers[player][choice] else nil
	if not profile or not find then
		return
	end
	if #profile.showroom.items >= Config.SHOW_SLOTS then
		waiting[player] = choice :: number
		local short = find.cost - profile.cash
		Progress.notice(player, if short > 0 then `Your showroom is full, and you need ${short} more to keep that` else `Full! Sell one and the {find.piece.rare} {find.piece.name} takes its place`)
	elseif profile.cash < find.cost then
		waiting[player] = nil
		Progress.notice(player, `You need ${find.cost - profile.cash} more to keep that`)
	else
		offers[player][choice :: number], waiting[player] = nil, nil
		player:SetAttribute("Kept", `{player:GetAttribute("Kept") or ""}[{choice}]`)
		settle(profile.showroom)
		profile.cash -= find.cost
		table.insert(profile.showroom.items, find.piece)
		Progress.notice(player, `The {find.piece.rare} {find.piece.name} is in your showroom!`)
		Progress.send(player)
		show(player)
	end
end

local function sell(player: Player, choice: unknown)
	local profile = Data.get(player)
	local piece = if profile and typeof(choice) == "number" then profile.showroom.items[choice] else nil
	if profile and piece then
		settle(profile.showroom)
		table.remove(profile.showroom.items, choice :: number)
		profile.cash += piece.value
		Progress.send(player)
		show(player)
		if waiting[player] then
			keep(player, waiting[player])
		end
	end
end

function Showroom.start()
	Progress.listen("KeepFind", 0.3, keep)
	Progress.listen("SellFind", 0.5, sell)
	Progress.listen("CollectShowroom", 1, function(player)
		collect(player)
		show(player)
	end)
end

return Showroom
