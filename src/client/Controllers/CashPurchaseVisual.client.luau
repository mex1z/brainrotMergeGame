-- // VARIABLES // --
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.Parent.UI:WaitForChild("PackIcons"))
local Notification = require(script.Parent.Parent.UI:WaitForChild("Notification"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("CashPurchaseVisual")

local random = Random.new()
local effectLifetime = 3.2

-- // FUNCTIONS // --
--[[ Plays an animation for the lifetime of its effect. ]]
local function animate(instance, duration, delayTime, goal)
	local timing = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, delayTime)
	local tween = TweenService:Create(instance, timing, goal)
	tween.Completed:Once(function()
		tween:Destroy()
	end)
	tween:Play()
end

--[[ Celebrates a confirmed cash purchase on the buyer's screen. ]]
local function screenRain()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CashPurchaseRain"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 105
	gui.Parent = playerGui
	local height = gui.AbsoluteSize.Y
	for index = 1, 27 do
		local x = random:NextNumber(0.025, 0.975)
		local size = math.clamp(height * random:NextNumber(0.056, 0.095), 25, 70)
		local icon = Icons.draw("Cash", gui, size, UDim2.new(x, 0, 0, -size))
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Rotation = random:NextInteger(-30, 30)
		animate(icon, random:NextNumber(1.15, 1.95), (index - 1) * 0.036, {
			Position = UDim2.new(x + random:NextNumber(-0.1, 0.1), 0, 1, size),
			Rotation = icon.Rotation + random:NextInteger(-155, 155),
		})
	end
	Debris:AddItem(gui, effectLifetime)
end

--[[ Shows cash raining over the purchase plot for nearby players. ]]
local function plotRain(plotFrame)
	local anchor = Instance.new("Part")
	anchor.Name = "PlotCashPurchaseRain"
	anchor.Size = Vector3.one
	anchor.CFrame = plotFrame
	anchor.Anchored = true
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Parent = workspace

	for index = 1, 22 do
		local start = Vector3.new(random:NextNumber(-12, 12), random:NextNumber(12, 19), random:NextNumber(-8, 9))
		local size = random:NextNumber(1.35, 2.45)
		local display = Instance.new("BillboardGui")
		display.Name = "FallingCash"
		display.Size = UDim2.fromScale(size, size)
		display.MaxDistance = 150
		display.StudsOffsetWorldSpace = plotFrame:VectorToWorldSpace(start)
		display.Parent = anchor
		local icon = Icons.draw("Cash", display, 32, UDim2.fromScale(0, 0))
		icon.Size = UDim2.fromScale(1, 1)
		icon.Rotation = random:NextInteger(-32, 32)
		local delayTime = (index - 1) * 0.042
		local duration = random:NextNumber(1.08, 1.6)
		local landing = Vector3.new(start.X + random:NextNumber(-2.5, 2.5), -0.7, start.Z)
		animate(display, duration, delayTime, { StudsOffsetWorldSpace = plotFrame:VectorToWorldSpace(landing) })
		animate(icon, 0.3, delayTime + duration - 0.3, { ImageTransparency = 1, Rotation = icon.Rotation + 65 })
	end
	Debris:AddItem(anchor, effectLifetime)
end

-- // INITIALIZATION // --
local connection = remote.OnClientEvent:Connect(function(buyerId, plotFrame)
	if player:GetAttribute("SettingReducedEffects") or player:GetAttribute("SettingSkipAnimations") then
		if buyerId == player.UserId and player:GetAttribute("SettingSkipAnimations") then
			Notification.show(playerGui, {{text = "An animation was skipped because Skip Animations is on in Settings."}}, 3)
		end
		return
	end
	plotRain(plotFrame)
	if buyerId == player.UserId then screenRain() end
end)

script.Destroying:Once(function()
	connection:Disconnect()
end)
