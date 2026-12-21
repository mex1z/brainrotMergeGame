-- // VARIABLES // --
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local background = Color3.fromRGB(10, 10, 12)
local ivory = Color3.fromRGB(255, 242, 223)
local shadowColor = Color3.fromRGB(42, 33, 31)
local gold = Color3.fromRGB(255, 191, 121)
local center = Vector2.new(0.5, 0.5)

-- // FUNCTIONS // --
--[[ Places a panel in the intro composition. ]]
local function frame(parent, name, size, position, color)
	local item = Instance.new("Frame")
	item.Name = name
	item.Size = size
	item.Position = position
	item.BackgroundTransparency = if color then 0 else 1
	if color then item.BackgroundColor3 = color end
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end

--[[ Rounds the edges of a logo detail. ]]
local function round(item, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = item
end

--[[ Creates a scalable wordmark or logo letter. ]]
local function lettering(parent, name, value, color, size, position)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = value
	label.TextColor3 = color
	label.TextScaled = true
	label.Size = size
	label.Position = position
	label.Parent = parent
	return label
end

--[[ Builds the original temporary mark and supports a replacement image. ]]
local function createLogo(parent, initial, logoImage)
	local logo = frame(parent, "Logo", UDim2.fromScale(0.224, 0.90), UDim2.fromScale(0.50, 0.50))
	logo.AnchorPoint = center
	local scale = Instance.new("UIScale")
	scale.Scale = 0.75
	scale.Parent = logo

	local placeholder = frame(logo, "TemporaryMark", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	placeholder.Rotation = -9
	local shadow = frame(placeholder, "Shadow", UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.06, 0.12), shadowColor)
	round(shadow, 0.26)
	local tile = frame(placeholder, "Tile", UDim2.fromScale(0.86, 0.86), UDim2.fromScale(0.06, 0.06), ivory)
	round(tile, 0.26)
	lettering(tile, "Letter", initial, background, UDim2.fromScale(0.74, 0.72), UDim2.fromScale(0.12, 0.10))
	local spark = frame(placeholder, "Spark", UDim2.fromScale(0.19, 0.05), UDim2.fromScale(0.78, 0.18), gold)
	round(spark, 0.5)
	local upright = frame(placeholder, "SparkUpright", UDim2.fromScale(0.05, 0.19), UDim2.fromScale(0.85, 0.11), gold)
	round(upright, 0.5)

	local image
	if logoImage ~= "" then
		image = Instance.new("ImageLabel")
		image.Name = "CustomMark"
		image.BackgroundTransparency = 1
		image.Image = logoImage
		image.AnchorPoint = center
		image.Size = UDim2.fromScale(1.28, 1.28)
		image.Position = UDim2.fromScale(0.48, 0.54)
		image.ScaleType = Enum.ScaleType.Fit
		image.Visible = false
		image.ZIndex = 2
		image.Parent = logo
	end
	return logo, scale, image, placeholder
end

--[[ Builds one half of the reveal with a shared centerline. ]]
local function createCurtain(gui, right, brandName, initial, logoImage)
	local panel = frame(gui, if right then "RightCurtain" else "LeftCurtain", UDim2.fromScale(0.5, 1), UDim2.fromScale(if right then 0.5 else 0, 0), background)
	panel.ClipsDescendants = true
	panel.Active = true
	local brand = frame(panel, "Brand", UDim2.fromScale(1.66, 0.44), UDim2.fromScale(if right then 0 else 1, 0.5))
	brand.AnchorPoint = center
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 4
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = brand
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(600, 150)
	cap.Parent = brand

	local wordmark = lettering(brand, "Wordmark", string.upper(brandName), ivory, UDim2.fromScale(0.69, 0.61), UDim2.fromScale(0.24, 0.19))
	wordmark.Font = Enum.Font.GothamBlack
	wordmark.TextXAlignment = Enum.TextXAlignment.Left
	wordmark.TextTransparency = 1
	local accent = frame(brand, "Accent", UDim2.fromScale(0, 0.022), UDim2.fromScale(0.5, 0.99), gold)
	accent.AnchorPoint = center
	local logo, scale, image, placeholder = createLogo(brand, initial, logoImage)
	return { panel = panel, logo = logo, scale = scale, wordmark = wordmark, accent = accent, image = image, placeholder = placeholder }
end

--[[ Runs a synchronized animation beat across both halves. ]]
local function animate(info, goals)
	local tweens = {}
	for target, properties in goals do
		local tween = TweenService:Create(target, info, properties)
		table.insert(tweens, tween)
		tween:Play()
	end
	tweens[#tweens].Completed:Wait()
	for _, tween in tweens do tween:Destroy() end
end

--[[ Gives the game a brief chance to prepare its first playable view. ]]
local function waitForGame(player, playerGui)
	if not game:IsLoaded() then game.Loaded:Wait() end
	local deadline = os.clock() + 5
	playerGui:WaitForChild("MergeHUD", 5)
	local remaining = deadline - os.clock()
	if remaining <= 0 or player:GetAttribute("PlotName") then return end
	local ready = Instance.new("BindableEvent")
	local connection = player:GetAttributeChangedSignal("PlotName"):Once(function() ready:Fire() end)
	local timeout = task.delay(remaining, function() ready:Fire() end)
	ready.Event:Wait()
	connection:Disconnect()
	if coroutine.status(timeout) == "suspended" then task.cancel(timeout) end
	ready:Destroy()
end

--[[ Shows the branding and opens the stage onto the first game view. ]]
local function showIntro(player, playerGui)
	local brandName = script:GetAttribute("BrandName") or "Shardworks"
	local initial = script:GetAttribute("PlaceholderLetter") or "S"
	local logoImage = script:GetAttribute("LogoImage") or ""
	if logoImage:match("^%d+$") then logoImage = "rbxassetid://" .. logoImage end

	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadingIntro"
	gui.DisplayOrder = 1000
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	local left = createCurtain(gui, false, brandName, initial, logoImage)
	local right = createCurtain(gui, true, brandName, initial, logoImage)
	gui.Parent = playerGui
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	if left.image and right.image then
		task.spawn(function()
			ContentProvider:PreloadAsync({ left.image }, function(_, status)
				if status ~= Enum.AssetFetchStatus.Success or not gui.Parent then return end
				left.placeholder.Visible = false
				right.placeholder.Visible = false
				left.image.Visible = true
				right.image.Visible = true
			end)
		end)
	end

	local brandPosition = UDim2.fromScale(0.137, 0.5)
	local namePosition = UDim2.fromScale(0.27, 0.19)
	local accentSize = UDim2.fromScale(0.12, 0.022)
	if player:GetAttribute("SettingSkipAnimations") then
		for _, curtain in { left, right } do
			curtain.logo.Position = brandPosition
			curtain.scale.Scale = 1
			curtain.wordmark.Position = namePosition
			curtain.wordmark.TextTransparency = 0
			curtain.accent.Size = accentSize
		end
	else
		animate(TweenInfo.new(0.44, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			[left.scale] = { Scale = 1 },
			[right.scale] = { Scale = 1 },
		})
		task.wait(0.20)
		animate(TweenInfo.new(0.46, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
			[left.logo] = { Position = brandPosition, Rotation = -4 },
			[right.logo] = { Position = brandPosition, Rotation = -4 },
			[left.wordmark] = { Position = namePosition, TextTransparency = 0 },
			[right.wordmark] = { Position = namePosition, TextTransparency = 0 },
			[left.accent] = { Size = accentSize },
			[right.accent] = { Size = accentSize },
		})
		task.wait(0.55)
	end

	waitForGame(player, playerGui)
	if gui.Parent and not player:GetAttribute("SettingSkipAnimations") then
		animate(TweenInfo.new(0.51, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
			[left.panel] = { Position = UDim2.fromScale(-0.51, 0) },
			[right.panel] = { Position = UDim2.fromScale(1.01, 0) },
		})
	end
	gui:Destroy()
end

-- // INITIALIZATION // --
local player = Players.LocalPlayer
showIntro(player, player:WaitForChild("PlayerGui"))
