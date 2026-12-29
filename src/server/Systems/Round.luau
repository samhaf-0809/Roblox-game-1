--!strict
-- One lane's runs: Packing -> Driving -> Results -> Packing. The server decides the pay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local EventKinds = require(Shared:WaitForChild("EventKinds"))
local Levels = require(Shared:WaitForChild("Levels"))
local Pace = require(Shared:WaitForChild("Pace"))
local Vehicles = require(Shared:WaitForChild("Vehicles"))
local Cargo = require(script.Parent:WaitForChild("Cargo"))
local Data = require(script.Parent:WaitForChild("Data"))
local Events = require(script.Parent:WaitForChild("Events"))
local Pickup = require(script.Parent:WaitForChild("Pickup"))
local Powerups = require(Shared:WaitForChild("Powerups"))
local Orders = require(script.Parent:WaitForChild("Orders"))
local Progress = require(script.Parent:WaitForChild("Progress"))
local Showroom = require(script.Parent:WaitForChild("Showroom"))
local Steps = require(script.Parent:WaitForChild("Steps"))
local Travel = require(script.Parent:WaitForChild("Travel"))
local Van = require(script.Parent:WaitForChild("Van"))
local World = require(script.Parent:WaitForChild("World"))

export type Round = {
	restart: () -> (),
	pick: (level: number) -> (), -- ignored during a drive
	refit: () -> boolean, -- puts on new upgrades; false if they have to wait
	restock: (sure: Cargo.Find?) -> boolean, -- new things at the depot right away; false if it can't
	level: () -> number,
	power: (kind: Powerups.Kind) -> (), -- certain to be on the road next drive
	bigAlone: () -> boolean, -- a big delivery one person can lift, for testing; false if it can't
	grab: (player: Player, model: unknown) -> (),
	holding: (player: Player) -> boolean,
	aim: (player: Player, at: unknown) -> (),
	drop: (player: Player, at: unknown) -> (),
	forget: (player: Player) -> (),
	close: () -> (),
}

local FUMBLES = 5 -- times a stranger can let a big delivery drop before they have to wait for the next load

local Round = {}

local function worth(items: { Cargo.Item }): number
	local total = 0
	for _, item in items do
		total += item.value
	end
	return total
end

