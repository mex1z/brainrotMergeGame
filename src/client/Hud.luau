local Icons = require(script.Parent.PackIcons)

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

local function currency(parent, name, x, color)
	local card = make("Frame", parent, name, UDim2.fromOffset(136, 60), UDim2.fromOffset(x, 0))
	skin(card, panel, 14, outline)
	Icons.draw(name, card, 32, UDim2.fromOffset(7, 14))
	text(card, "Caption", string.upper(name), UDim2.fromOffset(84, 14), UDim2.fromOffset(43, 8), 10, soft)
	local value = text(card, "Amount", "", UDim2.fromOffset(86, 26), UDim2.fromOffset(43, 23), 23, color, true)
	value.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 23
	limit.Parent = value
	return value
end

local function chestPanel(root, config)
	local violet = Color3.fromRGB(100, 69, 168)
	local badge = button(root, "PendingChests", "", UDim2.fromOffset(124, 36), UDim2.fromOffset(14, 118), violet, white)
	badge.TextSize = 15
	badge.Visible = false

	local overlay = make("Frame", root, "ChestOverlay", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	overlay.ZIndex = 10
	overlay.Visible = false
	local scrim = make("TextButton", overlay, "Scrim", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	scrim.Text = ""
	scrim.Modal = true
	scrim.Selectable = false
	scrim.AutoButtonColor = false
	scrim.BackgroundColor3 = night
	scrim.BackgroundTransparency = 0.35

	local window = make("Frame", overlay, "BeltChest", UDim2.fromOffset(350, 392), UDim2.fromScale(0.5, 0.5))
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.ZIndex = 2
	window.Active = true
	skin(window, night, 20, violet)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		scale.Scale = math.clamp(math.min((viewport.X - 24) / 350, (viewport.Y - 20) / 392), 0.1, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = make("Frame", window, "Header", UDim2.fromOffset(318, 71), UDim2.fromOffset(16, 15))
	skin(header, violet, 14)
	local seal = text(header, "ChestSeal", "◆", UDim2.fromOffset(46, 46), UDim2.fromOffset(12, 12), 26, gold, true)
	seal.TextXAlignment = Enum.TextXAlignment.Center
	skin(seal, Color3.fromRGB(53, 36, 101), 9, gold)
	local title = text(header, "Title", "", UDim2.fromOffset(186, 31), UDim2.fromOffset(72, 10), 22, white, true)
	title.TextScaled = true
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = 22
	titleLimit.Parent = title
	text(header, "Subtitle", "Unlock for one reward", UDim2.fromOffset(198, 20), UDim2.fromOffset(72, 43), 13, white)
	local close = button(header, "Close", "×", UDim2.fromOffset(34, 34), UDim2.fromOffset(273, 18), panel, white)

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
	local cost = text(window, "Cost", "", UDim2.fromOffset(318, 27), UDim2.fromOffset(16, 256), 18, gold, true)
	cost.TextXAlignment = Enum.TextXAlignment.Center
	local unlock = button(window, "Unlock", "Unlock", UDim2.fromOffset(181, 44), UDim2.fromOffset(16, 332), lime, ink)
	local discard = button(window, "Discard", "Discard", UDim2.fromOffset(125, 44), UDim2.fromOffset(209, 332), Color3.fromRGB(155, 59, 73), white)
	return {badge = badge, overlay = overlay, scrim = scrim, close = close, status = status, unlock = unlock, discard = discard, title = title, header = header, rows = rows, cost = cost}
end

function Hud.create(quantities, chestConfig)
	local gui = Instance.new("ScreenGui")
	gui.Name = "MergeHUD"
	gui.ResetOnSpawn = false
	local root = make("Frame", gui, "HUD", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0))
	local wallet = make("Frame", root, "Wallet", UDim2.fromOffset(280, 97), UDim2.fromOffset(14, 12))
	local cash = currency(wallet, "Cash", 0, gold)
	local shards = currency(wallet, "Shards", 144, blue)
	local seller = make("Frame", wallet, "Seller", UDim2.fromOffset(280, 28), UDim2.fromOffset(0, 68))
	skin(seller, night, 10, outline)
	local selling = text(seller, "Selling", "", UDim2.fromOffset(156, 28), UDim2.fromOffset(10, 0), 11, soft)
	local claim = text(seller, "Claimable", "", UDim2.fromOffset(103, 28), UDim2.fromOffset(157, 0), 12, lime)
	claim.TextXAlignment = Enum.TextXAlignment.Right

	local footer = make("Frame", root, "Purchase", UDim2.fromOffset(280, 138), UDim2.new(0.5, 0, 1, -14))
	footer.AnchorPoint = Vector2.new(0.5, 1)
	local hint = text(footer, "Hint", "", UDim2.fromOffset(280, 32), UDim2.fromOffset(0, 0), 13, white)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextWrapped = true
	skin(hint, night, 10)
	local choices = {}
	for index, quantity in quantities do
		local choice = button(footer, "Quantity" .. quantity, "×" .. quantity,
			UDim2.fromOffset(58, 37), UDim2.fromOffset(13 + (index - 1) * 65, 39), panel, white)
		choice.TextSize = 15
		choices[quantity] = choice
	end
	local buy = button(footer, "BuyBrainrot", "", UDim2.fromOffset(254, 50), UDim2.fromOffset(13, 83), lime, ink)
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
		gui = gui, cash = cash, shards = shards, selling = selling, claim = claim, hint = hint, buy = buy,
		flare = flare, choices = choices, chest = chestPanel(root, chestConfig),
	}
end

function Hud.setChest(chest, config)
	chest.title.Text = config.name
	chest.header.BackgroundColor3 = config.color
	chest.cost.Text = "Unlock cost  $" .. config.price
	for index, reward in config.rewards do
		local row = chest.rows[index]
		row.name.Text = reward.label
		row.detail.Text = reward.detail
		row.odds.Text = reward.weight .. "%"
	end
end

function Hud.selectQuantity(choices, selected)
	for quantity, choice in choices do
		choice.BackgroundColor3 = if quantity == selected then blue else panel
		choice.TextColor3 = if quantity == selected then ink else white
	end
end

return Hud
