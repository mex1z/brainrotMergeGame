local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)
local Rebirth = require(script.Parent.Rebirth)
local BuyControl = require(script.Parent.BuyControl)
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

--[[ Adds the game's stud texture inside a surface. ]]
local function chestStuds(parent, size, transparency)
	local texture = make("ImageLabel", parent, "Studs", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	texture.Image = "rbxassetid://90209837303824"
	texture.ImageTransparency = transparency
	texture.ScaleType = Enum.ScaleType.Tile
	texture.TileSize = UDim2.fromOffset(size, size)
	texture.ZIndex = parent.ZIndex + 1
end

--[[ Builds the compact Lucky Box window and its HUD toggle. ]]
local function chestPanel(root, leftRail)
	local badge = make("TextButton", leftRail, "PendingChests", UDim2.fromOffset(100, 50), UDim2.fromOffset(0, 106))
	badge.Text = ""
	badge.AutoButtonColor = false
	badge.Visible = false
	local chestIcon = Icons.draw("Chest", badge, 48, UDim2.fromOffset(1, 1))
	chestIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	chestIcon.Position = UDim2.fromOffset(25, 25)
	MenuMotion.icon(badge, badge, chestIcon)
	local count = text(badge, "Count", "0", UDim2.fromOffset(45, 50), UDim2.fromOffset(51, 0), 24, white, true)
	count.Font = Enum.Font.LuckiestGuy
	count.TextStrokeColor3 = night
	count.TextStrokeTransparency = 0

	local overlay = make("Frame", root, "ChestOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 10
	overlay.Visible = false

	local leftPosition = UDim2.new(0, 8, 0.42, 0)
	local window = make("Frame", overlay, "BeltChest", UDim2.fromOffset(390, 328), leftPosition)
	window.AnchorPoint = Vector2.new(0, 0.5)
	window.Active = true
	window.ClipsDescendants = true
	skin(window, Color3.fromRGB(23, 30, 47), 2, Color3.fromRGB(9, 15, 26))
	window.BackgroundTransparency = 0.02
	window.UIStroke.Thickness = 3
	chestStuds(window, 90, 0.82)
	MenuMotion.entrance(window, leftPosition, UDim2.fromScale(-1, leftPosition.Y.Scale), overlay)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local designScale = math.max(0.65, math.min(viewport.X / 1669, viewport.Y / 1080))
		scale.Scale = math.max(0.01, math.min(designScale, viewport.X * 0.94 / 390, viewport.Y * 0.58 / 328))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = make("Frame", window, "Header", UDim2.fromOffset(384, 62), UDim2.fromOffset(3, 3))
	header.ZIndex = 3
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.BackgroundTransparency = 0
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(49, 159, 212), Color3.fromRGB(25, 35, 75))
	gradient.Rotation = 90
	gradient.Parent = header
	chestStuds(header, 90, 0.65)
	local divider = make("Frame", header, "Divider", UDim2.fromOffset(384, 3), UDim2.fromOffset(0, 59))
	divider.BackgroundColor3 = Color3.fromRGB(9, 15, 26)
	divider.BackgroundTransparency = 0
	divider.ZIndex = 5
	local headerIcon = Icons.draw("Chest", header, 62, UDim2.fromOffset(28, 0))
	headerIcon.ZIndex = 5
	local title = text(header, "Title", "LUCKY BOX", UDim2.fromOffset(230, 58), UDim2.fromOffset(77, 0), 36, white, false)
	title.Font = Enum.Font.Arcade
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextStrokeTransparency = 0
	title.TextStrokeColor3 = Color3.fromRGB(9, 15, 26)
	title.ZIndex = 6
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = 36
	titleLimit.Parent = title

	local close = make("TextButton", header, "Close", UDim2.fromOffset(61, 60), UDim2.fromOffset(323, 0))
	close.ZIndex = 5
	close.Text = ""
	skin(close, Color3.fromRGB(244, 84, 82), 0, Color3.fromRGB(39, 22, 40))
	chestStuds(close, 90, 0.66)
	Icons.close(close)
	local closeIcon = close.CloseIcon
	closeIcon.Size = UDim2.fromOffset(41, 42)
	closeIcon.ImageTransparency = 0.4
	closeIcon.ZIndex = 7
	MenuMotion.icon(overlay, close, closeIcon)

	local rewardTitle = text(window, "RewardHeading", "POSSIBLE REWARDS", UDim2.fromOffset(209, 21), UDim2.fromOffset(29, 74), 18, white, false)
	rewardTitle.Font = Enum.Font.LuckiestGuy
	rewardTitle.ZIndex = 4
	local tier = text(window, "Tier", "", UDim2.fromOffset(125, 21), UDim2.fromOffset(219, 74), 18, Color3.fromRGB(158, 217, 255), false)
	tier.Font = Enum.Font.LuckiestGuy
	tier.TextXAlignment = Enum.TextXAlignment.Center
	tier.ZIndex = 4

	local rows = {}
	local accents = {Color3.fromRGB(195, 233, 255), Color3.fromRGB(157, 246, 173), Color3.fromRGB(255, 217, 130)}
	for index, accent in accents do
		local row = make("Frame", window, "Reward" .. index, UDim2.fromOffset(358, 38), UDim2.fromOffset(16, 105 + (index - 1) * 44))
		row.ZIndex = 3
		skin(row, Color3.fromRGB(37, 47, 69), 2)
		chestStuds(row, 90, 0.84)
		local name = text(row, "Reward", "", UDim2.fromOffset(228, 38), UDim2.fromOffset(8, 0), 16, white, false)
		name.TextScaled = true
		name.TextXAlignment = Enum.TextXAlignment.Center
		name.ZIndex = 5
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 16
		limit.Parent = name
		local odds = text(row, "Chance", "", UDim2.fromOffset(116, 38), UDim2.fromOffset(207, 0), 19, accent, false)
		odds.Font = Enum.Font.LuckiestGuy
		odds.TextXAlignment = Enum.TextXAlignment.Center
		odds.ZIndex = 5
		rows[index] = {name = name, odds = odds}
	end

	local status = text(window, "Status", "", UDim2.fromOffset(358, 23), UDim2.fromOffset(16, 240), 13, Color3.fromRGB(173, 187, 211), false)
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Center
	status.ZIndex = 4
	local unlock = make("TextButton", window, "Unlock", UDim2.fromOffset(242, 46), UDim2.fromOffset(137, 292))
	unlock.AnchorPoint = Vector2.new(0.5, 0.5)
	unlock.ZIndex = 3
	unlock.Text = ""
	skin(unlock, Color3.fromRGB(184, 243, 109), 2, Color3.fromRGB(17, 27, 28))
	chestStuds(unlock, 90, 0.72)
	local unlockLabel = text(unlock, "Caption", "", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), 22, Color3.fromRGB(20, 37, 20), false)
	unlockLabel.Font = Enum.Font.LuckiestGuy
	unlockLabel.TextXAlignment = Enum.TextXAlignment.Center
	unlockLabel.ZIndex = 5
	MenuMotion.button(overlay, unlock)

	local discard = make("TextButton", window, "Discard", UDim2.fromOffset(108, 46), UDim2.fromOffset(320, 292))
	discard.AnchorPoint = Vector2.new(0.5, 0.5)
	discard.ZIndex = 3
	discard.Text = ""
	skin(discard, Color3.fromRGB(48, 40, 58), 2, Color3.fromRGB(84, 66, 85))
	chestStuds(discard, 90, 0.82)
	local discardLabel = text(discard, "Caption", "DISCARD", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), 17, Color3.fromRGB(255, 208, 202), false)
	discardLabel.Font = Enum.Font.LuckiestGuy
	discardLabel.TextXAlignment = Enum.TextXAlignment.Center
	discardLabel.ZIndex = 5
	MenuMotion.button(overlay, discard)

	return {badge = badge, count = count, overlay = overlay, close = close, status = status, unlock = unlock, unlockLabel = unlockLabel, discard = discard, tier = tier, rows = rows}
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

function Hud.create()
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
	local wallet = make("Frame", root, "Wallet", UDim2.fromOffset(176, 96), UDim2.new(0, 14, 1, -14))
	wallet.AnchorPoint = Vector2.new(0, 1)
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	local cash = currency(wallet, "Cash", 62, gold)
	cash.Size = UDim2.fromOffset(118, 30)
	local shards = currency(wallet, "Shards", 28, blue)
	local cashPlus = make("ImageButton", cash.Parent, "BuyCash", UDim2.fromOffset(16, 16), UDim2.fromOffset(0, 9))
	local plusIcon = make("ImageLabel", cashPlus, "PlusIcon", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	plusIcon.Image = "rbxassetid://73131040548841"
	plusIcon.ScaleType = Enum.ScaleType.Fit
	local bobbleTiming = TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local bobble = TweenService:Create(plusIcon, bobbleTiming, { Position = UDim2.fromOffset(0, -2) })
	cashPlus.Destroying:Once(function()
		bobble:Destroy()
	end)
	bobble:Play()
	local function positionCashPlus()
		local renderedWidth = math.min(cash.TextBounds.X, cash.AbsoluteSize.X)
		cashPlus.Position = UDim2.fromOffset(38 + renderedWidth / walletScale.Scale, 9)
	end
	cash:GetPropertyChangedSignal("TextBounds"):Connect(positionCashPlus)
	positionCashPlus()
	local premium = make("TextButton", root, "Premium", UDim2.fromOffset(155, 36), UDim2.new(1, -14, 1, -14))
	premium.AnchorPoint = Vector2.new(1, 1)
	premium.Text = ""
	local premiumScale = Instance.new("UIScale")
	premiumScale.Parent = premium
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
	Rebirth.create(root, rebirth, wallet)

	local purchase = BuyControl.create(root)
	MenuWindows.setPurchase(purchase.frame)
	local purchaseWidth = purchase.frame.Size.X.Offset + 10
	local purchaseBottom = 22
	purchase.frame.Position = UDim2.new(0.5, 0, 1, -purchaseBottom)
	local function fitBottomHud()
		local viewport = root.AbsoluteSize
		if viewport.X <= 0 or viewport.Y <= 0 then return end
		local hudScale = math.clamp(math.min(viewport.X / 440, viewport.Y / 600), 0.35, 1)
		local buyScale = math.min(1.12, math.max(0.9, viewport.Y / 655), (viewport.X - 28) / purchaseWidth)
		local sideSpace = (viewport.X - purchaseWidth * buyScale) / 2 - 24
		local stacked = sideSpace < 176 * hudScale
		local sideScale = math.max(0.35, math.min(hudScale, (viewport.X - 38) / 331))
		local abovePurchase = -purchaseBottom - 91 * buyScale
		local bottom = if stacked then abovePurchase else -14
		purchase.scale.Scale = buyScale
		walletScale.Scale = if stacked then sideScale else math.min(1.3 * hudScale, sideSpace / 176)
		premiumScale.Scale = if stacked then sideScale else hudScale
		wallet.Position = UDim2.new(0, 14, 1, bottom)
		local touchControls = UserInputService.TouchEnabled
		local premiumBottom = if touchControls then math.min(bottom, -104) else bottom
		local premiumRight = if touchControls and viewport.X > viewport.Y then -112 else -14
		local premiumLeft = viewport.X + premiumRight - 155 * premiumScale.Scale
		if premiumLeft < (viewport.X + purchaseWidth * buyScale) / 2 then
			premiumBottom = math.min(premiumBottom, abovePurchase)
		end
		premium.Position = UDim2.new(1, premiumRight, 1, premiumBottom)
		positionCashPlus()
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBottomHud)
	fitBottomHud()
	local notice = text(root, "ActionNotice", "", UDim2.fromScale(0.66, 0.09), UDim2.fromScale(0.5, 0.075), 16, white, true)
	notice.AnchorPoint = Vector2.new(0.5, 0.5)
	notice.TextXAlignment = Enum.TextXAlignment.Center
	notice.TextStrokeColor3 = night
	notice.TextStrokeTransparency = 0.15
	notice.TextWrapped = true
	notice.TextScaled = true
	notice.Visible = false
	local noticeSize = Instance.new("UITextSizeConstraint")
	noticeSize.MaxTextSize = 16
	noticeSize.Parent = notice

	local flare = make("ImageLabel", root, "MergeReward", UDim2.fromOffset(0, 0), UDim2.fromScale(0.5, 0.5))
	flare.AnchorPoint = Vector2.new(0.5, 0.5)
	flare.Image = "rbxassetid://103450467738853"
	flare.ImageColor3 = lime
	flare.ImageTransparency = 1

	return {
		gui = gui, cash = cash, shards = shards, notice = notice, purchase = purchase, premium = premium, cashPlus = cashPlus,
		shopToggle = shopToggle, backpackToggle = backpack,
		flare = flare, chest = chestPanel(root, leftRail),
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

--[[ Displays the current box's tier, price, and reward odds. ]]
function Hud.setChest(chest, config, tier)
	chest.tier.Text = "TIER " .. tier
	chest.unlockLabel.Text = "UNLOCK  ·  $" .. Currency.format(config.price)
	for index, reward in config.rewards do
		local row = chest.rows[index]
		row.name.Text = reward.label
		row.odds.Text = reward.weight .. "%"
	end
end

return Hud
