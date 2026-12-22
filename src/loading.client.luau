-- // VARIABLES // --
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local background = Color3.fromRGB(10, 10, 12)
local ivory = Color3.fromRGB(255, 242, 223)
local defaultLogoImage = "rbxassetid://115520430740342"
local center = Vector2.new(0.5, 0.5)
local accentSize = UDim2.fromScale(0.48, 0.025)
local revealTiming = TweenInfo.new(0.68, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local exitTiming = TweenInfo.new(0.60, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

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

--[[ Creates the scalable brand wordmark. ]]
local function lettering(parent, name, value, color, size, position)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.Text = value
	label.TextColor3 = color
	label.TextScaled = true
	label.Size = size
	label.Position = position
	label.Parent = parent
	return label
end

--[[ Covers half the viewport until the game is ready to appear. ]]
local function createCurtain(gui, right)
	local panel = frame(gui, if right then "RightCurtain" else "LeftCurtain", UDim2.fromScale(0.5, 1), UDim2.fromScale(if right then 0.5 else 0, 0), background)
	panel.Active = true
	return panel
end

--[[ Builds the logo, wordmark, and accent as a single composition. ]]
local function createBrand(gui, brandName, logoImage)
	local brand = frame(gui, "Brand", UDim2.fromScale(0.83, 0.44), UDim2.new(0.5, 0, 0.5, 10))
	brand.AnchorPoint = center
	brand.ZIndex = 2
	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 4
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = brand
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(600, 150)
	cap.Parent = brand

	local scale = Instance.new("UIScale")
	scale.Scale = 0.96
	scale.Parent = brand

	local logo = Instance.new("ImageLabel")
	logo.Name = "Logo"
	logo.BackgroundTransparency = 1
	logo.Image = logoImage
	logo.ImageTransparency = 1
	logo.AnchorPoint = center
	logo.Size = UDim2.fromScale(0.287, 1.152)
	logo.Position = UDim2.fromScale(0.132, 0.536)
	logo.ScaleType = Enum.ScaleType.Fit
	logo.ZIndex = 3
	logo.Parent = brand

	local wordmark = lettering(brand, "Wordmark", string.upper(brandName), ivory, UDim2.fromScale(0.69, 0.61), UDim2.fromScale(0.27, 0.19))
	wordmark.TextXAlignment = Enum.TextXAlignment.Left
	wordmark.TextTransparency = 1
	wordmark.ZIndex = 3

	local accent = frame(brand, "Accent", UDim2.fromScale(0.26, 0.025), UDim2.fromScale(0.5, 0.98), Color3.new(1, 1, 1))
	accent.AnchorPoint = center
	accent.BackgroundTransparency = 1
	accent.ZIndex = 3
	round(accent, 0.5)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#2849EF")),
		ColorSequenceKeypoint.new(0.5, Color3.fromHex("#58DFFF")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#315EFD")),
	})
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.21, 0.3),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.79, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = accent
	return brand, scale, logo, wordmark, accent
end

--[[ Runs a synchronized animation beat for the intro. ]]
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

--[[ Waits briefly for the final logo so it can reveal with the wordmark. ]]
local function waitForLogo(logo)
	if logo.IsLoaded then return end
	local settled = false
	local ready = Instance.new("BindableEvent")
	local function settle()
		if settled then return end
		settled = true
		ready:Fire()
	end
	local timeout = task.delay(1.75, settle)
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { logo })
		settle()
	end)
	if not settled then ready.Event:Wait() end
	if coroutine.status(timeout) == "suspended" then task.cancel(timeout) end
	ready:Destroy()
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
	local logoImage = script:GetAttribute("LogoImage")
	if type(logoImage) ~= "string" or logoImage == "" then logoImage = defaultLogoImage end
	if logoImage:match("^%d+$") then logoImage = "rbxassetid://" .. logoImage end

	local gui = Instance.new("ScreenGui")
	gui.Name = "LoadingIntro"
	gui.DisplayOrder = 1000
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ClipToDeviceSafeArea = false
	local left = createCurtain(gui, false)
	local right = createCurtain(gui, true)
	local brand, scale, logo, wordmark, accent = createBrand(gui, brandName, logoImage)
	gui.Parent = playerGui
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	waitForLogo(logo)
	if not gui.Parent then return end

	if player:GetAttribute("SettingSkipAnimations") then
		brand.Position = UDim2.fromScale(0.5, 0.5)
		scale.Scale = 1
		logo.ImageTransparency = 0
		wordmark.TextTransparency = 0
		accent.Size = accentSize
		accent.BackgroundTransparency = 0
	else
		animate(revealTiming, {
			[brand] = { Position = UDim2.fromScale(0.5, 0.5) },
			[scale] = { Scale = 1 },
			[logo] = { ImageTransparency = 0 },
			[wordmark] = { TextTransparency = 0 },
			[accent] = { Size = accentSize, BackgroundTransparency = 0 },
		})
		task.wait(0.32)
	end

	if not gui.Parent then return end
	waitForGame(player, playerGui)
	if gui.Parent and not player:GetAttribute("SettingSkipAnimations") then
		animate(exitTiming, {
			[left] = { Position = UDim2.fromScale(-0.51, 0) },
			[right] = { Position = UDim2.fromScale(1.01, 0) },
			[brand] = { Position = UDim2.new(0.5, 0, 0.5, -8) },
			[logo] = { ImageTransparency = 1 },
			[wordmark] = { TextTransparency = 1 },
			[accent] = { BackgroundTransparency = 1 },
		})
	end
	gui:Destroy()
end

-- // INITIALIZATION // --
local player = Players.LocalPlayer
showIntro(player, player:WaitForChild("PlayerGui"))
