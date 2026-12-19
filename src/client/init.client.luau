local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local uiModules = script:WaitForChild("UI")
local shared = ReplicatedStorage:WaitForChild("Shared")
local modules = shared:WaitForChild("Modules")

require(uiModules:WaitForChild("Admin"))

local player = Players.LocalPlayer
local Board = require(modules:WaitForChild("Board"))
local Currency = require(modules:WaitForChild("Currency"))
local Hud = require(uiModules:WaitForChild("Hud"))
local GameSfx = require(uiModules:WaitForChild("GameSfx"))
local BuyControl = require(uiModules:WaitForChild("BuyControl"))
local Index = require(uiModules:WaitForChild("Index"))
local PackOpening = require(uiModules:WaitForChild("PackOpening"))
local Shop = require(uiModules:WaitForChild("Shop"))
Index.create()
local action = shared:WaitForChild("Remotes"):WaitForChild("BoardAction")
local ui = Hud.create()
ui.gui.Parent = player:WaitForChild("PlayerGui")
GameSfx.watchHud(ui.gui.Parent)
PackOpening.create(ui.gui.Parent)
task.spawn(Shop.create, ui.gui, ui.shopToggle, ui.backpackToggle, ui.cashPlus)
ui.premium.Visible = player.MembershipType ~= Enum.MembershipType.Premium
player:GetPropertyChangedSignal("MembershipType"):Connect(function()
	ui.premium.Visible = player.MembershipType ~= Enum.MembershipType.Premium
end)
ui.premium.Activated:Connect(function()
	MarketplaceService:PromptPremiumPurchase(player)
end)

local animation
local quantity = 1
local quotedPrice = 0
local chestCount = 0
local chestNotice
local chestTier
local chestRevision = 0
local chestErrorSequence = 0
local recycleAvailable
local recycleData

local function refresh()
	local cash = player:GetAttribute("Cash") or 0
	local shards = player:GetAttribute("Shards") or 0
	local buyTier = Board.tiers[player:GetAttribute("BuyTier") or 1]
	local count = player:GetAttribute("BuyCount" .. quantity) or 0
	quotedPrice = count * buyTier.buyPrice
	BuyControl.update(ui.purchase, buyTier, quantity, count, "$" .. Currency.format(quotedPrice), cash >= quotedPrice)
	ui.purchase.buy:SetAttribute("SuppressTapSound", count > 0 and cash < quotedPrice)
	ui.cash.Text = "$" .. Currency.format(cash)
	local chest = chestTier and Board.chest.boxes[chestTier]
	if chest then Hud.setChest(ui.chest, chest, chestTier) end
	ui.chest.status.Text = chestNotice or (if chest and cash < chest.price
		then "Need $" .. Currency.format(chest.price - cash) .. " more to unlock"
		else "Keep one pad free for your reward.")
	ui.chest.status.TextColor3 = if chestNotice or (chest and cash < chest.price)
		then Color3.fromRGB(255, 130, 116) else Color3.fromRGB(173, 187, 211)
	local canUnlock = chest ~= nil and cash >= chest.price and chestCount > 0
	ui.chest.unlock.Active = chest ~= nil and chestCount > 0
	ui.chest.unlock.Interactable = chest ~= nil and chestCount > 0
	ui.chest.unlock.AutoButtonColor = canUnlock
	ui.chest.unlockLabel.TextTransparency = if canUnlock then 0 else 0.4
	ui.chest.unlock:SetAttribute("SuppressTapSound", not canUnlock)
	ui.shards.Text = Currency.format(shards)
end

for _, attribute in {"Cash", "Shards", "BuyTier"} do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		if attribute == "Cash" then chestNotice = nil end
		refresh()
	end)
end
refresh()

local function refreshRecycle()
	local available = player:GetAttribute("RecycleAvailable") == true
	local raw = player:GetAttribute("RecycleOptions") or ""
	if available == recycleAvailable and raw == recycleData then return end
	recycleAvailable, recycleData = available, raw
	local options = {}
	for slotText, tierText in string.gmatch(raw, "(%d+):(%d+)") do
		local slot, tier = tonumber(slotText), tonumber(tierText)
		local form = Board.tiers[tier]
		if form then
			table.insert(options, {
				slot = slot,
				tier = tier,
				label = form.label,
				refund = math.max(1, math.floor(form.buyPrice * 0.5)),
			})
		end
	end
	Hud.updateRecycle(ui.recycle, available, options, tostring(available) .. ":" .. raw)
	for index, row in ui.recycle.rows do
		local option = options[index]
		row.Activated:Connect(function()
			Hud.selectRecycle(ui.recycle, option)
		end)
	end
