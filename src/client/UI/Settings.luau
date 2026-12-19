-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)

local Settings = {}
local studTexture = "rbxassetid://90209837303824"
local designSize = Vector2.new(969, 606)
local definitions = {
	{name = "SoundEffects", title = "SOUND EFFECTS"},
	{name = "Music", title = "MUSIC"},
	{name = "ReducedEffects", title = "REDUCED EFFECTS"},
	{name = "SkipAnimations", title = "SKIP ANIMATIONS"},
}

-- // FUNCTIONS // --
--[[ Adds the shared studded texture and outline to a surface. ]]
local function decorate(surface, color, transparency)
	surface.BackgroundColor3 = color
	surface.BackgroundTransparency = transparency or 0
	surface.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = 4
	stroke.Parent = surface
	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.BackgroundTransparency = 1
	studs.Size = UDim2.fromScale(1, 1)
	studs.Image = studTexture
	studs.ImageTransparency = 0.65
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(90, 90)
	studs.ZIndex = surface.ZIndex + 1
	studs.Parent = surface
end

--[[ Creates an outlined label for the settings panel. ]]
local function label(parent, value, position, size, font, maxSize)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Position = position
	item.Size = size
	item.Font = font
	item.Text = value
	item.TextColor3 = Color3.new(1, 1, 1)
	item.TextScaled = true
	item.ZIndex = parent.ZIndex + 2
	item.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = item
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = item
	return item
end

