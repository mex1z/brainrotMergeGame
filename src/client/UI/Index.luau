-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local modules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules")
local Board = require(modules:WaitForChild("Board"))
local Currency = require(modules:WaitForChild("Currency"))
local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)

local Index = {}
local designSize = Vector2.new(969, 606)
local bookImage = "rbxassetid://139708774639649"
local studs = "rbxassetid://90209837303824"
local cardPalette = {
	{ background = Color3.fromHex("#00FF00"), name = Color3.fromHex("#9EEE86") },
	{ background = Color3.fromHex("#00BBFF"), name = Color3.fromHex("#86AFEE") },
	{ background = Color3.fromHex("#4000FF"), name = Color3.fromHex("#A086EE") },
	{ background = Color3.fromHex("#FFD900"), name = Color3.fromHex("#EEE286") },
	{ background = Color3.fromHex("#FF0000"), name = Color3.fromHex("#EE8686") },
}
local nameHighlight = Color3.fromHex("#FFF9F9")

-- // FUNCTIONS // --

--[[ Creates an element within the Index layout. ]]
local function element(class, parent, name, size, position, depth)
	local item = Instance.new(class)
	item.Name = name
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	item.Size = size
	item.Position = position
	item.ZIndex = depth
	item.Parent = parent
	return item
end

--[[ Applies an outlined studded surface. ]]
local function surface(item, top, bottom, transparency, thickness, tileSize)
	item.BackgroundColor3 = top
	item.BackgroundTransparency = transparency
	if bottom then
		item.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(top, bottom)
		gradient.Rotation = 90
		gradient.Parent = item
	end

	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Color = Color3.new(0, 0, 0)
	border.Thickness = thickness
	border.Parent = item

	if tileSize then
		local texture = element("ImageLabel", item, "Studs", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), item.ZIndex + 1)
		texture.Image = studs
		texture.ImageTransparency = 0.5
		texture.ScaleType = Enum.ScaleType.Tile
		texture.TileSize = UDim2.fromOffset(tileSize, tileSize)
	end
end

--[[ Creates readable text for a header or card. ]]
local function label(parent, name, value, size, position, textSize, font)
	local item = element("TextLabel", parent, name, size, position, parent.ZIndex + 2)
	item.Text = value
	item.TextColor3 = Color3.new(1, 1, 1)
	item.Font = font or Enum.Font.LuckiestGuy
	item.TextScaled = true
	item.TextWrapped = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = item
	return item
end

--[[ Gives an Index card a staggered entrance and a hover lift. ]]
local function animateCard(holder, card, index)
	local scale = Instance.new("UIScale")
	scale.Parent = card
	local delay = (index - 1) % 6 * 0.025
	local enter = TweenService:Create(scale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, delay), { Scale = 1 })
	local lift = TweenService:Create(scale, TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.045 })
	local settle = TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1 })
	holder.MouseEnter:Connect(function()
		enter:Cancel()
		settle:Cancel()
		lift:Play()
	end)
	holder.MouseLeave:Connect(function()
		lift:Cancel()
		settle:Play()
	end)
	holder.Destroying:Once(function()
		enter:Destroy()
		lift:Destroy()
		settle:Destroy()
	end)
	return function(isOpen)
		enter:Cancel()
		lift:Cancel()
		settle:Cancel()
		scale.Scale = if isOpen then 0.84 else 1
		if isOpen then enter:Play() end
	end
end

--[[ Builds a card for a discoverable brainrot. ]]
local function buildCard(list, index, form)
	local holder = element("Frame", list, "Brainrot" .. index, UDim2.fromOffset(286, 240), UDim2.fromOffset(0, 0), 33)
	holder.LayoutOrder = index
	local card = element("Frame", holder, "Card", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), 33)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	local animate = animateCard(holder, card, index)
	local palette = cardPalette[form.tier]
	surface(card, palette.background, Color3.new(1, 1, 1), 0.6, 4, 82)
	local name = label(card, "BrainrotName", "???", UDim2.new(1, -24, 0, 53), UDim2.fromOffset(12, 7), 30)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "NameGradient"
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, palette.name),
		ColorSequenceKeypoint.new(0.22, palette.name),
		ColorSequenceKeypoint.new(0.78, nameHighlight),
		ColorSequenceKeypoint.new(1, nameHighlight),
	})
	gradient.Parent = name
	label(card, "Tier", "TIER " .. form.tier .. "  " .. string.rep("★", form.stars), UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0.36), 27)
	local amount = "+" .. Currency.format(Board.discoveryReward(form)) .. " SHARDS"
	label(card, "DiscoveryReward", string.upper(amount), UDim2.fromScale(1, 0.14), UDim2.fromScale(0, 0.55), 27)
	local badge = element("Frame", card, "RewardStatus", UDim2.fromOffset(171, 61), UDim2.fromOffset(142.5, 197.5), 35)
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	surface(badge, Color3.fromRGB(34, 42, 45), nil, 0.55, 2, 62)
	local status = label(badge, "Status", "LOCKED", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 34)
	local badgeScale = Instance.new("UIScale")
	badgeScale.Parent = badge
	local pulse = TweenService:Create(badgeScale, TweenInfo.new(0.24, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 0, true), { Scale = 1.14 })
	badge.Destroying:Once(function()
		pulse:Destroy()
	end)
	return { name = name, badge = badge, status = status, animate = animate, pulse = pulse, badgeScale = badgeScale }
end