-- `lane` is the folder everything goes in, and `base` the middle of its road.
-- `may` says who can lend a hand.
function Round.new(lane: Folder, base: CFrame, owner: Player, remotes: Folder, may: (Player) -> boolean): Round
	local random = Random.new()
	local seed = random:NextInteger(1, 1e9) -- the luck at the depot; changes once a drive starts
	local level, builtLevel = Progress.level(owner), 0
	local phase = "Packing"
	local van: Van.Van? = nil
	local order: Orders.Order? = nil
	local crew: { Player } = {} -- friends who were aboard as it set off
	local packedCount = 0
	local event: EventKinds.Kind? = nil -- the timed event this run set off in
	local madeAt, startedAt = 0, 0
	local checkTravel: (Vector3, number, number) -> boolean
	local speedBoost, invalidSince = 1, 0
	local swapAt = 0 -- when the depot next gets new things
	local earned, speed, steppedAt = 0, 0, 0 -- the speed bonus so far, how fast they are going, and when that was
	local banked, furthest = 0, 0 -- cash earned on the way, and how far that was
	local pickup: Pickup.Pickup? = nil -- the power-up on this road
	local certain: Powerups.Kind? = nil -- which one the next drive gets, when testing
	local caught = 0 -- how long the vehicle has been hung up on something
	local powerPay = 1 -- what one they drove through does to the pay
	local bookPay = 1 -- and what their collection book does
	local alone = false -- testing big deliveries without a friend
	local calledAt, announcedAt = -math.huge, -math.huge -- when friends, and everybody, last heard that a hand is needed
	local mate: Player? = nil -- the stranger who helped with the big delivery
	local fumbles: { [Player]: number } = {}
	local run = 0 -- counts resets, so a late timer can tell its run is over
	local cargo = Cargo.new(base, lane, may, function(kind, position)
		(remotes:FindFirstChild("Effect") :: RemoteEvent):FireAllClients(kind, position)
	end)

	-- Everyone's HUD reads these attributes from the lane.
	local function show(name: string, value: any)
		if lane:GetAttribute(name) ~= value then
			lane:SetAttribute(name, value)
		end
	end

	local function setPhase(new: string)
		phase = new
		if new ~= "Driving" then
			Data.setMissingCargo(owner, false)
		end
		show("Phase", new)
	end

	-- Everyone still down the road, or in the vehicle, comes back with it.
	local function bringBack()
		for index, player in Players:GetPlayers() do
			local root = player.Character and player.Character.PrimaryPart
			local at = root and base:PointToObjectSpace(root.Position)
			if player.Character and at and at.Z < -24 and at.X > Config.LANE_LEFT and at.X < Config.LANE_LEFT + Config.LANE_SPACING then
				player.Character:PivotTo(base * CFrame.new(4 + index * 4, 4, Config.STREET_Z - 4))
			end
		end
	end

	local function bigAboard(): boolean
		local big = cargo.big()
		return big ~= nil and van ~= nil and van.contains(big.part.Position)
	end

	-- Whoever helped get the big delivery aboard can ride along and get paid, friend or not.
	local function mayRide(player: Player): boolean
		return player ~= owner and (may(player) or (player == mate and bigAboard()))
	end

	local function newVan(): (Vehicles.Vehicle, Vehicles.Stats)
		if van then
			van.destroy()
		end
		local vehicle, stats, gold = Progress.vehicle(owner, Levels.worldOf(level))
		local made = Van.create(vehicle, stats, gold, base, lane, owner, mayRide, function(driver)
			local current = van
			if current then
				cargo.handTo(driver, current.contains)
			end
		end)
		van = made
		madeAt = os.clock()
		checkTravel = Travel.new(stats.topSpeed, madeAt)
		speedBoost, invalidSince = 1, 0
		cargo.setBed(made.bed)
		show("TopSpeed", stats.topSpeed)
		show("Vehicle", vehicle.id)
		return vehicle, stats
	end

	local function announce(items: { Cargo.Item })
		local best: Cargo.Item? = nil
		for _, item in items do
			if item.rare and (not best or item.value > best.value) then
				best = item
			end
		end
		if best then
			Progress.notice(owner, `RARE FIND: {string.upper(best.rare :: string)} {best.name}, worth ${best.value}!`)
		end
	end

	-- Friends hear every time somebody needs a hand. Everybody else only now and then, and
	-- not while they are in a vehicle.
	local function call(player: Player, thing: string)
		if os.clock() - calledAt < 8 then
			return
		end
		calledAt = os.clock()
		local everybody = os.clock() - announcedAt > 60
		if everybody then
			announcedAt = os.clock()
		end
		Progress.notice(player, `It takes two to lift the {thing}! Keep holding it`)
		for _, other in Players:GetPlayers() do
			local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
			if other == player then
				continue
			elseif may(other) then
				Progress.notice(other, `{player.DisplayName} needs a hand with the {thing}!`)
			elseif everybody and humanoid and not humanoid.SeatPart then
				Progress.notice(other, `{player.DisplayName} needs a hand with the {thing}! Find {owner.DisplayName}'s lane to help`)
			end
		end
	end

	-- Strangers may only take the second end of a big delivery, so they can't carry anything off.
	local function mayAssist(player: Player, model: unknown): boolean
		local big = cargo.big()
		if not big or big.model ~= model then
			return false
		elseif (fumbles[player] or 0) >= FUMBLES then
			Progress.notice(player, "You dropped it too often. You can help with the next load")
			return false
		elseif not big.part:GetAttribute("Holder") then
			Progress.notice(player, `{owner.DisplayName} has to take hold of it first, then you can help`)
			return false
		end
		return true
	end

	-- A big delivery is only there while there is somebody else to help with it.
	local function offerBig()
		local there = cargo.big()
		local possible = alone or #Players:GetPlayers() > 1
		if possible and not there then
			local item = cargo.addBig(Levels.list[level].big, alone)
			Progress.notice(owner, `BIG DELIVERY: {item.name}, worth ${item.value}! {if alone then "Test mode: lift it alone" else "It takes two to lift it"}`)
		elseif there and not possible then
			cargo.removeBig()
		end
	end

	local function luck(): number
		local now = Events.current()
		return Progress.luck(owner, if now then now.id else nil)
	end

	local function countdown()
		local seconds = Progress.swapSeconds(owner)
		swapAt = os.clock() + seconds
		show("SwapAt", workspace:GetServerTimeNow() + seconds)
	end

	local function swap(current: Van.Van, sure: Cargo.Find?)
		seed = random:NextInteger(1, 1e9)
		announce(cargo.swap(Levels.list[level], seed, luck(), current.contains, if order then order.item else nil, sure))
		countdown()
	end

	local function reset()
		run += 1
		mate = nil
		table.clear(fumbles)
		show("Mate", nil)
		if phase == "Driving" then
			Progress.breakStreak(owner)
		end
		cargo.clear()
		local vehicle, stats = newVan()
		local here = Levels.list[level]
		if builtLevel ~= level then
			World.build(level, base, lane, owner.DisplayName)
			builtLevel = level
		end
		event = nil
		caught = 0
		powerPay = 1
		show("Power", nil)
		if pickup then
			pickup.model:Destroy()
			pickup = nil
		end
		local items = cargo.spawn(here, seed, luck())
		local wanted = Orders.pick(random, if order then order.kind else "", here, vehicle, stats.topSpeed, items)
		order = wanted
		banked, furthest = 0, 0
		show("Order", wanted.text)
		show("OrderReward", wanted.reward)
		show("Banked", 0)
		show("Multiplier", 1)
		show("Progress", 0)
		show("Level", level)
		setPhase("Packing")
		announce(items)
		-- Starting over mid-pack keeps the clock running, so it is no quicker than waiting.
		if os.clock() >= swapAt then
			countdown()
		end
		-- Whoever was aboard needs a moment to leave the old seat, or they get
		-- left behind at the finish line.
		task.delay(0.3, bringBack)
	end

	-- Over the side of a bridge the wheels can hook on to the planks and leave it
	-- hanging there, so help it fall. Lying on its side for good is just as stuck.
	local function unhook(current: Van.Van, position: Vector3)
		local overPit = false
		for _, o in Levels.list[level].obstacles do
			if o.kind == "bridge" and position.Z < o.z and position.Z > o.z - (o.length or 60) then
				overPit = true
			end
		end
		local upright = current.chassis.CFrame.UpVector.Y
		local slow = current.chassis.AssemblyLinearVelocity.Magnitude < 3
		local pushing = overPit and current.seat.ThrottleFloat ~= 0
		if slow and (pushing or upright < (if overPit then 0.97 else 0.5)) then
			caught += 0.1
		else
			caught = 0
		end
		if (overPit and position.Y < -1) or caught > 2 then
			current.drop()
		end
	end

	-- What the speed so far multiplies the cargo by.
	local function speedBonus(current: Van.Van): number
		return math.floor(Pace.times(earned, Levels.list[level].length, current.vehicle.bonus) * 100 + 0.5) / 100
	end

	local function finish(current: Van.Van, crashed: boolean)
		setPhase("Results")
		current.stop()
		local seconds = os.clock() - startedAt
		local survivors = if crashed then {} else cargo.inside(current.contains)
		local survived: { [Cargo.Item]: boolean } = {}
		local arrived: { [string]: number } = {}
		local rare = false
		for _, item in survivors do
			survived[item] = true
			arrived[item.name] = (arrived[item.name] or 0) + 1
			rare = rare or item.rare ~= nil
		end
		local value = worth(survivors)
		local times = if crashed then 1 else speedBonus(current)
		local trip = math.floor(banked + 0.5)
		-- Setting off before an event ends is enough to get its bonus.
		local lucky = event or Events.current()
		local boost = if lucky then lucky.pay else 1
		local pay = math.floor((math.floor(value * times + 0.5) + trip) * boost * powerPay * bookPay + 0.5)
		local stars = 0
		for index, target in Levels.list[level].stars do
			if pay >= target then
				stars = index
			end
		end
		local bookCount, bookCash, fresh = Progress.fillBook(owner, survivors)
		local list = {}
		local finds: { [number]: Showroom.Find } = {}
		for index, item in cargo.loadedItems() do
			-- Keeping a rare find costs what it was just sold for, before any event bonus.
			local cost = if item.rare and survived[item] then math.floor(item.value * times + 0.5) else nil
			if cost then
				finds[index] = { piece = { name = item.name, rare = item.rare :: string, value = item.value }, cost = cost }
			end
			table.insert(list, {
				name = item.name,
				value = item.value,
				rare = item.rare,
				big = item.def.big,
				new = fresh[item], -- first of its kind in the collection book
				fate = if survived[item] then "safe" elseif item.broken then "broken" else "lost",
				cost = cost,
			})
		end
		Showroom.offer(owner, finds)
		local wanted = order :: Orders.Order
		local done = not crashed and wanted.done({ loaded = #list, safe = arrived, safeCount = #survivors, rare = rare, value = value, seconds = seconds })
		local reward = if done then wanted.reward else 0
		local rares = 0
		for _, item in survivors do
			rares += if item.rare then 1 else 0
		end
		local safe = not crashed and #survivors >= #list
		local delivered = { runs = if not crashed and #survivors > 0 then 1 else 0, things = #survivors }
		Progress.job(owner, {
			runs = delivered.runs, things = delivered.things, rare = rares,
			far = math.floor(furthest * Levels.list[level].length + 0.5),
			orders = if done then 1 else 0,
			stars = if stars >= 2 then 1 else 0,
			safe = if safe and #list >= Config.STREAK_ITEMS then 1 else 0,
		})
		local extra, streak, best, passes = Progress.recordRun(owner, {
			level = level, pay = pay, reward = reward, stars = stars,
			safe = safe, counts = #list >= Config.STREAK_ITEMS,
		})
		local result = {
			level = level, crashed = crashed, items = list, value = value, times = times, seconds = seconds, trip = trip,
			best = best, pay = pay, stars = stars, order = wanted.text, reward = reward, extra = extra, streak = streak, passes = passes,
			event = if lucky and boost > 1 then lucky.id else nil,
			power = if powerPay > 1 then powerPay else nil,
			bookPay = if bookPay > 1 then bookPay else nil, -- what finished pages add
			bookCount = bookCount, bookCash = bookCash, -- new entries, and what they paid
			helped = nil :: string?,
			most = nil :: number?,
		}
		local results = remotes:FindFirstChild("Result") :: RemoteEvent
		results:FireClient(owner, result)
		local arrivedCrew = current.riders()
		for _, friend in crew do
			if not table.find(arrivedCrew, friend) then
				continue
			end
			if friend.Parent and Data.isTesting(owner) then
				Progress.notice(friend, `{owner.DisplayName} is testing, so that run doesn't pay`)
			elseif friend.Parent then
				local share = table.clone(result)
				share.helped, share.extra, share.streak, share.best = owner.DisplayName, 0, 0, 0
				share.bookCount, share.bookCash = 0, 0
				Progress.job(friend, delivered)
				local paid, most, more = Progress.payHelper(friend, pay + reward)
				share.reward = math.min(reward, paid)
				share.pay, share.most, share.passes = paid - share.reward, most, more
				results:FireClient(friend, share)
			end
		end
		local thisRun = run
		task.delay(Config.RESULT_SECONDS, function()
			if run == thisRun then
				reset()
			end
		end)
	end

	local function step()
		local current = van
		if not current or phase == "Results" then
			return
		end
		local position = base:PointToObjectSpace(current.chassis.Position)
		local sampled = os.clock()
		if not checkTravel(position, sampled, speedBoost) then
			-- Allow a replication correction before cancelling the run. An invalid
			-- sample must never reach finish(), even as a crash with trip pay.
			if invalidSince == 0 then
				invalidSince = sampled
			elseif sampled - invalidSince >= 2 then
				Progress.notice(owner, "Lost track of the vehicle. Returning to the depot.")
				reset()
			end
			return
		end
		invalidSince = 0
		-- Cargo being dragged could shove the van about, so it is fixed in place
		-- while packing. It gets a second to settle on its springs first.
		if phase == "Packing" and os.clock() - madeAt > 1 then
			current.park()
		end
		local loaded = cargo.inside(current.contains)
		show("LoadCount", #loaded)
		show("LoadValue", worth(loaded))
		if phase == "Packing" then
			cargo.showLabels(loaded)
			if #loaded >= 1 then
				Steps.mark(owner, "First item aboard")
			end
			if #loaded >= 3 then
				Steps.mark(owner, "Three items aboard")
			end
			if current.seat.Occupant then
				Steps.mark(owner, "Got in")
			end
			offerBig()
			local best = cargo.bestWaiting()
			show("Rare", if best then `{string.upper(best.rare :: string)} {best.name}: ${best.value}` else nil)
			if os.clock() >= swapAt then
				swap(current)
			end
			-- Along the ground only, as a tall one starts high up.
			if Vector3.new(position.X, 0, position.Z).Magnitude > Config.DRIVE_AFTER + 3 then
				startedAt = os.clock()
				earned, speed, steppedAt = 0, 0, startedAt
				furthest = math.clamp(-position.Z / Levels.list[level].length, 0, 1)
				event = Events.current()
				bookPay = Progress.bookPay(owner)
				current.setOff()
				packedCount = #loaded
				table.clear(crew)
				for _, rider in current.riders() do
					if mayRide(rider) and not table.find(crew, rider) then
						table.insert(crew, rider)
					end
				end
				cargo.depart(if current.seat.Occupant then owner else nil, loaded)
				setPhase("Driving")
				Steps.mark(owner, "Set off")
				Steps.mark(owner, "Set off again")
				seed = random:NextInteger(1, 1e9)
				-- Only once they are off, so starting over can't be used to look for one.
				local kind = certain or (if random:NextNumber() < Config.POWER_CHANCE then Powerups.list[random:NextInteger(1, #Powerups.list)] else nil)
				certain = nil
				if kind then
					pickup = Pickup.place(kind, Levels.list[level], base, lane, random)
					Progress.notice(owner, "POWER-UP ahead! Drive through the beam")
				end
			end
			return
		end
		Data.setMissingCargo(owner, #loaded < packedCount)
		local ahead = pickup
		if ahead and position.Z - current.chassis.Size.Z / 2 <= ahead.z then
			pickup = nil
			ahead.model:Destroy()
			if math.abs(position.X - ahead.x) <= current.chassis.Size.X / 2 + 4 then
				powerPay = ahead.kind.pay
				Progress.job(owner, { power = 1 })
				Progress.send(owner)
				current.boost(ahead.kind.speed)
				speedBoost = ahead.kind.speed
				show("Power", ahead.kind.name)
				Progress.notice(owner, `{ahead.kind.name} for the rest of this run!`);
				(remotes:FindFirstChild("Effect") :: RemoteEvent):FireAllClients("power", base:PointToWorldSpace(Vector3.new(ahead.x, 5, ahead.z)))
			end
		end
		local progress = math.clamp(-position.Z / Levels.list[level].length, 0, 1)
		show("Progress", math.floor(progress * 100) / 100)
		-- Only new road counts, so going back and forth gains nothing.
		local length, now = Levels.list[level].length, os.clock()
		local stretch, seconds = math.max(0, progress - furthest), math.max(now - steppedAt, 0.01)
		steppedAt = now
		speed += (stretch * length / seconds - speed) * math.min(1, seconds * 3) -- evened out over a third of a second
		local effort = Pace.effort(Levels.list[level].pace or level, speed, current.vehicle.topSpeed)
		earned = Pace.add(earned, effort, stretch, seconds)
		show("Multiplier", speedBonus(current))
		show("Pace", if effort >= Pace.GREAT then "great" elseif effort >= Pace.GOOD then "good" else "slow")
		-- Every stretch pays for whatever is still aboard.
		if progress > furthest then
			banked += (progress - furthest) * worth(loaded) * Config.TRIP_PAY
			furthest = progress
			show("Banked", math.floor(banked))
		end
		unhook(current, position)
		if position.Y < Config.FALLEN_Y then
			finish(current, true)
		elseif position.Z < -Levels.list[level].length then
			finish(current, false)
		end
	end

	reset()

	-- Each lane has its own loop, so trouble in one can't stop the others.
	local since = 0
	local connection = RunService.Heartbeat:Connect(function(dt)
		local current = van
		if phase == "Driving" and current then
			cargo.risks(dt, current.contains)
		end
		since += dt
		if since >= 0.1 then
			since = 0
			step()
		end
	end)

	return {
		restart = reset,
		pick = function(choice: number)
			if phase ~= "Driving" then
				level = choice
				reset()
			end
		end,
		refit = function(): boolean
			local current = van
			if not current then
				return true
			end
			local vehicle = Progress.vehicle(owner, Levels.worldOf(level))
			if vehicle.id ~= current.vehicle.id then
				-- A different vehicle needs a different load, so start again.
				if phase == "Driving" then
					return false
				end
				reset()
				return true
			end
			-- Swapping it would drop whatever is already packed.
			if phase == "Packing" and not current.seat.Occupant and #current.riders() == 0 and #cargo.inside(current.contains) == 0 then
				newVan()
				return true
			end
			return false
		end,
		restock = function(sure: Cargo.Find?): boolean
			local current = van
			if phase == "Packing" and current then
				swap(current, sure)
				return true
			end
			return false
		end,
		level = function(): number
			return level
		end,
		power = function(kind: Powerups.Kind)
			certain = kind
		end,
		bigAlone = function(): boolean
			if phase ~= "Packing" then
				return false
			end
			alone = true
			cargo.removeBig()
			return true
		end,
		grab = function(player: Player, model: unknown)
			local friend = may(player)
			if not friend and not mayAssist(player, model) then
				return
			end
			local waiting = cargo.grab(player, model, not friend)
			if waiting then
				call(player, string.lower(waiting.name))
			end
			local big = cargo.big()
			if big and big.model == model and big.part:GetAttribute("Helper") == player.UserId then
				mate = if friend then nil else player
				show("Mate", if friend then nil else player.UserId)
			end
		end,
		holding = cargo.holding,
		aim = cargo.aim,
		drop = function(player: Player, at: unknown)
			local big = cargo.big()
			if big and big.part:GetAttribute("Helper") == player.UserId and not may(player) and not bigAboard() then
				fumbles[player] = (fumbles[player] or 0) + 1
			end
			cargo.drop(player, at)
		end,
		forget = cargo.forget,
		close = function()
			run += 1
			connection:Disconnect()
			cargo.destroy()
			if van then
				van.destroy()
				van = nil
			end
		end,
	}
end

return Round
