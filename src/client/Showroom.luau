--!strict
-- Turns the showroom pieces and counts up the cash on each collecting pad.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShowroomRules"))
local Kit = require(script.Parent:WaitForChild("Kit"))

local Showroom = {}

local NEAR = 160

function Showroom.start()
	RunService.RenderStepped:Connect(function()
		local eye = workspace.CurrentCamera.CFrame.Position
		local turn = CFrame.Angles(0, os.clock() * 0.8, 0)
		for _, model in CollectionService:GetTagged("Exhibit") do
			local home = model:GetAttribute("Home") :: CFrame?
			if home and (home.Position - eye).Magnitude < NEAR then
				-- Around its own middle, whatever its pivot.
				(model :: Model):PivotTo(CFrame.new(home.Position) * turn * home.Rotation)
			end
		end
	end)
	task.spawn(function()
		while true do
			for _, pad in CollectionService:GetTagged("ShowroomPad") do
				local label = pad:FindFirstChild("Amount", true) :: TextLabel?
				local rate = pad:GetAttribute("Rate") or 0
				if label then
					local waiting = Rules.waiting(pad:GetAttribute("Held") or 0, rate, pad:GetAttribute("Since") or 0, workspace:GetServerTimeNow())
					label.Text = if rate == 0 and waiting < 1 then "Keep a rare find\nto earn cash here" else `COLLECT\n${Kit.number(waiting)}`
				end
			end
			task.wait(0.5)
		end
	end)
end

return Showroom
