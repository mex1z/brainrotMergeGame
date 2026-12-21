-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)

local BuyControl = {}
local ink = Color3.fromRGB(29, 39, 53)
local lime = Color3.fromRGB(153, 220, 78)
local darkGrass = Color3.fromRGB(76, 154, 49)
local amber = Color3.fromRGB(255, 207, 103)
local cream = Color3.fromRGB(255, 246, 207)
local white = Color3.fromRGB(255, 255, 247)
local mutedGreen = Color3.fromRGB(136, 164, 104)
local mutedBevel = Color3.fromRGB(88, 115, 63)
local coral = Color3.fromRGB(255, 187, 169)
local resting = UDim2.fromScale(0, 0)
local pressTiming = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local releaseTiming = TweenInfo.new(0.19, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local hoverTiming = TweenInfo.new(0.14, Enum.EasingStyle.Quad)

-- // FUNCTIONS // --
--[[ Creates a layer in the purchase control. ]]
local function make(class, parent, name, x, y, width, height, depth)
	local item = Instance.new(class)
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.ZIndex = depth
	item.BorderSizePixel = 0
	item.BackgroundTransparency = 1
	item.Parent = parent
	return item
end

--[[ Gives an art layer a rounded outline or fill. ]]
local function rounded(parent, name, x, y, width, height, color, radius, depth, border)
	local frame = make("Frame", parent, name, x, y, width, height, depth)
	frame.BackgroundTransparency = 0
	frame.BackgroundColor3 = color
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = frame
	if border then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = ink
		stroke.Thickness = border
		stroke.Parent = frame
	end
	return frame
end

--[[ Creates a readable label over the illustrated button. ]]
local function outlined(parent, name, x, y, width, height, value, size, color, depth, weight)
	local label = make("TextLabel", parent, name, x, y, width, height, depth)
	label.Font = Enum.Font.LuckiestGuy
	label.Text = value
	label.TextSize = size
	label.TextColor3 = color
	local stroke = Instance.new("UIStroke")
	stroke.Color = ink
	stroke.Thickness = weight
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	return label
end

--[[ Renders a standing brainrot portrait in a static preview. ]]
local function setPortrait(viewport, template)
	local world = viewport.WorldModel
	world:ClearAllChildren()
	local model = template:Clone()
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("ParticleEmitter") or item:IsA("BillboardGui") or item:IsA("Trail") or item:IsA("Beam") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	model:PivotTo(CFrame.identity)
	model.Parent = world
	local bounds, size = model:GetBoundingBox()
	local extent = math.max(size.X, size.Y, size.Z)
	local direction = Vector3.new(-0.19, 0.11, -1).Unit
	viewport.CurrentCamera.CFrame = CFrame.lookAt(bounds.Position + direction * extent * 2.06, bounds.Position)
end

--[[ Creates an isolated stage for a portrait or its silhouette. ]]
local function portrait(parent, name, x, y, size, depth, silhouette)
	local viewport = make("ViewportFrame", parent, name, x, y, size, size, depth)
	viewport.Ambient = Color3.fromRGB(228, 229, 223)
	viewport.LightColor = Color3.fromRGB(255, 247, 207)
	viewport.LightDirection = Vector3.new(-1, -1.2, -1)
	if silhouette then viewport.ImageColor3 = ink end
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	return viewport
end

--[[ Animates the button artwork independently of its interaction area. ]]
local function attachMotion(frame, hit, art, face, cornerRadius)
	local tint = rounded(face, "Interaction Tint", 0, 0, 0, 0, ink, cornerRadius, face.ZIndex + 1)
	tint.Size = UDim2.fromScale(1, 1)
	tint.BackgroundTransparency = 1
	local restPosition = art.Position
	local down = TweenService:Create(art, pressTiming, { Position = restPosition + UDim2.fromOffset(0, 4) })
	local up = TweenService:Create(art, releaseTiming, { Position = restPosition })
	local center = TweenService:Create(art, hoverTiming, { Rotation = 0 })
	local darken = TweenService:Create(tint, hoverTiming, { BackgroundTransparency = 0.81 })
	local brighten = TweenService:Create(tint, hoverTiming, { BackgroundTransparency = 1 })
	local currentInput
	local hovered = false
	local wobble

	local function updateHover()
		local highlighted = frame.Visible and hit.Interactable and (hovered or currentInput ~= nil)
		if highlighted then
			brighten:Cancel()
			darken:Play()
		else
			darken:Cancel()
			brighten:Play()
		end
		if highlighted and hovered and not currentInput then
			if not wobble then
				center:Cancel()
				wobble = MenuMotion.swing(art, 0, 1.5, 0.32)
			end
		elseif wobble then
			wobble:Cancel()
			wobble:Destroy()
			wobble = nil
			center:Play()
		end
	end

	local function release()
		if not currentInput then return end
		currentInput = nil
		down:Cancel()
		up:Play()
		updateHover()
	end

	local ended = UserInputService.InputEnded:Connect(function(input)
		if input == currentInput then release() end
	end)
	local unfocused = UserInputService.WindowFocusReleased:Connect(function()
		hovered = false
		release()
		updateHover()
	end)
	hit.MouseEnter:Connect(function()
		hovered = true
		updateHover()
	end)
	hit.MouseLeave:Connect(function()
		hovered = false
		updateHover()
	end)
	hit.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if currentInput or not hit.Interactable then return end
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch and input.KeyCode ~= Enum.KeyCode.ButtonA then return end
		currentInput = input
		up:Cancel()
		down:Play()
		updateHover()
	end)
	hit:GetPropertyChangedSignal("Interactable"):Connect(function()
		if not hit.Interactable then release() end
		updateHover()
	end)
	local visibility = frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then return end
		hovered = false
		release()
		updateHover()
	end)
	hit.Destroying:Once(function()
		ended:Disconnect()
		unfocused:Disconnect()
		visibility:Disconnect()
		if wobble then wobble:Destroy() end
		for _, tween in { down, up, center, darken, brighten } do
			tween:Destroy()
		end
	end)
