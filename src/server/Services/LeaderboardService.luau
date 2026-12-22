-- // VARIABLES // --
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local Board = require(ReplicatedStorage.Shared.Modules.Board)
local Currency = require(ReplicatedStorage.Shared.Modules.Currency)
local LeaderboardDisplay = require(script.Parent.Parent.Systems.LeaderboardDisplay)

local LeaderboardService = {}
local storeNames = { "BestSPS_v1", "MostRebirths_v1", "LifetimeShards_v1" }
local visibleRanks = 10
local refreshSeconds = 60
local localRefreshSeconds = 6
local largeScoreBase = 1e13
local liveServer = not RunService:IsStudio()
local stores = {}
local globalScores = { {}, {}, {} }
local pendingScores = {}
local writtenScores = {}
local nameCache = {}
local nextNameLookup = 0
local flushing = false
local closing = false

-- // FUNCTIONS // --
--[[ Keeps extremely large shard totals sortable without exceeding integer storage. ]]
local function encodeShards(amount)
	if amount < largeScoreBase then return amount end
	local exponent = math.floor(math.log10(amount))
	local scaled = amount / 10 ^ exponent
	if scaled >= 10 then
		exponent += 1
		scaled /= 10
	elseif scaled < 1 then
		exponent -= 1
		scaled *= 10
	end
	local digits = math.min(largeScoreBase - 1, math.floor(scaled * 1e12))
	return (exponent - 12) * largeScoreBase + digits
end

--[[ Formats the value shown next to a ranked player. ]]
local function formatScore(index, score)
	if index == 1 then
		local production = score / Board.dropInterval
		if production < 1000 then
			local short = string.gsub(string.format("%.1f", production), "%.0$", "")
			return short .. "/s"
		end
		return Currency.format(production) .. "/s"
	end
	if index == 3 and score >= largeScoreBase then
		local group = math.floor(score / largeScoreBase)
		score = (score % largeScoreBase) * 10 ^ group
	end
	return Currency.format(score)
end

--[[ Takes a sortable snapshot of earned profile records. ]]
local function scoresFor(board)
	return {
		math.round((board.bestShardProduction or 0) * Board.dropInterval),
		math.max(board.bestRebirthCount or 0, Board.rebirthMultiplier(board) - 1),
		encodeShards(board.lifetimeShards or 0),
	}
end

--[[ Coalesces a player's outstanding record changes. ]]
local function queue(userId, scores)
	if not liveServer or userId <= 0 then return end
	local queued = pendingScores[userId]
	local written = writtenScores[userId]
	for index, score in scores do
		local saved = written and written[index] or 0
		if score <= saved or score <= (queued and queued[index] or 0) then continue end
		if not queued then
			queued = {}
			pendingScores[userId] = queued
		end
		queued[index] = score
	end
end

--[[ Captures connected players for the current boards. ]]
local function collect(sessions)
	local online = {}
	for player, session in sessions do
		if not session.profile:IsActive() then continue end
		local scores = scoresFor(session.board)
		online[player.UserId] = { name = player.Name, scores = scores }
		queue(player.UserId, scores)
	end
	for userId in writtenScores do
		if not online[userId] and not pendingScores[userId] then writtenScores[userId] = nil end
	end
	return online
end

--[[ Publishes pending records within the available store budget. ]]
local function flush(deadline)
	if flushing then return false end
	flushing = true
	local complete = true
	for userId, scores in table.clone(pendingScores) do
		for index, score in table.clone(scores) do
			if os.clock() >= deadline
				or DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedRead) < 1
				or DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedWrite) < 1 then
				complete = false
				break
			end
			local ok = pcall(stores[index].UpdateAsync, stores[index], tostring(userId), function(previous)
				if type(previous) == "number" and previous >= score then return nil end
				return score
			end)
			if not ok then
				complete = false
				break
			end
			local written = writtenScores[userId] or {}
			written[index] = score
			writtenScores[userId] = written
			if scores[index] == score then scores[index] = nil end
		end
		if next(scores) == nil then pendingScores[userId] = nil end
		if not complete then break end
	end
	flushing = false
	return complete
end

--[[ Refreshes the global lists and retains the last usable results. ]]
local function fetch()
	local complete = true
	for index, store in stores do
		if closing or DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.OrderedList) < 1 then return false end
		local ok, pages = pcall(store.GetSortedAsync, store, false, visibleRanks, 1)
		if not ok then
			complete = false
			continue
		end
		local ranked = {}
		for _, item in pages:GetCurrentPage() do
			local userId = tonumber(item.key)
			if userId and userId > 0 then ranked[userId] = item.value end
		end
		globalScores[index] = ranked
	end
	return complete
end

--[[ Ranks visible scores and resolves the names of offline players. ]]
local function render(boards, online)
	local lists = table.create(#boards)
	local names = {}
	local unknown = {}
	local requested = {}
	for index in boards do
		local scores = table.clone(globalScores[index])
		for userId, player in online do
			local score = player.scores[index]
			if score > (scores[userId] or 0) then scores[userId] = score end
		end
		local ranked = {}
		for userId, score in scores do table.insert(ranked, { id = userId, score = score }) end
		table.sort(ranked, function(a, b)
			if a.score == b.score then return a.id < b.id end
			return a.score > b.score
		end)
		lists[index] = ranked
		for rank = 1, math.min(#ranked, visibleRanks) do
			local userId = ranked[rank].id
			names[userId] = online[userId] and online[userId].name or nameCache[userId]
			if not names[userId] and not requested[userId] then
				requested[userId] = true
				table.insert(unknown, userId)
			end
		end
	end
	if #unknown > 0 and os.clock() >= nextNameLookup then
		nextNameLookup = os.clock() + 30
		local ok, users = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, unknown)
		if ok then
			for _, user in users do names[user.Id] = user.Username end
		end
	end
	nameCache = names
	if closing then return end
	for index, copies in boards do
		local rows = {}
		local ranked = lists[index]
		for rank = 1, math.min(#ranked, visibleRanks) do
			local entry = ranked[rank]
			rows[rank] = { name = names[entry.id] or "User " .. tostring(entry.id), value = formatScore(index, entry.score) }
		end
		for _, board in copies do LeaderboardDisplay.update(board, rows) end
	end
end

--[[ Retains a departing player's latest earned records for publication. ]]
function LeaderboardService.record(player, board)
	queue(player.UserId, scoresFor(board))
end

--[[ Runs the world rankings and publishes records independently of gameplay. ]]
function LeaderboardService.start(world, plots, sessions)
	local boards = LeaderboardDisplay.mount(world, plots)
	if liveServer then
		for index, name in storeNames do stores[index] = DataStoreService:GetOrderedDataStore(name) end
		game:BindToClose(function()
			closing = true
			collect(sessions)
			local deadline = os.clock() + 20
			while flushing and os.clock() < deadline do task.wait(0.1) end
			while next(pendingScores) and os.clock() < deadline do
				if flush(deadline) then break end
				task.wait(2)
			end
		end)
	end
	task.spawn(function()
		local nextSync = 0
		local syncDelay = refreshSeconds
		while not closing do
			local online = collect(sessions)
			render(boards, online)
			if liveServer and not closing and os.clock() >= nextSync then
				local written = flush(os.clock() + 15)
				local fetched = fetch()
				syncDelay = if written and fetched then refreshSeconds else math.min(syncDelay * 2, 240)
				nextSync = os.clock() + syncDelay
				if not closing then render(boards, collect(sessions)) end
			end
			task.wait(localRefreshSeconds)
		end
	end)
end

return LeaderboardService
