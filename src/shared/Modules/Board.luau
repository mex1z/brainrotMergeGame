local Board = {}
local Currency = require(script.Parent.Currency)
Board.capacity = 34
Board.mergeSize = 3
Board.shardPrice = 2
Board.dropInterval = 5
Board.buyQuantities = { 1, 5, 25, 100 }
Board.tiers = {
	{ name = "Avocadini Guffo", label = "Guffo", tier = 1, stars = 1, shards = 1, buyPrice = 10 },
	{ name = "Avocadorilla", label = "Avocadorilla", tier = 1, stars = 2, shards = 5 },
	{ name = "Avocadini Antilopini", label = "Avocadini Antilopini", tier = 1, stars = 3, shards = 12 },
	{ name = "Cacto Hipopotamo", label = "Cacto Hipopotamo", tier = 2, stars = 1, shards = 25 },
	{ name = "Boneca Ambalabu", label = "Boneca Ambalabu", tier = 2, stars = 2, shards = 50 },
	{ name = "Bandito Axolito", label = "Bandito Axolito", tier = 2, stars = 3, shards = 100 },
	{ name = "Orangutini Ananassini", label = "Orangutini Ananassini", tier = 3, stars = 1, shards = 200 },
	{ name = "Blueberrinni Octopusini", label = "Blueberrinni Octopusini", tier = 3, stars = 2, shards = 400 },
	{ name = "Ballerina Cappuccina", label = "Ballerina Cappuccina", tier = 3, stars = 3, shards = 800 },
	{ name = "Ballerino Lololo", label = "Ballerino Lololo", tier = 4, stars = 1, shards = 1500 },
	{ name = "Bombombini Gusini", label = "Bombombini Gusini", tier = 4, stars = 2, shards = 2800 },
	{ name = "Bombardini Tortinii", label = "Bombardini Tortinii", tier = 4, stars = 3, shards = 5200 },
	{ name = "Bombardiro Crocodilo", label = "Bombardiro Crocodilo", tier = 5, stars = 1, shards = 9500 },
	{ name = "Los Tralaleritos", label = "Los Tralaleritos", tier = 5, stars = 2, shards = 17500 },
	{ name = "Dragon Cannelloni", label = "Dragon Cannelloni", tier = 5, stars = 3, shards = 32000 },
}
local mergePriceFactor = 0.8
local function roundedMergeYield(previousYield)
	local mergedYield = previousYield * Board.mergeSize * 1.3
	if mergedYield < 10 then return math.max(1, math.floor(mergedYield + 0.5)) end
	local magnitude = 10 ^ math.floor(math.log10(mergedYield))
	local step = if magnitude < 100 then 5 elseif magnitude < 1000 then 10 else magnitude / 10
	return math.floor(mergedYield / step + 0.5) * step
end

for index = 2, #Board.tiers do
	local previous = Board.tiers[index - 1]
	local form = Board.tiers[index]
	form.buyPrice = math.round(previous.buyPrice * Board.mergeSize * mergePriceFactor)
	form.unlockPrice = previous.buyPrice * (if previous.tier == 1 then 100 else 1000)
	form.shards = roundedMergeYield(previous.shards)
end
Board.chest = { chance = 0.02, pendingLimit = 5, boxes = {} }
local chestColors = {
	Color3.fromRGB(112, 70, 170), Color3.fromRGB(44, 153, 121),
	Color3.fromRGB(53, 124, 190), Color3.fromRGB(197, 116, 46),
	Color3.fromRGB(181, 69, 97),
}
for tier = 1, 5 do
	local first = (tier - 1) * 3 + 1
	local rewards = {}
	for stars, weight in {75, 20, 5} do
		local index = first + stars - 1
		local form = Board.tiers[index]
		table.insert(rewards, {
			label = form.label, detail = "Tier " .. tier .. " · " .. stars .. (if stars == 1 then " star" else " stars"),
			weight = weight, tier = index,
		})
	end
	Board.chest.boxes[tier] = {
		name = "Tier " .. tier .. " Lucky Box",
		price = math.max(1, math.round(Board.tiers[first].buyPrice * 0.5)),
		color = chestColors[tier],
		rewards = rewards,
	}