end

--[[ Creates the illustrated buy control and the separate quantity toggle. ]]
function BuyControl.create(parent)
	local frame = make("Frame", parent, "Purchase", 0, 0, 302, 71, 1)
	frame.AnchorPoint = Vector2.new(0.5, 1)
	local scale = Instance.new("UIScale")
	scale.Parent = frame

	rounded(frame, "Main Drop Shadow", 14, 18, 243, 55, ink, 17, 1).BackgroundTransparency = 0.19
	local bevel = rounded(frame, "Main Bevel", 12, 11, 244, 55, darkGrass, 16, 2, 3.6)
	local main = make("Frame", frame, "Main Art", 0, 0, 256, 71, 3)
	local face = rounded(main, "Main Face", 12, 6, 244, 54, lime, 16, 1, 3.6)
	local shine = rounded(main, "Upper Shine", 34, 11, 206, 5, Color3.fromRGB(204, 245, 132), 3, 2)
	shine.BackgroundTransparency = 0.25
	local shading = rounded(main, "Lower Face Shading", 84, 51, 151, 3, Color3.fromRGB(94, 176, 54), 2, 2)
	shading.BackgroundTransparency = 0.54
	rounded(main, "Mascot Spot", 11, -1, 68, 66, Color3.fromRGB(211, 239, 117), 23, 3, 3.4).Rotation = -8
	rounded(main, "Mascot Inner Light", 18, 4, 48, 44, Color3.fromRGB(230, 248, 156), 17, 4).Rotation = -8
	local silhouette = portrait(main, "Mascot Outline", -5, -20, 98, 5, true)
	local mascot = portrait(main, "Mascot Portrait", -3, -18, 94, 6)
	local title = outlined(main, "Title", 81, 11, 162, 25, "", 24, white, 7, 3.1)
	title.TextWrapped = true
	title.TextScaled = true
	local titleSize = Instance.new("UITextSizeConstraint")
	titleSize.MaxTextSize = 24
	titleSize.Parent = title

	local cost = make("Frame", main, "Cost", 81, 34, 162, 25, 7)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = cost
	local batch = outlined(cost, "Batch", 0, 0, 0, 23, "", 16, white, 1, 2.25)
	batch.AutomaticSize = Enum.AutomaticSize.X
	local cash = Icons.draw("Cash", cost, 24, resting)
	cash.Size = UDim2.fromOffset(24, 21)
	cash.LayoutOrder = 1
	local price = outlined(cost, "Price", 0, 0, 0, 23, "", 21, cream, 1, 2.7)
	price.AutomaticSize = Enum.AutomaticSize.X
	price.LayoutOrder = 2

	rounded(frame, "Badge Shadow", 248, 18, 53, 51, ink, 14, 4).BackgroundTransparency = 0.17
	rounded(frame, "Badge Bevel", 247, 13, 53, 51, Color3.fromRGB(201, 134, 42), 14, 5, 3.5)
	local badge = make("Frame", frame, "Badge Art", 247, 6, 53, 51, 6)
	local badgeFace = rounded(badge, "Badge Face", 0, 0, 53, 51, amber, 14, 1, 3.5)
	rounded(badge, "Badge Shine", 6, 4, 41, 4, cream, 2, 2).BackgroundTransparency = 0.33
	local quantity = outlined(badge, "Amount", 2, 7, 49, 26, "×1", 23, white, 3, 2.8)
	for index = 0, 1 do
		local mark = rounded(badge, "Toggle Chevron", 20 + 6 * index, 38, 8, 3, ink, 1.3, 3)
		mark.Rotation = if index == 0 then 31 else -31
	end

	local buy = make("TextButton", frame, "BuyBrainrot", 8, -4, 237, 73, 7)
	local toggle = make("TextButton", frame, "Quantity", 245, 1, 57, 65, 7)
	for _, hit in { buy, toggle } do
		hit.Text = ""
		hit.AutoButtonColor = false
	end
	attachMotion(frame, buy, main, face, 16)
	attachMotion(frame, toggle, badge, badgeFace, 14)
	return {
		frame = frame, scale = scale, buy = buy, toggle = toggle, title = title, quantity = quantity,
		cash = cash, price = price, batch = batch, face = face, bevel = bevel, shine = shine, shading = shading,
		mascot = mascot, silhouette = silhouette, cost = cost,
	}
