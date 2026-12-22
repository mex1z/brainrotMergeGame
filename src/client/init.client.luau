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
local MergeVisuals = require(script:WaitForChild("Controllers"):WaitForChild("MergeVisuals"))
local PlotFeedback = require(uiModules:WaitForChild("PlotFeedback"))
local BuyControl = require(uiModules:WaitForChild("BuyControl"))
local Index = require(uiModules:WaitForChild("Index"))
local PackOpening = require(uiModules:WaitForChild("PackOpening"))
local Shop = require(uiModules:WaitForChild("Shop"))
local Settings = require(uiModules:WaitForChild("Settings"))
local DailyRewardsWindow = require(uiModules:WaitForChild("DailyRewardsWindow"))
local AfkRewardsWindow = require(uiModules:WaitForChild("AfkRewardsWindow"))
Index.create()
local remotes = shared:WaitForChild("Remotes")
local action = remotes:WaitForChild("BoardAction")
local ui = Hud.create()
ui.gui.Parent = player:WaitForChild("PlayerGui")
task.spawn(function()
	local Onboarding = require(uiModules:WaitForChild("Onboarding"))
	local remote = remotes:WaitForChild("Onboarding")
	if ui.gui.Parent then
		Onboarding.create(player, ui, remote)
	end
end)
Settings.create(ui.gui.Parent)
DailyRewardsWindow.create(ui.gui.Parent)
AfkRewardsWindow.create(ui.gui.Parent)
GameSfx.watchHud(ui.gui.Parent)
PackOpening.create(ui.gui.Parent)
task.spawn(Shop.create, ui.gui, ui.shopToggle, ui.backpackToggle, ui.cashPlus)
ui.premium.Visible = player.MembershipType ~= Enum.MembershipType.Premium
player:GetPropertyChangedSignal("MembershipType"):Connect(function()
	ui.premium.Visible = player.MembershipType ~= Enum.MembershipType.Premium
end)
ui.premium.Activated:Connect(function()
	MarketplaceService:PromptRobloxSubscriptionPurchase(player)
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

local function refresh()
	local cash = player:GetAttribute("Cash") or 0
	local shards = player:GetAttribute("Shards") or 0
	local buyTier = Board.tiers[player:GetAttribute("BuyTier") or 1]
	local count = player:GetAttribute("BuyCount" .. quantity) or 0
	quotedPrice = count * buyTier.buyPrice
	BuyControl.update(ui.purchase, buyTier, quantity, count, "$" .. Currency.format(quotedPrice), cash >= quotedPrice)
	if count == 0 and player:GetAttribute("RecycleAvailable") == true then
		ui.purchase.buy.Active = true
		ui.purchase.buy.Interactable = true
		ui.purchase.buy.Selectable = true
	end
	ui.purchase.buy:SetAttribute("SuppressTapSound", count > 0 and cash < quotedPrice)
	ui.cash.Text = "$" .. Currency.format(cash)
	local chest = chestTier and Board.chest.boxes[chestTier]
	if chest then
		Hud.setChest(ui.chest, chest, chestTier)
	end
	ui.chest.status.Text = chestNotice
		or (
			if chest and cash < chest.price
				then "Need $" .. Currency.format(chest.price - cash) .. " more to unlock"
				else ""
		)
	ui.chest.status.TextColor3 = if chestNotice or (chest and cash < chest.price)
		then Color3.fromRGB(255, 130, 116)
		else Color3.fromRGB(173, 187, 211)
	local canUnlock = chest ~= nil and cash >= chest.price and chestCount > 0
	ui.chest.unlock.Active = canUnlock
	ui.chest.unlock.Interactable = canUnlock
	ui.chest.unlock.Selectable = canUnlock
	ui.chest.unlock.AutoButtonColor = canUnlock
	ui.chest.unlockShade.Visible = not canUnlock
	ui.chest.unlock:SetAttribute("SuppressTapSound", not canUnlock)
	ui.shards.Text = Currency.format(shards)
end

for _, attribute in { "Cash", "Shards", "BuyTier" } do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		if attribute == "Cash" then
			chestNotice = nil
		end
		refresh()
	end)
end
refresh()