end

--[[ Returns the permanent cash multiplier from rebirth progress. ]]
function Board.rebirthMultiplier(state)
	local count = state.rebirthCount or (if state.reborn then 1 else 0)
	return count + 1
end

--[[ Returns the shard cost of a rebirth, if that rebirth is available. ]]
function Board.rebirthCost(level)
	if level < 1 or level % 1 ~= 0 then return nil end
	local cost = 100_000_000 * 2 ^ (level - 1)
	if cost == math.huge then return nil end
	return cost
end

function Board.new()
	return { cash = 0, shards = 0, queued = 0, ready = 0, sellRate = 1, slots = { 1 }, buyTier = 1, chests = {}, discovered = {["1"] = true}, indexClaimed = {} }
end

function Board.discover(state, tier)
	if state.discovered then state.discovered[tostring(tier)] = true end
end

--[[ Returns the shard reward for discovering a form. ]]
function Board.discoveryReward(form)
	return math.ceil(form.shards * 100 / Board.dropInterval)
end

function Board.sortSlots(state, changed, generated, mergeOrigins)
	changed = changed or {}
	local sorted = {}
	for index = 1, Board.capacity do
		local tier = state.slots[index]
		if tier then
			table.insert(sorted, {tier = tier, generated = generated and generated[index] == true, origins = mergeOrigins and mergeOrigins[index]})
		end
	end
	table.sort(sorted, function(a, b) return a.tier > b.tier end)
	for index = 1, Board.capacity do
		local entry = sorted[index]
		local tier = entry and entry.tier
		if state.slots[index] ~= tier then changed[index] = true end
		state.slots[index] = tier
		if generated then generated[index] = entry and entry.generated or false end
		if mergeOrigins then mergeOrigins[index] = entry and entry.origins end
	end
	return changed
end

function Board.openChest(state, roll)
	local tier = state.chests[1]
	local chest = Board.chest.boxes[tier]
	if not chest then return nil, nil, "No box to unlock" end
	if state.cash < chest.price then return nil, nil, "Need $" .. Currency.format(chest.price - state.cash) .. " more" end
	local slot
	for index = 1, Board.capacity do
		if not state.slots[index] then
			slot = index
			break
		end
	end
	if not slot then return nil, nil, "Free one pad before unlocking" end
	for _, reward in chest.rewards do
		roll -= reward.weight
		if roll > 0 then continue end
		table.remove(state.chests, 1)
		state.cash -= chest.price
		state.slots[slot] = reward.tier
		Board.discover(state, reward.tier)
		local changed = Board.sortSlots(state, {[slot] = true})
		return reward, changed
	end
end

function Board.deposit(state)
	state.queued += state.shards
	state.shards = 0
end

function Board.convert(state, seconds, multiplier, premium)
	local amount = math.min(state.queued, seconds * state.sellRate)
	state.queued -= amount
	local earned = amount * Board.shardPrice * (multiplier or 1)
	if premium then
		local bonus = earned + (state.premiumRemainder or 0)
		earned += math.floor(bonus / 5)
		state.premiumRemainder = bonus % 5
	end
	state.ready += earned
end

function Board.claim(state)
	state.cash += state.ready
	state.ready = 0
end

function Board.upgradeCost(state)
	return math.round(25 * (state.sellRate or 1))
end

function Board.upgradeGain(state)
	local rate = state.sellRate or 1
	return math.max(1, math.ceil(rate * 0.25))
end

