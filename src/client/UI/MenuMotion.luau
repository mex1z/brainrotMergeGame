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

--[[ Starts a swing from its resting side. ]]
function MenuMotion.swing(item, rotation, angle, duration)
	item.Rotation = rotation - angle
	local timing = TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local tween = TweenService:Create(item, timing, { Rotation = rotation + angle })
	tween:Play()
	return tween
end

--[[ Gives artwork a hover response without moving its control. ]]
function MenuMotion.icon(window, target, icon)
	local scale = Instance.new("UIScale")
	scale.Parent = icon
	local grow = TweenService:Create(scale, iconTiming, { Scale = 1.07 })
	local shrink = TweenService:Create(scale, iconTiming, { Scale = 1 })
	local rotation = icon.Rotation
	local straighten = TweenService:Create(icon, iconTiming, { Rotation = rotation })
	local wobble
	local function stopSwing()
		if wobble then
			wobble:Cancel()
			wobble:Destroy()
			wobble = nil
		end
	end
	local enter = target.MouseEnter:Connect(function()
		if not window.Visible or wobble then return end
		straighten:Cancel()
		shrink:Cancel()
		grow:Play()
		wobble = MenuMotion.swing(icon, rotation, 7, 0.38)
	end)
	local leave = target.MouseLeave:Connect(function()
		if not wobble then return end
		stopSwing()
		grow:Cancel()
		shrink:Play()
		straighten:Play()
	end)
	local visibility = window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then return end
		stopSwing()
		grow:Cancel()
		shrink:Cancel()
		straighten:Cancel()
		icon.Rotation = rotation
		scale.Scale = 1
	end)
	icon.Destroying:Once(function()
		visibility:Disconnect()
		enter:Disconnect()
		leave:Disconnect()
		stopSwing()
		for _, tween in { grow, shrink, straighten } do
			tween:Destroy()
		end
	end)
end

--[[ Prepares a brief pulse for action feedback. ]]
function MenuMotion.pulse(visual)
	local scale = Instance.new("UIScale")
	scale.Name = "ActionPulse"
	scale.Parent = visual
	local timing = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local pulse = TweenService:Create(scale, timing, { Scale = 1 })
	visual.Destroying:Once(function()
		pulse:Destroy()
	end)
	return function()
		pulse:Cancel()
		scale.Scale = 0.76
		pulse:Play()
	end
end

--[[ Gives an available action a hover and press response. ]]
function MenuMotion.button(window, button)
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local grow = TweenService:Create(scale, buttonTiming, { Scale = 1.05 })
	local reset = TweenService:Create(scale, buttonTiming, { Scale = 1 })
	local press = TweenService:Create(scale, pressTiming, { Scale = 0.96 })
	local rotation = button.Rotation
	local wobble

	local function stopHover()
		press:Cancel()
		grow:Cancel()
		if wobble then
			wobble:Cancel()
			wobble:Destroy()
			wobble = nil
		end
		button.Rotation = rotation
		reset:Play()
	end

	button.MouseEnter:Connect(function()
		if not window.Visible or not button.Interactable or wobble then return end
		reset:Cancel()
		press:Cancel()
		wobble = MenuMotion.swing(button, rotation, 3, 0.25)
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
		if wobble then grow:Play() else reset:Play() end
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
		if wobble then wobble:Destroy() end
		for _, tween in { grow, reset, press } do
			tween:Destroy()
		end
	end)
end

-- // INITIALIZATION // --
return MenuMotion
