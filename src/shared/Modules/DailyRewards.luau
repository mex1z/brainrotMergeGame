-- // VARIABLES // --
local DailyRewards = {}

DailyRewards.claimInterval = 24 * 60 * 60
DailyRewards.streakGrace = 48 * 60 * 60
DailyRewards.rewards = {
	normal = { kind = "Cash", amount = 100 },
	milestones = {
		[3] = { kind = "ReleasePack", amount = 1 },
		[7] = { kind = "Rebirth", amount = 1 },
		[30] = { kind = "ReleasePack", amount = 10 },
	},
}

-- // FUNCTIONS // --
--[[ Returns the next reward and when it becomes available. ]]
function DailyRewards.status(saved, now)
	local lastClaimAt = if type(saved) == "table" and type(saved.lastClaimAt) == "number" then saved.lastClaimAt else 0
	local streak = if type(saved) == "table" and type(saved.streak) == "number" then saved.streak else 0
	if lastClaimAt > 0 and now - lastClaimAt >= DailyRewards.streakGrace then streak = 0 end
	local nextStreak = streak + 1
	local nextClaimAt = if lastClaimAt > 0 then lastClaimAt + DailyRewards.claimInterval else 0
	local normal = DailyRewards.rewards.normal
	local milestone = DailyRewards.rewards.milestones[nextStreak]
	local configured = type(normal) == "table" and type(normal.kind) == "string" and type(normal.amount) == "number"
	if milestone then configured = configured and type(milestone.kind) == "string" and type(milestone.amount) == "number" end
	return {streak = streak, nextStreak = nextStreak, nextClaimAt = nextClaimAt, milestone = milestone ~= nil,
		configured = configured, available = configured and now >= nextClaimAt}
end

-- // INITIALIZATION // --
return DailyRewards
