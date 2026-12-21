-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReleaseBox = require(ReplicatedStorage.Shared.Modules.ReleaseBox)
local ReleaseRewardService = require(script.Parent.ReleaseRewardService)

local AdminRewardService = {}

-- // FUNCTIONS // --
--[[ Applies an authorized administrative reward to a player profile. ]]
function AdminRewardService.apply(data, payload, releaseAllowed)
	if type(payload) ~= "table" then return nil, "Invalid grant." end
	local kind, amount = payload.kind, payload.amount
	if kind == "SetCash" or kind == "AddCash" or kind == "SetShards" or kind == "AddShards" then
		if type(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount < 0 or amount > 1e100 then
			return nil, "Enter a valid nonnegative whole amount."
		end
		local field = if kind == "SetCash" or kind == "AddCash" then "cash" else "shards"
		local updated = if kind == "AddCash" or kind == "AddShards" then data.board[field] + amount else amount
		if updated > 1e100 then return nil, "The resulting balance is too large." end
		data.board[field] = updated
		return {kind = kind, field = field, balance = updated}
	elseif kind == "Exclusive" then
		local rarity = payload.rarity
		if type(rarity) ~= "number" or rarity % 1 ~= 0 or not ReleaseBox.rewards[rarity]
			or type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > 1000 then
			return nil, "Choose an exclusive and a quantity from 1 to 1,000."
		end
		local inventory = data.releaseOwned or {}
		data.releaseOwned = inventory
		local key = tostring(rarity)
		inventory[key] = (inventory[key] or 0) + amount
		return {kind = kind, rarity = rarity, amount = amount}
	elseif kind == "Pack" then
		if amount ~= 1 and amount ~= 10 then return nil, "Choose a 1x or 10x pack." end
		if not releaseAllowed then return nil, "Release packs are unavailable for this player." end
		return {kind = kind, amount = amount, rewards = ReleaseRewardService.grant(data, amount)}
	end
	return nil, "Invalid grant."
end

-- // INITIALIZATION // --
return AdminRewardService
