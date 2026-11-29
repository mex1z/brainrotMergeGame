local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Board = require(ReplicatedStorage.Shared.Board)
local Map = require(script.TycoonMap)
local Passes = require(script.Passes)
local ShardPhysics = require(script.ShardPhysics)
local templates = ServerStorage:WaitForChild("Characters")
local sessions = {}
local dropRandom = Random.new()
local plots = Map.load(workspace, Board.capacity)
for _, plot in plots do
	Map.updateBuyTier(plot, Board.tiers[1], Board.tiers[2])
end

local action = Instance.new("RemoteEvent")
action.Name = "BoardAction"
action.Parent = ReplicatedStorage

local function addNameplate(unit, pad, extent, form)
	local badge = Instance.new("BillboardGui")
	badge.Name = "BrainrotNameplate"
	badge.Adornee = pad
	badge.StudsOffsetWorldSpace = Vector3.new(0, pad.Size.Y / 2 + extent.Y + 1.6, 0)
	badge.Size = UDim2.fromScale(4.85, 2.55)
	badge.MaxDistance = 52
	badge.Parent = unit

	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundColor3 = Color3.fromRGB(23, 49, 43)
	panel.BackgroundTransparency = 0.1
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
		label.Text = value
		label.Parent = panel
	end
	line(form.label, 0.04, 0.24, Color3.fromRGB(255, 243, 211))
	line("TIER " .. form.tier, 0.29, 0.19, Color3.fromRGB(165, 234, 205))
	line(string.rep(utf8.char(0x2605), form.stars), 0.48, 0.24, Color3.fromRGB(255, 200, 89))
	local unitLabel = if form.shards == 1 then " shard" else " shards"
	line(form.shards .. unitLabel .. " / " .. Board.dropInterval .. "s", 0.74, 0.21, Color3.fromRGB(218, 250, 149))
end

local function renderSlot(session, index)
	local pad = session.plot.pads[index]
	local old = pad:FindFirstChild("Character")
	if old then old:Destroy() end
	local tier = session.board.slots[index]
	session.nextDrop[index] = nil
	if not tier then return end
	local form = Board.tiers[tier]
	local unit = templates[form.name]:Clone()
	unit.Name = "Character"
	for _, item in unit:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
		end
	end
	local _, size = unit:GetBoundingBox()
	local maxSize = if tier == 1 then 5.2 else 5.8
	unit:ScaleTo(unit:GetScale() * math.min(maxSize / math.max(size.X, size.Y, size.Z), (pad.Size.X - 0.25) / math.max(size.X, size.Z)))
	unit:PivotTo(pad.CFrame * CFrame.Angles(0, math.pi, 0))
	local bounds, extent = unit:GetBoundingBox()
	local center = pad.Position + Vector3.new(0, (pad.Size.Y + extent.Y) / 2, 0)
	unit:PivotTo(unit:GetPivot() + (center - bounds.Position))
	addNameplate(unit, pad, extent, form)
	unit.Parent = pad
	session.nextDrop[index] = os.clock() + Board.dropInterval
end

local function dropShard(session, index)
	local tier = Board.tiers[session.board.slots[index]]
	local color = if tier.shards > 1 then Color3.fromRGB(255, 197, 82) else Color3.fromRGB(141, 249, 117)
	if not ShardPhysics.add(session.shardPhysics, index, tier.shards, color) then return false end
	if dropRandom:NextNumber() < Board.chest.chance then
		ShardPhysics.add(session.shardPhysics, index, 0, Board.chest.boxes[tier.tier].color, tier.tier)
	end
	return true
end

local function refreshSale(player, session)
	local board = session.board
	for key, value in {Cash=board.cash, Shards=board.shards, Queued=board.queued, ReadyCash=board.ready, SellRate=board.sellRate} do
		player:SetAttribute(key,value)
	end
	Map.updateSign(session.plot, board.sellRate, board.ready)
end

local function refreshBuyQuotes(player, board)
	for _, quantity in Board.buyQuantities do
		player:SetAttribute("BuyCount" .. quantity, Board.quoteBuy(board, quantity))
	end
end

local function updatePassLabels(session)
	local plot = session.plot
	plot.AutoClaimLabel.Text = if session.autoClaim then "Auto-claim\nOwned" else "Auto-claim\n30 Robux"
	local nextPass = Passes.multipliers[session.multiplierLevel + 1]
	plot.SellMultiplierLabel.Text = if nextPass
		then nextPass.multiplier .. "× sell\n" .. nextPass.price .. " Robux"
		else "100× sell\nOwned"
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
	if sessions[player] ~= session then return end
	if not success then
		action:FireClient(player, "Could not check pass ownership. Rejoin to retry.", false)
		return
	end
	session.autoClaim = session.autoClaim or auto
	session.multiplierLevel = math.max(session.multiplierLevel, level)
	session.passesLoaded = true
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
	if passId == Passes.autoClaim.id and passId > 0 then session.autoClaim = true end
	for index, pass in Passes.multipliers do
		if pass.id == passId and passId > 0 then session.multiplierLevel = math.max(session.multiplierLevel, index) end
	end
	updatePassLabels(session)
