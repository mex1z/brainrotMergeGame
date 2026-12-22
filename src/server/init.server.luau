local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local PolicyService = game:GetService("PolicyService")
local HttpService = game:GetService("HttpService")

local Board = require(ReplicatedStorage.Shared.Modules.Board)
local ReleaseBox = require(ReplicatedStorage.Shared.Modules.ReleaseBox)
local releaseModels = ReplicatedStorage:WaitForChild("ReleaseModels")
local ShopProducts = require(ReplicatedStorage.Shared.Modules.ShopProducts)
local DailyRewards = require(ReplicatedStorage.Shared.Modules.DailyRewards)
local Currency = require(ReplicatedStorage.Shared.Modules.Currency)
local Map = require(script.Systems.TycoonMap)
local EnvironmentStyle = require(script.Systems.EnvironmentStyle)
local EnvironmentCollision = require(script.Systems.EnvironmentCollision)
local Passes = require(script.Services.Passes)
local ShardPhysics = require(script.Systems.ShardPhysics)
local PlayerData = require(script.Data.PlayerData)
local AfkRewardService = require(script.Services.AfkRewardService)
local DailyRewardService = require(script.Services.DailyRewardService)
local ReleaseRewardService = require(script.Services.ReleaseRewardService)
local OnboardingService = require(script.Services.OnboardingService)
local AdminRewardService = require(script.Services.AdminRewardService)
local LeaderboardService = require(script.Services.LeaderboardService)
local templates = ServerStorage:WaitForChild("Characters")
local sessions = {}
local loading = {}
local dropRandom = Random.new()
local tierColors = {
	Color3.fromRGB(92, 220, 98), Color3.fromRGB(75, 191, 245),
	Color3.fromRGB(194, 117, 245), Color3.fromRGB(255, 178, 72),
	Color3.fromRGB(255, 102, 138),
}
local brainrotLabelDistance = 36
local vipBadgeDistance = 42
local flyingForms = {
	["Bombombini Gusini"] = true,
	["Bombardini Tortinii"] = true,
	["Bombardiro Crocodilo"] = true,
	["Dragon Cannelloni"] = true,
}
local groundedClearances = {
	["Ballerina Cappuccina"] = 0.36,
	["Ballerino Lololo"] = 0.36,
	["Orangutini Ananassini"] = 0.54,
}
local plots = Map.load(workspace, Board.capacity, #Board.tiers, tierColors)
EnvironmentStyle.apply(workspace, plots)
EnvironmentCollision.apply(workspace)
for _, plot in plots do
	Map.updateBuyTier(plot, Board.tiers[1], Board.tiers[2])
end

local remotes = ReplicatedStorage.Shared.Remotes
local onboardingRemote = remotes.Onboarding
local returnToPlot = remotes.ReturnToPlot
local dropVisuals = remotes.DropVisuals
local cashPurchaseVisual = remotes.CashPurchaseVisual
local action = remotes.BoardAction
local releaseOpening = remotes.ReleaseOpening
local dailyRewardsRemote = remotes.DailyRewards
local afkRewardsRemote = remotes.AfkRewards
local dropSources = {}

local function addNameplate(unit, pad, height, form)
	local badge = Instance.new("BillboardGui")
	badge.Name = "BrainrotNameplate"
	badge.Adornee = pad
	badge.StudsOffsetWorldSpace = pad.CFrame.UpVector * height + Vector3.new(0, 1.10, 0)
	badge.Size = UDim2.fromScale(4.75, 1.68)
	badge.MaxDistance = brainrotLabelDistance
	badge.AlwaysOnTop = false
	badge.LightInfluence = 0.08

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(24, 34, 43)
	panel.BackgroundTransparency = 0.28
	panel.BorderSizePixel = 0
	panel.Parent = badge
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.16, 0)
	corner.Parent = panel

	local function line(value, top, height, color)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.92, height)
		label.Position = UDim2.fromScale(0.04, top)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeColor3 = Color3.fromRGB(20, 24, 32)
		label.TextStrokeTransparency = 0.2
		label.Text = value
		label.Parent = panel
	end
	local tierColor = tierColors[form.tier] or Color3.new(1, 1, 1)
	line(form.label, 0.045, 0.34, tierColor:Lerp(Color3.new(1, 1, 1), 0.16))
	line("TIER " .. form.tier .. "  " .. string.rep(utf8.char(0x2605), form.stars), 0.395, 0.25, Color3.fromRGB(255, 210, 116))
	local unitLabel = if form.shards == 1 then " shard" else " shards"
	line(Currency.format(form.shards) .. unitLabel .. " / " .. Board.dropInterval .. "s", 0.665, 0.27, Color3.fromRGB(240, 249, 235))
	badge.Parent = unit
end

local function slotForm(session, index)
	if index <= Board.capacity then
		local tier = session.board.slots[index]
		return Board.tiers[tier], tier
	end
	local equipment = session.profile.Data.releaseEquipment
	local rarity = equipment and equipment[tostring(index - Board.capacity)]
	local reward = ReleaseBox.rewards[rarity]
	if reward then return {name = reward.name, label = reward.name, stars = rarity, shards = reward.shards, tier = rarity} end
	return nil
end

--[[ Displays the equipped brainrot at its intended height above the pad. ]]
local function renderSlot(session, index)
	local pad = session.plot.pads[index] or session.plot.exclusivePads[index - Board.capacity]
	local old = pad:FindFirstChild("Character")
	if old then old:Destroy() end
	local form, tier = slotForm(session, index)
	session.nextDrop[index] = nil
	if not form then return end
	local unit = (if tier then templates else releaseModels)[form.name]:Clone()
	unit.Name = "Character"
	unit:SetAttribute("BrainrotTier", tier)
	local flying = flyingForms[form.name] == true
	unit:SetAttribute("FlyingIdle", flying)
	local _, size = unit:GetBoundingBox()
	local maxSize = if tier == 1 then 5.2 else 5.8
	unit:ScaleTo(unit:GetScale() * math.min(maxSize / math.max(size.X, size.Y, size.Z), (pad.Size.X - 0.25) / math.max(size.X, size.Z)))
	unit:PivotTo(pad.CFrame * CFrame.Angles(0, math.pi, 0))
	local lowest, highest = math.huge, -math.huge
	local up = pad.CFrame.UpVector
	for _, item in unit:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			local frame = item.CFrame
			local height = (frame.Position - pad.Position):Dot(up)
			local halfHeight = (
				math.abs(frame.RightVector:Dot(up)) * item.Size.X
				+ math.abs(frame.UpVector:Dot(up)) * item.Size.Y
				+ math.abs(frame.LookVector:Dot(up)) * item.Size.Z
			) / 2
			if (form.name ~= "Money Money Puggy" and form.name ~= "67") or item.Transparency < 1 then
				lowest = math.min(lowest, height - halfHeight)
			end
			highest = math.max(highest, height + halfHeight)
		end
	end
	local bounds = unit:GetBoundingBox()
	local centerPart = if form.name == "Money Money Puggy" or form.name == "Burrito Bandito" then unit:FindFirstChild("FakeRootPart") else nil
	local centerPosition = if centerPart and centerPart:IsA("BasePart") then centerPart.Position else bounds.Position
	local center = pad.CFrame:PointToObjectSpace(centerPosition)
	local clearance = if flying then 1.5 else (groundedClearances[form.name] or 0.14)
	local lift = pad.Size.Y / 2 + clearance - lowest
	local offset = pad.CFrame:VectorToWorldSpace(Vector3.new(-center.X, lift, -center.Z))
	unit:PivotTo(unit:GetPivot() + offset)
	addNameplate(unit, pad, highest + lift, form)
	unit.Parent = pad
	CollectionService:AddTag(unit, "PlotDisplayBrainrot")
	session.nextDrop[index] = os.clock() + dropRandom:NextNumber(4.5, 5.5)
