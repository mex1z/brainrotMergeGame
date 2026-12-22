-- // VARIABLES // --
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CinematicLease = require(script.Parent.CinematicLease)
local Icons = require(script.Parent.PackIcons)
local Currency = require(ReplicatedStorage.Shared.Modules.Currency)

local PlotFeedback = {}
local player = Players.LocalPlayer
local cash = Color3.fromHex("#FFE181")
local shards = Color3.fromHex("#A4E6FF")
local upgrade = Color3.fromHex("#9FFFD7")
local flashTiming = TweenInfo.new(0.72, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local splashTiming = TweenInfo.new(0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local amountTiming = TweenInfo.new(0.64, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.15)
local splashPositions = {
	Vector2.new(-9, -20), Vector2.new(13, -31), Vector2.new(35, -39), Vector2.new(54, -24),
}

-- // FUNCTIONS // --
--[[ Runs a short animation bound to the lifetime of its visual. ]]
local function animate(visual, timing, goal)
	local tween = TweenService:Create(visual, timing, goal)
	local completed
	local destroyed = visual.Destroying:Once(function()
		completed:Disconnect()
		tween:Cancel()
		tween:Destroy()
	end)
	completed = tween.Completed:Once(function()
		destroyed:Disconnect()
		tween:Destroy()
	end)
	tween:Play()
end

--[[ Adds a temporary highlight over the readout changed by an action. ]]
local function highlight(readout, color, reduced)
	if typeof(readout) ~= "Instance" or not readout:IsA("GuiObject") or not readout.Parent then return end
	local previous = readout:FindFirstChild("PlotActionHighlight")
	if previous then previous:Destroy() end
	local overlay = Instance.new("Frame")
	overlay.Name = "PlotActionHighlight"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BorderSizePixel = 0
	overlay.BackgroundColor3 = color
	overlay.BackgroundTransparency = if reduced then 1 else 0.82
	overlay.ZIndex = readout.ZIndex + 4
	local corner = readout:FindFirstChildOfClass("UICorner")
	if corner then corner:Clone().Parent = overlay end
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color
	edge.Thickness = 2.5
	edge.Parent = overlay
	overlay.Parent = readout
	if not reduced then
		animate(overlay, flashTiming, { BackgroundTransparency = 1 })
		animate(edge, flashTiming, { Transparency = 1 })
	end
	Debris:AddItem(overlay, 0.8)
end

--[[ Shows the amount moved beside the corresponding wallet counter. ]]
local function splash(counter, iconName, value, color, reduced)
	local row = counter.Parent
	if not row then return end
	local previous = row:FindFirstChild("PlotCurrencySplash")
	if previous then previous:Destroy() end
	local layer = Instance.new("Frame")
	layer.Name = "PlotCurrencySplash"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ZIndex = row.ZIndex + 3
	layer.Parent = row

	local amount = Instance.new("TextLabel")
	amount.Name = "AmountMoved"
	amount.Text = value
	amount.Font = Enum.Font.GothamBold
	amount.TextSize = 14
	amount.TextColor3 = color
	amount.TextStrokeColor3 = Color3.fromHex("#131D30")
	amount.TextStrokeTransparency = 0.15
	amount.TextXAlignment = Enum.TextXAlignment.Left
	amount.BackgroundTransparency = 1
	local rowScale = math.max(0.01, row.AbsoluteSize.X / row.Size.X.Offset)
	local textWidth = math.min(counter.TextBounds.X, counter.AbsoluteSize.X) / rowScale
	local amountX = counter.Position.X.Offset + textWidth + (if iconName == "Cash" then 26 else 8)
	amount.Position = UDim2.fromOffset(amountX, 8)
	amount.Size = UDim2.fromOffset(154, 18)
	amount.ZIndex = layer.ZIndex + 1
	amount.Parent = layer
	if not reduced then
		for index, offset in splashPositions do
			local icon = Icons.draw(iconName, layer, 13 + index, UDim2.fromOffset(15, 15))
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.ZIndex = layer.ZIndex
			animate(icon, splashTiming, {
				Position = UDim2.fromOffset(15 + offset.X, 15 + offset.Y),
				Rotation = -33 + 15 * index,
				ImageTransparency = 1,
			})
		end
		animate(amount, amountTiming, {
			Position = UDim2.fromOffset(amountX + 8, 3),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		})
	end
	Debris:AddItem(layer, 0.85)
end

--[[ Plays feedback for a server-confirmed plot action. ]]
function PlotFeedback.play(hud, event, amount, readout)
	if not event or CinematicLease.isBusy() then return end
	local reduced = player:GetAttribute("SettingReducedEffects") or player:GetAttribute("SettingSkipAnimations")
	if event == "PlotSell" then
		splash(hud.shards, "Shards", Currency.format(amount) .. " QUEUED", shards, reduced)
		highlight(readout, shards, reduced)
	elseif event == "PlotClaim" then
		splash(hud.cash, "Cash", "+$" .. Currency.format(amount), cash, reduced)
		highlight(readout, cash, reduced)
	elseif event == "PlotUpgrade" then
		highlight(readout, upgrade, reduced)
	elseif event == "PlotBuyTier" then
		highlight(hud.purchase.face, upgrade, reduced)
	end
end

-- // INITIALIZATION // --
return PlotFeedback