local function refreshRecycle()
	local available = player:GetAttribute("RecycleAvailable") == true
	if available == recycleAvailable then
		return
	end
	recycleAvailable = available
	Hud.updateRecycle(ui.recycle, available)
	refresh()
end

player:GetAttributeChangedSignal("RecycleAvailable"):Connect(refreshRecycle)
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
		for tier in string.gmatch(list, "%d+") do
			table.insert(queue, tonumber(tier))
		end
	end
	local count = #queue
	if count ~= chestCount or queue[1] ~= chestTier then
		chestNotice = nil
	end
	if count > chestCount then
		ui.chest.overlay.Visible = true
	end
	if count == 0 then
		ui.chest.overlay.Visible = false
	end
	chestRevision = tonumber(revision) or 0
	chestCount, chestTier = count, queue[1]
	refreshChestBadge()
	ui.chest.count.Text = tostring(count)
	refresh()
end
player:GetAttributeChangedSignal("ChestQueue"):Connect(refreshChests)
ui.chest.overlay:GetPropertyChangedSignal("Visible"):Connect(refreshChestBadge)
refreshChests()

ui.chest.badge.Activated:Connect(function()
	ui.chest.overlay.Visible = chestCount > 0
end)
local function closeChest()
	ui.chest.overlay.Visible = false
end
ui.chest.close.Activated:Connect(closeChest)
ui.chest.unlock.Activated:Connect(function()
	if ui.chest.unlock.Active then
		action:FireServer("OpenChest", chestRevision)
	end
end)
ui.chest.discard.Activated:Connect(function()
	if chestCount > 0 then
		action:FireServer("DiscardChest", chestRevision)
	end
end)

ui.recycle.close.Activated:Connect(function()
	ui.recycle.overlay.Visible = false
end)
ui.recycle.confirm.Activated:Connect(function()
	if player:GetAttribute("RecycleAvailable") == true and ui.recycle.confirm.Interactable then
		ui.recycle.confirm.Interactable = false
		action:FireServer("RecycleWeakest")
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
	if not ui.purchase.buy.Interactable then
		return
	end
	if (player:GetAttribute("BuyCount" .. quantity) or 0) == 0 and player:GetAttribute("RecycleAvailable") == true then
		ui.recycle.overlay.Visible = true
	else
		action:FireServer("Buy", quantity, quotedPrice)
	end
end)

local messageId = 0
action.OnClientEvent:Connect(function(message, merged, event, cue, mergeEffects, amount, readout)
	if cue then
		GameSfx.play(cue)
	end
	if mergeEffects then
		MergeVisuals.play(mergeEffects)
	end
	PlotFeedback.play(ui, event, amount, readout)
	if event == "RecycleStatus" then
		ui.recycle.confirm.Interactable = player:GetAttribute("RecycleAvailable") == true
	end
	if event == "ChestStatus" then
		chestNotice = message
		refresh()
		chestErrorSequence += 1
		local currentSequence = chestErrorSequence
		ui.chest.unlock.BackgroundColor3 = Color3.fromRGB(255, 100, 90)
		task.delay(0.35, function()
			if currentSequence ~= chestErrorSequence or not ui.chest.unlock.Parent then
				return
			end
			TweenService:Create(ui.chest.unlock, TweenInfo.new(0.25), { BackgroundColor3 = Color3.new(1, 1, 1) }):Play()
		end)
		return
	end
	if event == "ChestReward" then
		if chestCount > 0 then
			chestNotice = message
		end
		refresh()
		return
	end
	if typeof(message) == "string" and message ~= "" then
		ui.notice.Text = message
		ui.notice.Visible = true
		messageId += 1
		local currentId = messageId
		task.delay(4, function()
			if currentId == messageId and ui.notice.Parent then
				ui.notice.Visible = false
			end
		end)
	end
	if merged then
		if animation then
			animation:Cancel()
		end
		ui.flare.Size = UDim2.fromOffset(35, 35)
		ui.flare.ImageTransparency = 0.35
		animation = TweenService:Create(ui.flare, TweenInfo.new(0.45), {
			Size = UDim2.fromOffset(140, 140),
			ImageTransparency = 1,
		})
		animation:Play()
	end
end)
