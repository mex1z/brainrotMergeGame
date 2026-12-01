local Icons = require(script.Parent.PackIcons)
local MenuWindows = require(script.Parent.MenuWindows)
local Currency = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("Currency"))

local Hud = {}
local night = Color3.fromRGB(19, 29, 48)
local panel = Color3.fromRGB(31, 45, 69)
local outline = Color3.fromRGB(74, 96, 132)
local ink = Color3.fromRGB(20, 38, 48)
local white = Color3.fromRGB(247, 250, 255)
local soft = Color3.fromRGB(177, 197, 222)
local gold = Color3.fromRGB(255, 213, 107)
local blue = Color3.fromRGB(146, 222, 255)
local lime = Color3.fromRGB(193, 245, 112)
local displayFont = Font.new("rbxasset://fonts/families/FredokaOne.json")

local function make(class, parent, name, size, position)
	local item = Instance.new(class)
	item.Name = name
	item.Size = size
	item.Position = position
	item.BorderSizePixel = 0
	item.BackgroundTransparency = 1
	item.Parent = parent
	return item
end

local function skin(item, color, radius, border)
	item.BackgroundColor3 = color
	item.BackgroundTransparency = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
	if border then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = border
		stroke.Thickness = 2
		stroke.Parent = item
	end
end

local function text(parent, name, value, size, position, pixels, color, rounded)
	local item = make("TextLabel", parent, name, size, position)
	item.Text = value
	item.TextSize = pixels
	item.TextColor3 = color
	item.TextXAlignment = Enum.TextXAlignment.Left
	if rounded then item.FontFace = displayFont else item.Font = Enum.Font.GothamBold end
	return item
end

local function button(parent, name, value, size, position, color, textColor)
	local item = make("TextButton", parent, name, size, position)
	item.Text = value
	item.TextSize = 20
	item.TextColor3 = textColor
	item.FontFace = displayFont
	skin(item, color, 13, night)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(198, 213, 227))
	gradient.Rotation = 90
	gradient.Parent = item
	return item
end

local function currency(parent, name, y, color)
	local card = make("Frame", parent, name, UDim2.fromOffset(160, 34), UDim2.fromOffset(0, y))
	Icons.draw(name, card, 30, UDim2.fromOffset(0, 2))
	local value = text(card, "Amount", "", UDim2.fromOffset(126, 30), UDim2.fromOffset(34, 2), 23, color, true)
	value.TextStrokeColor3 = night
	value.TextStrokeTransparency = 0
	value.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 23
	limit.Parent = value
	return value
end

