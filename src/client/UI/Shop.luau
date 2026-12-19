local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local ReleaseBox = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("ReleaseBox"))
local Board = require(ReplicatedStorage.Shared.Modules.Board)
local ShopProducts = require(ReplicatedStorage.Shared.Modules.ShopProducts)
local Currency = require(ReplicatedStorage.Shared.Modules.Currency)
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)
local Icons = require(script.Parent.PackIcons)
local Shop = {}
local studs = "rbxassetid://90209837303824"
local shopSize = Vector2.new(969, 606)
local shopCenter = UDim2.fromScale(0.5, 0.5)
local action = ReplicatedStorage.Shared:WaitForChild("Remotes"):WaitForChild("BoardAction")
local function texture(parent, image, tileSize, zIndex)
	local surface = Instance.new("ImageLabel")
	surface.Size = UDim2.fromScale(1, 1)
	surface.BackgroundTransparency = 1
	surface.Image = image
	surface.ImageTransparency = 0.5
	surface.ScaleType = Enum.ScaleType.Tile
	surface.TileSize = UDim2.fromOffset(tileSize, tileSize)
	surface.ZIndex = zIndex
	surface.Parent = parent
end

local function addBorder(parent, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

local function label(parent, value, size, position, color, textSize)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Size = size
	item.Position = position
	item.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	item.TextColor3 = color
	item.TextStrokeColor3 = Color3.fromRGB(15, 19, 29)
	item.TextStrokeTransparency = 0
	item.TextSize = textSize
	item.TextWrapped = true
	item.Text = value
	item.Parent = parent
	return item
end

local function outlinedDisplay(item)
	item.Font = Enum.Font.LuckiestGuy
	item.TextStrokeTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 3
	stroke.Parent = item
end

--[[ Keeps the currency symbol and price centered as a single group. ]]
local function pricePlate(window, parent, price, size, position, color, textSize)
	local plate = Instance.new("TextButton")
	plate.Name = "Price"
	plate.Text = ""
	plate.AutoButtonColor = false
	plate.Size = size
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Position = UDim2.new(position.X.Scale + size.X.Scale / 2, position.X.Offset + size.X.Offset / 2, position.Y.Scale + size.Y.Scale / 2, position.Y.Offset + size.Y.Offset / 2)
	plate.BackgroundColor3 = color
	plate.BorderSizePixel = 0
	plate.ZIndex = 34
	plate.Parent = parent
	addBorder(plate, 3)
	texture(plate, studs, 50, 34)

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.ZIndex = 35
	content.Parent = plate
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 7)
	layout.Parent = content

	local robux = Instance.new("ImageLabel")
	robux.Size = UDim2.fromOffset(25, 25)
	robux.BackgroundTransparency = 1
	robux.Image = "rbxassetid://70573835380997"
	robux.LayoutOrder = 1
	robux.ZIndex = 35
	robux.Parent = content
	local amount = label(content, tostring(price), UDim2.fromScale(0, 1), UDim2.fromScale(0, 0), Color3.new(1, 1, 1), textSize)
	amount.AutomaticSize = Enum.AutomaticSize.X
	amount.TextWrapped = false
	amount.LayoutOrder = 2
	amount.ZIndex = 35
	outlinedDisplay(amount)
	MenuMotion.button(window, plate)
	return plate, amount, robux
end