--[[ Applies the player's visual-effects preference to the local world. ]]
local function manageEffects(player, owner)
	local tracked = {}
	local reducing = false
	local function track(item)
		if not (item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail") or item:IsA("Highlight")) or tracked[item] then return end
		local entry = {enabled = item.Enabled, changing = false}
		tracked[item] = entry
		entry.connection = item:GetPropertyChangedSignal("Enabled"):Connect(function()
			if entry.changing then return end
			entry.enabled = item.Enabled
			if reducing and item.Enabled then
				entry.changing = true
				item.Enabled = false
				entry.changing = false
			end
		end)
		entry.destroying = item.Destroying:Once(function()
			entry.connection:Disconnect()
			tracked[item] = nil
		end)
		if reducing then
			entry.changing = true
			item.Enabled = false
			if item:IsA("ParticleEmitter") then item:Clear() end
			entry.changing = false
		end
	end
	local function update()
		reducing = player:GetAttribute("SettingReducedEffects") == true
		for item, entry in tracked do
			entry.changing = true
			item.Enabled = if reducing then false else entry.enabled
			if reducing and item:IsA("ParticleEmitter") then item:Clear() end
			entry.changing = false
		end
	end
	for _, item in workspace:GetDescendants() do track(item) end
	local added = workspace.DescendantAdded:Connect(track)
	local changed = player:GetAttributeChangedSignal("SettingReducedEffects"):Connect(update)
	update()
	owner.Destroying:Once(function()
		added:Disconnect()
		changed:Disconnect()
		for _, entry in tracked do
			entry.connection:Disconnect()
			entry.destroying:Disconnect()
		end
	end)
end

--[[ Builds the settings menu and connects its preferences. ]]
function Settings.create(playerGui)
	local player = Players.LocalPlayer
	local action = ReplicatedStorage.Shared.Remotes.BoardAction
	local gui = Instance.new("ScreenGui")
	gui.Name = "SettingsUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.Parent = playerGui
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = gui
	local toggle = Instance.new("TextButton")
	toggle.Name = "SettingsToggle"
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.new(1, -58, 0, 6)
	toggle.Size = UDim2.fromOffset(36, 36)
	toggle.BackgroundColor3 = Color3.fromRGB(25, 27, 32)
	toggle.BackgroundTransparency = 0.15
	toggle.Text = ""
	toggle.AutoButtonColor = false
	toggle.Parent = root
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = toggle
	local gear = label(toggle, "⚙", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Enum.Font.GothamBold, 29)
	gear.UIStroke.Enabled = false
	local window = Instance.new("Frame")
	window.Name = "SettingsWindow"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(designSize.X, designSize.Y)
	window.BackgroundTransparency = 1
	window.Visible = false
	window.ZIndex = 30
	window.Parent = root
	MenuWindows.register(window)
	MenuMotion.entrance(window)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local width = if viewport.X < viewport.Y then 0.93 else 0.80
		scale.Scale = math.max(0.01, math.min(viewport.X * width / designSize.X, viewport.Y * 0.72 / designSize.Y))
	end
	local resized = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(3, 3)
	header.Size = UDim2.fromOffset(874, 92)
	header.ZIndex = 32
	header.Parent = window
	decorate(header, Color3.fromRGB(125, 125, 125))
	local headerGear = label(header, "⚙", UDim2.fromOffset(8, -5), UDim2.fromOffset(100, 100), Enum.Font.GothamBold, 76)
	MenuMotion.icon(window, headerGear, headerGear)
	local title = label(header, "SETTINGS", UDim2.fromOffset(125, 3), UDim2.fromOffset(610, 84), Enum.Font.Arcade, 86)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Position = UDim2.fromOffset(883, 3)
	close.Size = UDim2.fromOffset(82, 92)
	close.Text = ""
	close.ZIndex = 34
	close.Parent = window
	decorate(close, Color3.fromRGB(230, 52, 43))
	Icons.close(close)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.ZIndex = 36
	MenuMotion.icon(window, close, close.CloseIcon)
	close.Activated:Connect(function() window.Visible = false end)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(3, 109)
	body.Size = UDim2.fromOffset(963, 494)
	body.ZIndex = 31
	body.Parent = window
	decorate(body, Color3.fromRGB(19, 20, 25), 0.2)
	for index, definition in definitions do
		local y = 28 + (index - 1) * 112
		local name = label(body, definition.title, UDim2.fromOffset(44, y), UDim2.fromOffset(640, 76), Enum.Font.LuckiestGuy, 53)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local button = Instance.new("TextButton")
		button.Name = definition.name
		button.Position = UDim2.fromOffset(735, y + 8)
		button.Size = UDim2.fromOffset(169, 57)
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 34
		button.Parent = body
		decorate(button, Color3.fromRGB(64, 210, 72))
		local text = label(button, "", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Enum.Font.LuckiestGuy, 44)
		local function refresh()
			local enabled = player:GetAttribute("Setting" .. definition.name)
			if enabled == nil then enabled = definition.name == "SoundEffects" end
			button.BackgroundColor3 = if enabled then Color3.fromRGB(66, 218, 79) else Color3.fromRGB(230, 53, 48)
			text.Text = if enabled then "ON" else "OFF"
		end
		local changed = player:GetAttributeChangedSignal("Setting" .. definition.name):Connect(refresh)
		button.Destroying:Once(function() changed:Disconnect() end)
		button.Activated:Connect(function()
			local enabled = player:GetAttribute("Setting" .. definition.name)
			if enabled ~= nil then action:FireServer("SetSetting", definition.name, not enabled) end
		end)
		MenuMotion.button(window, button)
		refresh()
	end
	local spin
	toggle.MouseEnter:Connect(function()
		TweenService:Create(toggle, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(50, 52, 58)}):Play()
		TweenService:Create(gear, TweenInfo.new(0.18, Enum.EasingStyle.Back), {Rotation = 12}):Play()
	end)
	toggle.MouseLeave:Connect(function()
		TweenService:Create(toggle, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(25, 27, 32)}):Play()
		if not spin then TweenService:Create(gear, TweenInfo.new(0.18), {Rotation = 0}):Play() end
	end)
	toggle.Activated:Connect(function()
		window.Visible = not window.Visible
		if spin then spin:Cancel() end
		gear.Rotation = 0
		spin = TweenService:Create(gear, TweenInfo.new(0.4, Enum.EasingStyle.Back), {Rotation = 360})
		local current = spin
		current.Completed:Once(function() if spin == current then spin = nil gear.Rotation = 0 end end)
		current:Play()
	end)
	gui.Destroying:Once(function() resized:Disconnect() end)
	manageEffects(player, gui)
end

return Settings