local function chestPanel(root, leftRail, config)
	local violet = Color3.fromRGB(100, 69, 168)
	local badge = make("TextButton", leftRail, "PendingChests", UDim2.fromOffset(100, 50), UDim2.fromOffset(0, 106))
	badge.Text = ""
	local badgeFrame = make("Frame", badge, "IconFrame", UDim2.fromOffset(50, 50), UDim2.fromOffset(0, 0))
	skin(badgeFrame, violet, 10, night)
	local chestIcon = Icons.draw("Chest", badgeFrame, 36, UDim2.fromOffset(7, 7))
	Icons.hover(badge, chestIcon)
	local count = text(badge, "Count", "0", UDim2.fromOffset(45, 50), UDim2.fromOffset(57, 0), 24, white, true)
	count.Font = Enum.Font.LuckiestGuy
	count.TextStrokeColor3 = night
	count.TextStrokeTransparency = 0
	badge.Visible = false

	local overlay = make("Frame", root, "ChestOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 10
	overlay.Visible = false

	local window = make("Frame", overlay, "BeltChest", UDim2.fromOffset(350, 440), UDim2.new(1, -14, 0.5, 0))
	window.AnchorPoint = Vector2.new(1, 0.5)
	window.ZIndex = 1
	window.Active = true
	skin(window, night, 20, violet)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		scale.Scale = math.clamp(math.min((viewport.X - 28) / 350, (viewport.Y - 40) / 440), 0.1, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = make("Frame", window, "Header", UDim2.fromOffset(318, 71), UDim2.fromOffset(16, 15))
	skin(header, violet, 14)
	local seal = make("Frame", header, "ChestSeal", UDim2.fromOffset(46, 46), UDim2.fromOffset(12, 12))
	skin(seal, Color3.fromRGB(53, 36, 101), 9, gold)
	Icons.draw("Chest", seal, 40, UDim2.fromOffset(3, 3))
	local title = text(header, "Title", "", UDim2.fromOffset(186, 31), UDim2.fromOffset(72, 10), 22, white, true)
	title.TextScaled = true
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = 22
	titleLimit.Parent = title
	text(header, "Subtitle", "Unlock for one reward", UDim2.fromOffset(198, 20), UDim2.fromOffset(72, 43), 13, white)
	local close = button(header, "Close", "×", UDim2.fromOffset(34, 34), UDim2.fromOffset(273, 18), panel, white)
	Icons.close(close)

	local rows = {}
	for index = 1, 3 do
		local row = make("Frame", window, "Reward" .. index, UDim2.fromOffset(318, 46), UDim2.fromOffset(16, 97 + (index - 1) * 52))
		skin(row, panel, 10)
		local accent = ({white, blue, gold})[index] or white
		local name = text(row, "Reward", "", UDim2.fromOffset(213, 22), UDim2.fromOffset(12, 3), 16, accent, true)
		name.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 16
		limit.Parent = name
		local detail = text(row, "Detail", "", UDim2.fromOffset(213, 15), UDim2.fromOffset(12, 26), 11, soft)
		local odds = text(row, "Chance", "", UDim2.fromOffset(76, 46), UDim2.fromOffset(230, 0), 20, accent, true)
		odds.TextXAlignment = Enum.TextXAlignment.Right
		rows[index] = {name = name, detail = detail, odds = odds}
	end

	local status = text(window, "Status", "", UDim2.fromOffset(318, 34), UDim2.fromOffset(16, 291), 12, soft)
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Center
	local cost = text(window, "Cost", "", UDim2.fromOffset(318, 32), UDim2.fromOffset(16, 253), 18, gold, true)
	cost.TextXAlignment = Enum.TextXAlignment.Center
	cost.ZIndex = 2
	skin(cost, panel, 9)
	local unlock = button(window, "Unlock", "Unlock", UDim2.fromOffset(318, 44), UDim2.fromOffset(16, 327), lime, ink)
	local discard = button(window, "Discard", "Discard", UDim2.fromOffset(318, 44), UDim2.fromOffset(16, 380), Color3.fromRGB(204, 77, 48), white)
	return {badge = badge, count = count, overlay = overlay, close = close, status = status, unlock = unlock, discard = discard, title = title, header = header, rows = rows, cost = cost}
end

local function recyclePanel(root, leftRail)
	local amber = Color3.fromRGB(235, 143, 66)
	local open = button(leftRail, "RecycleOption", "Recycle brainrot", UDim2.fromOffset(192, 38), UDim2.fromOffset(0, 150), amber, white)
	open.TextSize = 16
	open.Visible = false
	local overlay = make("Frame", root, "RecycleOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 20
	overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.Visible = false
	local window = make("Frame", overlay, "RecycleWindow", UDim2.fromOffset(340, 430), UDim2.new(1, -14, 0.5, 0))
	window.AnchorPoint = Vector2.new(1, 0.5)
	window.Active = true
	skin(window, night, 18, amber)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		scale.Scale = math.clamp(math.min((viewport.X - 28) / 340, (viewport.Y - 40) / 430), 0.1, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local title = text(window, "Title", "Recycle a brainrot", UDim2.fromOffset(260, 35), UDim2.fromOffset(14, 12), 22, white, true)
	local close = button(window, "Close", "×", UDim2.fromOffset(34, 34), UDim2.fromOffset(292, 12), panel, white)
	Icons.close(close)
	local info = text(window, "Info", "Choose one to clear a pad and get 50% of its buy value back.", UDim2.fromOffset(312, 34), UDim2.fromOffset(14, 52), 12, soft)
	info.TextWrapped = true
	local list = make("ScrollingFrame", window, "BrainrotList", UDim2.fromOffset(312, 220), UDim2.fromOffset(14, 92))
	list.BackgroundTransparency = 0
	list.BackgroundColor3 = panel
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 5
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.fromOffset(0, 0)
	local listCorner = Instance.new("UICorner")
	listCorner.CornerRadius = UDim.new(0, 10)
	listCorner.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local listPadding = Instance.new("UIPadding")
	listPadding.PaddingTop = UDim.new(0, 5)
	listPadding.PaddingLeft = UDim.new(0, 5)
	listPadding.PaddingRight = UDim.new(0, 5)
	listPadding.Parent = list
	local selected = text(window, "Selected", "Select a brainrot to recycle", UDim2.fromOffset(312, 35), UDim2.fromOffset(14, 320), 13, gold)
	local confirm = button(window, "Confirm", "Recycle", UDim2.fromOffset(312, 48), UDim2.fromOffset(14, 368), amber, white)
	confirm.Active = false
	confirm.AutoButtonColor = false
	confirm.BackgroundTransparency = 0.45
	return {open = open, overlay = overlay, close = close, list = list, selected = selected, confirm = confirm, rows = {}, selection = nil, lastData = nil}
end

function Hud.create(chestConfig)
	local gui = Instance.new("ScreenGui")
	gui.Name = "MergeHUD"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local root = make("Frame", gui, "HUD", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	local leftRail = make("Frame", root, "LeftRail", UDim2.fromOffset(280, 190), UDim2.new(0, 14, 0.5, 0))
	leftRail.AnchorPoint = Vector2.new(0, 0.5)
	leftRail.BackgroundTransparency = 1
	local railScale = Instance.new("UIScale")
	railScale.Parent = leftRail
	local function fitRail()
		local viewport = root.AbsoluteSize
		railScale.Scale = math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.45, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRail)
	fitRail()
	local wallet = make("Frame", root, "Wallet", UDim2.fromOffset(160, 68), UDim2.fromScale(0.015, 0.98))
	wallet.AnchorPoint = Vector2.new(0, 1)
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	local function fitWallet()
		local viewport = root.AbsoluteSize
		walletScale.Scale = 1.5 * math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.45, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitWallet)
	fitWallet()
	local cash = currency(wallet, "Cash", 34, gold)
	local shards = currency(wallet, "Shards", 0, blue)
	local cashPlus = make("ImageButton", cash.Parent, "BuyCash", UDim2.fromOffset(16, 16), UDim2.fromOffset(0, 9))
	cashPlus.Image = "rbxassetid://73131040548841"
	cashPlus.ScaleType = Enum.ScaleType.Fit
	local function positionCashPlus()
		cashPlus.Position = UDim2.fromOffset(34 + math.min(cash.TextBounds.X, cash.AbsoluteSize.X) + 4, 9)
	end
	cash:GetPropertyChangedSignal("TextBounds"):Connect(positionCashPlus)
	positionCashPlus()
	local premium = make("TextButton", root, "Premium", UDim2.fromOffset(155, 36), UDim2.fromScale(0.985, 0.98))
	premium.AnchorPoint = Vector2.new(1, 1)
	premium.Text = ""
	local premiumScale = Instance.new("UIScale")
	premiumScale.Parent = premium
	local function fitPremium()
		local viewport = root.AbsoluteSize
		premiumScale.Scale = math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPremium)
	fitPremium()
	local premiumFrame = make("Frame", premium, "IconFrame", UDim2.fromOffset(36, 36), UDim2.fromOffset(0, 0))
	skin(premiumFrame, gold, 10, night)
	local premiumIcon = Icons.draw("Premium", premiumFrame, 25, UDim2.fromOffset(5, 5))
	Icons.hover(premium, premiumIcon)
	local premiumText = text(premium, "Bonus", "+20% Sell", UDim2.fromOffset(112, 36), UDim2.fromOffset(-4, 0), 15, white, true)
	premiumText.TextXAlignment = Enum.TextXAlignment.Right
	premiumText.TextStrokeColor3 = night
	premiumText.TextStrokeTransparency = 0
	premiumFrame.Position = UDim2.new(1, -36, 0, 0)

	local shopToggle = button(root, "ShopOpen", "SHOP", UDim2.fromOffset(170, 44), UDim2.new(1, -14, 0.5, 42), gold, ink)
	shopToggle.AnchorPoint = Vector2.new(1, 0.5)
	shopToggle.TextXAlignment = Enum.TextXAlignment.Right
	local shopPadding = Instance.new("UIPadding")
	shopPadding.PaddingRight = UDim.new(0, 14)
	shopPadding.Parent = shopToggle
	local cart = Icons.draw("Cart", shopToggle, 30, UDim2.fromOffset(10, 7))
	cart.ZIndex = 3
	local shopToggleScale = Instance.new("UIScale")
	shopToggleScale.Parent = shopToggle
	local function fitShopToggle()
		local viewport = root.AbsoluteSize
		shopToggleScale.Scale = 1.5 * math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
		local spacing = 54 * shopToggleScale.Scale
		if viewport.X > 0 and viewport.Y > 0 then
			shopToggle.Position = UDim2.fromScale(0.985 - spacing / viewport.X, 0.5 - spacing / (2 * viewport.Y))
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitShopToggle)
	fitShopToggle()
	local backpack = button(root, "BackpackOpen", "BACKPACK", UDim2.fromOffset(170, 44), UDim2.new(1, -14, 0.5, 96), blue, ink)
	backpack.AnchorPoint = Vector2.new(1, 0.5)
	backpack.TextSize = 16
	backpack.TextXAlignment = Enum.TextXAlignment.Right
	local backpackPadding = Instance.new("UIPadding")
	backpackPadding.PaddingRight = UDim.new(0, 10)
	backpackPadding.Parent = backpack
	local backpackIcon = Icons.draw("Backpack", backpack, 30, UDim2.fromOffset(8, 7))
	backpackIcon.ZIndex = 3
	local backpackScale = Instance.new("UIScale")
	backpackScale.Parent = backpack
	local function fitBackpack()
		local viewport = root.AbsoluteSize
		backpackScale.Scale = 1.5 * math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
		local spacing = 54 * backpackScale.Scale
		if viewport.X > 0 and viewport.Y > 0 then
			backpack.Position = UDim2.fromScale(0.985 - spacing / viewport.X, 0.5 + spacing / (2 * viewport.Y))
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBackpack)
	fitBackpack()
	shopToggle.Size = UDim2.fromOffset(45, 45)
	shopToggle.Text = ""
	shopToggle.BackgroundColor3 = gold
	shopPadding:Destroy()
	cart.Position = UDim2.fromOffset(6, 6)
	cart.Size = UDim2.fromOffset(33, 33)
	backpack.Size = UDim2.fromOffset(45, 45)
	backpack.Text = ""
	backpack.BackgroundColor3 = Color3.fromRGB(116, 203, 70)
	backpackPadding:Destroy()
	backpackIcon.Position = UDim2.fromOffset(6, 6)
	backpackIcon.Size = UDim2.fromOffset(33, 33)

	local rebirth = button(root, "RebirthOpen", "", UDim2.fromOffset(45, 45), UDim2.new(1, -14, 0.5, 42), Color3.fromRGB(174, 105, 238), ink)
	rebirth.AnchorPoint = Vector2.new(1, 0.5)
	local rebirthIcon = Icons.draw("Rebirth", rebirth, 33, UDim2.fromOffset(6, 6))
	Icons.hover(shopToggle, cart)
	Icons.hover(backpack, backpackIcon)
	Icons.hover(rebirth, rebirthIcon)
	local rebirthScale = Instance.new("UIScale")
	rebirthScale.Parent = rebirth
	local function fitRebirth()
		local viewport = root.AbsoluteSize
		rebirthScale.Scale = 1.5 * math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
		if viewport.Y > 0 then
			rebirth.Position = UDim2.fromScale(0.985, 0.5 + 27 * rebirthScale.Scale / viewport.Y)
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRebirth)
	fitRebirth()
	local rebirthWindow = make("Frame", root, "RebirthWindow", UDim2.fromOffset(850, 500), UDim2.fromScale(0.5, 0.5))
	rebirthWindow.AnchorPoint = Vector2.new(0.5, 0.5)
	skin(rebirthWindow, night, 16, outline)
	rebirthWindow.Visible = false
	MenuWindows.register(rebirthWindow)
	local windowScale = Instance.new("UIScale")
	windowScale.Parent = rebirthWindow
	local function fitRebirthWindow()
		local viewport = root.AbsoluteSize
		windowScale.Scale = math.clamp(math.min(viewport.X * 0.8 / 850, viewport.Y * 0.65 / 500), 0.1, 0.75)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRebirthWindow)
	fitRebirthWindow()
	text(rebirthWindow, "Title", "REBIRTH", UDim2.new(1, -70, 0, 50), UDim2.fromOffset(15, 10), 24, white, true)
	text(rebirthWindow, "Info", "Rebirth is coming soon!", UDim2.new(1, -30, 0, 80), UDim2.fromOffset(15, 65), 18, white, true)
	local closeRebirth = button(rebirthWindow, "Close", "×", UDim2.fromOffset(38, 38), UDim2.new(1, -48, 0, 10), Color3.fromRGB(224, 64, 70), white)
	Icons.close(closeRebirth)
	closeRebirth.Activated:Connect(function() rebirthWindow.Visible = false end)
	rebirth.Activated:Connect(function() rebirthWindow.Visible = not rebirthWindow.Visible end)

	local footer = make("Frame", root, "Purchase", UDim2.fromOffset(280, 88), UDim2.new(0.5, 0, 1, -14))
	MenuWindows.setPurchase(footer)
	footer.AnchorPoint = Vector2.new(0.5, 1)
	skin(footer, night, 16, outline)
	local footerScale = Instance.new("UIScale")
	footerScale.Parent = footer
	local function fitFooter()
		local viewport = root.AbsoluteSize
		footerScale.Scale = math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.45, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitFooter)
	fitFooter()
	local hint = text(footer, "Hint", "", UDim2.fromOffset(280, 26), UDim2.fromOffset(0, 0), 12, white)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextWrapped = true
	skin(hint, night, 10)
	local quantityToggle = button(footer, "Quantity", "×1", UDim2.fromOffset(58, 48), UDim2.fromOffset(211, 31), blue, ink)
	quantityToggle.TextSize = 16
	local buy = button(footer, "BuyBrainrot", "", UDim2.fromOffset(194, 48), UDim2.fromOffset(11, 31), lime, ink)
	buy.TextScaled = true
	local buyTextLimit = Instance.new("UITextSizeConstraint")
	buyTextLimit.MaxTextSize = 18
	buyTextLimit.Parent = buy
	local buyPadding = Instance.new("UIPadding")
	buyPadding.PaddingLeft = UDim.new(0, 10)
	buyPadding.PaddingRight = UDim.new(0, 10)
	buyPadding.Parent = buy

	local flare = make("ImageLabel", root, "MergeReward", UDim2.fromOffset(0, 0), UDim2.fromScale(0.5, 0.5))
	flare.AnchorPoint = Vector2.new(0.5, 0.5)
	flare.Image = "rbxassetid://103450467738853"
	flare.ImageColor3 = lime
	flare.ImageTransparency = 1

	return {
		gui = gui, cash = cash, shards = shards, hint = hint, buy = buy, premium = premium, cashPlus = cashPlus,
		shopToggle = shopToggle, backpackToggle = backpack,
		flare = flare, quantityToggle = quantityToggle, chest = chestPanel(root, leftRail, chestConfig),
		recycle = recyclePanel(root, leftRail),
	}