end

--[[ Sends a compact visual summary of a successful merge to its owner. ]]
local function playMergeEffects(player, session, mergeOrigins)
	local effects = {}
	for index, pad in session.plot.pads do
		local origins = mergeOrigins[index]
		if type(origins) ~= "table" then continue end
		local from = {}
		for _, origin in origins do
			local source = session.plot.pads[origin]
			table.insert(from, source.Position + source.CFrame.UpVector * (source.Size.Y / 2 + 1.4))
		end
		local tier = Board.tiers[session.board.slots[index]].tier
		table.insert(effects, {
			from = from,
			position = pad.Position + pad.CFrame.UpVector * (pad.Size.Y / 2 + 0.12),
			color = tierColors[tier],
			model = pad:FindFirstChild("Character"),
		})
		if #effects >= 2 then break end
	end
	action:FireClient(player, nil, false, nil, "Merge", effects)
end

local function dropShard(session, index)
	local tier = slotForm(session, index)
	if not tier then return false end
	local base = tierColors[tier.tier]
	local color = if tier.stars == 1 then base:Lerp(Color3.new(1, 1, 1), 0.4)
		elseif tier.stars == 3 then base:Lerp(Color3.new(0, 0, 0), 0.3) else base
	if not ShardPhysics.add(session.shardPhysics, index, tier.shards, color, nil, session.autoCollect) then return false end
	local pad = session.plot.pads[index] or session.plot.exclusivePads[index - Board.capacity]
	local model = pad:FindFirstChild("Character")
	if model then table.insert(dropSources, model) end
	if index > Board.capacity then return true end
	local boxCount = #session.board.chests
	for _, drop in session.shardPhysics.drops do
		if drop.chestTier then boxCount += 1 end
	end
	if boxCount < Board.chest.pendingLimit and dropRandom:NextNumber() < Board.chest.chance then
		ShardPhysics.add(session.shardPhysics, index, 0, Board.chest.boxes[tier.tier].color, tier.tier, session.autoCollect)
	end
	return true
end

local function refreshRecycle(player, session)
	local board = session.board
	local available = Board.recycleAvailable(board)
	local options = {}
	if available then
		for index = 1, Board.capacity do
			local tier = board.slots[index]
			if tier then table.insert(options, index .. ":" .. tier) end
		end
	end
	local encoded = table.concat(options, ",")
	if session.recycleAvailable ~= available then
		session.recycleAvailable = available
		player:SetAttribute("RecycleAvailable", available)
	end
	if session.recycleOptions ~= encoded then
		session.recycleOptions = encoded
		player:SetAttribute("RecycleOptions", encoded)
	end
end

--[[ Awards pending discoveries and publishes the updated Index. ]]
local function refreshIndex(player, board, notification)
	player:SetAttribute("EarnedTier5", board.earnedTier5 == true)
	local status = {}
	local previous = player:GetAttribute("IndexProgress")
	local discoveries = {}
	local shardsAwarded = 0
	for index, form in Board.tiers do
		local key = tostring(index)
		if board.discovered[key] and not board.indexClaimed[key] then
			shardsAwarded += Board.discoveryReward(form)
			board.indexClaimed[key] = true
		end
		table.insert(status, if board.indexClaimed[key] then "2" else "0")
		if previous and string.sub(previous, index, index) == "0" and board.discovered[key] then
			local session = sessions[player]
			local slot = table.find(board.slots, index)
			local pad = session and session.plot.pads[slot or 1]
			if pad then table.insert(discoveries, {tier = index, pad = pad, position = pad.Position}) end
		end
	end
	if shardsAwarded > 0 then
		Board.creditShards(board, shardsAwarded)
		player:SetAttribute("Shards", board.shards)
		action:FireClient(player, "Index rewards: +" .. Currency.format(shardsAwarded) .. " shards", false)
	end
	player:SetAttribute("IndexProgress", table.concat(status))
	if #discoveries > 0 or notification then remotes.DiscoveryReveal:FireClient(player, discoveries, notification) end
end

local function refreshSale(player, session)
	local board = session.board
	player:SetAttribute("EarnedTier5", board.earnedTier5 == true)
	for key, value in {Cash=board.cash, Shards=board.shards, Queued=board.queued, ReadyCash=board.ready, SellRate=board.sellRate} do
		player:SetAttribute(key,value)
	end
	Map.updateSign(session.plot, board.sellRate, board.queued, board.ready)
	refreshRecycle(player, session)
end

--[[ Calculates the cash multiplier used for shard sales and cash offers. ]]
local function sellMultiplier(session)
	local pass = Passes.multipliers[session.multiplierLevel]
	return (if pass then pass.multiplier else 1) * (if session.vip then 2 else 1) * Board.rebirthMultiplier(session.board)
end

local function shardProduction(player, board)
	local production = 0
	for _, tier in board.slots do
		production += Board.tiers[tier].shards / Board.dropInterval
	end
	local session = sessions[player]
	for index = 1, session and #session.plot.exclusivePads or 0 do
		local form = slotForm(session, Board.capacity + index)
		if form then production += form.shards / Board.dropInterval end
	end
	return production
end

