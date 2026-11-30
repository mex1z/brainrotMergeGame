-- // VARIABLES // --
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Currency = require(shared:WaitForChild("Modules"):WaitForChild("Currency"))
local remote = shared:WaitForChild("Remotes"):WaitForChild("DropVisuals")
local visuals = {}
local shardImage = "rbxassetid://118627350710926"

-- // FUNCTIONS // --
local function createDrop(data)
	local part = Instance.new("Part")
	part.Name = if data.chest then "LocalBeltChest" else "LocalShard"
	part.Size = Vector3.one * 1.08
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = data.color
	part.Material = if data.chest then Enum.Material.SmoothPlastic else Enum.Material.Neon
	if data.chest then
		local rim = Instance.new("SelectionBox")
		rim.Adornee = part
		rim.Color3 = Color3.fromRGB(255, 204, 110)
		rim.LineThickness = 0.045
		rim.Parent = part
		for _, face in {Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top, Enum.NormalId.Left, Enum.NormalId.Right} do
			local surface = Instance.new("SurfaceGui")
			surface.Face = face
			surface.Parent = part
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.Size = UDim2.fromScale(1, 1)
			text.Text = "◆"
			text.Font = Enum.Font.GothamBlack
			text.TextScaled = true
			text.TextColor3 = rim.Color3
			text.Parent = surface
		end
	end
	part.CFrame = CFrame.new(data.position)
	part.Parent = workspace
	return {
		part = part, startPosition = data.position, target = data.position,
		startSpin = data.spin, targetSpin = data.spin, currentSpin = data.spin, elapsed = 0,
	}
end

local function showPickup(data)
	local anchor = Instance.new("Part")
	anchor.Name = "ShardPickupPopup"
	anchor.Size = Vector3.one * 0.1
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Position = data.position
	anchor.Parent = workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
	gui.AlwaysOnTop = true
	gui.Parent = anchor
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(32, 32)
	image.Position = UDim2.fromOffset(0, 4)
	image.Image = shardImage
	image.Parent = gui
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -34, 1, 0)
	label.Position = UDim2.fromOffset(34, 0)
	label.Text = "+ " .. Currency.format(data.value)
	label.TextColor3 = data.color
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = gui
	TweenService:Create(gui, TweenInfo.new(1), {StudsOffsetWorldSpace = Vector3.new(0, 3, 0)}):Play()
	TweenService:Create(label, TweenInfo.new(1), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
	TweenService:Create(image, TweenInfo.new(1), {ImageTransparency = 1}):Play()
	Debris:AddItem(anchor, 1.1)
end

local function receiveSnapshot(snapshot)
	local seen = {}
	for _, data in snapshot do
		seen[data.key] = true
		local visual = visuals[data.key]
		if not visual then
			visual = createDrop(data)
			visuals[data.key] = visual
		end
		visual.startPosition = visual.part.Position
		visual.startSpin = visual.currentSpin
		visual.target = data.position
		visual.targetSpin = data.spin
		visual.elapsed = 0
	end
	for key, visual in visuals do
		if not seen[key] then
			visual.part:Destroy()
			visuals[key] = nil
		end
	end
end

-- // INITIALIZATION // --
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "Snapshot" then
		receiveSnapshot(data)
	elseif kind == "Pickup" then
		for _, pickup in data do showPickup(pickup) end
	end
end)

RunService.RenderStepped:Connect(function(dt)
	for _, visual in visuals do
		visual.elapsed += dt
		local alpha = math.clamp(visual.elapsed / 0.2, 0, 1)
		local position = visual.startPosition:Lerp(visual.target, alpha)
		local spin = visual.startSpin + (visual.targetSpin - visual.startSpin) * alpha
		visual.currentSpin = spin
		visual.part.CFrame = CFrame.new(position) * CFrame.Angles(spin, spin * 0.6, math.pi / 4)
	end
end)
