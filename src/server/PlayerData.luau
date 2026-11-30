local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Board = require(ReplicatedStorage.Shared.Board)
local store = ProfileStore.New("PlayerData_v1", { board = Board.new() })

local PlayerData = {}

function PlayerData.load(player)
	local profile = store:StartSessionAsync("Player_" .. player.UserId, {
		Cancel = function() return player.Parent ~= Players end,
	})
	if not profile then
		if player.Parent == Players then player:Kick("Your data could not be loaded. Please rejoin.") end
		return nil
	end
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		if player.Parent == Players and not player:GetAttribute("EndingProfile") then
			player:Kick("Your data session ended. Please rejoin.")
		end
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end
	return profile
end

function PlayerData.release(player, profile)
	player:SetAttribute("EndingProfile", true)
	profile:EndSession()
end

return PlayerData
