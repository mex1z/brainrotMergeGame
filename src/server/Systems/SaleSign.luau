-- // VARIABLES // --
local SaleSign = {}

local ink = Color3.fromRGB(24, 43, 57)
local teal = Color3.fromRGB(17, 112, 118)
local mint = Color3.fromRGB(112, 239, 206)
local ivory = Color3.fromRGB(255, 248, 219)
local brass = Color3.fromRGB(240, 179, 86)
local steel = Color3.fromRGB(55, 78, 94)
local cards = {
	{ name = "Selling", title = "SELL SPEED", value = "0/s", fill = Color3.fromRGB(34, 73, 94), accent = mint },
	{ name = "ShardQueue", title = "SHARDS LEFT", value = "0", fill = Color3.fromRGB(41, 64, 105), accent = Color3.fromRGB(157, 214, 255), image = "rbxassetid://118627350710926" },
	{ name = "Claimable", title = "READY TO CLAIM", value = "$0", fill = Color3.fromRGB(28, 110, 63), accent = Color3.fromRGB(214, 255, 142), image = "rbxassetid://121870232384675" },
}

-- // FUNCTIONS // --
--[[ Adds a rigid decorative piece to the sign. ]]
local function hardware(parent, name, size, frame, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = parent
end

--[[ Creates a rounded panel on the display. ]]
local function plate(parent, name, position, size, color, radius)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(radius, 0)
	corner.Parent = frame
	frame.Parent = parent
	return frame
end

--[[ Creates a legible piece of display text. ]]
local function lettering(parent, name, value, position, size, color, headline)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Text = value
	text.Position = position
	text.Size = size
	text.BackgroundTransparency = 1
	text.Font = if headline then Enum.Font.LuckiestGuy else Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = color
	if headline then
		local stroke = Instance.new("UIStroke")
		stroke.Color = ink
		stroke.Thickness = 2.4
		stroke.Parent = text
	end
	text.Parent = parent
	return text
end

--[[ Builds the conversion readouts. ]]
local function createDisplay(panel)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "ConversionDisplay"
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 44
	gui.LightInfluence = 0.14
	gui.MaxDistance = 80
	local screen = plate(gui, "Screen", UDim2.fromScale(0.012, 0.026), UDim2.fromScale(0.976, 0.948), ink, 0.075)
	local header = plate(screen, "Header", UDim2.fromScale(0.026, 0.055), UDim2.fromScale(0.948, 0.31), teal, 0.18)
	lettering(header, "Title", "SHARD CONVERTER", UDim2.fromScale(0.032, 0.20), UDim2.fromScale(0.56, 0.63), ivory, true)
	local ownerBadge = plate(header, "OwnerBadge", UDim2.fromScale(0.628, 0.18), UDim2.fromScale(0.344, 0.64), ink, 0.28)
	lettering(ownerBadge, "Owner", "Available plot", UDim2.fromScale(0.065, 0.15), UDim2.fromScale(0.87, 0.7), mint, false)

	for index, card in cards do
		local x = 0.026 + (index - 1) * 0.321
		local bay = plate(screen, card.name, UDim2.fromScale(x, 0.423), UDim2.fromScale(0.306, 0.51), card.fill, 0.12)
		plate(bay, "Accent", UDim2.fromScale(0.09, 0.88), UDim2.fromScale(0.82, 0.035), card.accent, 0.5)
		lettering(bay, "Title", card.title, UDim2.fromScale(0.05, 0.105), UDim2.fromScale(0.90, 0.23), ivory, false)
		local inset = if card.image then 0.29 else 0.09
		if card.image then
			local icon = Instance.new("ImageLabel")
			icon.Name = "Icon"
			icon.Image = card.image
			icon.BackgroundTransparency = 1
			icon.Position = UDim2.fromScale(0.07, 0.37)
			icon.Size = UDim2.fromScale(0.20, 0.43)
			icon.ScaleType = Enum.ScaleType.Fit
			icon.Parent = bay
		end
		lettering(bay, "Value", card.value, UDim2.fromScale(inset, 0.37), UDim2.fromScale(0.93 - inset, 0.44), card.accent, true)
	end
	gui.Parent = panel
	return gui
end

--[[ Mounts the editable sign and returns its live readouts. ]]
function SaleSign.mount(model, claim)
	local panel = model:FindFirstChild("Sign Face")
	if not panel then
		for _, piece in model:GetChildren() do
			if piece:IsA("BasePart") and piece.BrickColor.Name == "Institutional white" then
				panel = piece
				break
			end
		end
	end
	assert(panel and panel:IsA("BasePart"), "Missing conversion sign face in " .. model.Parent.Name)
	local rear = panel.CFrame:PointToObjectSpace(claim.Position).Z >= 0
	local display = panel:FindFirstChild("ConversionDisplay")
	if not display then
		local front = if rear then panel.CFrame * CFrame.Angles(0, math.pi, 0) else panel.CFrame
		local width, height, depth = panel.Size.X, panel.Size.Y, panel.Size.Z
		local metal = Enum.Material.Metal
		local plastic = Enum.Material.SmoothPlastic
		model.Name = "ConversionSign"
		panel.Name = "Sign Face"
		panel.Color = ink
		panel.Transparency = 0
		for _, item in model:GetChildren() do
			if not item:IsA("BasePart") or item == panel then continue end
			if item.Name == "Sign Crest" then
				item.Color = teal
				item.Material = plastic
			elseif item.Name == "Sign Frame" then
				item.Color = steel
				item.Material = plastic
			elseif item.Name == "Sign Post" or item.Name == "Signpost" then
				item.Color = steel
				item.Material = metal
				local size = item.Size
				hardware(model, "Post Boot", Vector3.new(size.X + 0.32, 0.64, size.Z + 0.32), item.CFrame * CFrame.new(0, -size.Y / 2 + 0.32, 0), ink, metal)
				hardware(model, "Post Collar", Vector3.new(size.X + 0.18, 0.16, size.Z + 0.18), item.CFrame * CFrame.new(0, -size.Y / 2 + 0.73, 0), brass, metal)
			end
		end
		local edge = -depth / 2 - 0.11
		for _, side in { -1, 1 } do
			local x = side * (width / 2 + 0.19)
			hardware(model, "Side Guard", Vector3.new(0.34, height + 0.40, 0.43), front * CFrame.new(x, 0, edge), ink, plastic)
			for _, y in { -height / 2 + 0.30, height / 2 - 0.30 } do
				hardware(model, "Brass Rivet", Vector3.new(0.18, 0.18, 0.08), front * CFrame.new(x, y, edge - 0.24) * CFrame.Angles(0, 0, math.pi / 4), brass, metal)
			end
		end
		hardware(model, "Top Trim", Vector3.new(width + 0.7, 0.16, 0.35), front * CFrame.new(0, height / 2 + 0.10, edge), brass, metal)
		hardware(model, "Lower Rail", Vector3.new(width + 0.7, 0.29, 0.44), front * CFrame.new(0, -height / 2 - 0.14, edge), teal, plastic)
		display = createDisplay(panel)
	end
	local oldDisplay = panel:FindFirstChild("SaleDisplay")
	if oldDisplay and oldDisplay:IsA("SurfaceGui") then oldDisplay.Enabled = false end
	display.Face = if rear then Enum.NormalId.Back else Enum.NormalId.Front
	local screen = display.Screen
	return {
		Owner = screen.Header.OwnerBadge.Owner,
		Selling = screen.Selling.Value,
		ShardQueue = screen.ShardQueue.Value,
		Claimable = screen.Claimable.Value,
	}
end

return SaleSign
