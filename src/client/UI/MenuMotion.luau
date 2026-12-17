-- // VARIABLES // --
local TweenService = game:GetService("TweenService")

local MenuMotion = {}
local center = UDim2.fromScale(0.5, 0.5)
local entranceTiming = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local iconTiming = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
local buttonTiming = TweenInfo.new(0.16, Enum.EasingStyle.Quad)
local pressTiming = TweenInfo.new(0.08, Enum.EasingStyle.Quad)

-- // FUNCTIONS // --

--[[ Slides a menu into view when it opens. ]]
function MenuMotion.entrance(window, restingPosition, entryPosition, visibilitySource)
	restingPosition = restingPosition or center
	entryPosition = entryPosition or UDim2.fromScale(0.5, 1.4)
	local visibility = visibilitySource or window
	local entrance = TweenService:Create(window, entranceTiming, { Position = restingPosition })
	local connection = visibility:GetPropertyChangedSignal("Visible"):Connect(function()
		entrance:Cancel()
		if visibility.Visible then
			window.Position = entryPosition
			entrance:Play()
		else
			window.Position = restingPosition
		end
	end)
	window.Destroying:Once(function()
		connection:Disconnect()
		entrance:Destroy()
	end)
end

--[[ Gives artwork a hover response without moving its control. ]]
function MenuMotion.icon(window, target, icon)
	local scale = Instance.new("UIScale")
	scale.Parent = icon
	local grow = TweenService:Create(scale, iconTiming, { Scale = 1.07 })
	local shrink = TweenService:Create(scale, iconTiming, { Scale = 1 })
	local straighten = TweenService:Create(icon, iconTiming, { Rotation = 0 })
	local wobble = TweenService:Create(icon, TweenInfo.new(0.38, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 7 })
	target.MouseEnter:Connect(function()
		if not window.Visible then return end
		straighten:Cancel()
		shrink:Cancel()
		icon.Rotation = -7
		grow:Play()
		wobble:Play()
	end)
	target.MouseLeave:Connect(function()
		wobble:Cancel()
		grow:Cancel()
		shrink:Play()
		straighten:Play()
	end)
	local visibility = window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then return end
		wobble:Cancel()
		grow:Cancel()
		shrink:Cancel()
		straighten:Cancel()
		icon.Rotation = 0
		scale.Scale = 1
	end)
	icon.Destroying:Once(function()
		visibility:Disconnect()
		for _, tween in { grow, shrink, straighten, wobble } do
			tween:Destroy()
		end
	end)
end

--[[ Gives an available action a hover and press response. ]]
function MenuMotion.button(window, button)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local grow = TweenService:Create(scale, buttonTiming, { Scale = 1.05 })
	local reset = TweenService:Create(scale, buttonTiming, { Scale = 1 })
	local press = TweenService:Create(scale, pressTiming, { Scale = 0.96 })
	local wobble = TweenService:Create(button, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 3 })
	local hovering = false

	local function stopHover()
		hovering = false
		press:Cancel()
		grow:Cancel()
		wobble:Cancel()
		button.Rotation = 0
		reset:Play()
	end

	button.MouseEnter:Connect(function()
		if not window.Visible or not button.Interactable then return end
		hovering = true
		reset:Cancel()
		button.Rotation = -3
		wobble:Play()
		grow:Play()
	end)
	button.MouseLeave:Connect(stopHover)
	button.MouseButton1Down:Connect(function()
		if not button.Interactable then return end
		grow:Cancel()
		reset:Cancel()
		press:Play()
	end)
	button.MouseButton1Up:Connect(function()
		press:Cancel()
		if hovering then grow:Play() else reset:Play() end
	end)
	button:GetPropertyChangedSignal("Interactable"):Connect(function()
		if not button.Interactable then stopHover() end
	end)
	local visibility = window:GetPropertyChangedSignal("Visible"):Connect(function()
		if not window.Visible then
			stopHover()
			reset:Cancel()
			scale.Scale = 1
		end
	end)
	button.Destroying:Once(function()
		visibility:Disconnect()
		for _, tween in { grow, reset, press, wobble } do
			tween:Destroy()
		end
	end)
end

-- // INITIALIZATION // --
return MenuMotion