--[[ Shows the exclusive inventory and lets players manage their equipped units. ]]
local function buildBackpack(root, toggle, openShop)
	local player = Players.LocalPlayer
	local panel = Instance.new("Frame")
	panel.Name = "Backpack"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = shopCenter
	panel.Size = UDim2.fromOffset(shopSize.X, shopSize.Y)
	panel.BackgroundTransparency = 1
	panel.ZIndex = 30
	panel.Visible = false
	panel.Parent = root
	MenuWindows.register(panel)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function fit()
		local size = root.AbsoluteSize
		local width = if size.X < size.Y then 0.93 else 0.8
		scale.Scale = math.max(0.01, math.min(size.X * width / shopSize.X, size.Y * 0.72 / shopSize.Y))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	MenuMotion.entrance(panel)

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, -20, 0, 76)
	header.Position = UDim2.fromOffset(10, 10)
	header.BackgroundColor3 = Color3.new(1, 1, 1)
	header.ZIndex = 31
	header.Parent = panel
	addBorder(header, 4)
	local green = Instance.new("UIGradient")
	green.Color = ColorSequence.new(Color3.fromRGB(138, 255, 43), Color3.fromRGB(77, 156, 16))
	green.Rotation = 90
	green.Parent = header
	texture(header, studs, 78, 32)
	local bag = Icons.draw("Backpack", header, 94, UDim2.fromOffset(0, -18))
	bag.ZIndex = 33
	bag.AnchorPoint = Vector2.new(0.5, 0.5)
	bag.Position = UDim2.fromOffset(47, 29)
	MenuMotion.icon(panel, bag, bag)
	local title = label(header, "BACKPACK", UDim2.new(1, -180, 1, 0), UDim2.fromOffset(99, 0), Color3.new(1, 1, 1), 63)
	title.Font = Enum.Font.Arcade
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 33
	local close = Instance.new("TextButton")
	close.Position = UDim2.new(1, -67, 0, 3)
	close.Size = UDim2.fromOffset(66, 70)
	close.BackgroundColor3 = Color3.fromRGB(224, 64, 70)
	close.ZIndex = 34
	close.Parent = header
	addBorder(close, 3)
	texture(close, studs, 78, 34)
	Icons.close(close)
	MenuMotion.icon(panel, close, close.CloseIcon)
	close.Activated:Connect(function() panel.Visible = false end)
	toggle.Activated:Connect(function() panel.Visible = not panel.Visible end)

	local full = label(panel, "ALL BRAINROT SLOTS FILLED, UNEQUIP TO REPLACE", UDim2.new(1, 0, 0, 32), UDim2.fromOffset(0, -39), Color3.fromRGB(255, 133, 135), 24)
	outlinedDisplay(full)
	full.Visible = false

	local body = Instance.new("Frame")
	body.Position = UDim2.fromOffset(12, 94)
	body.Size = UDim2.new(1, -24, 1, -164)
	body.BackgroundColor3 = Color3.fromRGB(88, 211, 121)
	body.BackgroundTransparency = 0.7
	body.ZIndex = 31
	body.Parent = panel
	addBorder(body, 4)
	local empty = label(body, "YOU HAVE NO\nEXCLUSIVE\nBRAINROTS", UDim2.fromScale(0.92, 0.57), UDim2.fromScale(0.04, 0.05), Color3.new(1, 1, 1), 53)
	empty.ZIndex = 33
	outlinedDisplay(empty)
	local shopButton, shopText = pricePlate(panel, body, "", UDim2.fromOffset(170, 55), UDim2.new(0.5, -85, 0.65, 0), Color3.fromRGB(21, 255, 0), 33)
	shopText.Text = "SHOP"
	shopButton.Activated:Connect(openShop)

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.fromScale(1, 1)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.ScrollBarThickness = 6
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ZIndex = 32
	list.Parent = body
	local cards = Instance.new("Frame")
	cards.BackgroundTransparency = 1
	cards.Size = UDim2.new(1, -20, 0, 0)
	cards.AutomaticSize = Enum.AutomaticSize.Y
	cards.Position = UDim2.fromOffset(8, 8)
	cards.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(1/3, -9, 0, 219)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = cards
	local selection
	local revision
	local confirmingSale = false
	local cardOutlines = {}
	local cardOptions = {}
	local footerTop = -55
	local favorite, favoriteText, favoriteCurrency = pricePlate(panel, panel, "", UDim2.fromOffset(148, 51), UDim2.new(0, 12, 1, footerTop), Color3.new(1, 1, 1), 26)
	favorite.Name = "Favorite"
	favorite.ZIndex = 38
	favoriteCurrency.Visible = false
	local sell, sellText, sellCurrency = pricePlate(panel, panel, "", UDim2.fromOffset(148, 51), UDim2.new(0, 169, 1, footerTop), Color3.new(1, 1, 1), 26)
	sell.Name = "Sell"
	sell.ZIndex = 38
	sellCurrency.Visible = false
	sellText.Text = "SELL"
	local pulseFavorite = MenuMotion.pulse(favoriteText)
	local pulseSell = MenuMotion.pulse(sellText)
	for _, style in {
		{ button = favorite, color = Color3.fromRGB(255, 225, 54), stop = 0.73 },
		{ button = sell, color = Color3.fromRGB(255, 49, 24), stop = 0.70 },
	} do
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, style.color),
			ColorSequenceKeypoint.new(style.stop, style.color),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 245)),
		})
		gradient.Parent = style.button
	end
	local payout = label(panel, "", UDim2.new(1, -342, 0, 51), UDim2.new(0, 329, 1, footerTop), Color3.new(1, 1, 1), 23)
	payout.TextXAlignment = Enum.TextXAlignment.Left
	payout.ZIndex = 38
	outlinedDisplay(payout)

	--[[ Shows the actions available for the selected brainrot. ]]
	local function updateSelection()
		for key, outline in cardOutlines do
			outline.Enabled = selection ~= nil and selection.key == key
		end
		local hasSelection = selection ~= nil
		local starred = hasSelection and selection.favorite
		favorite.Interactable = hasSelection
		favoriteText.Text = if starred then "UNFAVORITE" else "FAVORITE"
		favoriteText.TextSize = if starred then 21 else 26
		sell.Interactable = hasSelection and not starred
		sellText.Text = if confirmingSale then "ARE YOU SURE?" else "SELL"
		sellText.TextSize = if confirmingSale then 19 else 26
		sellText.TextTransparency = if sell.Interactable then 0 else 0.42
		payout.Text = if starred then "Unfavorite to sell"
			elseif selection then "$" .. Currency.format(ReleaseBox.sellValue(selection.rarity))
			else "Select a brainrot"
	end

	favorite.Activated:Connect(function()
		if not selection then return end
		confirmingSale = false
		updateSelection()
		pulseFavorite()
		if not selection.favorite then list.CanvasPosition = Vector2.zero end
		action:FireServer("FavoriteRelease", selection.rarity, revision, not selection.favorite)
	end)
	sell.Activated:Connect(function()
		if not selection or selection.favorite then return end
		if not confirmingSale then
			confirmingSale = true
			updateSelection()
			pulseSell()
			return
		end
		confirmingSale = false
		updateSelection()
		pulseSell()
		action:FireServer("SellRelease", selection.rarity, revision, selection.slot or 0)
	end)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible or not confirmingSale then return end
		confirmingSale = false
		updateSelection()
	end)

	local function addCard(option, order, newlyFavorited)
		local rarity, equippedSlot, count = option.rarity, option.slot, option.count
		local reward = ReleaseBox.rewards[rarity]
		local card = Instance.new("Frame")
		card.LayoutOrder = order
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.BackgroundTransparency = 0.28
		card.ZIndex = 33
		card.Parent = cards
		addBorder(card, 4)
		local selectedBorder = Instance.new("UIStroke")
		selectedBorder.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		selectedBorder.Color = Color3.fromRGB(255, 233, 122)
		selectedBorder.Thickness = 4
		selectedBorder.Enabled = false
		selectedBorder.Parent = card
		cardOutlines[option.key] = selectedBorder
		cardOptions[option.key] = option
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(reward.color, Color3.new(1, 1, 1))
		gradient.Rotation = 90
		gradient.Parent = card
		texture(card, studs, 82, 34)
		local caption = label(card, reward.name .. (if count > 1 then " ×" .. count else ""), UDim2.new(1, if option.favorite then -46 else -12, 0, 35), UDim2.fromOffset(6, 6), reward.color, 19)
		caption.ZIndex = 36
		caption.TextWrapped = false
		caption.TextScaled = true
		local captionLimit = Instance.new("UITextSizeConstraint")
		captionLimit.MaxTextSize = 19
		captionLimit.Parent = caption
		outlinedDisplay(caption)
		if option.favorite then
			local star = Instance.new("ImageLabel")
			star.Name = "FavoriteStar"
			star.AnchorPoint = Vector2.new(0.5, 0.5)
			star.Position = UDim2.new(1, -26.5, 0, 27)
			star.Size = UDim2.fromOffset(39, 40)
			star.BackgroundTransparency = 1
			star.Image = "rbxassetid://113510211960473"
			star.ScaleType = Enum.ScaleType.Fit
			star.ZIndex = 36
			star.Parent = card
			if option.rarity == newlyFavorited then
				local pulseStar = MenuMotion.pulse(star)
				pulseStar()
			end
		end
		local modelFolder = ReplicatedStorage:FindFirstChild("ReleaseModels")
		local template = modelFolder and modelFolder:FindFirstChild(reward.name)
		if template and template:IsA("Model") then
			local preview = Instance.new("ViewportFrame")
			preview.Name = "ModelPreview"
			preview.BackgroundTransparency = 1
			preview.Size = UDim2.fromScale(0.96, 0.9)
			preview.Position = UDim2.fromScale(0.02, 0.05)
			preview.Ambient = Color3.fromRGB(220, 220, 220)
			preview.LightColor = Color3.new(1, 1, 1)
			preview.ZIndex = 35
			preview.Parent = card
			local world = Instance.new("WorldModel")
			world.Parent = preview
			local model = template:Clone()
			for _, item in model:GetDescendants() do
				if item:IsA("BasePart") then item.Anchored = true end
			end
			model:PivotTo(CFrame.identity)
			model.Parent = world
			local bounds, size = model:GetBoundingBox()
			local camera = Instance.new("Camera")
			camera.FieldOfView = 35
			local distance = size.Magnitude / (2 * math.tan(math.rad(camera.FieldOfView / 2))) * 0.9
			camera.CFrame = CFrame.lookAt(bounds.Position + Vector3.new(0, size.Y * 0.05, -distance), bounds.Position)
			camera.Parent = preview
			preview.CurrentCamera = camera
		end
		local rate = label(card, Currency.format(reward.shards / Board.dropInterval) .. " SPS", UDim2.fromScale(1, 0.13), UDim2.fromScale(0, 0.64), Color3.new(1, 1, 1), 23)
		rate.ZIndex = 36
		outlinedDisplay(rate)
		local selectCard = Instance.new("TextButton")
		selectCard.Name = "SelectBrainrot"
		selectCard.Size = UDim2.fromScale(1, 1)
		selectCard.BackgroundTransparency = 1
		selectCard.Text = ""
		selectCard.ZIndex = 36
		selectCard.Parent = card
		selectCard.Activated:Connect(function()
			confirmingSale = false
			selection = option
			updateSelection()
		end)
		local equip = Instance.new("TextButton")
		equip.Size = UDim2.fromScale(0.62, 0.22)
		equip.Position = UDim2.fromScale(0.19, 0.77)
		equip.BackgroundColor3 = if equippedSlot then Color3.fromRGB(63, 74, 68) else Color3.fromRGB(94, 215, 42)
		equip.BackgroundTransparency = 0.26
		equip.Text = if equippedSlot then "SET" else "EQUIP"
		equip.TextColor3 = Color3.new(1, 1, 1)
		equip.TextSize = 28
		equip.ZIndex = 37
		equip.Parent = card
		addBorder(equip, 2)
		outlinedDisplay(equip)
		equip.AnchorPoint = Vector2.new(0.5, 0.5)
		equip.Position = UDim2.fromScale(0.5, 0.88)
		MenuMotion.button(panel, equip)
		equip.Activated:Connect(function()
			action:FireServer(if equippedSlot then "UnequipRelease" else "EquipRelease", equippedSlot or rarity)
		end)
	end
	local function refresh()
		confirmingSale = false
		local encoded = player:GetAttribute("ExclusiveBackpack")
		if type(encoded) ~= "string" then
			empty.Text = "LOADING BACKPACK…"
			shopButton.Visible = false
			list.Visible = false
			return
		end
		local data = HttpService:JSONDecode(encoded)
		revision = data.revision
		local previousKey = selection and selection.key
		table.clear(cardOutlines)
		table.clear(cardOptions)
		for _, child in cards:GetChildren() do
			if child:IsA("Frame") then child:Destroy() end
		end
		local equippedCounts = {}
		local equippedTotal = 0
		local entries = {}
		local favorites = data.favorites or {}
		local newlyFavorited
		if selection and not selection.favorite and favorites[tostring(selection.rarity)] then
			newlyFavorited = selection.rarity
		end
		local function addEntry(rarity, slot, count)
			local key = if slot then "slot" .. slot .. ":" .. rarity else "owned" .. rarity
			table.insert(entries, {
				key = key, rarity = rarity, slot = slot, count = count,
				favorite = favorites[tostring(rarity)] == true, order = #entries + 1,
			})
		end
		for slot = 1, data.capacity do
			local rarity = data.equipped[tostring(slot)]
			if rarity then
				equippedTotal += 1
				equippedCounts[rarity] = (equippedCounts[rarity] or 0) + 1
				addEntry(rarity, slot, 1)
			end
		end
		for rarity = #ReleaseBox.rewards, 1, -1 do
			local count = (data.owned[tostring(rarity)] or 0) - (equippedCounts[rarity] or 0)
			if count > 0 then
				addEntry(rarity, nil, count)
			end
		end
		table.sort(entries, function(a, b)
			if a.favorite ~= b.favorite then return a.favorite end
			if a.favorite then
				local firstRate = ReleaseBox.rewards[a.rarity].shards
				local secondRate = ReleaseBox.rewards[b.rarity].shards
				if firstRate ~= secondRate then return firstRate > secondRate end
			end
			return a.order < b.order
		end)
		for order, entry in entries do addCard(entry, order, newlyFavorited) end
		selection = previousKey and cardOptions[previousKey]
		updateSelection()
		full.Visible = data.capacity > 0 and equippedTotal == data.capacity
		list.Visible = #entries > 0
		empty.Text = "YOU HAVE NO\nEXCLUSIVE\nBRAINROTS"
		empty.Visible = #entries == 0
		shopButton.Visible = #entries == 0
		favorite.Visible = #entries > 0
		sell.Visible = #entries > 0
		payout.Visible = #entries > 0
	end
	local changed = player:GetAttributeChangedSignal("ExclusiveBackpack"):Connect(refresh)
	panel.Destroying:Once(function() changed:Disconnect() end)
	favorite.Visible = false
	sell.Visible = false
	payout.Visible = false
	refresh()
