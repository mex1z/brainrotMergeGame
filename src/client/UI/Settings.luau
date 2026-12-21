-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)

local Settings = {}
local studTexture = "rbxassetid://90209837303824"
local gearImage = "rbxassetid://87964594138126"
local headerGradient = "rbxassetid://135179663898005"
local closeGradient = "rbxassetid://116539994634771"
local designSize = Vector2.new(969, 606)
local designViewport = Vector2.new(1669, 1080)
local windowPosition = UDim2.fromScale(0.5, 487 / 1080)
local definitions = {
	{name = "SoundEffects", title = "SOUND EFFECTS"},
	{name = "Music", title = "MUSIC"},
	{name = "ReducedEffects", title = "REDUCED EFFECTS"},
	{name = "SkipAnimations", title = "SKIP ANIMATIONS"},
	{name = "RenderShards", title = "RENDER SHARDS"},
}

-- // FUNCTIONS // --
--[[ Adds a black edge to a settings surface. ]]
local function outline(surface, thickness)
	surface.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Thickness = thickness
	stroke.Parent = surface
end

--[[ Adds the design's translucent stud layer. ]]
local function addStuds(surface, tileSize)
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

--[[ Places a design asset within the settings layout. ]]
local function image(parent, name, asset, position, size)
	local item = Instance.new("ImageLabel")
	item.Name = name
	item.BackgroundTransparency = 1
	item.Image = asset
	item.Position = position
	item.Size = size
	item.ZIndex = parent.ZIndex + 1
	item.Parent = parent
	return item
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
	item.TextXAlignment = Enum.TextXAlignment.Center
	item.TextYAlignment = Enum.TextYAlignment.Center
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
	toggle.Position = UDim2.new(1, -10, 0, 8)
	toggle.Size = UDim2.fromOffset(36, 36)
	toggle.BackgroundTransparency = 1
	toggle.BorderSizePixel = 0
	toggle.Text = ""
	toggle.AutoButtonColor = false
	toggle.Parent = root
	local gear = image(toggle, "Gear", gearImage, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
	gear.ScaleType = Enum.ScaleType.Fit
	local window = Instance.new("Frame")
	window.Name = "SettingsWindow"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = windowPosition
	window.Size = UDim2.fromOffset(designSize.X, designSize.Y)
	window.BackgroundTransparency = 1
	window.Visible = false
	window.ZIndex = 30
	window.Parent = root
	MenuWindows.register(window)
	MenuMotion.entrance(window, windowPosition)
	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local size = if viewport.X < viewport.Y then Vector2.new(designSize.X / 0.93, designSize.Y / 0.72) else designViewport
		scale.Scale = math.max(0.01, math.min(viewport.X / size.X, viewport.Y / size.Y))
	end
	local resized = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	local backing = Instance.new("Frame")
	backing.Name = "PanelTint"
	backing.Size = UDim2.fromScale(1, 1)
	backing.BackgroundColor3 = Color3.new(0, 0, 0)
	backing.BackgroundTransparency = 1 - 77 / 255
	backing.BorderSizePixel = 0
	backing.ZIndex = 30
	backing.Parent = window
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromOffset(876, 98)
	header.BackgroundColor3 = Color3.fromRGB(142, 142, 142)
	header.BackgroundTransparency = 1 - 166 / 255
	header.ZIndex = 32
	header.Parent = window
	outline(header, 6)
	local headerFace = image(header, "Gradient", headerGradient, UDim2.fromOffset(0, 0), UDim2.fromOffset(876, 90))
	outline(headerFace, 2)
	addStuds(headerFace, 90)
	local headerGear = image(header, "Gear", gearImage, UDim2.fromOffset(-13, -33), UDim2.fromOffset(138, 138))
	headerGear.ZIndex = 35
	headerGear.ScaleType = Enum.ScaleType.Fit
	MenuMotion.icon(window, headerGear, headerGear)
	local title = label(header, "SETTINGS", UDim2.fromOffset(108, 13), UDim2.fromOffset(468, 64), Enum.Font.Arcade, 80)
	title.TextScaled = false
	title.TextSize = 88
	title.ZIndex = 35
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Position = UDim2.fromOffset(883, 0)
	close.Size = UDim2.fromOffset(82, 98)
	close.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
	close.BackgroundTransparency = 1 - 166 / 255
	close.Text = ""
	close.ZIndex = 34
	close.Parent = window
	outline(close, 6)
	local closeFace = image(close, "Gradient", closeGradient, UDim2.fromOffset(0, 0), UDim2.fromOffset(82, 90))
	outline(closeFace, 2)
	addStuds(closeFace, 90)
	Icons.close(close)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.Position = UDim2.fromOffset(40.5, 44.5)
	close.CloseIcon.ZIndex = 37
	MenuMotion.icon(window, close, close.CloseIcon)
	close.Activated:Connect(function() window.Visible = false end)
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(0, 106)
	body.Size = UDim2.fromOffset(969, 500)
	body.BackgroundTransparency = 1
	body.ZIndex = 31
	body.Parent = window
	outline(body, 6)
	for index, definition in definitions do
		local y = 33 + (index - 1) * 92
		label(body, definition.title, UDim2.fromOffset(46, y), UDim2.fromOffset(566, 68), Enum.Font.LuckiestGuy, 64)
		local button = Instance.new("TextButton")
		button.Name = definition.name
		button.Position = UDim2.fromOffset(686, y + 5.5)
		button.Size = UDim2.fromOffset(169, 57)
		button.BackgroundColor3 = Color3.fromRGB(17, 0, 255)
		button.BackgroundTransparency = 1 - 166 / 255
		button.Text = ""
		button.AutoButtonColor = false
		button.ZIndex = 34
		button.Parent = body
		outline(button, 3)
		local face = Instance.new("Frame")
		face.Name = "Face"
		face.Size = UDim2.fromScale(1, 1)
		face.BackgroundTransparency = 1 - 247 / 255
		face.ZIndex = button.ZIndex + 1
		face.Parent = button
		outline(face, 2)
		addStuds(face, 57)
		local text = label(face, "", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Enum.Font.LuckiestGuy, 34)
		local function refresh()
			local enabled = player:GetAttribute("Setting" .. definition.name)
			if enabled == nil then enabled = definition.name == "SoundEffects" or definition.name == "Music" or definition.name == "RenderShards" end
			face.BackgroundColor3 = if enabled then Color3.fromRGB(21, 255, 0) else Color3.fromRGB(255, 0, 0)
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
		TweenService:Create(gear, TweenInfo.new(0.18, Enum.EasingStyle.Back), {Rotation = 12}):Play()
	end)
	toggle.MouseLeave:Connect(function()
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
