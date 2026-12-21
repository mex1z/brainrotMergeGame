-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Currency = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("Currency"))
local Board = require(ReplicatedStorage.Shared.Modules.Board)
local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)

local Rebirth = {}
local designSize = Vector2.new(969, 606)
local studTexture = "rbxassetid://90209837303824"
local fillTiming = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- // FUNCTIONS // --

--[[ Gives a surface its color, outline, and texture. ]]
local function style(surface, top, bottom, transparency, border, tileSize)
	surface.BackgroundColor3 = top
	surface.BackgroundTransparency = transparency
	surface.BorderSizePixel = 0
	if bottom then
		surface.BackgroundColor3 = Color3.new(1, 1, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(top, bottom)
		gradient.Rotation = 90
		gradient.Parent = surface
	end

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = border
	stroke.Parent = surface

	if tileSize then
		local studs = Instance.new("ImageLabel")
		studs.Name = "Studs"
		studs.BackgroundTransparency = 1
		studs.Size = UDim2.fromScale(1, 1)
		studs.Image = studTexture
		studs.ImageTransparency = 0.5
		studs.ScaleType = Enum.ScaleType.Tile
		studs.TileSize = UDim2.fromOffset(tileSize, tileSize)
		studs.ZIndex = surface.ZIndex + 1
		studs.Parent = surface
	end
end

--[[ Places a named element within the design canvas. ]]
local function place(class, parent, name, x, y, width, height, zIndex)
	local item = Instance.new(class)
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.BackgroundTransparency = 1
	item.ZIndex = zIndex
	item.Parent = parent
	return item
end

--[[ Creates outlined copy that fits its assigned space. ]]
local function label(parent, name, value, x, y, width, height, zIndex, font, maxSize)
	local item = place("TextLabel", parent, name, x, y, width, height, zIndex)
	item.Text = value
	item.Font = font
	item.TextColor3 = Color3.new(1, 1, 1)
	item.TextScaled = true

	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MaxTextSize = maxSize
	sizeLimit.Parent = item

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 3
	stroke.Parent = item
	return item
end

--[[ Builds the Rebirth window and displays the player's shard progress. ]]
function Rebirth.create(root, toggle, wallet)
	local player = Players.LocalPlayer
	local action = ReplicatedStorage.Shared:WaitForChild("Remotes"):WaitForChild("BoardAction")
	local walletBonus = label(wallet, "RebirthMultiplier", "", 0, 0, 176, 22, 2, Enum.Font.GothamMedium, 15)
	walletBonus.TextXAlignment = Enum.TextXAlignment.Left
	walletBonus.UIStroke.Enabled = false
	walletBonus.BackgroundColor3 = Color3.fromRGB(19, 29, 48)
	walletBonus.BackgroundTransparency = 0.15
	local bonusCorner = Instance.new("UICorner")
	bonusCorner.CornerRadius = UDim.new(0, 6)
	bonusCorner.Parent = walletBonus
	local bonusPadding = Instance.new("UIPadding")
	bonusPadding.PaddingLeft = UDim.new(0, 8)
	bonusPadding.PaddingRight = UDim.new(0, 8)
	bonusPadding.Parent = walletBonus
	local window = place("Frame", root, "RebirthWindow", 0, 0, designSize.X, designSize.Y, 30)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Visible = false
	MenuWindows.register(window)
	MenuMotion.entrance(window)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local widthFraction = if viewport.X < viewport.Y then 0.93 else 0.80
		scale.Scale = math.max(0.01, math.min(viewport.X * widthFraction / designSize.X, viewport.Y * 0.72 / designSize.Y))
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local header = place("Frame", window, "Header", 3, 3, 874, 92, 32)
	style(header, Color3.fromRGB(223, 65, 255), Color3.fromRGB(79, 37, 95), 0, 5, 90)
	local icon = Icons.draw("Rebirth", header, 132, UDim2.fromOffset(-15, -21))
	icon.ZIndex = 35
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromOffset(51, 45)
	MenuMotion.icon(window, icon, icon)
	local title = label(header, "Title", "REBIRTH", 128, 3, 610, 84, 35, Enum.Font.Arcade, 86)
	title.TextXAlignment = Enum.TextXAlignment.Left

	local close = place("TextButton", window, "Close", 883, 3, 82, 92, 34)
	style(close, Color3.fromRGB(255, 57, 34), Color3.fromRGB(162, 34, 28), 0, 5, 90)
	Icons.close(close)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.ZIndex = 36
	MenuMotion.icon(window, close, close.CloseIcon)

	local body = place("Frame", window, "Body", 3, 109, 963, 494, 31)
	body.Active = true
	style(body, Color3.fromRGB(150, 255, 153), nil, 0.7, 5)
	local card = place("Frame", body, "RebirthCard", 32, 21, 898, 441, 32)
	style(card, Color3.fromRGB(223, 65, 255), Color3.new(1, 1, 1), 0.6, 5, 95)

	local progress = place("Frame", card, "ShardProgress", 88, 52, 721, 90, 34)
	style(progress, Color3.fromRGB(46, 49, 64), nil, 0, 2, 90)
	local fill = place("Frame", progress, "Fill", 0, 0, 0, 0, 34)
	fill.BackgroundColor3 = Color3.fromRGB(65, 255, 71)
	fill.BackgroundTransparency = 0
	local count = label(progress, "ShardCount", "", 12, 0, 697, 90, 36, Enum.Font.LuckiestGuy, 40)

	local benefits = label(card, "Benefits", "BENEFITS:", 85, 181, 310, 39, 35, Enum.Font.LuckiestGuy, 36)
	benefits.TextXAlignment = Enum.TextXAlignment.Left
	for index, copy in {
		"Reset cash, shards, sell speed, and regular brainrots",
		"Keep exclusive brainrots and collected index rewards",
	} do
		local line = label(card, "Benefit" .. index, "•  " .. string.upper(copy), 21, 231 + (index - 1) * 30, 856, 30, 35, Enum.Font.LuckiestGuy, 28)
		line.TextXAlignment = Enum.TextXAlignment.Left
	end

	local reward = label(card, "Reward", "", 21, 291, 856, 30, 35, Enum.Font.LuckiestGuy, 28)
	reward.TextXAlignment = Enum.TextXAlignment.Left
	local rebirthButton = place("TextButton", card, "RebirthButton", 334, 339, 230, 61, 34)
	rebirthButton.AnchorPoint = Vector2.new(0.5, 0.5)
	rebirthButton.Position = UDim2.fromOffset(449, 369.5)
	rebirthButton.Text = ""
	style(rebirthButton, Color3.fromRGB(136, 73, 246), nil, 0.2, 2, 63)
	local caption = label(rebirthButton, "Caption", "REBIRTH", 0, 0, 230, 61, 36, Enum.Font.LuckiestGuy, 40)
	MenuMotion.button(window, rebirthButton)
	local status = label(card, "Availability", "", 199, 404, 500, 28, 35, Enum.Font.LuckiestGuy, 21)
	local fillTween
	local fillFraction = 0

	local function refresh()
		local shards = player:GetAttribute("Shards") or 0
		local multiplier = player:GetAttribute("RebirthMultiplier") or 1
		local cost = Board.rebirthCost(multiplier)
		local remaining = if cost then math.max(0, cost - shards) else 0
		local canClaim = cost ~= nil and remaining == 0
		local fraction = if cost then math.clamp(shards / cost, 0, 1) else 1
		if fraction ~= fillFraction then
			fillFraction = fraction
			if fillTween then fillTween:Destroy() end
			local target = UDim2.fromScale(fraction, 1)
			if window.Visible then
				fillTween = TweenService:Create(fill, fillTiming, { Size = target })
				fillTween:Play()
			else
				fillTween = nil
				fill.Size = target
			end
		end
		walletBonus.Text = "Rebirth Multiplier: " .. multiplier .. "x"
		count.Text = if cost then string.upper(Currency.format(math.min(shards, cost)) .. "/" .. Currency.format(cost) .. " SHARDS") else "MAX REBIRTH"
		reward.Text = if cost then "•  EARN PERMANENT " .. (multiplier + 1) .. "X CASH FROM SHARD SALES" else "•  " .. multiplier .. "X CASH FROM SHARD SALES ACTIVE"
		rebirthButton.Interactable = canClaim
		rebirthButton.AutoButtonColor = canClaim
		rebirthButton.BackgroundColor3 = if canClaim then Color3.fromRGB(136, 73, 246) else Color3.fromRGB(91, 78, 110)
		caption.Text = if cost then "REBIRTH" else "MAXED"
		status.Text = if not cost then "PERMANENT BONUS ACTIVE" elseif canClaim then "" else string.upper("Need " .. Currency.format(remaining) .. " more shards")
	end

	local shardConnection = player:GetAttributeChangedSignal("Shards"):Connect(refresh)
	local multiplierConnection = player:GetAttributeChangedSignal("RebirthMultiplier"):Connect(refresh)
	window.Destroying:Once(function()
		shardConnection:Disconnect()
		multiplierConnection:Disconnect()
		if fillTween then fillTween:Destroy() end
	end)
	refresh()
	rebirthButton.Activated:Connect(function()
		if rebirthButton.Interactable then
			action:FireServer("Rebirth", player:GetAttribute("RebirthMultiplier") or 1)
		end
	end)

	close.Activated:Connect(function()
		window.Visible = false
	end)
	toggle.Activated:Connect(function()
		window.Visible = not window.Visible
	end)
end

-- // INITIALIZATION // --
return Rebirth
