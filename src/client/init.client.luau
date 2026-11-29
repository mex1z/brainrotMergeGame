local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Board = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Board"))
local Hud = require(script:WaitForChild("Hud"))
local action = ReplicatedStorage:WaitForChild("BoardAction")
local ui = Hud.create(Board.buyQuantities, Board.chest)
ui.gui.Parent = player:WaitForChild("PlayerGui")

local notice
local animation
local quantity = 1
local quotedPrice = 0
local chestCount = 0
local chestNotice
local chestTier
local chestRevision = 0

local function refresh()
	local cash = player:GetAttribute("Cash") or 0
	local shards = player:GetAttribute("Shards") or 0
	local queued = player:GetAttribute("Queued") or 0
	local ready = player:GetAttribute("ReadyCash") or 0
	local rate = player:GetAttribute("SellRate") or 1
	local buyTier = Board.tiers[player:GetAttribute("BuyTier") or 1]
	local count = player:GetAttribute("BuyCount" .. quantity) or 0
	local batch = if count > 1 then " ×" .. count else ""
	quotedPrice = count * buyTier.buyPrice
	ui.buy.Text = if count > 0 then "Buy " .. buyTier.label .. batch .. "   $" .. quotedPrice else "Plot full"
	ui.buy.Active = count > 0
	ui.buy.AutoButtonColor = count > 0
	ui.cash.Text = "$" .. cash
	local chest = chestTier and Board.chest.boxes[chestTier]
	if chest then Hud.setChest(ui.chest, chest) end
	ui.chest.status.Text = chestNotice or (if chest and cash < chest.price
		then "Need $" .. (chest.price - cash) .. " more to unlock"
		else "Keep one pad free for a brainrot reward")
	local canUnlock = chest ~= nil and cash >= chest.price and chestCount > 0
	ui.chest.unlock.Active = canUnlock
	ui.chest.unlock.AutoButtonColor = canUnlock
	ui.chest.unlock.TextTransparency = if canUnlock then 0 else 0.4
	ui.shards.Text = tostring(shards)
	ui.selling.Text = string.format("Selling %d  ·  %d/s", queued, rate)
	ui.claim.Text = "Claim $" .. ready
	ui.hint.Text = notice or (if count > 0 and count < quantity then "Only " .. count .. " of " .. quantity .. " fit after auto-merging"
		elseif ready > 0 then "Step on green to claim your cash"
		elseif shards > 0 then "Step on red to sell your shards"
		elseif queued > 0 then "Your shards are selling"
		else "Walk over shards in the blue catcher")
end

for _, attribute in {"Cash", "Shards", "Queued", "ReadyCash", "SellRate", "BuyTier"} do
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
end
refresh()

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
	ui.chest.badge.Visible = count > 0
	ui.chest.badge.Text = "Boxes  (" .. count .. ")"
	refresh()
end
player:GetAttributeChangedSignal("ChestQueue"):Connect(refreshChests)
refreshChests()

ui.chest.badge.Activated:Connect(function() ui.chest.overlay.Visible = chestCount > 0 end)
local function closeChest() ui.chest.overlay.Visible = false end
ui.chest.close.Activated:Connect(closeChest)
ui.chest.scrim.Activated:Connect(closeChest)
ui.chest.unlock.Activated:Connect(function()
	if ui.chest.unlock.Active then action:FireServer("OpenChest", chestRevision) end
end)
ui.chest.discard.Activated:Connect(function()
	if chestCount > 0 then action:FireServer("DiscardChest", chestRevision) end
end)

for amount, choice in ui.choices do
	player:GetAttributeChangedSignal("BuyCount" .. amount):Connect(refresh)
	choice.Activated:Connect(function()
		quantity = amount
		Hud.selectQuantity(ui.choices, quantity)
		refresh()
	end)
end
Hud.selectQuantity(ui.choices, quantity)
ui.buy.Activated:Connect(function()
	if ui.buy.Active then action:FireServer("Buy", quantity, quotedPrice) end
end)

local messageId = 0
action.OnClientEvent:Connect(function(message, merged, event)
	if event == "ChestStatus" then
		chestNotice = message
		refresh()
		return
	end
	if event == "ChestReward" and chestCount > 0 then chestNotice = message end
	notice = message
	refresh()
	messageId += 1
	local currentId = messageId
	task.delay(4, function()
		if currentId == messageId then
			notice = nil
			refresh()
		end
	end)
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
