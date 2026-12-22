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
	if board.reborn ~= nil and type(board.reborn) ~= "boolean" then return false end
	if board.earnedTier5 ~= nil and type(board.earnedTier5) ~= "boolean" then return false end
	if board.rebirthCount ~= nil and not validInteger(board.rebirthCount, 0, 9_007_199_254_740_991) then return false end
	if board.bestRebirthCount ~= nil and not validInteger(board.bestRebirthCount, 0, 9_007_199_254_740_991) then return false end
	if board.lifetimeShards ~= nil and not validInteger(board.lifetimeShards, 0, 1e100) then return false end
	local bestProduction = board.bestShardProduction
	if bestProduction ~= nil and (type(bestProduction) ~= "number" or bestProduction ~= bestProduction or bestProduction < 0 or bestProduction > 1e100) then return false end
	for _, key in {"cash", "shards", "queued", "ready"} do
		if not validInteger(board[key], 0, 1e100) then return false end
	end
	if board.premiumRemainder ~= nil and not validInteger(board.premiumRemainder, 0, 4) then return false end
	if not validInteger(board.sellRate, 1, 1e100) or not validInteger(board.buyTier, 1, #Board.tiers) then return false end
	if type(board.slots) ~= "table" or type(board.chests) ~= "table" then return false end
	for _, field in {"discovered", "indexClaimed"} do
		if board[field] ~= nil then
			if type(board[field]) ~= "table" then return false end
			for key, value in board[field] do
				local tier = type(key) == "string" and tonumber(key)
				if not tier or tostring(tier) ~= key or not validInteger(tier, 1, #Board.tiers) or value ~= true then return false end
			end
		end
	end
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
	local board = profile.Data.board
	if board.earnedTier5 == nil then
		board.earnedTier5 = false
		for _, tier in board.slots do
			if Board.tiers[tier].tier == 5 then board.earnedTier5 = true end
		end
		if not board.earnedTier5 and Board.rebirthMultiplier(board) == 1 then
			for tier = 13, #Board.tiers do
				if board.discovered and board.discovered[tostring(tier)] then board.earnedTier5 = true end
			end
		end
	end
	board.discovered = board.discovered or {}
	board.indexClaimed = board.indexClaimed or {}
	board.discovered["1"] = true
	for _, tier in board.slots do board.discovered[tostring(tier)] = true end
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