end)

local function join(player)
	if sessions[player] then return end
	local plot
	for _, candidate in plots do
		if not candidate.owner then
			plot = candidate
			break
		end
	end
	if not plot then
		player:Kick("All eight tycoon plots are occupied.")
		return
	end
	plot.owner = player
	player.RespawnLocation = plot.spawn
	local loot = Instance.new("Folder")
	loot.Name = "Drops"
	loot.Parent = plot.model
	local session = {
		plot = plot, board = Board.new(), loot = loot, shardPhysics = ShardPhysics.new(plot, loot),
		nextDrop = {},
		lastBuy = -math.huge, lastUpgrade = -math.huge, onMerge = false,
	}
	sessions[player] = session
	session.saleClock = 0
	session.chestRevision = 0
	session.autoClaim = false
	session.multiplierLevel = 0
	updatePassLabels(session)
	task.spawn(loadPasses, player, session)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Sell Speed"
	prompt.RequiresLineOfSight = false
	prompt.ActionText = "+1 shard/s   $" .. Board.upgradeCost(session.board)
	prompt.Parent = plot.upgrades
	session.upgradePrompt = prompt
	prompt.Triggered:Connect(function(visitor)
		if visitor ~= player or sessions[player] ~= session then return end
		local now = os.clock()
		if now - session.lastUpgrade < 0.25 then return end
		session.lastUpgrade = now
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0
			or (root.Position - plot.upgrades.Position).Magnitude > prompt.MaxActivationDistance + 2 then return end
		local board = session.board
		local cost = Board.upgradeCost(board)
		if board.cash < cost then
			action:FireClient(player, "Need $" .. (cost - board.cash) .. " more for Sell Speed", false)
			return
		end
		board.cash -= cost
		board.sellRate += 1
		prompt.ActionText = "+1 shard/s   $" .. Board.upgradeCost(board)
		refreshSale(player, session)
		action:FireClient(player, "Sell speed upgraded!", false)
	end)
	refreshSale(player,session)
	renderSlot(session, 1)
	player:SetAttribute("Cash", session.board.cash)
	player:SetAttribute("Shards", session.board.shards)
	player:SetAttribute("PlotName", plot.vacantLabel)
	player:SetAttribute("BuyTier", session.board.buyTier)
	player:SetAttribute("ChestQueue", "")
	refreshBuyQuotes(player, session.board)

	local function placeCharacter(character)
		if not character:WaitForChild("HumanoidRootPart", 10) then return end
		if sessions[player] ~= session or player.Character ~= character then return end
		session.onMerge, session.onSell, session.onClaim, session.onBuyTier = false, false, false, false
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

action.OnServerEvent:Connect(function(player, command, quantity, quotedPrice)
	local session = sessions[player]
	if not session then return end
	if command == "OpenChest" or command == "DiscardChest" then
		local board = session.board
		local now = os.clock()
		if #board.chests == 0 or quantity ~= session.chestRevision or now - (session.lastChestAction or -math.huge) < 0.3 then return end
		session.lastChestAction = now
		if command == "DiscardChest" then
			table.remove(board.chests, 1)
			session.chestRevision += 1
			player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
			action:FireClient(player, "Belt Chest discarded", false)
			return
		end
		local reward, slot, errorMessage = Board.openChest(board, dropRandom:NextInteger(1, 100))
		if not reward then
			action:FireClient(player, errorMessage, false, "ChestStatus")
			return
		end
		if slot then
			renderSlot(session, slot)
			refreshBuyQuotes(player, board)
		end
		player:SetAttribute("Cash", board.cash)
		session.chestRevision += 1
		player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
		action:FireClient(player, "Chest reward: " .. reward.label, true, "ChestReward")
		return
	end
	if command ~= "Buy" or os.clock() - session.lastBuy < 0.15 then return end
	session.lastBuy = os.clock()
	local changed, message, merged = Board.buy(session.board, quantity, quotedPrice)
	if changed then
		for _, index in changed do renderSlot(session, index) end
		player:SetAttribute("Cash", session.board.cash)
		refreshBuyQuotes(player, session.board)
	end
	action:FireClient(player, message, merged)
end)