end

--[[ Shows the current quote, requested quantity and availability. ]]
function BuyControl.update(control, form, quantity, count, price, affordable)
	local available = count > 0
	local ready = available and affordable
	control.title.Text = if available then "BUY " .. string.upper(form.label) else "PLOT FULL"
	control.quantity.Text = "×" .. quantity
	control.batch.Text = "×" .. count
	control.batch.Visible = available and count < quantity
	control.price.Text = price
	control.price.TextColor3 = if ready then cream else coral
	control.cost.Visible = available
	control.title.Position = if available then UDim2.fromOffset(81, 11) else UDim2.fromOffset(81, 20)
	control.face.BackgroundColor3 = if ready then lime else mutedGreen
	control.bevel.BackgroundColor3 = if ready then darkGrass else mutedBevel
	control.shine.BackgroundTransparency = if ready then 0.25 else 0.7
	control.shading.BackgroundTransparency = if ready then 0.54 else 0.82
	control.buy.Active = available
	control.buy.Interactable = available
	control.buy.Selectable = available
	if control.portraitName ~= form.name then
		local templates = ReplicatedStorage:FindFirstChild("CharacterTemplates")
		local template = templates and templates:FindFirstChild(form.name)
		if template and template:IsA("Model") then
			setPortrait(control.silhouette, template)
			setPortrait(control.mascot, template)
			control.portraitName = form.name
		end
	end
end

return BuyControl
