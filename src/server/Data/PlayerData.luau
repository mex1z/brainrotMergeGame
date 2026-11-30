local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Board = require(ReplicatedStorage.Shared.Modules.Board)
local store = ProfileStore.New(if RunService:IsStudio() then "PlayerData_Studio_v1" else "PlayerData_v1", { board = Board.new() })

ProfileStore.OnError:Connect(function(message, storeName, key)
	warn("[PlayerData] DataStore error:", storeName, key, message)
end)
ProfileStore.OnCriticalToggle:Connect(function(critical)
	warn("[PlayerData] DataStore critical state:", critical)
end)

local function validInteger(value, minimum, maximum)
	return type(value) == "number" and value == value and value >= minimum and value <= maximum and value % 1 == 0
end

local function validBoard(board)
	if type(board) ~= "table" then return false end
	for _, key in {"cash", "shards", "queued", "ready"} do
		if not validInteger(board[key], 0, 1e100) then return false end
	end
	if board.premiumRemainder ~= nil and not validInteger(board.premiumRemainder, 0, 4) then return false end
	if not validInteger(board.sellRate, 1, 1e100) or not validInteger(board.buyTier, 1, #Board.tiers) then return false end
	if type(board.slots) ~= "table" or type(board.chests) ~= "table" then return false end
	for key, tier in board.slots do
		if not validInteger(key, 1, Board.capacity) or not validInteger(tier, 1, #Board.tiers) then return false end
	end
	local chestCount = 0
	for key, tier in board.chests do
		if not validInteger(key, 1, Board.chest.pendingLimit) or not validInteger(tier, 1, #Board.chest.boxes) then return false end
		chestCount += 1
	end
	for index = 1, chestCount do if not board.chests[index] then return false end end
	return true
end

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
	if not validBoard(profile.Data.board) then
		warn("[PlayerData] Invalid profile; preserving data for user", player.UserId)
		player:SetAttribute("EndingProfile", true)
		profile:EndSession()
		if player.Parent == Players then player:Kick("Your saved data needs attention. Please try again later.") end
		return nil
	end
	profile.OnSessionEnd:Connect(function()
		if player.Parent == Players and not player:GetAttribute("EndingProfile") then
			player:Kick("Your data session ended. Please rejoin.")
		end
	end)
	if player.Parent ~= Players or not profile:IsActive() then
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
