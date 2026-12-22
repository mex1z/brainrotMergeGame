-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)
local Rebirth = require(script.Parent.Rebirth)
local BuyControl = require(script.Parent.BuyControl)
local modules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules")
local Board = require(modules:WaitForChild("Board"))
local Currency = require(modules:WaitForChild("Currency"))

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
local gradientWhite = Color3.new(1, 1, 1)
local chestBorder = Color3.fromHex("050301")
local chestSize = Vector2.new(345.8, 687.04)
local chestRatesHeight = 295.64
local chestNameWidth = 216
local chestNameSize = 28
local chestImage = "rbxassetid://90991816911504"
local chestStarImages = {
	"rbxassetid://102789775921339",
	"rbxassetid://121133730174110",
	"rbxassetid://81356620070995",
}
local chestRedTwoStars = "rbxassetid://105577320020308"
local chestStarWidths = { 24, 46, 68 }
local chestButtonStops = { 0, 0.48, 0.85, 0.855, 1 }
local chestThemes = {
	{
		card = { "3DAE3F", "B8F59A", "45B546" },
		rates = { "3F7A45", "4F8F55", "23512B" },
		tier = { "92FF00", "FFBE42" },
		rewards = { { "E8FFC4", "8BE84B" }, { "FFB02E", "FFF0A0" }, { "35D6C8", "B8FFF0" } },
		outline = "12301A",
	},
	{
		card = { "2F7FE0", "A4DAFF", "3489E6" },
		rates = { "2F5F9E", "3F74B3", "1B3C70" },
		tier = { "7FE3FF", "2F7FE0" },
		rewards = { { "E0F4FF", "7CC8FF" }, { "FFB02E", "FFF0A0" }, { "A184FF", "E3D2FF" } },
		outline = "0F2447",
	},
	{
		card = { "8A47D9", "DDB6FF", "9350E0" },
		rates = { "65459A", "7A58B0", "3F2670" },
		tier = { "E3A8FF", "8A3FE0" },
		rewards = { { "F4E2FF", "C58BFF" }, { "FFB02E", "FFF0A0" }, { "FF5FAE", "FFCBE6" } },
		outline = "2A1450",
	},
	{
		card = { "F5CF1A", "FFF8A0", "F7D327" },
		rates = { "8F7A1E", "A28D2E", "5F4D0A" },
		tier = { "FFF36B", "FF9A00" },
		rewards = { { "FFFFD6", "FFE14A" }, { "FF8A1F", "FFDDAA" }, { "FF5A3A", "FFC8B8" } },
		outline = "3A2E00",
	},
	{
		card = { "D8352F", "FFA08F", "DE3E36" },
		rates = { "9A3A36", "AE4B46", "6A1E1B" },
		tier = { "FFB199", "E8302A" },
		rewards = { { "FFE9D8", "FFA474" }, { "FFB02E", "FFF0A0" }, { "FF4D7A", "FFC0CF" } },
		outline = "4A1210",
	},
}

-- // FUNCTIONS // --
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

