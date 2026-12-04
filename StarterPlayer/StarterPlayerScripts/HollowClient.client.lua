--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Hud = PlayerGui:WaitForChild("HollowHud")
local Stats = Hud:WaitForChild("Stats") :: TextLabel
local Notice = Hud:WaitForChild("Notice") :: TextLabel
local Remote = ReplicatedStorage.Hollow.Remotes.HollowUpdate

local NoticeVersion = 0

Remote.OnClientEvent:Connect(function(Kind, Payload)
	if Kind == "Stats" then
		Stats.Text = string.format("THE HOLLOW\nCoins: %d\nInsight: %d\nRooms: %d", Payload.Coins, Payload.Insight, Payload.Rooms)
	elseif Kind == "Message" then
		NoticeVersion += 1
		local CurrentVersion = NoticeVersion
		Notice.Text = tostring(Payload)
		Notice.Visible = true
		task.delay(3, function()
			if NoticeVersion == CurrentVersion then
				Notice.Visible = false
			end
		end)
	end
end)