local function isOnButton(position, button)
	local offset = button.CFrame:PointToObjectSpace(position)
	return math.abs(offset.X) <= button.Size.X / 2
		and math.abs(offset.Z) <= button.Size.Z / 2
		and offset.Y > 0 and offset.Y <= 5
end

local function updateInteractions(player, session, position)
	local onMerge = position ~= nil and isOnButton(position, session.plot.merge)
	if onMerge and not session.onMerge then
		local changed, count = Board.mergeAll(session.board)
		for index in changed do renderSlot(session, index) end
		if count > 0 then refreshBuyQuotes(player, session.board) end
		local message = if count == 1 then "Merged 1 group!"
			elseif count > 1 then "Merged " .. count .. " groups!"
			else "You need 3 matching units to merge"
		action:FireClient(player, message, count > 0)
	end
	session.onMerge = onMerge
	local sell = position and isOnButton(position,session.plot.sell)
	local claim = position and isOnButton(position,session.plot.claim)
	if sell and not session.onSell then
		Board.deposit(session.board)
		refreshSale(player,session)
	elseif claim and not session.onClaim then
		Board.claim(session.board)
		refreshSale(player,session)
	end
	session.onSell, session.onClaim = sell, claim

	local onBuyTier = position ~= nil and isOnButton(position, session.plot.buyTierButton)
	if onBuyTier and not session.onBuyTier then
		local board = session.board
		local upgraded, message = Board.upgradeBuyTier(board)
		if upgraded then
			player:SetAttribute("Cash", board.cash)
			player:SetAttribute("BuyTier", board.buyTier)
			refreshBuyQuotes(player, board)
			Map.updateBuyTier(session.plot, Board.tiers[board.buyTier], Board.tiers[board.buyTier + 1])
		end
		action:FireClient(player, message, false)
	end
	session.onBuyTier = onBuyTier

	local autoClaim = position ~= nil and isOnButton(position, session.plot.AutoClaim)
	if autoClaim and not session.onAutoClaim and not session.autoClaim then offerPass(player, session, Passes.autoClaim) end
	session.onAutoClaim = autoClaim
	local multiplier = position ~= nil and isOnButton(position, session.plot.SellMultiplier)
	if multiplier and not session.onMultiplier then offerPass(player, session, Passes.multipliers[session.multiplierLevel + 1]) end
	session.onMultiplier = multiplier
end

Players.PlayerRemoving:Connect(function(player)
	local session = sessions[player]
	if not session then return end
	sessions[player] = nil
	session.characterConnection:Disconnect()
	session.upgradePrompt:Destroy()
	session.loot:Destroy()
	session.plot.catcherStatus.Visible = false
	for _, pad in session.plot.pads do
		local character = pad:FindFirstChild("Character")
		if character then character:Destroy() end
	end
	session.plot.owner = nil
	Map.updateSign(session.plot, 0, 0)
	session.autoClaim = false
	session.multiplierLevel = 0
	updatePassLabels(session)
	Map.updateBuyTier(session.plot, Board.tiers[1], Board.tiers[2])
end)

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do join(player) end

while true do
	local elapsed = task.wait(0.05)
	local now = os.clock()
	for player, session in sessions do
		local board = session.board
		if board.queued > 0 then
			session.saleClock += elapsed
			local seconds = math.floor(session.saleClock)
			if seconds > 0 then
				local pass = Passes.multipliers[session.multiplierLevel]
				Board.convert(board, seconds, if pass then pass.multiplier else 1)
				if session.autoClaim then Board.claim(board) end
				session.saleClock = if board.queued == 0 then 0 else session.saleClock - seconds
				refreshSale(player,session)
			end
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local position = if root and humanoid and humanoid.Health > 0 then root.Position else nil
		local pickupPosition = if position and isOnButton(position, session.plot.tray) then position else nil
		local collected, chests = ShardPhysics.step(session.shardPhysics, elapsed, pickupPosition, Board.chest.pendingLimit - #board.chests)
		if #chests > 0 then
			for _, tier in chests do table.insert(board.chests, tier) end
			session.chestRevision += 1
			player:SetAttribute("ChestQueue", tostring(session.chestRevision) .. ":" .. table.concat(board.chests, ","))
		end
		if collected > 0 then
			local firstPickup = session.board.shards == 0
			session.board.shards += collected
			player:SetAttribute("Shards", session.board.shards)
			if firstPickup then action:FireClient(player, "Step on red to start selling", false) end
		end
		updateInteractions(player, session, position)
		for index, due in session.nextDrop do
			if now >= due and dropShard(session, index) then
				session.nextDrop[index] = now + Board.dropInterval
			end
		end
		local full = #session.shardPhysics.drops >= ShardPhysics.capacity
		if full ~= session.full then
			session.full = full
			session.plot.catcherStatus.Visible = full
		end
	end
end
