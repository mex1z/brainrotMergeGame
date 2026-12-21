-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Board = require(ReplicatedStorage.Shared.Modules.Board)

local Onboarding = {}
local starterTier = 1
local starterPrice = Board.tiers[starterTier].buyPrice
local firstDropDelay = 0.12
local active = { Collect = true, Sell = true, Claim = true, Buy = true, Merge = true }

-- // FUNCTIONS // --
--[[ Counts the starter units currently available to merge. ]]
local function countStarters(board)
	local count = 0
	for _, tier in board.slots do
		if tier == starterTier then count += 1 end
	end
	return count
end

--[[ Advances progress and publishes the next instruction. ]]
local function setStep(player, session, step)
	session.profile.Data.onboarding.step = step
	player:SetAttribute("OnboardingStep", step)
end

--[[ Finds the appropriate step from the player's current starter resources. ]]
local function resourceStep(board, collected)
	if board.queued > 0 or board.ready > 0 then return "Claim" end
	if collected and board.shards > 0 then return "Sell" end
	return "Collect"
end

--[[ Starts the next regular shard promptly while a player learns to collect. ]]
local function advanceDrop(session)
	local dueAt = os.clock() + firstDropDelay
	for index, tier in session.board.slots do
		if tier == starterTier then
			session.nextDrop[index] = math.min(session.nextDrop[index] or dueAt, dueAt)
			return
		end
	end
end

--[[ Rechecks whether the current board can perform its first merge. ]]
local function updateBuying(player, session)
	local count = countStarters(session.board)
	player:SetAttribute("OnboardingBuys", math.clamp(count - 1, 0, Board.mergeSize - 1))
	setStep(player, session, if Board.hasMerge(session.board) then "Merge" else "Buy")
end

--[[ Restores the tutorial checkpoint for the active profile. ]]
function Onboarding.join(player, session)
	local profile = session.profile
	local board = session.board
	local progress = profile.Data.onboarding
	if type(progress) ~= "table" then
		local firstSession = profile.SessionLoadCount == 1 and board.buyTier == starterTier and not board.discovered["2"]
		progress = { step = if firstSession then "Offer" else "Skipped", boosted = false }
		profile.Data.onboarding = progress
	end
	local step = progress.step
	player:SetAttribute("OnboardingBuys", 0)
	if active[step] and board.buyTier ~= starterTier then
		setStep(player, session, "Skipped")
	elseif step == "Buy" or step == "Merge" then
		updateBuying(player, session)
	elseif active[step] then
		local current = resourceStep(board, progress.collected or step == "Sell")
		setStep(player, session, current)
		if current == "Collect" then advanceDrop(session) end
	else
		setStep(player, session, if step == "Offer" or step == "Complete" then step else "Skipped")
	end
end

--[[ Applies the player's choice about the guide. ]]
function Onboarding.choose(player, session, command)
	local progress = session.profile.Data.onboarding
	local step = progress.step
	if command == "Start" and step == "Offer" then
		local current = resourceStep(session.board, progress.collected)
		if session.board.buyTier ~= starterTier then
			setStep(player, session, "Skipped")
		elseif Board.hasMerge(session.board) then
			updateBuying(player, session)
		else
			setStep(player, session, current)
			if current == "Collect" then advanceDrop(session) end
		end
	elseif command == "Skip" and (step == "Offer" or active[step]) then
		setStep(player, session, "Skipped")
	else
		return
	end
	session.profile:Save()
end

--[[ Advances after a shard has been collected by the server. ]]
function Onboarding.collected(player, session)
	local progress = session.profile.Data.onboarding
	if progress.step == "Offer" then
		progress.collected = true
		return false
	end
	if progress.step ~= "Collect" then return false end
	progress.collected = true
	setStep(player, session, "Sell")
	return true
end

--[[ Advances when the player deposits shards. ]]
function Onboarding.deposited(player, session)
	local step = session.profile.Data.onboarding.step
	if step == "Collect" or step == "Sell" then setStep(player, session, "Claim") end
end

--[[ Awards any missing starter cash as part of the first confirmed claim. ]]
function Onboarding.claimed(player, session)
	local progress = session.profile.Data.onboarding
	if progress.step ~= "Claim" then return end
	local board = session.board
	if not progress.boosted and board.buyTier == starterTier then
		local missingStarters = math.max(0, Board.mergeSize - countStarters(board))
		board.cash = math.max(board.cash, missingStarters * starterPrice)
		progress.boosted = true
	end
	updateBuying(player, session)
	session.profile:Save()
end

--[[ Completes the guide only when the board reports a real merge. ]]
function Onboarding.merged(player, session)
	local step = session.profile.Data.onboarding.step
	if active[step] then
		player:SetAttribute("OnboardingBuys", Board.mergeSize - 1)
		setStep(player, session, "Complete")
	elseif step == "Offer" then
		setStep(player, session, "Skipped")
	else
		return
	end
	session.profile:Save()
end

--[[ Checks progress after a normal purchase succeeds. ]]
function Onboarding.bought(player, session)
	local step = session.profile.Data.onboarding.step
	if step == "Buy" or step == "Merge" then updateBuying(player, session) end
end

--[[ Retires an in-progress guide when the starter board is reset. ]]
function Onboarding.retire(player, session)
	local step = session.profile.Data.onboarding.step
	if step == "Offer" or active[step] then setStep(player, session, "Skipped") end
end

return Onboarding