--[[ Purchases the next sell-speed upgrade when it is affordable. ]]
function Board.upgradeSellSpeed(state)
	local cost = Board.upgradeCost(state)
	if state.cash < cost then
		return false, "Need $" .. Currency.format(cost - state.cash) .. " more for Sell Speed"
	end
	state.cash -= cost
	state.sellRate += Board.upgradeGain(state)
	return true, "Sell speed upgraded!"
end

function Board.upgradeBuyTier(state)
	local nextIndex = (state.buyTier or 1) + 1
	local nextTier = Board.tiers[nextIndex]
	if not nextTier then return false, "Your shop is at the highest buy tier" end
	if state.cash < nextTier.unlockPrice then
		return false, "Need $" .. Currency.format(nextTier.unlockPrice - state.cash) .. " more to upgrade Buy Tier"
	end
	state.cash -= nextTier.unlockPrice
	state.buyTier = nextIndex
	return true, nextTier.label .. " unlocked in the shop!"
end

--[[ Captures the occupied pads before any unit moves. ]]
local function captureMergeOrigins(state)
	local origins = {}
	for index = 1, Board.capacity do
		if state.slots[index] then origins[index] = index end
	end
	return origins
end

--[[ Tracks the occupied pads that contributed to a visible merge result. ]]
local function recordMerge(mergeOrigins, group)
	local origins = {}
	for _, index in group do
		local previous = mergeOrigins[index]
		if type(previous) == "table" then
			for _, origin in previous do
				if #origins >= Board.mergeSize then break end
				table.insert(origins, origin)
			end
		elseif previous and #origins < Board.mergeSize then
			table.insert(origins, previous)
		end
		mergeOrigins[index] = nil
	end
	mergeOrigins[group[1]] = origins
end

function Board.mergeAll(state, generated, mergeOrigins)
	local changed = {}
	local count = 0
	if not generated then mergeOrigins = captureMergeOrigins(state) end
	generated = generated or {}
	for index = 1, Board.capacity do
		if generated[index] == nil then generated[index] = false end
	end
	for tier = 1, #Board.tiers - 1 do
		local group = {}
		for index = 1, Board.capacity do
			if state.slots[index] == tier then
				table.insert(group, index)
				if #group == Board.mergeSize then
					if mergeOrigins then recordMerge(mergeOrigins, group) end
					for _, slot in ipairs(group) do
						state.slots[slot] = nil
						generated[slot] = false
						changed[slot] = true
					end
					state.slots[group[1]] = tier + 1
					generated[group[1]] = true
					count = count + 1
					group = {}
				end
			end
		end
	end

	if count > 0 then
		Board.sortSlots(state, changed, generated, mergeOrigins)
		for index = 1, Board.capacity do
			if generated[index] then Board.discover(state, state.slots[index]) end
		end
	end
	return changed, count, mergeOrigins
end

local function mergeIncoming(slots, generated, tier, remaining, mergeOrigins)
	if not Board.tiers[tier + 1] then return 0 end
	local matches = {}
	for index = 1, Board.capacity do
		if slots[index] ~= tier then continue end
		table.insert(matches, index)
	end
	local needed = Board.mergeSize - #matches
	if #matches == 0 or needed > remaining then return 0 end
	if mergeOrigins then recordMerge(mergeOrigins, matches) end
	-- Incoming units complete the group without occupying extra pads.
	for _, match in matches do
		slots[match] = nil
		generated[match] = false
	end
	slots[matches[1]] = tier + 1
	generated[matches[1]] = true
	return needed
end

