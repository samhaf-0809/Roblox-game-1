--!strict
-- Starts a timed event every few minutes. Clients read it from workspace's attributes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Kinds = require(Shared:WaitForChild("EventKinds"))

local Events = {}
Events.began = nil :: ((Kinds.Kind) -> ())?

local current: Kinds.Kind? = nil

function Events.current(): Kinds.Kind?
	return current
end

local endsAt = 0

local function set(kind: Kinds.Kind?, seconds: number)
	current = kind
	endsAt = os.clock() + seconds
	workspace.Gravity = Config.GRAVITY * (if kind then kind.gravity else 1)
	-- When this one ends, or when the next one starts.
	workspace:SetAttribute("EventClock", workspace:GetServerTimeNow() + seconds)
	workspace:SetAttribute("Event", if kind then kind.id else nil)
	if kind and Events.began then
		Events.began(kind)
	end
end

-- Starts one now, or with nil stops the one going on.
function Events.force(kind: Kinds.Kind?)
	set(kind, if kind then Config.EVENT_SECONDS else Config.EVENT_GAP)
end

function Events.start()
	task.spawn(function()
		local random = Random.new()
		local last = 0
		set(nil, Config.EVENT_FIRST)
		while true do
			repeat
				task.wait(0.25)
			until os.clock() >= endsAt
			if current then
				set(nil, Config.EVENT_GAP)
				continue
			end
			-- Any of them but the one before.
			local pick = random:NextInteger(1, #Kinds.list - 1)
			if last > 0 and pick >= last then
				pick += 1
			end
			last = pick
			set(Kinds.list[pick], Config.EVENT_SECONDS)
		end
	end)
end

return Events
