local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules")
local Board = require(modules:WaitForChild("Board"))
local Currency = require(modules:WaitForChild("Currency"))
local Icons = require(script.Parent.PackIcons)
local Index = {}

local function label(parent, text, size, position, fontSize)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Size = size
	item.Position = position
	item.Font = Enum.Font.GothamBlack
	item.Text = text
	item.TextColor3 = Color3.new(1, 1, 1)
	item.TextSize = fontSize
	item.TextStrokeTransparency = 0.2
	item.TextWrapped = true
	item.Parent = parent
	return item
end

local function rounded(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addImageSurface(parent, image, transparency, tileSize)
	local surface = Instance.new("ImageLabel")
	surface.Name = "StuddedSurface"
	surface.Size = UDim2.fromScale(1, 1)
	surface.BackgroundTransparency = 1
	surface.Image = image
	surface.ImageTransparency = transparency or 0
	surface.ScaleType = if tileSize then Enum.ScaleType.Tile else Enum.ScaleType.Stretch
	if tileSize then surface.TileSize = tileSize end
	surface.ZIndex = parent.ZIndex
	surface.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = surface
	return surface
end

function Index.create()
	local gui = Instance.new("ScreenGui")
	gui.Name = "BrainrotIndex"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui

	local toggle = Instance.new("TextButton")
	toggle.Name = "IndexToggle"
	toggle.Size = UDim2.fromOffset(170, 44)
	toggle.Position = UDim2.new(1, -14, 0.5, -32)
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.BackgroundColor3 = Color3.fromRGB(146, 222, 255)
	toggle.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	toggle.Text = "INDEX"
	toggle.TextSize = 20
	toggle.TextColor3 = Color3.fromRGB(20, 38, 48)
	toggle.TextXAlignment = Enum.TextXAlignment.Right
	toggle.Parent = root
	rounded(toggle, 13)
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
	togglePadding.PaddingRight = UDim.new(0, 14)
	togglePadding.Parent = toggle
	local book = Instance.new("ImageLabel")
	book.BackgroundTransparency = 1
	book.Size = UDim2.fromOffset(30, 30)
	book.Position = UDim2.fromOffset(10, 7)
	book.Image = "rbxassetid://139708774639649"
	book.ScaleType = Enum.ScaleType.Fit
	book.Parent = toggle
	local toggleScale = Instance.new("UIScale")
	toggleScale.Parent = toggle
	local function fitToggle()
		local viewport = root.AbsoluteSize
		toggleScale.Scale = math.clamp(math.min(viewport.X / 800, viewport.Y / 600), 0.6, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitToggle)
	fitToggle()

	local window = Instance.new("Frame")
	window.Name = "IndexWindow"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(850, 500)
	window.BackgroundColor3 = Color3.fromRGB(29, 37, 60)
	window.Visible = false
	window.Parent = root
	addImageSurface(window, Icons.frame("Purple"), 0.88, UDim2.fromOffset(300, 78))
	rounded(window, 16)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(9, 16, 29)
	stroke.Thickness = 4
	stroke.Parent = window
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local size = root.AbsoluteSize
		local hudScale = math.clamp(math.min(size.X / 800, size.Y / 600), 0.45, 1)
		local sideSpace = 26 + 280 * hudScale
		local topSpace = 55 * hudScale
		local bottomSpace = 160 * hudScale
		local availableHeight = math.max(50, size.Y - topSpace - bottomSpace)
		scale.Scale = math.clamp(math.min((size.X - 2 * sideSpace) / 850, availableHeight / 500), 0.1, 1)
		window.Position = UDim2.new(0.5, 0, 0, topSpace + availableHeight / 2)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = Instance.new("ImageLabel")
	header.Name = "Header"
	header.BackgroundTransparency = 1
	header.Image = "rbxassetid://80880187294365"
	header.Size = UDim2.new(1, -24, 0, 60)
	header.Position = UDim2.fromOffset(12, 10)
	header.Parent = window
	local title = label(header, "BRAINROT INDEX", UDim2.new(1, -90, 1, 0), UDim2.fromOffset(22, 0), 27)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(44, 44)
	close.Position = UDim2.new(1, -51, 0.5, -22)
	close.BackgroundColor3 = Color3.fromRGB(223, 65, 69)
	close.Font = Enum.Font.GothamBlack
	close.Text = "×"
	close.TextColor3 = Color3.new(1, 1, 1)
	close.TextSize = 30
	close.Parent = header
	rounded(close, 9)

	local list = Instance.new("ScrollingFrame")
	list.Name = "BrainrotGrid"
	list.Position = UDim2.fromOffset(20, 85)
	list.Size = UDim2.fromOffset(530, 344)
	list.BackgroundColor3 = Color3.fromRGB(17, 24, 40)
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = window
	rounded(list, 10)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 10)
	padding.Parent = list
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(122, 138)
	grid.CellPadding = UDim2.fromOffset(7, 7)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = list

	local detail = Instance.new("Frame")
	detail.Name = "Details"
	detail.Position = UDim2.fromOffset(565, 85)
	detail.Size = UDim2.fromOffset(265, 344)
	detail.BackgroundColor3 = Color3.fromRGB(40, 53, 77)
	detail.Parent = window
	rounded(detail, 10)
	local detailTitle = label(detail, "", UDim2.new(1, -24, 0, 78), UDim2.fromOffset(12, 28), 24)
	local detailTier = label(detail, "", UDim2.new(1, -24, 0, 48), UDim2.fromOffset(12, 126), 20)
	local detailYield = label(detail, "", UDim2.new(1, -24, 0, 60), UDim2.fromOffset(12, 202), 18)
	detailYield.TextColor3 = Color3.fromRGB(193, 245, 112)
	local footer = label(window, "15 BRAINROTS  •  5 TIERS", UDim2.fromOffset(530, 42), UDim2.fromOffset(20, 442), 19)
	footer.BackgroundColor3 = Color3.fromRGB(17, 24, 40)
	footer.BackgroundTransparency = 0
	footer.ZIndex = 2
	rounded(footer, 10)
	local claim = Instance.new("TextButton")
	claim.Name = "ClaimAll"
	claim.Position = UDim2.fromOffset(565, 442)
	claim.Size = UDim2.fromOffset(265, 42)
	claim.BackgroundColor3 = Color3.fromRGB(116, 203, 70)
	claim.Font = Enum.Font.GothamBlack
	claim.TextColor3 = Color3.new(1, 1, 1)
	claim.TextSize = 17
	claim.Parent = window
	rounded(claim, 10)

	local cardImages = {"rbxassetid://105847562945222", "rbxassetid://101109265270105", "rbxassetid://78777511179772", "rbxassetid://105945070177153", "rbxassetid://96058623308571"}
	local player = Players.LocalPlayer
	local action = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("BoardAction")
	local names = {}
	local selected = 1
	local function refresh()
		local progress = player:GetAttribute("IndexProgress") or ""
		local count, reward = 0, 0
		for index, form in Board.tiers do
			local status = string.sub(progress, index, index)
			local unlocked = status == "1" or status == "2"
			if unlocked then count += 1 end
			if status == "1" then reward += form.buyPrice end
			if names[index] then names[index].Text = if unlocked then form.label else "???" end
		end
		local form = Board.tiers[selected]
		local status = string.sub(progress, selected, selected)
		detailTitle.Text = if status == "1" or status == "2" then form.label else "???"
		detailTier.Text = "Tier " .. form.tier .. "  " .. string.rep(utf8.char(0x2605), form.stars)
		detailYield.Text = if status == "1" or status == "2" then Currency.format(form.shards) .. " shards / 5s" else "??? shards / 5s"
		footer.Text = "Unlocked: " .. count .. " / " .. #Board.tiers
		claim.Text = if reward > 0 then "Claim all  $" .. Currency.format(reward) else "No rewards to claim"
		claim.AutoButtonColor = reward > 0
	end
	for index, form in Board.tiers do
		local card = Instance.new("ImageButton")
		card.Name = "Brainrot" .. index
		card.LayoutOrder = index
		card.BackgroundTransparency = 1
		card.Image = cardImages[form.tier]
		card.Parent = list
		local cardName = label(card, form.label, UDim2.new(1, -12, 0, 72), UDim2.fromOffset(6, 16), 12)
		names[index] = cardName
		label(card, "Tier " .. form.tier .. "  " .. string.rep(utf8.char(0x2605), form.stars), UDim2.new(1, -8, 0, 38), UDim2.fromOffset(4, 90), 12)
		card.Activated:Connect(function()
			selected = index
			refresh()
		end)
	end
	player:GetAttributeChangedSignal("IndexProgress"):Connect(refresh)
	claim.Activated:Connect(function() action:FireServer("ClaimIndexRewards") end)
	refresh()
	toggle.Activated:Connect(function() window.Visible = not window.Visible end)
	close.Activated:Connect(function() window.Visible = false end)
end

return Index