--[[ Publishes current shard production and records the player's best rate. ]]
local function refreshProduction(player, board)
	local production = shardProduction(player, board)
	board.bestShardProduction = math.max(board.bestShardProduction or 0, production)
	player:SetAttribute("ShardProduction", production)
end

local function refreshBuyQuotes(player, board)
	refreshProduction(player, board)
	for _, quantity in Board.buyQuantities do
		player:SetAttribute("BuyCount" .. quantity, Board.quoteBuy(board, quantity))
	end
end

local function refreshBackpack(player, session)
	local data = session.profile.Data
	session.backpackRevision = (session.backpackRevision or 0) + 1
	player:SetAttribute("ExclusiveBackpack", HttpService:JSONEncode({
		owned = data.releaseOwned or {},
		equipped = data.releaseEquipment or {},
		favorites = data.releaseFavorites or {},
		capacity = math.min(#session.plot.exclusivePads, ReleaseBox.padCount),
		revision = session.backpackRevision,
	}))
end

--[[ Applies a favorite or sale to the current backpack selection. ]]
local function editReleaseInventory(player, session, command, rarity, revision, selection)
	if revision ~= session.backpackRevision or not ReleaseBox.rewards[rarity] then return end
	local data = session.profile.Data
	local key = tostring(rarity)
	local owned = data.releaseOwned and data.releaseOwned[key]
	if not owned or owned < 1 then return end
	local favorites = data.releaseFavorites or {}
	if command == "FavoriteRelease" then
		if type(selection) ~= "boolean" then return end
		favorites[key] = if selection then true else nil
		data.releaseFavorites = favorites
		refreshBackpack(player, session)
		return
	end

	if favorites[key] then return end
	local capacity = math.min(#session.plot.exclusivePads, ReleaseBox.padCount)
	if type(selection) ~= "number" or selection % 1 ~= 0 or selection < 0 or selection > capacity then return end
	local equipment = data.releaseEquipment or {}
	if selection == 0 then
		local available = owned
		for slot = 1, capacity do
			if equipment[tostring(slot)] == rarity then available -= 1 end
		end
		if available <= 0 then return end
	else
		local slot = tostring(selection)
		if equipment[slot] ~= rarity then return end
		equipment[slot] = nil
	end

	data.releaseOwned[key] = if owned > 1 then owned - 1 else nil
	local payout = ReleaseBox.sellValue(rarity)
	session.board.cash = math.min(1e100, session.board.cash + payout)
	if selection > 0 then renderSlot(session, Board.capacity + selection) end
	refreshBackpack(player, session)
	refreshSale(player, session)
	refreshBuyQuotes(player, session.board)
	action:FireClient(player, "Sold " .. ReleaseBox.rewards[rarity].name .. " for $" .. Currency.format(payout), false, nil, "ExclusiveSale")
end

local function updatePassLabels(session)
	local plot = session.plot
	if plot.owner then plot.owner:SetAttribute("SellMultiplier", sellMultiplier(session)) end
	plot.AutoClaimLabel.Text = if session.autoClaim then "Auto-claim\nOwned" else "Auto-claim\n30 Robux"
	local nextPass = Passes.multipliers[session.multiplierLevel + 1]
	plot.SellMultiplierLabel.Text = if nextPass
		then nextPass.multiplier .. "× sell\n" .. nextPass.price .. " Robux"
		else "100× sell\nOwned"
end

local pendingReceipts = {}

MarketplaceService.ProcessReceipt = function(receipt)
	local seconds = ShopProducts.cash[receipt.ProductId]
	local rolls = if receipt.ProductId == ReleaseBox.productId then 1 elseif receipt.ProductId == ReleaseBox.bundleProductId then 10 else nil
	if not seconds and not rolls then return Enum.ProductPurchaseDecision.NotProcessedYet end
	if pendingReceipts[receipt.PurchaseId] then return Enum.ProductPurchaseDecision.NotProcessedYet end
	pendingReceipts[receipt.PurchaseId] = true
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local deadline = os.clock() + 25
	while player and player.Parent == Players and not sessions[player] and os.clock() < deadline do
		task.wait(0.25)
	end
	local session = player and sessions[player]
	if not session or not session.profile:IsActive() then
		pendingReceipts[receipt.PurchaseId] = nil
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = session.profile
	while seconds and sessions[player] == session and profile:IsActive() and not session.passesLoaded and os.clock() < deadline do
		task.wait(0.25)
	end
	if sessions[player] ~= session or not profile:IsActive() or (seconds and not session.passesLoaded) then
		pendingReceipts[receipt.PurchaseId] = nil
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local receipts = profile.Data.processedReceipts
	if type(receipts) ~= "table" then
		receipts = {}
		profile.Data.processedReceipts = receipts
	end
	if not receipts[receipt.PurchaseId] then
		local result = true
		if rolls then
			result = ReleaseRewardService.grant(profile.Data, rolls)
			refreshBackpack(player, session)
		else
			local production = shardProduction(player, session.board)
			local multiplier = sellMultiplier(session)
			local premium = if player.MembershipType == Enum.MembershipType.Premium then 1.2 else 1
			local reward = math.floor(math.min(production, session.board.sellRate) * Board.shardPrice * multiplier * premium * seconds)
			session.board.cash = math.min(1e100, session.board.cash + reward)
			session.cashPurchaseEffects[receipt.PurchaseId] = reward > 0
			refreshSale(player, session)
		end
		receipts[receipt.PurchaseId] = result
	end
	profile:Save()
	while profile:IsActive() and sessions[player] == session and os.clock() < deadline do
		local saved = profile.LastSavedData.processedReceipts
		local result = saved and saved[receipt.PurchaseId]
		if result then
			if rolls and type(result) == "table" and player.Parent == Players then
				releaseOpening:FireClient(player, receipt.PurchaseId, result)
			elseif session.cashPurchaseEffects[receipt.PurchaseId] ~= nil then
				local hasCashReward = session.cashPurchaseEffects[receipt.PurchaseId]
				session.cashPurchaseEffects[receipt.PurchaseId] = nil
				if player.Parent == Players then
					action:FireClient(player, nil, false, nil, "CashPurchase")
					if hasCashReward then cashPurchaseVisual:FireAllClients(player.UserId, session.plot.tray.CFrame) end
				end
			end
			pendingReceipts[receipt.PurchaseId] = nil
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		task.wait(0.25)
	end
	pendingReceipts[receipt.PurchaseId] = nil
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function updateVipBadge(player, session)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head or not session.vip then return end
	if head:FindFirstChild("VipBadge") then return end
	local badge = Instance.new("BillboardGui")
	badge.Name = "VipBadge"
	badge.Size = UDim2.fromOffset(90, 90)
	badge.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.75, 0)
	badge.SizeOffset = Vector2.new(0, 0.72)
	badge.MaxDistance = vipBadgeDistance
	badge.AlwaysOnTop = false
	badge.Parent = head
	local rays = Instance.new("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromScale(1, 1)
	rays.BackgroundTransparency = 1
	rays.Parent = badge
	for angle = 0, 315, 45 do
		local direction = Instance.new("Frame")
		direction.AnchorPoint = Vector2.new(0.5, 0.5)
		direction.Position = UDim2.fromScale(0.5, 0.5)
		direction.Size = UDim2.fromScale(1, 1)
		direction.Rotation = angle
		direction.BackgroundTransparency = 1
		direction.Parent = rays
		local ray = Instance.new("ImageLabel")
		ray.AnchorPoint = Vector2.new(0, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.5, 0.22)
		ray.BackgroundTransparency = 1
		ray.Image = "rbxassetid://133299134587213"
		ray.ImageColor3 = Color3.fromRGB(255, 220, 80)
		ray.ImageTransparency = 0.35
		ray.Parent = direction
	end
	local crown = Instance.new("ImageLabel")
	crown.AnchorPoint = Vector2.new(0.5, 0.5)
	crown.Position = UDim2.fromScale(0.5, 0.5)
	crown.Size = UDim2.fromScale(0.65, 0.65)
	crown.BackgroundTransparency = 1
	crown.Image = "rbxassetid://129282245245991"
	crown.ScaleType = Enum.ScaleType.Fit
	crown.ZIndex = 2
	crown.Parent = badge
	local spin = TweenService:Create(rays, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360})
	badge.Destroying:Once(function() spin:Cancel() end)
	spin:Play()
end

local function loadPasses(player, session)
	local function owns(pass)
		if pass.id <= 0 then return false end
		local ok, owned = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
		if not ok then return nil end
		return owned
	end
	local auto = owns(Passes.autoClaim)
	local level = 0
	local success = auto ~= nil
	for index, pass in Passes.multipliers do
		local owned = owns(pass)
		if owned == nil then success = false end
		if owned then level = index end
	end
	local extraPasses = {}
	for key, id in ShopProducts.passes do
		local owned = owns({id = id})
		if owned == nil then success = false end
		extraPasses[key] = owned == true
	end
	if sessions[player] ~= session then return end
	if not success then
		action:FireClient(player, "Could not check pass ownership. Rejoin to retry.", false)
		return
	end
	session.autoClaim = session.autoClaim or auto
	session.multiplierLevel = math.max(session.multiplierLevel, level)
	for key, owned in extraPasses do
		session[key] = session[key] or owned
		player:SetAttribute("Pass_" .. key, session[key])
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and session.speed then humanoid.WalkSpeed = 24 end
	updateVipBadge(player, session)
	session.passesLoaded = true
	player:SetAttribute("ShopPurchasesReady", true)
	updatePassLabels(session)
end

local function offerPass(player, session, pass)
	if not session.passesLoaded then
		action:FireClient(player, "Checking pass ownership. Try again shortly.", false)
	elseif not pass or pass.id <= 0 then
		action:FireClient(player, "This pass is not configured yet.", false)
	else
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local session = sessions[player]
	if not session or not purchased then return end
	local upgraded = passId == Passes.autoClaim.id and passId > 0
	if upgraded then session.autoClaim = true end
	for key, id in ShopProducts.passes do
		if passId == id then
			upgraded = true
			session[key] = true
			player:SetAttribute("Pass_" .. key, true)
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if key == "speed" and humanoid then humanoid.WalkSpeed = 24 end
			if key == "vip" then updateVipBadge(player, session) end
		end
	end
	for index, pass in Passes.multipliers do
		if pass.id == passId and passId > 0 then
			upgraded = true
			session.multiplierLevel = math.max(session.multiplierLevel, index)
		end
	end
	updatePassLabels(session)
	if upgraded then action:FireClient(player, nil, false, nil, "Upgrade") end
end)

local adminUserId = 2470464591

--[[ Sends the player's current daily reward availability. ]]
--[[ Publishes an award after its balance and notice have been saved together. ]]
local function showSavedAfkReward(player, session, savedData)
	local notice = session.profile.Data.afkRewards.notice
	local saved = savedData and savedData.afkRewards and savedData.afkRewards.notice
	if sessions[player] == session and notice and saved and saved.id == notice.id then
		player:SetAttribute("AfkRewardNotice", HttpService:JSONEncode(saved))
	end
end

--[[ Updates eligibility using the production measured by the server. ]]
local function checkpointAfk(player, session, idle)
	AfkRewardService.checkpoint(session.profile.Data, os.time(), player:GetAttribute("ShardProduction") or 0, idle)
end

--[[ Settles an absence and refreshes the player's shard balance. ]]
local function resumeAfk(player, session, rejoining)
	local profile = session.profile
	local production = player:GetAttribute("ShardProduction") or 0
	local amount = AfkRewardService.resume(profile.Data, os.time(), production, HttpService:GenerateGUID(false), rejoining)
	if amount > 0 then
		refreshSale(player, session)
		profile:Save()
	else
		showSavedAfkReward(player, session, profile.LastSavedData)
	end
end

--[[ Records activity and closes any ongoing absence. ]]
local function markAfkActive(player, session, now)
	session.afkLastActivity = now
	if session.profile.Data.afkRewards.idle then
		resumeAfk(player, session, false)
	end
end

--[[ Checks for movement and advances the current eligibility interval. ]]
local function updateAfk(player, session, now, position)
	if now < session.afkNextCheck then return end
	session.afkNextCheck = now + 1
	if position and (not session.afkPosition or (session.afkPosition - position).Magnitude >= 1) then
		session.afkPosition = position
		markAfkActive(player, session, now)
	end
	checkpointAfk(player, session, now - session.afkLastActivity >= AfkRewardService.idleDelay)
end

local function sendDailyRewardStatus(player, session)
	local status = DailyRewards.status(session.profile.Data.dailyRewards, os.time())
	status.saving = session.dailyPending ~= nil
	dailyRewardsRemote:FireClient(player, "Status", status)
end

local function join(player)
	if sessions[player] or loading[player] then return end
	loading[player] = true
	local profile = PlayerData.load(player)
	loading[player] = nil
	if not profile then return end
	local plot
	for _, candidate in plots do
		if not candidate.owner then
			plot = candidate
			break
		end
	end
	if not plot then
		PlayerData.release(player, profile)
		player:Kick("All eight tycoon plots are occupied.")
		return
	end
	plot.owner = player
	plot.model:SetAttribute("PlotOwnerUserId", player.UserId)
	player.RespawnLocation = plot.spawn
	local loot = Instance.new("Folder")
	loot.Name = "Drops"
	loot.Parent = plot.model
	local session = {
		plot = plot, board = profile.Data.board, profile = profile, loot = loot, shardPhysics = ShardPhysics.new(plot, loot),
		nextDrop = {},
		cashPurchaseEffects = {},
		lastBuy = -math.huge, onMerge = false,
		nextClaimAt = 0,
		stepButtonStates = {},
		afkLastActivity = os.clock(),
		afkNextCheck = 0,
		afkLastMessage = -math.huge,
	}
	sessions[player] = session
	sendDailyRewardStatus(player, session)
	local defaults = {SoundEffects = true, Music = true, ReducedEffects = false, SkipAnimations = false, RenderShards = true}
	if type(profile.Data.settings) ~= "table" then profile.Data.settings = {} end
	for name, default in defaults do
		profile.Data.settings[name] = default
		player:SetAttribute("Setting" .. name, default)
	end
	player:SetAttribute("IsAdmin", player.UserId == adminUserId)
	session.saleClock = 0
	session.chestRevision = 0
	session.autoClaim = false
	session.multiplierLevel = 0
	updatePassLabels(session)
	task.spawn(loadPasses, player, session)
	Map.updateUpgrade(plot, Board.upgradeGain(session.board), Board.upgradeCost(session.board))
	refreshSale(player,session)
	for index = 1, Board.capacity do renderSlot(session, index) end
	for index = 1, #plot.exclusivePads do renderSlot(session, Board.capacity + index) end
	refreshBackpack(player, session)
	task.spawn(function()
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if sessions[player] == session then
			session.releaseAllowed = ok and policy.ArePaidRandomItemsRestricted == false
			player:SetAttribute("ReleaseAllowed", session.releaseAllowed)
		end
	end)
	refreshIndex(player, session.board)
	Map.updateMerge(plot, session.board.slots, #Board.tiers)
	Map.updateBuyTier(plot, Board.tiers[session.board.buyTier], Board.tiers[session.board.buyTier + 1])
	player:SetAttribute("Cash", session.board.cash)
	player:SetAttribute("Shards", session.board.shards)
	player:SetAttribute("PlotName", plot.vacantLabel)
	OnboardingService.join(player, session)
	player:SetAttribute("RebirthMultiplier", Board.rebirthMultiplier(session.board))
	player:SetAttribute("BuyTier", session.board.buyTier)
	player:SetAttribute("ChestQueue", "0:" .. table.concat(session.board.chests, ","))
	refreshBuyQuotes(player, session.board)
	session.afkSaveConnection = profile.OnSave:Connect(function()
		if sessions[player] == session then
			checkpointAfk(player, session, profile.Data.afkRewards.idle)
		end
	end)
	session.afkSavedConnection = profile.OnAfterSave:Connect(function(savedData)
		showSavedAfkReward(player, session, savedData)
	end)
	resumeAfk(player, session, true)

	local function placeCharacter(character)
		if not character:WaitForChild("HumanoidRootPart", 10) then return end
		if sessions[player] ~= session or player.Character ~= character then return end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and session.speed then humanoid.WalkSpeed = 24 end
		updateVipBadge(player, session)
		session.onMerge, session.onSell, session.onBuyTier = false, false, false
		session.onAutoClaim, session.onMultiplier = false, false
		-- Cover characters that had already started spawning before plot assignment.
		local pivot = character:GetPivot()
		local nearSpawn = (pivot.Position - plot.spawn.Position).Magnitude <= 8
		local facingPlot = pivot.LookVector:Dot(plot.spawn.CFrame.LookVector) > 0.95
		if not nearSpawn or not facingPlot then
			character:PivotTo(plot.spawn.CFrame * CFrame.new(0, 4, 0))
		end
	end
	session.characterConnection = player.CharacterAdded:Connect(placeCharacter)
	if player.Character then task.defer(placeCharacter, player.Character) end
end

returnToPlot.OnServerEvent:Connect(function(player, ...)
	if select("#", ...) ~= 0 then return end
	local session = sessions[player]
	if not session or not session.profile:IsActive() or session.plot.owner ~= player then return end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local spawn = session.plot.spawn
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 or not spawn:IsDescendantOf(workspace) then return end
	local now = os.clock()
	if now - (session.lastPlotReturn or -math.huge) < 1 then return end
	session.lastPlotReturn = now
	humanoid.Sit = false
	character:PivotTo(spawn.CFrame * CFrame.new(0, 4, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end)

onboardingRemote.OnServerEvent:Connect(function(player, command)
	if command ~= "Start" and command ~= "Skip" then return end
	local session = sessions[player]
	if not session or not session.profile:IsActive() or not session.profile.Data.onboarding then return end
	local now = os.clock()
	if now - (session.lastOnboardingCommand or -math.huge) < 0.10 then return end
	session.lastOnboardingCommand = now
	OnboardingService.choose(player, session, command)
end)

dailyRewardsRemote.OnServerEvent:Connect(function(player, command)
	local session = sessions[player]
	if not session or not session.profile:IsActive() or type(command) ~= "string" then return end
	local now = os.clock()
	if now - (session.lastDailyRequest or -math.huge) < 0.5 then return end
	session.lastDailyRequest = now
	if command == "GetStatus" then
		sendDailyRewardStatus(player, session)
		return
	end
	if command ~= "Claim" or session.dailySaving then return end
	local profile = session.profile
	if not session.dailyPending then
		local claimId = HttpService:GenerateGUID(false)
		local reward, message = DailyRewardService.claim(profile.Data, os.time(), claimId)
		if not reward then
			dailyRewardsRemote:FireClient(player, "Error", message)
			sendDailyRewardStatus(player, session)
			return
		end
		session.dailyPending = {id = claimId, reward = reward}
		local backpackChanged = #reward.packs > 0
		for _, item in reward.rewards do
			if item.kind == "Exclusive" then backpackChanged = true end
			if item.kind == "Rebirth" and item.amount > 0 then
				player:SetAttribute("RebirthMultiplier", Board.rebirthMultiplier(session.board))
				updatePassLabels(session)
			end
		end
		if backpackChanged then refreshBackpack(player, session) end
		refreshSale(player, session)
		refreshBuyQuotes(player, session.board)
	end
	local pending = session.dailyPending
	session.dailySaving = true
	local ok = pcall(function() profile:Save() end)
	if ok then
		local deadline = os.clock() + 15
		while profile:IsActive() and sessions[player] == session and os.clock() < deadline do
			local saved = profile.LastSavedData.dailyRewards
			if saved and saved.claimId == pending.id then
				session.dailyPending = nil
				session.dailySaving = nil
				if player.Parent == Players then
					dailyRewardsRemote:FireClient(player, "Claimed", pending.reward)
					sendDailyRewardStatus(player, session)
					for index, results in pending.reward.packs do
						releaseOpening:FireClient(player, "daily:" .. pending.id .. ":" .. index, results)
					end
				end
				return
			end
			task.wait(0.25)
		end
	end
	if sessions[player] == session and profile:IsActive() then
		session.dailySaving = nil
		dailyRewardsRemote:FireClient(player, "Error", "Saving your reward, please try again shortly")
		sendDailyRewardStatus(player, session)
	end
end)

action.OnServerEvent:Connect(function(player, command, quantity, quotedPrice, selection)
	local session = sessions[player]
	if not session or not session.profile:IsActive() then return end
	if command == "SetSetting" then
		local allowed = {SoundEffects = true, Music = true, ReducedEffects = true, SkipAnimations = true, RenderShards = true}
		if type(quantity) ~= "string" or not allowed[quantity] or type(quotedPrice) ~= "boolean" then return end
		local now = os.clock()
		if now - (session.lastSettingChange or -math.huge) < 0.1 then return end
		session.lastSettingChange = now
		session.profile.Data.settings[quantity] = quotedPrice
		player:SetAttribute("Setting" .. quantity, quotedPrice)
		return
	end
	if command == "RedeemCode" then
		local now = os.clock()
		if now - (session.lastCodeAttempt or -math.huge) < 1 then return end
		session.lastCodeAttempt = now
		if type(quantity) ~= "string" or #quantity > 32 then return end
		if string.upper(string.match(quantity, "^%s*(.-)%s*$")) ~= "RELEASE!" then
			action:FireClient(player, "Invalid code", false, "CodeStatus", "Error")
			return
		end
		if not session.releaseAllowed then
			action:FireClient(player, "Release packs are unavailable", false, "CodeStatus", "Error")
			return
		end
		if session.codeSaving then return end
		local profile = session.profile
		local codes = profile.Data.redeemedCodes or {}
		profile.Data.redeemedCodes = codes
		if codes["BRAINROT!"] and not session.codeAwaiting then
			action:FireClient(player, "Code already redeemed", false, "CodeStatus", "Error")
			return
		end
		if not codes["BRAINROT!"] then
			local roll = dropRandom:NextInteger(1, 10000)
			for index, reward in ReleaseBox.rewards do
				roll -= reward.weight
				if roll <= 0 then
					local inventory = profile.Data.releaseOwned or {}
					profile.Data.releaseOwned = inventory
					local key = tostring(index)
					inventory[key] = (inventory[key] or 0) + 1
					codes["BRAINROT!"] = index
					session.codeAwaiting = true
					break
				end
			end
		end
		if not codes["BRAINROT!"] then return end
		session.codeSaving = true
		profile:Save()
		local deadline = os.clock() + 15
		while profile:IsActive() and sessions[player] == session and os.clock() < deadline do
			local saved = profile.LastSavedData.redeemedCodes
			if saved and saved["BRAINROT!"] == codes["BRAINROT!"] then
				session.codeAwaiting = nil
				session.codeSaving = nil
				if player.Parent == Players then
					refreshBackpack(player, session)
					action:FireClient(player, "Code redeemed!", false, "CodeStatus", "Buy")
					releaseOpening:FireClient(player, "code:BRAINROT!", {codes["BRAINROT!"]})
				end
				return
			end
			task.wait(0.25)
		end
		session.codeSaving = nil
		if sessions[player] == session and player.Parent == Players then
			action:FireClient(player, "Saving reward, try again shortly", false, "CodeStatus", "Error")
		end
		return
	end
	if command == "Rebirth" then
		local board = session.board
		if not board.earnedTier5 then
			action:FireClient(player, "Earn a standard Tier 5 brainrot before rebirthing.", false, nil, "Error")
			return
		end
		local multiplier = Board.rebirthMultiplier(board)
		local cost = Board.rebirthCost(multiplier)
		if quantity == multiplier and cost and board.shards >= cost then
			local drops = session.shardPhysics.drops
			for index = #drops, 1, -1 do
				if not drops[index].chestTier then table.remove(drops, index) end
			end
			board.rebirthCount = multiplier
			board.shards = 0
			board.queued = 0
			session.saleClock = 0
			board.cash = 0
			board.ready = 0
			local startingBoard = Board.new()
			board.slots = startingBoard.slots
			board.sellRate = startingBoard.sellRate
			board.buyTier = 1
			board.earnedTier5 = false
			Map.updateUpgrade(session.plot, Board.upgradeGain(board), Board.upgradeCost(board))
			for index = 1, Board.capacity do
				renderSlot(session, index)
			end
			Map.updateMerge(session.plot, board.slots, #Board.tiers)
			Map.updateBuyTier(session.plot, Board.tiers[1], Board.tiers[2])
			player:SetAttribute("BuyTier", board.buyTier)
			player:SetAttribute("RebirthMultiplier", Board.rebirthMultiplier(board))
			updatePassLabels(session)
			refreshSale(player, session)
			refreshBuyQuotes(player, board)
			action:FireClient(player, "Rebirth unlocked! " .. Board.rebirthMultiplier(board) .. "x cash from shard sales.", false, nil, "Upgrade")
		end
		return
	end
	if command == "PurchaseRelease" or command == "EquipRelease" or command == "UnequipRelease"
		or command == "FavoriteRelease" or command == "SellRelease" then
		if type(quantity) ~= "number" or quantity % 1 ~= 0 then return end
		local now = os.clock()
		if now - (session.lastReleaseAction or -math.huge) < 0.3 then return end
		session.lastReleaseAction = now
		if command == "FavoriteRelease" or command == "SellRelease" then
			editReleaseInventory(player, session, command, quantity, quotedPrice, selection)
			return
		end
		if command == "PurchaseRelease" then
			if session.releaseAllowed and (quantity == 1 or quantity == 10) then
				local productId = if quantity == 1 then ReleaseBox.productId else ReleaseBox.bundleProductId
				releaseOpening:FireClient(player, "PromptStarted", productId)
				local ok, reason = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, productId)
				if not ok and player.Parent == Players then
					releaseOpening:FireClient(player, "PromptFailed", productId)
					warn("Release pack purchase prompt: " .. tostring(reason))
				end
			end
			return
		end
		local data = session.profile.Data
		local equipment = data.releaseEquipment or {}
		data.releaseEquipment = equipment
		local capacity = math.min(#session.plot.exclusivePads, ReleaseBox.padCount)
		local slot
		if command == "EquipRelease" then
			if not ReleaseBox.rewards[quantity] then return end
			local available = (data.releaseOwned or {})[tostring(quantity)] or 0
			for index = 1, capacity do
				local equipped = equipment[tostring(index)]
				if equipped == quantity then available -= 1 end
				if not equipped and not slot then slot = index end
			end
			if available <= 0 or not slot then return end
			equipment[tostring(slot)] = quantity
		else
			if quantity < 1 or quantity > capacity or not equipment[tostring(quantity)] then return end
			slot = quantity
			equipment[tostring(slot)] = nil
		end
		renderSlot(session, Board.capacity + slot)
		refreshBackpack(player, session)
		refreshProduction(player, session.board)
		action:FireClient(player, nil, false, nil, if command == "EquipRelease" then "Buy" else "Sell")
		return
	end
	if command == "AdminSetCash" then
		if player.UserId ~= adminUserId then return end
		local target = typeof(quantity) == "number" and Players:GetPlayerByUserId(quantity)
		local amount = quotedPrice
		if not target or not sessions[target] or not sessions[target].profile:IsActive() or typeof(amount) ~= "number"
			or amount ~= amount or amount % 1 ~= 0 or amount < 0 or amount > 1000000000 then
			action:FireClient(player, "Choose a player and enter a whole amount from 0 to 1,000,000,000", false, "AdminResult")
			return
		end
		local targetSession = sessions[target]
		targetSession.board.cash = amount
		refreshSale(target, targetSession)
		action:FireClient(player, "Set " .. target.Name .. "'s cash to $" .. Currency.format(amount), false, "AdminResult")
		return
	end
	if command == "AdminGrant" then
		if player.UserId ~= adminUserId then return end
		if type(quantity) ~= "number" or quantity ~= quantity or quantity % 1 ~= 0 or quantity < 1 or quantity > 9_007_199_254_740_991 then return end
		local target = Players:GetPlayerByUserId(quantity)
		local targetSession = target and sessions[target]
		if not targetSession or not targetSession.profile:IsActive() or type(quotedPrice) ~= "table"
			or type(selection) ~= "string" or #selection > 64 or #selection < 10 then
			action:FireClient(player, "Choose a player in this server.", false, "AdminResult")
			return
		end
		local now = os.clock()
		if now - (session.lastAdminGrant or -math.huge) < 0.5 then return end
		session.lastAdminGrant = now
		local profile = targetSession.profile
		if targetSession.adminGrantPending then
			action:FireClient(player, "An earlier grant is still saving for " .. target.Name .. ".", false, "AdminResult")
			return
		end
		if profile.Data.lastAdminGrantId == selection then
			action:FireClient(player, "This grant was already processed.", false, "AdminResult")
			return
		end
		local grant, errorMessage = AdminRewardService.apply(profile.Data, quotedPrice, targetSession.releaseAllowed)
		if not grant then
			action:FireClient(player, errorMessage, false, "AdminResult")
			return
		end
		local message
		if grant.field then
			message = "Updated " .. target.Name .. "'s " .. grant.field .. " to " .. Currency.format(grant.balance) .. "."
			refreshSale(target, targetSession)
		elseif grant.kind == "Exclusive" then
			message = "Gave " .. target.Name .. " " .. grant.amount .. "x " .. ReleaseBox.rewards[grant.rarity].name .. "."
			refreshBackpack(target, targetSession)
		elseif grant.kind == "Pack" then
			message = "Gave " .. target.Name .. " a " .. grant.amount .. "x release pack."
			refreshBackpack(target, targetSession)
		end
		profile.Data.lastAdminGrantId = selection
		targetSession.adminGrantPending = selection
		action:FireClient(player, "Saving grant for " .. target.Name .. "...", false, "AdminResult")
		local nextSave = 0
		while sessions[target] == targetSession and profile:IsActive() do
			if os.clock() >= nextSave then
				pcall(function() profile:Save() end)
				nextSave = os.clock() + 10
			end
			if profile.LastSavedData.lastAdminGrantId == selection then
				targetSession.adminGrantPending = nil
				if grant.rewards and target.Parent == Players then releaseOpening:FireClient(target, "admin:" .. selection, grant.rewards) end
				if player.Parent == Players then action:FireClient(player, message, false, "AdminResult") end
				return
			end
			task.wait(0.25)
		end
		if player.Parent == Players then
			action:FireClient(player, "Player left while the grant was saving; check their inventory after they rejoin.", false, "AdminResult")
		end
		return
	end
	if command == "AdminWipeProgress" then
		if player.UserId ~= adminUserId then return end
		local target = typeof(quantity) == "number" and Players:GetPlayerByUserId(quantity)
		local targetSession = target and sessions[target]
		if not targetSession or not targetSession.profile:IsActive() then
			action:FireClient(player, "Choose a player with an active profile in this server.", false, "AdminResult")
			return
		end
		local previousBoard = targetSession.board
		targetSession.board = Board.new()
		targetSession.board.lifetimeShards = previousBoard.lifetimeShards
		targetSession.board.bestShardProduction = previousBoard.bestShardProduction
		targetSession.board.bestRebirthCount = math.max(previousBoard.bestRebirthCount or 0, Board.rebirthMultiplier(previousBoard) - 1)
		targetSession.profile.Data.board = targetSession.board
		OnboardingService.retire(target, targetSession)
		target:SetAttribute("RebirthMultiplier", Board.rebirthMultiplier(targetSession.board))
		updatePassLabels(targetSession)
		targetSession.profile.Data.releaseEquipment = {}
		targetSession.shardPhysics.drops = {}
		targetSession.loot:ClearAllChildren()
		targetSession.nextDrop = {}
		for index = 1, #targetSession.plot.exclusivePads do renderSlot(targetSession, Board.capacity + index) end
		refreshBackpack(target, targetSession)
		targetSession.saleClock = 0
		targetSession.chestRevision += 1
		target:SetAttribute("ChestQueue", tostring(targetSession.chestRevision) .. ":")
		for index = 1, Board.capacity do renderSlot(targetSession, index) end
		Map.updateMerge(targetSession.plot, targetSession.board.slots, #Board.tiers)
		Map.updateBuyTier(targetSession.plot, Board.tiers[1], Board.tiers[2])
		Map.updateUpgrade(targetSession.plot, Board.upgradeGain(targetSession.board), Board.upgradeCost(targetSession.board))
		refreshSale(target, targetSession)
		refreshIndex(target, targetSession.board)
		refreshBuyQuotes(target, targetSession.board)
		target:SetAttribute("BuyTier", targetSession.board.buyTier)
		action:FireClient(player, "Wiped " .. target.Name .. "'s progress.", false, "AdminResult")
		return
	end
	if command == "Recycle" or command == "RecycleWeakest" then
		local now = os.clock()
		if now - (session.lastRecycle or -math.huge) < 0.3 then return end
		session.lastRecycle = now
		if command == "RecycleWeakest" then
			local weakestYield = math.huge
			for index = 1, Board.capacity do
				local tier = session.board.slots[index]
				local form = tier and Board.tiers[tier]
				if form and form.shards < weakestYield then
					quantity = index
					quotedPrice = tier
					weakestYield = form.shards
				end
			end
		end
		local changed, refund, label = Board.recycle(session.board, quantity, quotedPrice)
		if not changed then
			refreshRecycle(player, session)
			action:FireClient(player, refund, false, "RecycleStatus", "Error")
			return
		end
		for index in changed do renderSlot(session, index) end
		Map.updateMerge(session.plot, session.board.slots, #Board.tiers)
		refreshBuyQuotes(player, session.board)
		refreshSale(player, session)
		action:FireClient(player, "Recycled " .. label .. " for $" .. Currency.format(refund), false, "RecycleStatus", "Sell")
		return
	end
	if command == "OpenChest" or command == "DiscardChest" then
		local board = session.board
		local now = os.clock()
		if #board.chests == 0 or quantity ~= session.chestRevision or now - (session.lastChestAction or -math.huge) < 0.3 then return end
		session.lastChestAction = now
		if command == "DiscardChest" then
			table.remove(board.chests, 1)
			session.chestRevision += 1
			player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
			action:FireClient(player, "Belt Chest discarded", false, nil, "Sell")
			return
		end
		local reward, changed, errorMessage = Board.openChest(board, dropRandom:NextInteger(1, 100))
		if not reward then
			action:FireClient(player, errorMessage, false, "ChestStatus", "Error")
			return
		end
		if changed then
			for index in changed do renderSlot(session, index) end
			refreshBuyQuotes(player, board)
			Map.updateMerge(session.plot, board.slots, #Board.tiers)
		end
		player:SetAttribute("Cash", board.cash)
		refreshIndex(player, board, {kind = "BoxUnlocked", tier = reward.tier})
		refreshRecycle(player, session)
		session.chestRevision += 1
		player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
		action:FireClient(player, "Chest reward: " .. reward.label, true, "ChestReward", "Chest")
		return
	end
	if command ~= "Buy" or os.clock() - session.lastBuy < 0.15 then return end
	session.lastBuy = os.clock()
	local changed, message, merged, mergeOrigins = Board.buy(session.board, quantity, quotedPrice)
	if changed then
		for _, index in changed do renderSlot(session, index) end
		if merged then
			playMergeEffects(player, session, mergeOrigins)
			OnboardingService.merged(player, session)
		else
			OnboardingService.bought(player, session)
		end
		refreshIndex(player, session.board)
		Map.updateMerge(session.plot, session.board.slots, #Board.tiers)
		player:SetAttribute("Cash", session.board.cash)
		refreshBuyQuotes(player, session.board)
		refreshRecycle(player, session)
	end
	action:FireClient(player, message, merged, nil, if not changed then "Error" elseif not merged then "Buy" else nil)
end)

local function isOnButton(position, button)
	local offset = button.CFrame:PointToObjectSpace(position)
	return math.abs(offset.X) <= button.Size.X / 2
		and math.abs(offset.Z) <= button.Size.Z / 2
		and offset.Y > 0 and offset.Y <= 5
end

local function animateButtonStep(button)
	if button:GetAttribute("StepAnimationPlaying") then return end
	button:SetAttribute("StepAnimationPlaying", true)
	local home = button.CFrame
	local baseColor = button:GetAttribute("StepBaseColor") or button.Color
	local glow = button:FindFirstChild("StepGlow")
	if not glow then
		glow = Instance.new("PointLight")
		glow.Name = "StepGlow"
		glow.Range = 8
		glow.Brightness = 0
		glow.Parent = button
	end
	glow.Color = baseColor:Lerp(Color3.new(1, 1, 1), 0.35)
	glow.Enabled = true
	TweenService:Create(button, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = home * CFrame.new(0, -0.16, 0),
		Color = baseColor:Lerp(Color3.new(1, 1, 1), 0.32),
	}):Play()
	TweenService:Create(glow, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 1,
	}):Play()
	task.delay(0.16, function()
		if not button.Parent then return end
		local up = TweenService:Create(button, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			CFrame = home,
			Color = button:GetAttribute("StepBaseColor") or baseColor,
		})
		up:Play()
		TweenService:Create(glow, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Brightness = 0,
		}):Play()
		up.Completed:Once(function()
			if glow.Parent then glow.Enabled = false end
			if button.Parent then button:SetAttribute("StepAnimationPlaying", false) end
		end)
	end)
end

local function updateInteractions(player, session, position)
	for _, button in session.plot.stepButtons do
		local onButton = position ~= nil and isOnButton(position, button)
		if onButton and not session.stepButtonStates[button] then
			animateButtonStep(button)
			if button ~= session.plot.merge then action:FireClient(player, nil, false, nil, "Step") end
		end
		session.stepButtonStates[button] = onButton
	end
	local onMerge = position ~= nil and isOnButton(position, session.plot.merge)
	if onMerge and not session.onMerge then
		local changed, count, mergeOrigins = Board.mergeAll(session.board)
		for index in changed do renderSlot(session, index) end
		if count > 0 then
			playMergeEffects(player, session, mergeOrigins)
			OnboardingService.merged(player, session)
			refreshIndex(player, session.board)
			refreshBuyQuotes(player, session.board)
			Map.updateMerge(session.plot, session.board.slots, #Board.tiers)
		end
		local message = if count == 1 then "Merged 1 group!"
			elseif count > 1 then "Merged " .. count .. " groups!"
			else Board.blockedMergeMessage(session.board) or "You need 3 matching units to merge"
		action:FireClient(player, message, count > 0, nil, if count == 0 then "Error" else nil)
	end
	session.onMerge = onMerge
	local sell = position and isOnButton(position,session.plot.sell)
	local claim = position and isOnButton(position,session.plot.claim)
	if sell and not session.onSell then
		local deposited = session.board.shards
		Board.deposit(session.board)
		if deposited > 0 then OnboardingService.deposited(player, session) end
		refreshSale(player,session)
		if deposited > 0 then
			action:FireClient(player, nil, false, "PlotSell", "Sell", nil, deposited, session.plot.sign.ShardQueue.Parent)
		end
	elseif claim and os.clock() >= session.nextClaimAt then
		animateButtonStep(session.plot.claim)
		local paid = session.board.ready
		Board.claim(session.board)
		if paid > 0 then OnboardingService.claimed(player, session) end
		refreshSale(player,session)
		if paid > 0 then
			action:FireClient(player, nil, false, "PlotClaim", "Claim", nil, paid, session.plot.sign.Claimable.Parent)
		end
		session.nextClaimAt = os.clock() + 1
	end
	session.onSell = sell

	local onUpgrade = position ~= nil and isOnButton(position, session.plot.upgrades)
	if onUpgrade and not session.onUpgrade then
		local board = session.board
		local upgraded, message = Board.upgradeSellSpeed(board)
		if upgraded then
			Map.updateUpgrade(session.plot, Board.upgradeGain(board), Board.upgradeCost(board))
			refreshSale(player, session)
		end
		action:FireClient(player, message, false, if upgraded then "PlotUpgrade" else nil, if upgraded then "Upgrade" else "Error",
			nil, nil, if upgraded then session.plot.sign.Selling.Parent else nil)
	end
	session.onUpgrade = onUpgrade

	local onBuyTier = position ~= nil and isOnButton(position, session.plot.buyTierButton)
	if onBuyTier and not session.onBuyTier then
		local board = session.board
		local upgraded, message = Board.upgradeBuyTier(board)
		if upgraded then
			OnboardingService.retire(player, session)
			player:SetAttribute("Cash", board.cash)
			player:SetAttribute("BuyTier", board.buyTier)
			refreshBuyQuotes(player, board)
			refreshRecycle(player, session)
			Map.updateBuyTier(session.plot, Board.tiers[board.buyTier], Board.tiers[board.buyTier + 1])
		end
		action:FireClient(player, message, false, if upgraded then "PlotBuyTier" else nil, if upgraded then "Upgrade" else "Error")
	end
	session.onBuyTier = onBuyTier

	local autoClaim = position ~= nil and isOnButton(position, session.plot.AutoClaim)
	if autoClaim and not session.onAutoClaim and not session.autoClaim then offerPass(player, session, Passes.autoClaim) end
	session.onAutoClaim = autoClaim
	local multiplier = position ~= nil and isOnButton(position, session.plot.SellMultiplier)
	if multiplier and not session.onMultiplier then offerPass(player, session, Passes.multipliers[session.multiplierLevel + 1]) end
	session.onMultiplier = multiplier
end

afkRewardsRemote.OnServerEvent:Connect(function(player, command, noticeId)
	local session = sessions[player]
	if not session or not session.profile:IsActive() then return end
	local now = os.clock()
	if command == "Activity" and noticeId == nil and now - session.afkLastMessage >= 1 then
		session.afkLastMessage = now
		markAfkActive(player, session, now)
	elseif command == "Dismiss" and type(noticeId) == "string" and #noticeId == 36 then
		local state = session.profile.Data.afkRewards
		local visibleNotice = player:GetAttribute("AfkRewardNotice")
		if state.notice and state.notice.id == noticeId and visibleNotice then
			state.notice = nil
			player:SetAttribute("AfkRewardNotice", nil)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if not session then return end
	checkpointAfk(player, session, session.profile.Data.afkRewards.idle)
	session.afkSaveConnection:Disconnect()
	session.afkSavedConnection:Disconnect()
	LeaderboardService.record(player, session.board)
	sessions[player] = nil
	PlayerData.release(player, session.profile)
	session.characterConnection:Disconnect()
	session.loot:Destroy()
	session.plot.catcherStatus.Visible = false
	for _, pad in session.plot.pads do
		local character = pad:FindFirstChild("Character")
		if character then character:Destroy() end
	end
	for _, pad in session.plot.exclusivePads do
		local character = pad:FindFirstChild("Character")
		if character then character:Destroy() end
	end
	session.plot.owner = nil
	session.plot.model:SetAttribute("PlotOwnerUserId", nil)
	Map.updateSign(session.plot, 0, 0, 0)
	Map.updateMerge(session.plot, {}, #Board.tiers)
	session.autoClaim = false
	session.multiplierLevel = 0
	updatePassLabels(session)
	Map.updateBuyTier(session.plot, Board.tiers[1], Board.tiers[2])
end)

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do task.spawn(join, player) end
LeaderboardService.start(workspace, plots, sessions)

local visualClock = 0
while true do
	local elapsed = task.wait(0.05)
	local now = os.clock()
	for player, session in sessions do
		if not session.profile:IsActive() then continue end
		local board = session.board
		if board.queued > 0 then
			session.saleClock += elapsed
			local seconds = math.floor(session.saleClock)
			if seconds > 0 then
				Board.convert(board, seconds, sellMultiplier(session), player.MembershipType == Enum.MembershipType.Premium)
				if session.autoClaim then
					local paid = board.ready > 0
					Board.claim(board)
					if paid then OnboardingService.claimed(player, session) end
				end
				session.saleClock = if board.queued == 0 then 0 else session.saleClock - seconds
				refreshSale(player,session)
			end
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local position = if root and humanoid and humanoid.Health > 0 then root.Position else nil
		updateAfk(player, session, now, position)
		local pickupPosition = position
		local collected, chests, pickups = ShardPhysics.step(session.shardPhysics, elapsed, pickupPosition, Board.chest.pendingLimit - #board.chests, session.autoCollect)
		if #chests > 0 then
			for _, tier in chests do table.insert(board.chests, tier) end
			session.chestRevision += 1
			player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
			action:FireClient(player, nil, false, nil, "Chest")
		end
		if #pickups > 0 then dropVisuals:FireClient(player, "Pickup", pickups) end
		if collected > 0 then
			local firstPickup = session.board.shards == 0
			Board.creditShards(board, collected)
			player:SetAttribute("Shards", session.board.shards)
			local guided = OnboardingService.collected(player, session)
			if firstPickup and not guided then action:FireClient(player, "Step on red to start selling", false) end
		end
		updateInteractions(player, session, position)
		if not session.profile.Data.afkRewards.idle then
			for index, due in session.nextDrop do
				if now >= due and dropShard(session, index) then
					session.nextDrop[index] = now + dropRandom:NextNumber(4.5, 5.5)
				end
			end
		end
		local full = ShardPhysics.isFull(session.shardPhysics, session.autoCollect)
		if full ~= session.full then
			session.full = full
			session.plot.catcherStatus.Visible = full
		end
	end
	visualClock += elapsed
	if visualClock >= 0.2 then
		visualClock %= 0.2
		local snapshot = {}
		for owner, session in sessions do
			for _, drop in session.shardPhysics.drops do
				table.insert(snapshot, {key = tostring(owner.UserId) .. ":" .. tostring(drop.id), position = drop.position,
					color = drop.color, chest = drop.chestTier ~= nil, spin = drop.spin})
			end
		end
		local sources = if #dropSources > 0 then dropSources else nil
		dropVisuals:FireAllClients("Snapshot", snapshot, workspace:GetServerTimeNow(), sources)
		table.clear(dropSources)
	end
end
