-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DailyRewards = require(ReplicatedStorage.Shared.Modules.DailyRewards)
local Board = require(ReplicatedStorage.Shared.Modules.Board)
local ReleaseBox = require(ReplicatedStorage.Shared.Modules.ReleaseBox)
local ReleaseRewardService = require(script.Parent.ReleaseRewardService)

local DailyRewardService = {}

-- // FUNCTIONS // --
--[[ Applies a valid daily reward and records its claim together. ]]
function DailyRewardService.claim(data, now, claimId)
	local status = DailyRewards.status(data.dailyRewards, now)
	if not status.configured then return nil, "Daily rewards are not configured yet" end
	if not status.available then return nil, "Daily reward is not ready yet" end
	local rewards = {DailyRewards.rewards.normal}
	local milestone = DailyRewards.rewards.milestones[status.nextStreak]
	if milestone then table.insert(rewards, milestone) end
	local cash, shards = 0, 0
	for _, reward in rewards do
		local amount = reward.amount
		if type(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount < 1 or amount > 1e100 then return nil, "Invalid daily reward" end
		if reward.kind == "Cash" then
			cash += amount
		elseif reward.kind == "Shards" then
			shards += amount
		elseif reward.kind == "Exclusive" then
			if type(reward.index) ~= "number" or not ReleaseBox.rewards[reward.index] or amount > 1000 then return nil, "Invalid daily reward" end
		elseif reward.kind == "ReleasePack" then
			if amount ~= 1 and amount ~= 10 then return nil, "Invalid daily reward" end
		elseif reward.kind == "Rebirth" then
			if amount ~= 1 then return nil, "Invalid daily reward" end
		else
			return nil, "Invalid daily reward"
		end
	end
	if data.board.cash + cash > 1e100 or data.board.shards + shards > 1e100 then return nil, "Balance is full" end
	data.board.cash += cash
	Board.creditShards(data.board, shards)
	local result = { streak = status.nextStreak, rewards = {}, packs = {} }
	for _, reward in rewards do
		local granted = reward
		if reward.kind == "Exclusive" then
			if type(data.releaseOwned) ~= "table" then data.releaseOwned = {} end
			local key = tostring(reward.index)
			data.releaseOwned[key] = (data.releaseOwned[key] or 0) + reward.amount
		elseif reward.kind == "ReleasePack" then
			table.insert(result.packs, ReleaseRewardService.grant(data, reward.amount))
		elseif reward.kind == "Rebirth" then
			local multiplier = Board.rebirthMultiplier(data.board)
			if Board.rebirthCost(multiplier) then
				data.board.rebirthCount = multiplier
			else
				granted = { kind = "Rebirth", amount = 0 }
			end
		end
		table.insert(result.rewards, granted)
	end
	data.dailyRewards = {streak = status.nextStreak, lastClaimAt = now, claimId = claimId}
	return result
end

-- // INITIALIZATION // --
return DailyRewardService