--[[ Applies the panel's tiled stud texture. ]]
local function chestStuds(parent, radius, transparency)
	local texture = make("ImageLabel", parent, "Studs", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	texture.Image = "rbxassetid://90209837303824"
	texture.ImageTransparency = transparency
	texture.ScaleType = Enum.ScaleType.Tile
	texture.TileSize = UDim2.fromOffset(124.64, 124.64)
	texture.ZIndex = parent.ZIndex + 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = texture
end

--[[ Converts palette stops to a native gradient. ]]
local function chestRamp(colors, positions)
	local stops = table.create(#colors)
	for index, color in colors do
		local position = if positions then positions[index] else (index - 1) / (#colors - 1)
		stops[index] = ColorSequenceKeypoint.new(position, Color3.fromHex(color))
	end
	return ColorSequence.new(stops)
end

--[[ Applies a vertical fill to a panel or caption. ]]
local function chestGradient(item, colors)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	if colors then gradient.Color = colors end
	gradient.Parent = item
	return gradient
end

--[[ Creates outlined text for the Lucky Box card. ]]
local function chestText(parent, name, value, size, position, pixels, strokeSize)
	local label = text(parent, name, value, size, position, pixels, gradientWhite, false)
	label.Font = Enum.Font.LuckiestGuy
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.ZIndex = parent.ZIndex + 2
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = chestBorder
	stroke.Thickness = strokeSize
	stroke.Parent = label
	return label, stroke
end

--[[ Creates a beveled action with a centered caption. ]]
local function chestAction(window, overlay, name, caption, top, height, colors)
	local action = make("TextButton", window, name, UDim2.fromOffset(313.88, height), UDim2.new(0.5, 0, 0, top))
	action.AnchorPoint = Vector2.new(0.5, 0)
	action.ZIndex = window.ZIndex + 1
	action.Text = ""
	skin(action, gradientWhite, 9.88, chestBorder)
	action.UIStroke.Thickness = 3.8
	chestGradient(action, chestRamp(colors, chestButtonStops))
	chestStuds(action, 9.88, 0.66)

	local sheen = make("Frame", action, "Sheen", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	sheen.ZIndex = action.ZIndex + 1
	skin(sheen, gradientWhite, 9.88)
	local sheenGradient = chestGradient(sheen)
	sheenGradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(0.084, 0.55),
		NumberSequenceKeypoint.new(0.09, 1),
		NumberSequenceKeypoint.new(1, 1),
	})

	local label = chestText(action, "Caption", caption, UDim2.new(1, 0, 1, -3.04), UDim2.fromOffset(0, 0), 35, 3.2)
	MenuMotion.button(overlay, action)
	return action, label
end

--[[ Builds the Lucky Box menu and its HUD toggle. ]]
local function chestPanel(root, leftRail, wallet)
	local badge = make("TextButton", leftRail, "PendingChests", UDim2.fromOffset(100, 50), UDim2.fromOffset(0, 106))
	badge.Text = ""
	badge.AutoButtonColor = false
	badge.Visible = false
	local badgeIcon = Icons.draw("Chest", badge, 48, UDim2.fromOffset(1, 1))
	badgeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	badgeIcon.Position = UDim2.fromOffset(25, 25)
	MenuMotion.icon(badge, badge, badgeIcon)
	local count = text(badge, "Count", "0", UDim2.fromOffset(45, 50), UDim2.fromOffset(51, 0), 24, white, true)
	count.Font = Enum.Font.LuckiestGuy
	count.TextStrokeColor3 = night
	count.TextStrokeTransparency = 0

	local overlay = make("Frame", root, "ChestOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 10
	overlay.Visible = false
	local leftPosition = UDim2.fromScale(11 / 1669, 0.417)
	local window = make("Frame", overlay, "BeltChest", UDim2.fromOffset(chestSize.X, chestSize.Y), leftPosition)
	window.AnchorPoint = Vector2.new(0, 0.5)
	window.Active = true
	window.ZIndex = overlay.ZIndex
	MenuMotion.entrance(window, leftPosition, UDim2.fromScale(-1, leftPosition.Y.Scale), overlay)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		if viewport.X <= 0 or viewport.Y <= 0 then return end
		local designScale = math.max(0.62, math.min(viewport.X / 1669, viewport.Y / 1080))
		local centerY = viewport.Y * leftPosition.Y.Scale
		local walletTop = wallet.AbsolutePosition.Y - root.AbsolutePosition.Y
		local above = (centerY - 14) / (chestSize.Y / 2 + 28)
		local below = (walletTop - centerY - 14) / (chestSize.Y / 2 + 37)
		scale.Scale = math.max(0.01, math.min(designScale, viewport.X * 0.62 / chestSize.X, above, below))
	end
	local sizeChanged = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local walletMoved = wallet:GetPropertyChangedSignal("AbsolutePosition"):Connect(fit)
	window.Destroying:Once(function()
		sizeChanged:Disconnect()
		walletMoved:Disconnect()
	end)
	fit()

	local card = make("Frame", window, "ChestCard", UDim2.fromOffset(chestSize.X, 428.64), UDim2.fromOffset(0, 0))
	card.ZIndex = window.ZIndex + 1
	skin(card, gradientWhite, 9.88, chestBorder)
	card.UIStroke.Thickness = 3.8
	local cardGradient = chestGradient(card)
	chestStuds(card, 9.88, 0.67)

	local tier = chestText(card, "Tier", "", UDim2.fromOffset(192, 46), UDim2.fromOffset(137.44, 8.12), 43, 3.27)
	local tierGradient = chestGradient(tier)
	chestText(card, "Title", "Lucky box", UDim2.fromOffset(192, 32), UDim2.fromOffset(137.44, 67.8), 28, 3.04)

	local close = make("ImageButton", card, "Close", UDim2.fromOffset(139.84, 139.84), UDim2.fromOffset(8.36, -27.36))
	close.AutoButtonColor = false
	close.Image = chestImage
	close.ZIndex = card.ZIndex + 3
	local iconShadow = make("ImageLabel", card, "ChestShadow", close.Size, close.Position + UDim2.fromOffset(0, 2.28))
	iconShadow.Image = chestImage
	iconShadow.ImageColor3 = Color3.fromHex("451300")
	iconShadow.ImageTransparency = 0.7
	iconShadow.ZIndex = close.ZIndex - 1

	local rates = make("Frame", card, "DropRates", UDim2.fromOffset(313.12, chestRatesHeight), UDim2.fromOffset(17.48, 119.32))
	rates.ZIndex = card.ZIndex + 2
	skin(rates, gradientWhite, 9.12, chestBorder)
	rates.UIStroke.Thickness = 3.04
	local ratesGradient = chestGradient(rates)
	chestStuds(rates, 9.12, 0.74)

	local rows = {}
	for index = 1, #Board.chest.boxes[1].rewards do
		local row = make("Frame", rates, "Reward" .. index, UDim2.fromOffset(293.36, 56.04), UDim2.fromOffset(9.88, 0))
		row.ZIndex = rates.ZIndex + 2
		local name, nameStroke = chestText(row, "Reward", "", UDim2.fromOffset(chestNameWidth, 32), UDim2.fromOffset(0, 0), chestNameSize, 3.04)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextWrapped = true
		local stars = make("ImageLabel", row, "Stars", UDim2.fromOffset(24, 26), UDim2.fromOffset(-1.5, 33.54))
		stars.ZIndex = row.ZIndex + 2
		local odds = chestText(row, "Chance", "", UDim2.fromOffset(73, 40), UDim2.new(1, 0, 0.5, 0), 33, 3.12)
		odds.AnchorPoint = Vector2.new(1, 0.5)
		odds.TextXAlignment = Enum.TextXAlignment.Right
		rows[index] = { frame = row, name = name, nameStroke = nameStroke, gradient = chestGradient(name), odds = odds, stars = stars }
	end

	local cost = make("Frame", window, "CostBar", UDim2.fromOffset(chestSize.X, 81.32), UDim2.fromOffset(0, 435.48))
	cost.ZIndex = window.ZIndex + 1
	skin(cost, Color3.fromHex("00170A"), 10.64, chestBorder)
	cost.BackgroundTransparency = 0.39
	cost.UIStroke.Thickness = 3.8
	chestText(cost, "CostLabel", "Cost:", UDim2.fromOffset(110, 47), UDim2.fromOffset(25.4, 15.26), 40, 3.19)
	local price = chestText(cost, "CostValue", "", UDim2.fromOffset(183, 47), UDim2.fromOffset(144.8, 15.26), 40, 3.19)
	price.TextColor3 = Color3.fromHex("00FF09")
	price.TextXAlignment = Enum.TextXAlignment.Right
	price.TextScaled = true
	local priceLimit = Instance.new("UITextSizeConstraint")
	priceLimit.MaxTextSize = 40
	priceLimit.Parent = price

	local unlock, unlockLabel = chestAction(window, overlay, "Unlock", "Unlock!", 523.64, 79.04, { "C7FF00", "92FF00", "3FE400", "1B7900", "1B7900" })
	local unlockShade = make("Frame", unlock, "UnavailableShade", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	skin(unlockShade, Color3.new(0, 0, 0), 9.88)
	unlockShade.BackgroundTransparency = 0.47
	unlockShade.ZIndex = unlockLabel.ZIndex
	unlockShade.Visible = false
	unlockLabel.ZIndex += 1
	local discard = chestAction(window, overlay, "Discard", "Discard", 609.52, 77.52, { "FF6B00", "FF4D00", "FF3100", "8F1800", "8F1800" })
	local status = chestText(window, "Status", "", UDim2.fromOffset(chestSize.X, 30), UDim2.fromOffset(0, chestSize.Y + 5), 16, 1.75)
	status.TextWrapped = true

	return {
		badge = badge, count = count, overlay = overlay, close = close, status = status,
		unlock = unlock, unlockShade = unlockShade, discard = discard, tier = tier, price = price, rows = rows,
		cardGradient = cardGradient, ratesGradient = ratesGradient, tierGradient = tierGradient,
	}
end

local function recyclePanel(root)
	local overlay = make("Frame", root, "RecycleOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 20
	overlay.Visible = false
	local window = make("Frame", overlay, "RecycleWindow", UDim2.fromOffset(1078, 95), UDim2.fromScale(0.5, 140 / 1080))
	window.AnchorPoint = Vector2.new(0.5, 0)
	window.ZIndex = 21
	MenuMotion.entrance(window, UDim2.fromScale(0.5, 140 / 1080), UDim2.fromScale(0.5, -0.2), overlay)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		scale.Scale = math.max(0.01, math.min(viewport.X / 1669, viewport.Y / 1080))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local title = text(window, "Title", "YOUR PADS ARE FULL, DELETE YOUR WEAKEST BRAINROT TO FREE UP A SLOT?", UDim2.fromOffset(1078, 32), UDim2.fromOffset(0, 0), 32, Color3.new(1, 1, 1))
	title.Font = Enum.Font.LuckiestGuy
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextScaled = true
	title.ZIndex = 22
	local titleStroke = Instance.new("UIStroke")
	titleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	titleStroke.Color = Color3.new(0, 0, 0)
	titleStroke.Thickness = 3
	titleStroke.Parent = title
	local buttons = {}
	for _, config in {
		{ name = "Confirm", caption = "YES", x = 397, color = Color3.fromRGB(54, 255, 67) },
		{ name = "Close", caption = "NO", x = 552, color = Color3.fromRGB(255, 54, 54) },
	} do
		local choice = make("TextButton", window, config.name, UDim2.fromOffset(112, 51), UDim2.fromOffset(config.x, 44))
		choice.AnchorPoint = Vector2.new(0.5, 0.5)
		choice.Position = UDim2.fromOffset(config.x + 56, 69.5)
		choice.Text = ""
		choice.AutoButtonColor = false
		choice.ZIndex = 22
		skin(choice, Color3.new(1, 1, 1), 0, Color3.new(0, 0, 0))
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, config.color),
			ColorSequenceKeypoint.new(0.5625, config.color),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		})
		gradient.Transparency = NumberSequence.new(0.3)
		gradient.Parent = choice
		chestStuds(choice, 63, 0.5)
		local caption = text(choice, "Caption", config.caption, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), 36, Color3.new(1, 1, 1))
		caption.Font = Enum.Font.LuckiestGuy
		caption.TextXAlignment = Enum.TextXAlignment.Center
		caption.ZIndex = 24
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 3
		stroke.Parent = caption
		MenuMotion.button(overlay, choice)
		local hover = TweenService:Create(choice, TweenInfo.new(0.16), { BackgroundColor3 = Color3.fromRGB(215, 215, 215) })
		local normal = TweenService:Create(choice, TweenInfo.new(0.16), { BackgroundColor3 = Color3.new(1, 1, 1) })
		choice.MouseEnter:Connect(function()
			if not overlay.Visible or not choice.Interactable then return end
			normal:Cancel()
			hover:Play()
		end)
		choice.MouseLeave:Connect(function()
			hover:Cancel()
			normal:Play()
		end)
		choice:GetPropertyChangedSignal("Interactable"):Connect(function()
			if choice.Interactable then return end
			hover:Cancel()
			normal:Play()
		end)
		local visibility = overlay:GetPropertyChangedSignal("Visible"):Connect(function()
			if overlay.Visible then return end
			hover:Cancel()
			normal:Cancel()
			choice.BackgroundColor3 = Color3.new(1, 1, 1)
		end)
		choice.Destroying:Once(function()
			visibility:Disconnect()
			hover:Destroy()
			normal:Destroy()
		end)
		buttons[config.name] = choice
	end
	return {overlay = overlay, close = buttons.Close, confirm = buttons.Confirm}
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
	local wallet = make("Frame", root, "Wallet", UDim2.fromOffset(176, 102), UDim2.new(0, 14, 1, -14))
	wallet.AnchorPoint = Vector2.new(0, 1)
	local walletScale = Instance.new("UIScale")
	walletScale.Parent = wallet
	local multiplier = currency(wallet, "Rebirth", 0, Color3.fromRGB(255, 170, 196))
	local shards = currency(wallet, "Shards", 34, blue)
	local cash = currency(wallet, "Cash", 68, gold)
	cash.Size = UDim2.fromOffset(118, 30)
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
	Rebirth.create(root, rebirth, multiplier)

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
		premium.Position = UDim2.new(1, -14, 1, -14)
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
		flare = flare, chest = chestPanel(root, leftRail, wallet),
		recycle = recyclePanel(root),
	}
end

function Hud.updateRecycle(recycle, available)
	recycle.overlay.Visible = available
	recycle.confirm.Interactable = available
end

--[[ Displays the current box's tier, price, and reward odds. ]]
function Hud.setChest(chest, config, tier)
	if chest.displayedTier == tier then return end
	chest.displayedTier = tier
	local theme = chestThemes[tier]
	chest.tier.Text = "TIER " .. tier
	chest.cardGradient.Color = chestRamp(theme.card)
	chest.ratesGradient.Color = chestRamp(theme.rates)
	chest.tierGradient.Color = chestRamp(theme.tier)
	chest.price.Text = "$" .. string.upper(Currency.format(config.price))

	local totalHeight = 0
	for index, reward in config.rewards do
		local row = chest.rows[index]
		local form = Board.tiers[reward.tier]
		local bounds = TextService:GetTextSize(reward.label, chestNameSize, Enum.Font.LuckiestGuy, Vector2.new(chestNameWidth, 100))
		local nameHeight = if bounds.Y > 34 then 64 else 32
		local rowHeight = nameHeight + 24.04
		totalHeight += rowHeight
		row.frame.Size = UDim2.fromOffset(293.36, rowHeight)
		row.name.Size = UDim2.fromOffset(chestNameWidth, nameHeight)
		row.name.Text = reward.label
		row.odds.Text = reward.weight .. "%"
		row.nameStroke.Color = Color3.fromHex(theme.outline)
		row.gradient.Color = chestRamp(theme.rewards[form.stars])
		row.stars.Image = if tier == 5 and form.stars == 2 then chestRedTwoStars else chestStarImages[form.stars]
		row.stars.Size = UDim2.fromOffset(chestStarWidths[form.stars], 26)
		row.stars.Position = UDim2.fromOffset(-1.5, nameHeight + 1.54)
	end

	local gap = math.min(18.24, (chestRatesHeight - totalHeight - 10) / (#chest.rows - 1))
	local top = (chestRatesHeight - totalHeight - gap * (#chest.rows - 1)) * 0.5
	for _, row in chest.rows do
		row.frame.Position = UDim2.fromOffset(9.88, top)
		top += row.frame.Size.Y.Offset + gap
	end
end

return Hud