end

function Shop.create(gui, toggle, backpackToggle, cashPlus)
	local root = gui:WaitForChild("HUD")
	local window = Instance.new("Frame")
	window.Name = "RobuxShop"
	window.Size = UDim2.fromOffset(shopSize.X, shopSize.Y)
	window.Position = shopCenter
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.BackgroundTransparency = 1
	window.BorderSizePixel = 0
	window.Visible = false
	MenuWindows.register(window)
	window.ZIndex = 30
	window.Parent = root
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local widthFraction = if viewport.X < viewport.Y then 0.93 else 0.8
		scale.Scale = math.max(0.01, math.min(viewport.X * widthFraction / shopSize.X, viewport.Y * 0.72 / shopSize.Y))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	MenuMotion.entrance(window)
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, -20, 0, 76)
	header.Position = UDim2.fromOffset(10, 10)
	header.BackgroundColor3 = Color3.fromRGB(77, 104, 220)
	header.BorderSizePixel = 0
	header.ZIndex = 31
	header.Parent = window
	addBorder(header, 4)
	local headerImage = Instance.new("ImageLabel")
	headerImage.Size = UDim2.fromScale(1, 1)
	headerImage.BackgroundTransparency = 1
	headerImage.Image = "rbxassetid://139098962526863"
	headerImage.ZIndex = 31
	headerImage.Parent = header
	texture(header, "rbxassetid://93859376331120", 78, 32)
	local cartIcon = Instance.new("ImageLabel")
	cartIcon.BackgroundTransparency = 1
	cartIcon.Size = UDim2.fromOffset(90, 90)
	cartIcon.Position = UDim2.fromOffset(0, -8)
	cartIcon.Image = "rbxassetid://108053068355583"
	cartIcon.ScaleType = Enum.ScaleType.Fit
	cartIcon.ZIndex = 34
	cartIcon.Parent = header
	local title = label(header, "SHOP", UDim2.new(1, -170, 1, 0), UDim2.fromOffset(109, 0), Color3.new(1, 1, 1), 98)
	title.Font = Enum.Font.Arcade
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 34
	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(66, 70)
	close.Position = UDim2.new(1, -67, 0.5, -35)
	close.BackgroundColor3 = Color3.fromRGB(224, 64, 70)
	close.Font = Enum.Font.GothamBlack
	close.Text = "×"
	close.TextSize = 27
	close.TextColor3 = Color3.new(1, 1, 1)
	close.ZIndex = 34
	close.Parent = header
	local exitImage = Instance.new("ImageLabel")
	exitImage.Size = UDim2.fromScale(1, 1)
	exitImage.BackgroundTransparency = 1
	exitImage.Image = "rbxassetid://88414253442128"
	exitImage.ZIndex = 35
	exitImage.Parent = close
	Icons.close(close)
	close.CloseIcon.ZIndex = 36
	MenuMotion.icon(window, close, close.CloseIcon)
	addBorder(close, 3)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -104)
	scroll.Position = UDim2.fromOffset(12, 94)
	scroll.BackgroundColor3 = Color3.fromRGB(48, 82, 221)
	scroll.BackgroundTransparency = 0.7
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.CanvasSize = UDim2.fromOffset(0, 1120)
	scroll.ZIndex = 31
	scroll.Parent = window
	addBorder(scroll, 4)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -28, 0, 225)
	card.Position = UDim2.fromOffset(12, 20)
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.BackgroundTransparency = 0.05
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = scroll
	local rainbow = Instance.new("UIGradient")
	rainbow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(240, 45, 45)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 187, 45)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(86, 230, 70)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(37, 207, 229)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(82, 54, 224)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(218, 53, 211)),
	})
	rainbow.Parent = card
	texture(card, studs, 78, 32)
	local cardBorder = Instance.new("UIStroke")
	cardBorder.Color = Color3.fromRGB(20, 15, 20)
	cardBorder.Thickness = 4
	cardBorder.Parent = card
	local boxIcon = Instance.new("ImageLabel")
	boxIcon.BackgroundTransparency = 1
	boxIcon.AnchorPoint = Vector2.new(0.5, 0.5)
	boxIcon.Position = UDim2.fromOffset(114, 118)
	boxIcon.Size = UDim2.fromOffset(234, 252)
	boxIcon.Image = "rbxassetid://105002019230049"
	boxIcon.ScaleType = Enum.ScaleType.Fit
	boxIcon.ZIndex = 34
	boxIcon.Parent = card
	MenuMotion.icon(window, boxIcon, boxIcon)
	local name = label(card, "Release Lucky Box!", UDim2.fromOffset(358, 44), UDim2.fromOffset(250, 17), Color3.new(1, 1, 1), 34)
	name.TextXAlignment = Enum.TextXAlignment.Left
	outlinedDisplay(name)
	name.ZIndex = 34
	local titleGradient = Instance.new("UIGradient")
	titleGradient.Color = ColorSequence.new(Color3.fromRGB(255, 225, 0), Color3.new(1, 1, 1))
	titleGradient.Rotation = 90
	titleGradient.Parent = name
	local rewardColors = {"#ACFF64", "#59DBFF", "#EE97FF", "#FFF16A", "#FF6363"}
	local lines = {}
	for _, reward in ReleaseBox.rewards do
		local rewardText = string.rep("★", reward.stars) .. " " .. reward.name
		table.insert(lines, '<font color="' .. rewardColors[reward.stars] .. '">' .. rewardText .. "</font> " .. reward.weight / 100 .. "%")
	end
	local stars = label(card, table.concat(lines, "\n"), UDim2.fromOffset(305, 110), UDim2.fromOffset(246, 61), Color3.new(1, 1, 1), 17)
	stars.TextXAlignment = Enum.TextXAlignment.Left
	stars.RichText = true
	outlinedDisplay(stars)
	stars.ZIndex = 34
	local boxPriceSize = UDim2.fromOffset(150, 53)
	local single = pricePlate(window, card, ReleaseBox.price, boxPriceSize, UDim2.new(1, -169, 0, 64), Color3.fromRGB(21, 255, 0), 32)
	local bundle = pricePlate(window, card, ReleaseBox.bundlePrice, boxPriceSize, UDim2.new(1, -169, 0, 139), Color3.fromRGB(255, 244, 0), 32)
	local eligibility = label(card, "RELEASE PACKS UNAVAILABLE", UDim2.fromOffset(169, 116), UDim2.new(1, -179, 0, 72), Color3.new(1, 1, 1), 16)
	eligibility.ZIndex = 35
	outlinedDisplay(eligibility)
	local bundleQuantity = label(card, "10× · 15% OFF", UDim2.fromOffset(106, 22), UDim2.new(1, -109, 0, 127), Color3.fromRGB(255, 108, 93), 15)
	bundleQuantity.ZIndex = 36
	bundleQuantity.Rotation = 10
	outlinedDisplay(bundleQuantity)
	local function updateReleaseAvailability()
		local allowed = Players.LocalPlayer:GetAttribute("ReleaseAllowed")
		single.Visible = allowed == true
		bundle.Visible = allowed == true
		bundleQuantity.Visible = allowed == true
		eligibility.Visible = allowed ~= true
		eligibility.Text = if allowed == nil then "CHECKING AVAILABILITY…" else "RELEASE PACKS UNAVAILABLE"
	end
	single.Activated:Connect(function() action:FireServer("PurchaseRelease", 1) end)
	bundle.Activated:Connect(function() action:FireServer("PurchaseRelease", 10) end)
	local eligibilityChanged = Players.LocalPlayer:GetAttributeChangedSignal("ReleaseAllowed"):Connect(updateReleaseAvailability)
	card.Destroying:Once(function() eligibilityChanged:Disconnect() end)
	updateReleaseAvailability()
	local function section(titleText, top, color, height)
		local sectionFrame = Instance.new("Frame")
		sectionFrame.Position = UDim2.fromOffset(0, top)
		sectionFrame.Size = UDim2.new(1, -28, 0, height)
		sectionFrame.Position = UDim2.fromOffset(12, top)
		sectionFrame.BackgroundColor3 = color
		sectionFrame.BackgroundTransparency = 1
		sectionFrame.BorderSizePixel = 0
		sectionFrame.ZIndex = 31
		sectionFrame.Parent = scroll
		if titleText ~= "" then
			local heading = label(sectionFrame, titleText, UDim2.new(1, -20, 0, 52), UDim2.fromOffset(10, 4), Color3.fromRGB(255, 234, 73), 28)
			heading.ZIndex = 32
		end
		return sectionFrame
	end
	local function offer(parent, index, iconId, caption, columns, color, top, price, productId, passKey)
		local tile = Instance.new("Frame")
		local column = (index - 1) % columns
		local row = math.floor((index - 1) / columns)
		tile.Position = UDim2.new(column / columns, 0, 0, top + row * 252)
		tile.Size = UDim2.new(1 / columns, -14, 0, 235)
		tile.BackgroundColor3 = Color3.new(1, 1, 1)
		tile.BackgroundTransparency = 0.05
		tile.BorderSizePixel = 0
		tile.ZIndex = 32
		tile.Parent = parent
		addBorder(tile, 4)
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		gradient.Rotation = 90
		gradient.Parent = tile
		texture(tile, studs, 82, 33)
		local icon = Instance.new("ImageLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.new(1, -28, 0, 100)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0.5, 0, 0, 61)
		icon.Image = iconId
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ZIndex = 34
		icon.Parent = tile
		MenuMotion.icon(window, tile, icon)
		local description = label(tile, caption, UDim2.new(1, -10, 0, 54), UDim2.fromOffset(5, 113), Color3.new(1, 1, 1), 17)
		description.ZIndex = 34
		outlinedDisplay(description)
		local purchase, amount, robux = pricePlate(window, tile, price, UDim2.new(0.6, 0, 0, 48), UDim2.new(0.2, 0, 1, -58), Color3.fromRGB(21, 255, 0), 28)
		if productId then
			purchase.Activated:Connect(function()
				if Players.LocalPlayer:GetAttribute("ShopPurchasesReady") == true then
					MarketplaceService:PromptProductPurchase(Players.LocalPlayer, productId)
				end
			end)
		end
		if passKey then
			local function refreshOwnership()
				local owned = Players.LocalPlayer:GetAttribute("Pass_" .. passKey) == true
				robux.Visible = not owned
				amount.Text = if owned then "OWNED" else tostring(price)
			end
			Players.LocalPlayer:GetAttributeChangedSignal("Pass_" .. passKey):Connect(refreshOwnership)
			refreshOwnership()
			purchase.Activated:Connect(function()
				if Players.LocalPlayer:GetAttribute("Pass_" .. passKey) ~= true then
					MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, ShopProducts.passes[passKey])
				end
			end)
		end
		return description
	end
	local passesSection = section("", 265, Color3.fromRGB(35, 33, 36), 235)
	for index, entry in {
		{"2× CASH + VIP BADGE", "rbxassetid://129282245245991", 199, Color3.fromRGB(255, 234, 0), "vip"},
		{"AUTO COLLECT", "rbxassetid://98367780546736", 99, Color3.fromRGB(255, 0, 0), "autoCollect"},
		{"SPEED SHOES", "rbxassetid://124557285653590", 59, Color3.fromRGB(0, 43, 255), "speed"},
	} do
		offer(passesSection, index, entry[2], entry[1], 3, entry[4], 0, entry[3], nil, entry[5])
	end
	local cashSectionTop = 530
	local cashSection = section("CASH", cashSectionTop, Color3.fromRGB(39, 111, 36), 365)
	local cashLabels = {}
	local cashOffers = {
		{"1 HOUR", 3600, "rbxassetid://127864161306711", 19, 3738046124},
		{"6 HOURS", 21600, "rbxassetid://80904702438843", 39, 3738046197},
		{"24 HOURS", 86400, "rbxassetid://98010143417484", 99, 3738046283},
		{"1 WEEK", 604800, "rbxassetid://75938244642226", 399, 3738046365},
	}
	for index, entry in cashOffers do
		cashLabels[index] = offer(cashSection, index, entry[3], entry[1], 4, Color3.fromRGB(81, 157, 46), 60, entry[4], entry[5])
	end
	local codesSection = section("CODES", 910, Color3.fromRGB(65, 70, 82), 180)
	local codeFrame = Instance.new("Frame")
	codeFrame.Name = "CodeInput"
	codeFrame.AnchorPoint = Vector2.new(0.5, 0)
	codeFrame.Position = UDim2.new(0.5, 0, 0, 60)
	codeFrame.Size = UDim2.fromOffset(438, 92)
	codeFrame.BackgroundColor3 = Color3.new(1, 1, 1)
	codeFrame.BackgroundTransparency = 0.2
	codeFrame.ZIndex = 33
	codeFrame.Parent = codesSection
	addBorder(codeFrame, 4)
	texture(codeFrame, studs, 95, 34)
	local codeInput = Instance.new("TextBox")
	codeInput.Name = "Code"
	codeInput.Size = UDim2.new(1, -101, 1, 0)
	codeInput.BackgroundTransparency = 1
	codeInput.ClearTextOnFocus = false
	codeInput.PlaceholderText = "CODE HERE"
	codeInput.PlaceholderColor3 = Color3.new(0, 0, 0)
	codeInput.Text = ""
	codeInput.TextColor3 = Color3.new(0, 0, 0)
	codeInput.Font = Enum.Font.LuckiestGuy
	codeInput.TextSize = 50
	codeInput.TextScaled = true
	codeInput.TextXAlignment = Enum.TextXAlignment.Center
	codeInput.TextYAlignment = Enum.TextYAlignment.Center
	codeInput.ZIndex = 35
	codeInput.Parent = codeFrame
	local codeTextLimit = Instance.new("UITextSizeConstraint")
	codeTextLimit.MaxTextSize = 48
	codeTextLimit.Parent = codeInput
	local redeem = Instance.new("ImageButton")
	redeem.Name = "Redeem"
	redeem.AnchorPoint = Vector2.new(0.5, 0.5)
	redeem.Position = UDim2.new(1, -50, 0.5, 0)
	redeem.Size = UDim2.fromOffset(81, 81)
	redeem.BackgroundTransparency = 1
	redeem.Image = "rbxassetid://122516863650091"
	redeem.ZIndex = 35
	redeem.Parent = codeFrame
	MenuMotion.button(window, redeem)
	local codeStatus = label(codesSection, "", UDim2.new(1, -24, 0, 25), UDim2.fromOffset(12, 153), Color3.new(1, 1, 1), 18)
	codeStatus.ZIndex = 35
	local function submitCode()
		if #codeInput.Text == 0 or #codeInput.Text > 32 then
			codeStatus.Text = "Enter a valid code"
			return
		end
		action:FireServer("RedeemCode", codeInput.Text)
	end
	redeem.Activated:Connect(submitCode)
	codeInput.FocusLost:Connect(function(enterPressed)
		if enterPressed then submitCode() end
	end)
	local codeResponse = action.OnClientEvent:Connect(function(message, _, event)
		if event == "CodeStatus" then codeStatus.Text = message end
	end)
	window.Destroying:Once(function() codeResponse:Disconnect() end)
	local player = Players.LocalPlayer
	local function refreshCashOffers()
		local production = player:GetAttribute("ShardProduction") or 0
		local sellRate = player:GetAttribute("SellRate") or 0
		local multiplier = player:GetAttribute("SellMultiplier") or 1
		local premium = if player.MembershipType == Enum.MembershipType.Premium then 1.2 else 1
		local perSecond = math.min(production, sellRate) * Board.shardPrice * multiplier * premium
		for index, entry in cashOffers do
			cashLabels[index].Text = entry[1] .. "\n~$" .. Currency.format(math.floor(perSecond * entry[2]))
		end
	end
	for _, attribute in {"ShardProduction", "SellRate", "SellMultiplier"} do
		player:GetAttributeChangedSignal(attribute):Connect(refreshCashOffers)
	end
	player:GetPropertyChangedSignal("MembershipType"):Connect(refreshCashOffers)
	refreshCashOffers()
	cashPlus.Activated:Connect(function()
		window.Visible = true
		scroll.CanvasPosition = Vector2.new(0, cashSectionTop * scale.Scale)
	end)
	toggle.Activated:Connect(function()
		window.Visible = not window.Visible
		if window.Visible then scroll.CanvasPosition = Vector2.zero end
	end)
	close.Activated:Connect(function() window.Visible = false end)
	buildBackpack(root, backpackToggle, function()
		window.Visible = true
		scroll.CanvasPosition = Vector2.zero
	end)
end

return Shop