end

function Hud.updateRecycle(recycle, available, options, data)
	recycle.open.Visible = available
	if not available then recycle.overlay.Visible = false end
	if recycle.lastData == data then return end
	recycle.lastData = data
	for _, row in recycle.rows do row:Destroy() end
	table.clear(recycle.rows)
	local stillSelected
	for index, option in options do
		option.listIndex = index
		local row = button(recycle.list, "Option" .. index,
			"Pad " .. string.format("%02d", option.slot) .. "  ·  " .. option.label .. "  ·  +$" .. Currency.format(option.refund),
			UDim2.new(1, -10, 0, 38), UDim2.fromOffset(0, 0), panel, white)
		row.LayoutOrder = index
		row.TextSize = 14
		table.insert(recycle.rows, row)
		if recycle.selection and recycle.selection.slot == option.slot and recycle.selection.tier == option.tier then
			stillSelected = option
		end
	end
	Hud.selectRecycle(recycle, stillSelected)
end

function Hud.selectRecycle(recycle, option)
	recycle.selection = option
	if not option then
		recycle.selected.Text = "Select a brainrot to recycle"
		recycle.confirm.Text = "Recycle"
		recycle.confirm.Active = false
		recycle.confirm.AutoButtonColor = false
		recycle.confirm.BackgroundTransparency = 0.45
		return
	end
	recycle.selected.Text = option.label .. "  ·  Refund $" .. Currency.format(option.refund)
	recycle.confirm.Text = "Recycle " .. option.label .. " for $" .. Currency.format(option.refund)
	recycle.confirm.Active = true
	recycle.confirm.AutoButtonColor = true
	recycle.confirm.BackgroundTransparency = 0
	for _, row in recycle.rows do
		local selected = row.Name == "Option" .. tostring(option.listIndex)
		row.BackgroundColor3 = if selected then blue else panel
	end
end

function Hud.setChest(chest, config)
	chest.title.Text = config.name
	chest.header.BackgroundColor3 = config.color
	chest.cost.Text = "Unlock cost  $" .. Currency.format(config.price)
	for index, reward in config.rewards do
		local row = chest.rows[index]
		row.name.Text = reward.label
		row.detail.Text = reward.detail
		row.odds.Text = reward.weight .. "%"
	end
end

return Hud
