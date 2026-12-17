-- // VARIABLES // --
local TweenService = game:GetService("TweenService")

local MenuMotion = require(script.Parent.MenuMotion)
local Icon = {}

local images = {
	Cash = "rbxassetid://121870232384675",
	Shards = "rbxassetid://118627350710926",
	Premium = "rbxassetid://116174810559605",
	Chest = "rbxassetid://96708397678076",
	Cart = "rbxassetid://108053068355583",
	Backpack = "rbxassetid://134578100066017",
	Rebirth = "rbxassetid://105471861453557",
	Plus = "rbxassetid://73131040548841",
}

local frames = {
	Cyan = "rbxassetid://129925876001312",
	Green = "rbxassetid://80912012872598",
	Purple = "rbxassetid://93813842162446",
	Red = "rbxassetid://116995207185147",
	Yellow = "rbxassetid://80607876511296",
}

-- // FUNCTIONS // --

function Icon.draw(key, parent, size, position)
	local image = Instance.new("ImageLabel")
	image.Name = key .. "Icon"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(size, size)
	image.Position = position
	image.Image = images[key]
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = parent
	return image
end

function Icon.frame(key)
	return frames[key]
end

function Icon.close(button)
	button.Text = ""
	local image = Instance.new("ImageLabel")
	image.Name = "CloseIcon"
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(0.8, 0.8)
	image.ScaleType = Enum.ScaleType.Fit
	image.Image = "rbxassetid://129865263664057"
	image.ZIndex = button.ZIndex + 1
	image.Parent = button
end

--[[ Highlights an icon while its control is hovered. ]]
function Icon.hover(button, icon)
	local parent = icon.Parent
	local position = icon.Position
	local size = icon.Size
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.new(position.X.Scale + size.X.Scale / 2, position.X.Offset + size.X.Offset / 2, position.Y.Scale + size.Y.Scale / 2, position.Y.Offset + size.Y.Offset / 2)
	icon.ZIndex = 3
	local clip = Instance.new("Frame")
	clip.Size = UDim2.fromScale(1, 1)
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.ZIndex = 2
	clip.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, if parent.Name == "IconFrame" then 10 else 13)
	corner.Parent = clip
	local rays = Instance.new("Frame")
	rays.Name = "HoverRays"
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = icon.Position
	rays.Size = UDim2.fromScale(1, 1)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.BackgroundTransparency = 1
	rays.Visible = false
	rays.ZIndex = 2
	rays.Parent = clip
	for angle = 0, 315, 45 do
		local direction = Instance.new("Frame")
		direction.AnchorPoint = Vector2.new(0.5, 0.5)
		direction.Position = UDim2.fromScale(0.5, 0.5)
		direction.Size = UDim2.fromScale(1, 1)
		direction.BackgroundTransparency = 1
		direction.Rotation = angle
		direction.ZIndex = 2
		direction.Parent = rays
		local ray = Instance.new("ImageLabel")
		ray.AnchorPoint = Vector2.new(0, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.54, 0.32)
		ray.BackgroundTransparency = 1
		ray.Image = "rbxassetid://133299134587213"
		ray.ImageTransparency = 0.65
		ray.ZIndex = 2
		ray.Parent = direction
	end
	local iconScale = Instance.new("UIScale")
	iconScale.Parent = icon
	local rotation = icon.Rotation
	local timing = TweenInfo.new(0.15)
	local grow = TweenService:Create(iconScale, timing, { Scale = 1.12 })
	local shrink = TweenService:Create(iconScale, timing, { Scale = 1 })
	local straighten = TweenService:Create(icon, timing, { Rotation = rotation })
	local spin = TweenService:Create(rays, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 360})
	local wobble
	local function stopSwing()
		if wobble then
			wobble:Cancel()
			wobble:Destroy()
			wobble = nil
		end
		spin:Cancel()
		rays.Visible = false
		rays.Rotation = 0
	end
	local enter = button.MouseEnter:Connect(function()
		if wobble or not button.Visible or not button.Interactable then return end
		shrink:Cancel()
		straighten:Cancel()
		rays.Visible = true
		grow:Play()
		wobble = MenuMotion.swing(icon, rotation, 10, 0.35)
		spin:Play()
	end)
	local leave = button.MouseLeave:Connect(function()
		if not wobble then return end
		stopSwing()
		grow:Cancel()
		straighten:Play()
		shrink:Play()
	end)
	local visibility = button:GetPropertyChangedSignal("Visible"):Connect(function()
		if button.Visible then return end
		stopSwing()
		grow:Cancel()
		shrink:Cancel()
		straighten:Cancel()
		icon.Rotation = rotation
		iconScale.Scale = 1
	end)
	icon.Destroying:Once(function()
		enter:Disconnect()
		leave:Disconnect()
		visibility:Disconnect()
		if wobble then wobble:Destroy() end
		for _, tween in { grow, shrink, straighten, spin } do
			tween:Destroy()
		end
		clip:Destroy()
	end)
end

-- // INITIALIZATION // --
return Icon
