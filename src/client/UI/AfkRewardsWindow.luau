-- // VARIABLES // --
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CinematicLease = require(script.Parent.CinematicLease)
local GameSfx = require(script.Parent.GameSfx)
local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)
local shared = ReplicatedStorage:WaitForChild("Shared")
local Currency = require(shared.Modules.Currency)

local remote = shared.Remotes:WaitForChild("AfkRewards")
local AfkRewardsWindow = {}
local assets = {
	header = "rbxassetid://135179663898005",
	close = "rbxassetid://116539994634771",
	studs = "rbxassetid://90209837303824",
	skull = "rbxassetid://128209718459440",
	title = "rbxassetid://107901320327271",
}
local restPosition = UDim2.fromScale(0.5, 0.5)
local rewardTextSize = 64
local rewardWordSpacing = 12
local blue = Color3.fromRGB(0, 119, 255)
local white = Color3.new(1, 1, 1)

-- // FUNCTIONS // --
--[[ Places an element within the reward design canvas. ]]
local function place(parent, class, name, x, y, width, height)
	local item = Instance.new(class)
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	item.ZIndex = parent.ZIndex + 1
	item.Parent = parent
	return item
end

--[[ Applies a backing color and opacity. ]]
local function fill(item, color, opacity)
	item.BackgroundColor3 = Color3.fromHex(color)
	item.BackgroundTransparency = 1 - opacity
end

--[[ Defines the outline around a surface. ]]
local function outline(item, thickness, mode)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = thickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = item
end

--[[ Places a centered label in its design slot. ]]
local function label(parent, name, value, x, y, width, height, size)
	local item = place(parent, "TextLabel", name, x, y, width, height)
	item.Font = Enum.Font.LuckiestGuy
	item.Text = value
	item.TextColor3 = white
	item.TextSize = size
	outline(item, 3, Enum.ApplyStrokeMode.Contextual)
	return item
end

--[[ Adds a gradient face and the shared stud texture to a surface. ]]
local function addFace(parent, asset, width, height)
	local face = place(parent, "ImageLabel", "Face", 0, 0, width, height)
	face.Image = asset or ""
	outline(face, 2)
	local studs = place(face, "ImageLabel", "Studs", 0, 0, width, height)
	studs.Image = assets.studs
	studs.ImageTransparency = 0.5
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(height, height)
	return face
end

--[[ Builds the title and close control. ]]
local function buildHeader(window)
	local header = place(window, "Frame", "Header", 0, 0, 876, 98)
	fill(header, "#8E8E8E", 166 / 255)
	outline(header, 4)
	local headerFace = addFace(header, assets.header, 876, 90)
	local title = place(headerFace, "ImageLabel", "Title", 132, 15, 529, 61)
	title.Image = assets.title
	title.ScaleType = Enum.ScaleType.Fit
	title.ZIndex += 1
	local close = place(window, "TextButton", "Close", 883, 0, 82, 98)
	close.Text = ""
	close.AutoButtonColor = false
	fill(close, "#FF0000", 166 / 255)
	outline(close, 4)
	addFace(close, assets.close, 82, 90)
	Icons.close(close)
	close.CloseIcon.Position = UDim2.fromOffset(41, 45)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.ZIndex = close.ZIndex + 4
	MenuMotion.icon(window, close, close.CloseIcon)
	local skull = place(window, "ImageLabel", "Skull", -29, -32, 146, 146)
	skull.Image = assets.skull
	skull.ZIndex = 42
	return close
end

--[[ Builds the reward message and its acknowledgement control. ]]
local function buildBody(window)
	local panel = place(window, "Frame", "Panel", 0, 106, 969, 500)
	outline(panel, 4)
	local row = place(panel, "Frame", "RewardLine", 0, 155, 969, 66)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, rewardWordSpacing)
	layout.Parent = row
	local prefix = label(row, "Prefix", "YOU’VE GAINED", 0, 0, 0, 66, rewardTextSize)
	local count = label(row, "Amount", "", 0, 0, 0, 66, rewardTextSize)
	local unit = label(row, "Unit", "SHARDS", 0, 0, 0, 66, rewardTextSize)
	for index, part in { prefix, count, unit } do
		part.LayoutOrder = index
		part.AutomaticSize = Enum.AutomaticSize.X
	end
	local countGradient = Instance.new("UIGradient")
	countGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, blue),
		ColorSequenceKeypoint.new(0.28, blue),
		ColorSequenceKeypoint.new(1, white),
	})
	countGradient.Parent = count
	local unitGradient = Instance.new("UIGradient")
	unitGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, blue),
		ColorSequenceKeypoint.new(0.70, blue),
		ColorSequenceKeypoint.new(0.83, white),
		ColorSequenceKeypoint.new(0.92, Color3.fromRGB(0, 208, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 208, 255)),
	})
	unitGradient.Parent = unit
	local secondLine = label(panel, "SecondLine", "WHILE YOU WERE AFK!", 0, 219, 969, 66, rewardTextSize)
	local okay = place(panel, "TextButton", "Okay", 0, 0, 173, 57)
	okay.AnchorPoint = Vector2.new(0.5, 0)
	okay.Position = UDim2.new(0.5, 0, 0, 381)
	okay.Text = ""
	okay.AutoButtonColor = false
	fill(okay, "#1100FF", 166 / 255)
	outline(okay, 3)
	local face = addFace(okay, nil, 173, 57)
	fill(face, "#15FF00", 247 / 255)
	local caption = label(face, "Caption", "OKAY", 0, 0, 173, 57, 40)
	caption.ZIndex += 1
	MenuMotion.button(window, okay)
	return count, secondLine, okay