--[[ Builds the Index and keeps its cards in sync with the player's discoveries. ]]
function Index.create()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "BrainrotIndex"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = player:WaitForChild("PlayerGui")
	local root = element("Frame", gui, "Root", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 1)


	local toggle = Instance.new("TextButton")
	toggle.Name = "IndexToggle"
	toggle.Size = UDim2.fromOffset(45, 45)
	toggle.Position = UDim2.new(1, -14, 0.5, -27)
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.BackgroundColor3 = Color3.fromRGB(146, 222, 255)
	toggle.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	toggle.Text = ""
	toggle.TextSize = 20
	toggle.TextColor3 = Color3.fromRGB(20, 38, 48)
	toggle.TextXAlignment = Enum.TextXAlignment.Right
	toggle.Parent = root
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(0, 13)
	corner.Parent = toggle
	local toggleStroke = Instance.new("UIStroke")
	toggleStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	toggleStroke.Color = Color3.fromRGB(19, 29, 48)
	toggleStroke.Thickness = 2
	toggleStroke.Parent = toggle
	local toggleGradient = Instance.new("UIGradient")
	toggleGradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(198, 213, 227))
	toggleGradient.Rotation = 90
	toggleGradient.Parent = toggle
	local togglePadding = Instance.new("UIPadding")
	togglePadding.PaddingRight = UDim.new(0, 0)
	togglePadding.Parent = toggle
	local book = Instance.new("ImageLabel")
	book.BackgroundTransparency = 1
	book.Size = UDim2.fromOffset(33, 33)
	book.Position = UDim2.fromOffset(6, 6)
	book.Image = bookImage
	book.ScaleType = Enum.ScaleType.Fit
	book.Parent = toggle
	Icons.hover(toggle, book)
	local toggleScale = Instance.new("UIScale")
	toggleScale.Parent = toggle
	local function fitToggle()
		local viewport = root.AbsoluteSize
		toggleScale.Scale = 1.5 * math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
		if viewport.Y > 0 then
			toggle.Position = UDim2.fromScale(0.985, 0.5 - 27 * toggleScale.Scale / viewport.Y)
		end
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitToggle)
	fitToggle()


	local window = element("Frame", root, "IndexWindow", UDim2.fromOffset(designSize.X, designSize.Y), UDim2.fromScale(0.5, 0.5), 30)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Visible = false
	MenuWindows.register(window)
	MenuMotion.entrance(window)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local width = if viewport.X < viewport.Y then 0.93 else 0.8
		scale.Scale = math.max(0.01, math.min(viewport.X * width / designSize.X, viewport.Y * 0.72 / designSize.Y))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = element("Frame", window, "Header", UDim2.fromOffset(874, 92), UDim2.fromOffset(3, 3), 32)
	surface(header, Color3.fromRGB(50, 197, 255), Color3.fromRGB(38, 83, 144), 0, 5, 90)
	local title = label(header, "Title", "INDEX", UDim2.fromOffset(475, 84), UDim2.fromOffset(176, 3), 86, Enum.Font.Arcade)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local headerBook = element("ImageLabel", header, "Book", UDim2.fromOffset(142, 142), UDim2.fromOffset(53, 39), 35)
	headerBook.AnchorPoint = Vector2.new(0.5, 0.5)
	headerBook.Image = bookImage
	headerBook.ScaleType = Enum.ScaleType.Fit
	MenuMotion.icon(window, headerBook, headerBook)

	local close = element("TextButton", window, "Close", UDim2.fromOffset(82, 92), UDim2.fromOffset(883, 3), 34)
	surface(close, Color3.fromRGB(255, 57, 34), Color3.fromRGB(162, 34, 28), 0, 5, 90)
	Icons.close(close)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.ZIndex = 36
	MenuMotion.icon(window, close, close.CloseIcon)

	local body = element("Frame", window, "Body", UDim2.fromOffset(963, 494), UDim2.fromOffset(3, 109), 31)
	surface(body, Color3.fromRGB(150, 255, 153), nil, 0.7, 5)
	local list = element("ScrollingFrame", body, "Brainrots", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), 32)
	list.Active = true
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 7
	list.CanvasSize = UDim2.fromOffset(0, math.ceil(#Board.tiers / 3) * 270 + 8)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 15)
	padding.PaddingLeft = UDim.new(0, 13)
	padding.PaddingRight = UDim.new(0, 13)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(286, 240)
	grid.CellPadding = UDim2.fromOffset(30, 30)
	grid.FillDirectionMaxCells = 3
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local cards = {}
	for index, form in Board.tiers do
		cards[index] = buildCard(list, index, form)
	end
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		for _, card in cards do
			card.animate(window.Visible)
			if not window.Visible then
				card.pulse:Cancel()
				card.badgeScale.Scale = 1
			end
		end
	end)
	local previousProgress
	local function refresh()
		local progress = player:GetAttribute("IndexProgress") or ""
		for index, form in Board.tiers do
			local card = cards[index]
			local state = string.sub(progress, index, index)
			local unlocked = state == "1" or state == "2"
			if window.Visible and previousProgress and unlocked and string.sub(previousProgress, index, index) == "0" then
				card.pulse:Play()
			end
			card.name.Text = if unlocked then string.upper(form.label) else "???"
			card.status.Text = if unlocked then "AWARDED" else "LOCKED"
			card.badge.BackgroundColor3 = if unlocked then Color3.fromRGB(64, 153, 56) else Color3.fromRGB(34, 42, 45)
		end
		previousProgress = progress
	end
	local change = player:GetAttributeChangedSignal("IndexProgress"):Connect(refresh)
	gui.Destroying:Once(function()
		change:Disconnect()
	end)
	refresh()

	toggle.Activated:Connect(function()
		window.Visible = not window.Visible
	end)
	close.Activated:Connect(function()
		window.Visible = false
	end)
end

-- // INITIALIZATION // --
return Index
