local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReleaseBox = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("ReleaseBox"))
local Shop = {}

local function rounded(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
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

function Shop.create(gui, toggle, backpackToggle)
	local root = gui:WaitForChild("HUD")
	local window = Instance.new("Frame")
	window.Name = "RobuxShop"
	window.Size = UDim2.fromOffset(430, 370)
	window.Position = UDim2.fromScale(0.5, 0.45)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.BackgroundColor3 = Color3.fromRGB(24, 34, 54)
	window.BorderSizePixel = 0
	window.Visible = false
	window.ZIndex = 30
	window.Parent = root
	rounded(window, 16)
	local border = Instance.new("UIStroke")
	border.Color = Color3.fromRGB(12, 18, 28)
	border.Thickness = 4
	border.Parent = window
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		scale.Scale = math.clamp(math.min((viewport.X - 36) / 430, (viewport.Y - 100) / 370), 0.25, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, -20, 0, 55)
	header.Position = UDim2.fromOffset(10, 10)
	header.BackgroundColor3 = Color3.fromRGB(137, 72, 224)
	header.BorderSizePixel = 0
	header.ZIndex = 31
	header.Parent = window
	rounded(header, 10)
	local title = label(header, "SHOP", UDim2.new(1, -70, 1, 0), UDim2.fromOffset(12, 0), Color3.new(1, 1, 1), 28)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.ZIndex = 32
	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(38, 38)
	close.Position = UDim2.new(1, -47, 0.5, -19)
	close.BackgroundColor3 = Color3.fromRGB(224, 64, 70)
	close.Font = Enum.Font.GothamBlack
	close.Text = "×"
	close.TextSize = 27
	close.TextColor3 = Color3.new(1, 1, 1)
	close.ZIndex = 32
	close.Parent = header
	rounded(close, 8)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -24, 0, 274)
	card.Position = UDim2.fromOffset(12, 78)
	card.BackgroundColor3 = Color3.fromRGB(56, 46, 100)
	card.BorderSizePixel = 0
	card.ZIndex = 31
	card.Parent = window
	rounded(card, 12)
	local name = label(card, "RELEASE LUCKY BOX", UDim2.new(1, -20, 0, 42), UDim2.fromOffset(10, 10), Color3.fromRGB(255, 215, 80), 24)
	name.ZIndex = 32
	local subtitle = label(card, "EXCLUSIVE BRAINROTS", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 50), Color3.fromRGB(133, 231, 255), 16)
	subtitle.ZIndex = 32
	local lines = {}
	for _, reward in ReleaseBox.rewards do
		table.insert(lines, string.rep("★", reward.stars) .. " " .. reward.name .. "  " .. reward.weight / 100 .. "%")
	end
	local stars = label(card, table.concat(lines, "\n"), UDim2.new(1, -20, 0, 108), UDim2.fromOffset(10, 75), Color3.fromRGB(255, 212, 89), 14)
	stars.ZIndex = 32
	local info = label(card, ReleaseBox.price .. " Robux  ·  Five exclusive brainrots", UDim2.new(1, -30, 0, 28), UDim2.fromOffset(15, 180), Color3.new(1, 1, 1), 16)
	info.ZIndex = 32
	local unavailable = label(card, "COMING SOON", UDim2.new(1, -70, 0, 48), UDim2.fromOffset(35, 210), Color3.fromRGB(209, 217, 227), 19)
	unavailable.BackgroundColor3 = Color3.fromRGB(65, 75, 92)
	unavailable.BackgroundTransparency = 0
	unavailable.ZIndex = 32
	rounded(unavailable, 10)
	toggle.Activated:Connect(function() window.Visible = not window.Visible end)
	close.Activated:Connect(function() window.Visible = false end)
	local backpack = Instance.new("Frame")
	backpack.Name = "Backpack"
	backpack.Size = UDim2.fromOffset(350, 280)
	backpack.Position = UDim2.fromScale(0.5, 0.45)
	backpack.AnchorPoint = Vector2.new(0.5, 0.5)
	backpack.BackgroundColor3 = Color3.fromRGB(24, 34, 54)
	backpack.BorderSizePixel = 0
	backpack.Visible = false
	backpack.ZIndex = 30
	backpack.Parent = root
	rounded(backpack, 16)
	local backpackScale = Instance.new("UIScale")
	backpackScale.Parent = backpack
	local function fitBackpack()
		local viewport = root.AbsoluteSize
		backpackScale.Scale = math.clamp(math.min((viewport.X - 36) / 350, (viewport.Y - 100) / 280), 0.25, 1)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitBackpack)
	fitBackpack()
	local backpackTitle = label(backpack, "BACKPACK", UDim2.new(1, -60, 0, 50), UDim2.fromOffset(10, 10), Color3.fromRGB(146, 222, 255), 24)
	backpackTitle.ZIndex = 31
	local empty = label(backpack, "Your exclusive brainrots will appear here.", UDim2.new(1, -30, 0, 90), UDim2.fromOffset(15, 90), Color3.new(1, 1, 1), 16)
	empty.ZIndex = 31
	local backpackClose = Instance.new("TextButton")
	backpackClose.Size = UDim2.fromOffset(38, 38)
	backpackClose.Position = UDim2.new(1, -48, 0, 10)
	backpackClose.BackgroundColor3 = Color3.fromRGB(224, 64, 70)
	backpackClose.Font = Enum.Font.GothamBlack
	backpackClose.Text = "×"
	backpackClose.TextSize = 27
	backpackClose.TextColor3 = Color3.new(1, 1, 1)
	backpackClose.ZIndex = 31
	backpackClose.Parent = backpack
	rounded(backpackClose, 8)
	backpackToggle.Activated:Connect(function()
		backpack.Visible = not backpack.Visible
		if backpack.Visible then window.Visible = false end
	end)
	backpackClose.Activated:Connect(function() backpack.Visible = false end)
end

return Shop