end

player:GetAttributeChangedSignal("RecycleAvailable"):Connect(refreshRecycle)
player:GetAttributeChangedSignal("RecycleOptions"):Connect(refreshRecycle)
refreshRecycle()

--[[ Shows the Lucky Box toggle when there are boxes waiting and the panel is closed. ]]
local function refreshChestBadge()
	ui.chest.badge.Visible = chestCount > 0 and not ui.chest.overlay.Visible
end

local function refreshChests()
	local raw = player:GetAttribute("ChestQueue") or ""
	local revision, list = raw:match("^(%d+):(.*)$")
	local queue = {}
	if list then
		for tier in string.gmatch(list, "%d+") do table.insert(queue, tonumber(tier)) end
	end
	local count = #queue
	if count ~= chestCount or queue[1] ~= chestTier then chestNotice = nil end
	if count > chestCount then ui.chest.overlay.Visible = true end
	if count == 0 then ui.chest.overlay.Visible = false end
	chestRevision = tonumber(revision) or 0
	chestCount, chestTier = count, queue[1]
	refreshChestBadge()
	ui.chest.count.Text = tostring(count)
	refresh()
end
player:GetAttributeChangedSignal("ChestQueue"):Connect(refreshChests)
ui.chest.overlay:GetPropertyChangedSignal("Visible"):Connect(refreshChestBadge)
refreshChests()

ui.chest.badge.Activated:Connect(function() ui.chest.overlay.Visible = chestCount > 0 end)
local function closeChest() ui.chest.overlay.Visible = false end
ui.chest.close.Activated:Connect(closeChest)
ui.chest.unlock.Activated:Connect(function()
	if ui.chest.unlock.Active then action:FireServer("OpenChest", chestRevision) end
end)
ui.chest.discard.Activated:Connect(function()
	if chestCount > 0 then action:FireServer("DiscardChest", chestRevision) end
end)

ui.recycle.open.Activated:Connect(function()
	ui.chest.overlay.Visible = false
	ui.recycle.overlay.Visible = player:GetAttribute("RecycleAvailable") == true
end)
ui.recycle.close.Activated:Connect(function()
	ui.recycle.overlay.Visible = false
end)
ui.recycle.confirm.Activated:Connect(function()
	local option = ui.recycle.selection
	if option and ui.recycle.confirm.Active then
		action:FireServer("Recycle", option.slot, option.tier)
	end
end)

for _, amount in Board.buyQuantities do
	player:GetAttributeChangedSignal("BuyCount" .. amount):Connect(refresh)
end
local quantityIndex = 1
ui.purchase.toggle.Activated:Connect(function()
	quantityIndex = quantityIndex % #Board.buyQuantities + 1
	quantity = Board.buyQuantities[quantityIndex]
	refresh()
end)
ui.purchase.buy.Activated:Connect(function()
	if ui.purchase.buy.Interactable then action:FireServer("Buy", quantity, quotedPrice) end
end)

local messageId = 0
action.OnClientEvent:Connect(function(message, merged, event, cue)
	if cue then GameSfx.play(cue) end
	if event == "ChestStatus" then
		chestNotice = message
		refresh()
		chestErrorSequence += 1
		local currentSequence = chestErrorSequence
		ui.chest.unlock.BackgroundColor3 = Color3.fromRGB(255, 100, 90)
		task.delay(0.35, function()
			if currentSequence ~= chestErrorSequence or not ui.chest.unlock.Parent then return end
			TweenService:Create(ui.chest.unlock, TweenInfo.new(0.25), { BackgroundColor3 = Color3.fromRGB(184, 243, 109) }):Play()
		end)
		return
	end
	if event == "ChestReward" then
		if chestCount > 0 then chestNotice = message end
		refresh()
		return
	end
	if typeof(message) == "string" and message ~= "" then
		ui.notice.Text = message
		ui.notice.Visible = true
		messageId += 1
		local currentId = messageId
		task.delay(4, function()
			if currentId == messageId and ui.notice.Parent then ui.notice.Visible = false end
		end)
	end
	if merged then
		if animation then animation:Cancel() end
		ui.flare.Size = UDim2.fromOffset(35, 35)
		ui.flare.ImageTransparency = 0.35
		animation = TweenService:Create(ui.flare, TweenInfo.new(0.45), {
			Size = UDim2.fromOffset(140, 140), ImageTransparency = 1,
		})
		animation:Play()
	end
end)
