-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Board = require(ReplicatedStorage.Shared.Modules.Board)

local AfkRewardService = { idleDelay = 120 }
local maximumElapsed = 5 * 60 * 60
local productionFraction = 0.10
local maximumBalance = 1e100

-- // FUNCTIONS // --
--[[ Prepares reward tracking for profiles that have no prior checkpoint. ]]
local function stateFor(data, now, production)
	if not data.afkRewards then
		data.afkRewards = {
			updatedAt = now,
			production = production,
			elapsed = 0,
			accrued = 0,
			idle = false,
		}
	end
	return data.afkRewards
end

--[[ Accumulates the eligible portion of a continuous absence. ]]
local function accrue(state, now)
	local seconds = math.clamp(now - state.updatedAt, 0, maximumElapsed - state.elapsed)
	state.elapsed += seconds
	state.accrued += state.production * productionFraction * seconds
end

--[[ Records production and eligibility for the next accounting interval. ]]
function AfkRewardService.checkpoint(data, now, production, idle)
	local state = stateFor(data, now, production)
	now = math.max(now, state.updatedAt)
	if state.idle then
		accrue(state, now)
	end
	state.updatedAt = now
	state.production = production
	state.idle = idle
end

--[[ Completes an absence and credits its payable balance. ]]
function AfkRewardService.resume(data, now, production, noticeId, rejoining)
	local state = stateFor(data, now, production)
	now = math.max(now, state.updatedAt)
	if state.idle or rejoining then
		accrue(state, now)
	end
	state.updatedAt = now
	state.production = production
	state.idle = false
	state.elapsed = 0

	local amount = math.min(math.floor(state.accrued + 1e-8), math.floor(maximumBalance - data.board.shards))
	if amount > 0 then
		state.accrued = math.max(0, state.accrued - amount)
		Board.creditShards(data.board, amount)
		state.notice = { id = noticeId, amount = amount + (state.notice and state.notice.amount or 0) }
	end
	return amount
end

-- // INITIALIZATION // --
return AfkRewardService