end

--[[ Connects the reward popup and reports genuine input to the server. ]]
function AfkRewardsWindow.create(playerGui)
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "AfkRewardsUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	local window = place(root, "Frame", "AfkRewardsWindow", 0, 0, 969, 606)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = restPosition
	window.Visible = false
	window.ZIndex = 30
	fill(window, "#000000", 77 / 255)
	local close = buildHeader(window)
	local count, secondLine, okay = buildBody(window)
	local skip = label(window, "AnimationStatus", "YOU’VE SKIPPED THIS ANIMATION IN SETTINGS", 0, -58, 969, 32, 26)
	skip.Visible = false
	MenuWindows.register(window)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local entrance = TweenService:Create(window, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = restPosition,
	})
	local pendingId
	local currentId
	local lastInput = -math.huge
	local connections = {}

	local function fit()
		local viewport = root.AbsoluteSize
		local portrait = viewport.X < viewport.Y
		local design = if portrait then Vector2.new(1090, 820) else Vector2.new(1669, 1080)
		scale.Scale = math.max(0.01, math.min(viewport.X / design.X, viewport.Y / design.Y))
	end

	local function display()
		local encoded = player:GetAttribute("AfkRewardNotice")
		if type(encoded) ~= "string" or CinematicLease.isBusy() then return end
		local ok, notice = pcall(HttpService.JSONDecode, HttpService, encoded)
		if not ok or type(notice) ~= "table" or type(notice.id) ~= "string"
			or type(notice.amount) ~= "number" or notice.amount <= 0 or notice.id == currentId then return end
		currentId = notice.id
		pendingId = notice.id
		count.Text = if notice.amount < 1e9 then string.format("%.0f", notice.amount)
			else string.upper(Currency.format(notice.amount))
		local row = count.Parent
		local labels = { row.Prefix, count, row.Unit }
		local designWidth = 2 * rewardWordSpacing
		for _, part in labels do
			designWidth += TextService:GetTextSize(part.Text, rewardTextSize, part.Font, Vector2.new(969, 66)).X
		end
		local textSize = math.min(rewardTextSize, math.floor(890 * rewardTextSize / designWidth))
		for _, part in labels do
			part.TextSize = textSize
		end
		secondLine.TextSize = textSize
		skip.Visible = player:GetAttribute("SettingSkipAnimations") == true
		entrance:Cancel()
		local animate = not skip.Visible and not player:GetAttribute("SettingReducedEffects")
		window.Position = if animate then UDim2.fromScale(0.5, 1.15) else restPosition
		window.Visible = true
		if animate then entrance:Play() end
		GameSfx.play("Claim")
	end

	local function dismiss()
		window.Visible = false
		if pendingId then
			remote:FireServer("Dismiss", pendingId)
			pendingId = nil
		end
	end

	local function activity()
		local now = os.clock()
		if now - lastInput < 2 then return end
		lastInput = now
		remote:FireServer("Activity")
	end

	close.Activated:Connect(dismiss)
	okay.Activated:Connect(dismiss)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	table.insert(connections, player:GetAttributeChangedSignal("AfkRewardNotice"):Connect(display))
	table.insert(connections, CinematicLease.released:Connect(display))
	table.insert(connections, UserInputService.InputBegan:Connect(activity))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		local inputType = input.UserInputType
		if inputType == Enum.UserInputType.MouseMovement or inputType == Enum.UserInputType.MouseWheel
			or inputType == Enum.UserInputType.Touch
			or (inputType.Name:sub(1, 7) == "Gamepad" and input.Position.Magnitude > 0.25) then
			activity()
		end
	end))
	gui.Destroying:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
		entrance:Destroy()
	end)
	gui.Parent = playerGui
	fit()
	task.defer(display)
end

-- // INITIALIZATION // --
return AfkRewardsWindow