local function planPurchase(state, quantity, mergeOrigins)
	local preview = { slots = table.clone(state.slots), discovered = {} }
	local generated = {}
	for index = 1, Board.capacity do generated[index] = false end
	local tier = state.buyTier or 1
	local bought, merged = 0, 0
	while bought < quantity do
		local empty
		for index = 1, Board.capacity do
			if not preview.slots[index] then
				empty = index
				break
			end
		end
		if empty then
			preview.slots[empty] = tier
			generated[empty] = true
			bought += 1
		else
			local _, count = Board.mergeAll(preview, generated, mergeOrigins)
			if count > 0 then
				merged += count
			else
				local incoming = mergeIncoming(preview.slots, generated, tier, quantity - bought, mergeOrigins)
				if incoming == 0 then break end
				bought += incoming
				merged += 1
			end
		end
	end
	if bought > 0 then
		Board.sortSlots(preview, nil, generated, mergeOrigins)
		table.clear(preview.discovered)
		for index = 1, Board.capacity do
			if generated[index] then Board.discover(preview, preview.slots[index]) end
		end
	end
	return preview.slots, bought, merged, preview.discovered
end

function Board.quoteBuy(state, quantity)
	local _, count = planPurchase(state, quantity)
	return count
end

function Board.hasMerge(state)
	local counts = {}
	for _, tier in state.slots do
		if not tier then continue end
		counts[tier] = (counts[tier] or 0) + 1
		if tier < #Board.tiers and counts[tier] >= Board.mergeSize then return true end
	end
	return false
end

local function canBuyToMerge(state)
	for _, quantity in Board.buyQuantities do
		local count = Board.quoteBuy(state, quantity)
		local form = Board.tiers[state.buyTier or 1]
		if count > 0 and state.cash >= count * form.buyPrice then return true end
	end

	local nextTier = Board.tiers[(state.buyTier or 1) + 1]
	if not nextTier or state.cash < nextTier.unlockPrice then return false end
	local upgraded = {
		cash = state.cash - nextTier.unlockPrice,
		buyTier = (state.buyTier or 1) + 1,
		slots = table.clone(state.slots),
	}
	for _, quantity in Board.buyQuantities do
		local count = Board.quoteBuy(upgraded, quantity)
		if count > 0 and upgraded.cash >= count * nextTier.buyPrice then return true end
	end
	return false
end

function Board.recycleAvailable(state)
	for index = 1, Board.capacity do
		if not state.slots[index] then return false end
	end
	return not Board.hasMerge(state) and not canBuyToMerge(state)
end

function Board.recycle(state, slot, expectedTier)
	if not Board.recycleAvailable(state) then return nil, "Recycling is only available when your full plot is stuck" end
	if typeof(slot) ~= "number" or slot % 1 ~= 0 or slot < 1 or slot > Board.capacity
		or state.slots[slot] ~= expectedTier then
		return nil, "That brainrot moved. Choose it again."
	end
	local tier = state.slots[slot]
	local form = Board.tiers[tier]
	local refund = math.max(1, math.floor(form.buyPrice * 0.5))
	state.slots[slot] = nil
	state.cash += refund
	local changed = {[slot] = true}
	Board.sortSlots(state, changed)
	return changed, refund, form.label
end

function Board.buy(state, quantity, quotedPrice)
	if quantity == nil then quantity = 1 end
	if not table.find(Board.buyQuantities, quantity) then return nil, "Choose a buy quantity" end
	local mergeOrigins = captureMergeOrigins(state)
	local slots, bought, merged, discovered = planPurchase(state, quantity, mergeOrigins)
	if bought == 0 then return nil, "Plot full. No matching units can merge." end
	local tier = Board.tiers[state.buyTier or 1]
	local price = bought * tier.buyPrice
	if quotedPrice ~= nil and quotedPrice ~= price then return nil, "Price updated. Tap Buy again." end
	if state.cash < price then return nil, "Need $" .. Currency.format(price - state.cash) .. " more" end

	local changed = {}
	for index = 1, Board.capacity do
		if slots[index] ~= state.slots[index] then table.insert(changed, index) end
	end
	state.slots = slots
	for tier in discovered do state.discovered[tier] = true end
	state.cash -= price

	local message = "Bought " .. bought .. " × " .. tier.label
	if merged > 0 then message ..= " · Auto-merged " .. merged end
	return changed, message, merged > 0, mergeOrigins
end

return Board
