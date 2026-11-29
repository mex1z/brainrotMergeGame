local Board = {}
Board.capacity = 30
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
for index = 2, #Board.tiers do
	local previous = Board.tiers[index - 1]
	local form = Board.tiers[index]
	form.buyPrice = math.round(previous.buyPrice * Board.mergeSize * mergePriceFactor)
	form.unlockPrice = previous.buyPrice * 1000
end
Board.chest = { chance = 0.02, pendingLimit = 3, boxes = {} }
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

function Board.new()
	return { cash = 0, shards = 0, queued = 0, ready = 0, sellRate = 1, slots = { 1 }, buyTier = 1, chests = {} }
end

function Board.openChest(state, roll)
	local tier = state.chests[1]
	local chest = Board.chest.boxes[tier]
	if not chest then return nil, nil, "No box to unlock" end
	if state.cash < chest.price then return nil, nil, "Need $" .. (chest.price - state.cash) .. " more" end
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
		return reward, slot
	end
end

function Board.deposit(state)
	state.queued += state.shards
	state.shards = 0
end

function Board.convert(state, seconds, multiplier)
	local amount = math.min(state.queued, seconds * state.sellRate)
	state.queued -= amount
	state.ready += amount * Board.shardPrice * (multiplier or 1)
end

function Board.claim(state)
	state.cash += state.ready
	state.ready = 0
end

function Board.upgradeCost(state)
	return 25 * state.sellRate
end

function Board.upgradeBuyTier(state)
	local nextIndex = (state.buyTier or 1) + 1
	local nextTier = Board.tiers[nextIndex]
	if not nextTier then return false, "Your shop is at the highest buy tier" end
	if state.cash < nextTier.unlockPrice then
		return false, "Need $" .. (nextTier.unlockPrice - state.cash) .. " more to upgrade Buy Tier"
	end
	state.cash -= nextTier.unlockPrice
	state.buyTier = nextIndex
	return true, nextTier.label .. " unlocked in the shop!"
end

function Board.mergeAll(state)
	local changed = {}
	local count = 0
	for tier = 1, #Board.tiers - 1 do
		local group = {}
		for index = 1, Board.capacity do
			if state.slots[index] == tier then
				table.insert(group, index)
				if #group == Board.mergeSize then
					for _, slot in ipairs(group) do
						state.slots[slot] = nil
						changed[slot] = true
					end
					state.slots[group[1]] = tier + 1
					count = count + 1
					group = {}
				end
			end
		end
	end

	-- Compact surviving brainrots into the earliest pads so merges never leave
	-- scattered occupied slots behind.
	if count > 0 then
		local packed = {}
		for index = 1, Board.capacity do
			if state.slots[index] then table.insert(packed, state.slots[index]) end
		end
		for index = 1, Board.capacity do
			if state.slots[index] ~= packed[index] then changed[index] = true end
			state.slots[index] = packed[index]
		end
	end
	return changed, count
end

local function mergeIncoming(slots, tier, remaining)
	if not Board.tiers[tier + 1] then return 0 end
	local matches = {}
	for index = 1, Board.capacity do
		if slots[index] ~= tier then continue end
		table.insert(matches, index)
	end
	local needed = Board.mergeSize - #matches
	if #matches == 0 or needed > remaining then return 0 end
	-- Incoming units complete the group without occupying extra pads.
	for _, match in matches do slots[match] = nil end
	slots[matches[1]] = tier + 1
	return needed
end

local function planPurchase(state, quantity)
	local preview = { slots = table.clone(state.slots) }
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
			bought += 1
		else
			local _, count = Board.mergeAll(preview)
			if count > 0 then
				merged += count
			else
				local incoming = mergeIncoming(preview.slots, tier, quantity - bought)
				if incoming == 0 then break end
				bought += incoming
				merged += 1
			end
		end
	end
	return preview.slots, bought, merged
end

function Board.quoteBuy(state, quantity)
	local _, count = planPurchase(state, quantity)
	return count
end

function Board.buy(state, quantity, quotedPrice)
	if quantity == nil then quantity = 1 end
	if not table.find(Board.buyQuantities, quantity) then return nil, "Choose a buy quantity" end
	local slots, bought, merged = planPurchase(state, quantity)
	if bought == 0 then return nil, "Plot full. No matching units can merge." end
	local tier = Board.tiers[state.buyTier or 1]
	local price = bought * tier.buyPrice
	if quotedPrice ~= nil and quotedPrice ~= price then return nil, "Price updated. Tap Buy again." end
	if state.cash < price then return nil, "Need $" .. (price - state.cash) .. " more" end

	local changed = {}
	for index = 1, Board.capacity do
		if slots[index] ~= state.slots[index] then table.insert(changed, index) end
	end
	state.slots = slots
	state.cash -= price

	local message = "Bought " .. bought .. " × " .. tier.label
	if merged > 0 then message ..= " · Auto-merged " .. merged end
	return changed, message, merged > 0
end

return Board
