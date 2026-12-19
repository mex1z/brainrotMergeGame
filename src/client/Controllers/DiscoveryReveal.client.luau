local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Board = require(shared:WaitForChild("Modules"):WaitForChild("Board"))
local Currency = require(shared.Modules:WaitForChild("Currency"))
local Notification = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Notification"))
local CinematicLease = require(script.Parent.Parent.UI:WaitForChild("CinematicLease"))
local GameSfx = require(script.Parent.Parent.UI:WaitForChild("GameSfx"))
local reveal = shared:WaitForChild("Remotes"):WaitForChild("DiscoveryReveal")
local templates = ReplicatedStorage:WaitForChild("CharacterTemplates")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
local controls = playerModule:GetControls()
local colors = {
	Color3.fromRGB(126, 238, 120), Color3.fromRGB(100, 206, 255),
	Color3.fromRGB(201, 137, 255), Color3.fromRGB(255, 194, 82),
	Color3.fromRGB(255, 112, 145),
}
local queue = {}
local notificationQueue = {}
local showing = false

local function text(parent, value, position, size, color)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.GothamBlack
	label.Text = value
	label.TextColor3 = color
	label.TextScaled = true
	label.TextStrokeColor3 = Color3.fromRGB(17, 22, 30)
	label.TextStrokeTransparency = 0
	label.Parent = parent
	return label
end

local function showNext()
	if showing or CinematicLease.isBusy() then return end
	if player:GetAttribute("SettingSkipAnimations") and #queue > 0 then
		table.clear(queue)
		Notification.show(playerGui, {{text = "A reveal animation was skipped because Skip Animations is on in Settings."}}, 3)
	end
	if #queue == 0 then
		while #notificationQueue > 0 do
			Notification.show(playerGui, table.remove(notificationQueue, 1), 3)
		end
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then return end
	local lease = CinematicLease.acquire()
	if not lease then return end
	showing = true
	local discovery = table.remove(queue, 1)
	local index = discovery.tier
	local form = Board.tiers[index]
	local gui = Instance.new("ScreenGui")
	gui.Name = "DiscoveryReveal"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	local hiddenGuis = {}
	for _, name in {"MergeHUD", "BrainrotIndex", "CashAdmin"} do
		local existing = playerGui:FindFirstChild(name)
		if existing and existing:IsA("ScreenGui") then
			hiddenGuis[existing] = existing.Enabled
			existing.Enabled = false
		end
	end
	gui.Parent = playerGui
	GameSfx.play("Discovery")
	local shade = Instance.new("TextButton")
	shade.Name = "Continue"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(9, 13, 25)
	shade.BackgroundTransparency = 1
	shade.Text = ""
	shade.Parent = gui
	local center = Instance.new("Frame")
	center.Name = "RevealContent"
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.5)
	center.Size = UDim2.fromOffset(600, 560)
	center.BackgroundTransparency = 1
	center.Parent = shade
	local scale = Instance.new("UIScale")
	scale.Parent = center
	local function fit()
		local size = shade.AbsoluteSize
		scale.Scale = math.clamp(math.min(size.X / 650, size.Y / 600), 0.25, 1)
	end
	shade:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	text(center, "NEW DISCOVERY!", UDim2.fromOffset(50, 5), UDim2.fromOffset(500, 46), Color3.new(1, 1, 1))
	text(center, "TIER " .. form.tier .. "  " .. string.rep(utf8.char(0x2605), form.stars), UDim2.fromOffset(50, 53), UDim2.fromOffset(500, 48), colors[form.tier])
	controls:Disable()
	local originalType = camera.CameraType
	local originalSubject = camera.CameraSubject
	local originalCFrame = camera.CFrame
	local originalFieldOfView = camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	local pad = discovery.pad
	local model = pad and pad:FindFirstChild("Character")
	local temporaryModel
	local hiddenParts = {}
	if not model or model:GetAttribute("BrainrotTier") ~= index then
		local template = templates:FindFirstChild(form.name)
		if template then
			if model then
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						hiddenParts[part] = part.LocalTransparencyModifier
						part.LocalTransparencyModifier = 1
					end
				end
			end
			temporaryModel = template:Clone()
			local _, extent = temporaryModel:GetBoundingBox()
			local limit = if pad then math.min(5.8 / math.max(extent.X, extent.Y, extent.Z), (pad.Size.X - 0.25) / math.max(extent.X, extent.Z)) else 1
			temporaryModel:ScaleTo(temporaryModel:GetScale() * limit)
			local bounds, scaled = temporaryModel:GetBoundingBox()
			local position = (pad and pad.Position or discovery.position) + Vector3.new(0, ((pad and pad.Size.Y or 1) + scaled.Y) / 2, 0)
			temporaryModel:PivotTo(temporaryModel:GetPivot() + position - bounds.Position)
			for _, part in temporaryModel:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = true
					part.CanCollide = false
					part.CanTouch = false
					part.CanQuery = false
				end
			end
			temporaryModel.Parent = workspace
			model = temporaryModel
		end
	end
	local bounds, extent
	if model then
		bounds, extent = model:GetBoundingBox()
	else
		bounds, extent = CFrame.new(discovery.position), Vector3.new(5, 5, 5)
	end
	local target = bounds.Position
	local hiddenBillboards = {}
	local function hideBillboard(item)
		if item:IsA("BillboardGui") and item.Name == "BrainrotNameplate" then
			hiddenBillboards[item] = item.Enabled
			item.Enabled = false
		end
	end
	for _, item in workspace:GetDescendants() do hideBillboard(item) end
	local billboardConnection = workspace.DescendantAdded:Connect(hideBillboard)
	local auraAnchor = Instance.new("Part")
	auraAnchor.Name = "DiscoveryAura"
	auraAnchor.Anchored = true
	auraAnchor.CanCollide = false
	auraAnchor.CanTouch = false
	auraAnchor.CanQuery = false
	auraAnchor.Transparency = 1
	auraAnchor.Size = Vector3.one * 0.1
	auraAnchor.Position = target
	auraAnchor.Parent = workspace
	local aura = Instance.new("ParticleEmitter")
	aura.Texture = if form.tier == 1 then "rbxassetid://119026377646442" elseif form.tier == 2 then "rbxassetid://84125552513538" else "rbxassetid://134267694797930"
	aura.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
	aura.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	aura.Color = ColorSequence.new(colors[form.tier])
	aura.LightEmission = 0.35
	aura.Brightness = 1
	aura.Transparency = NumberSequence.new(0.72)
	aura.Rate = 1
	aura.Lifetime = NumberRange.new(1)
	aura.Speed = NumberRange.new(0)
	aura.Size = NumberSequence.new(math.max(extent.X, extent.Y, extent.Z) * 1.7)
	aura.Parent = auraAnchor
	local glow = Instance.new("PointLight")
	glow.Color = colors[form.tier]
	glow.Brightness = 0.8
	glow.Range = math.max(extent.X, extent.Y, extent.Z) * 3
	glow.Parent = auraAnchor
	local outline
	if model then
		outline = Instance.new("Highlight")
		outline.Adornee = model
		outline.FillColor = colors[form.tier]
		outline.FillTransparency = 0.85
		outline.OutlineColor = colors[form.tier]
		outline.OutlineTransparency = 0.3
		outline.Parent = auraAnchor
	end
	local distance = math.max(extent.X, extent.Y, extent.Z) * 2.7 + 3
	local started = os.clock()
	text(center, form.label, UDim2.fromOffset(40, 420), UDim2.fromOffset(520, 45), Color3.new(1, 1, 1))
	text(center, Currency.format(form.shards) .. " shards / " .. Board.dropInterval .. "s", UDim2.fromOffset(75, 473), UDim2.fromOffset(450, 38), colors[form.tier])
	text(center, "TAP TO CONTINUE", UDim2.fromOffset(150, 526), UDim2.fromOffset(300, 24), Color3.fromRGB(225, 230, 240))
	local connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - started
		local angle = -0.7 + math.min(elapsed * 0.25, 1.4)
		local offset = Vector3.new(math.sin(angle) * distance, extent.Y * 0.25 + distance * 0.12, math.cos(angle) * distance)
		local destination = CFrame.lookAt(target + offset, target)
		local blend = math.clamp(elapsed / 0.9, 0, 1)
		blend = blend * blend * (3 - 2 * blend)
		camera.CFrame = originalCFrame:Lerp(destination, blend)
		camera.FieldOfView = originalFieldOfView + (48 - originalFieldOfView) * blend
	end)
	local closed = false
	local interrupted = {}
	local function finish()
		if closed then return end
		closed = true
		GameSfx.stop("Discovery")
		connection:Disconnect()
		billboardConnection:Disconnect()
		for _, signal in interrupted do signal:Disconnect() end
		auraAnchor:Destroy()
		for billboard, enabled in hiddenBillboards do
			if billboard.Parent then billboard.Enabled = enabled end
		end
		if temporaryModel then temporaryModel:Destroy() end
		for part, transparency in hiddenParts do
			if part.Parent then part.LocalTransparencyModifier = transparency end
		end
		gui:Destroy()
		for existing, enabled in hiddenGuis do
			if existing.Parent then existing.Enabled = enabled end
		end
		controls:Enable()
		if workspace.CurrentCamera == camera then
			camera.FieldOfView = originalFieldOfView
			camera.CFrame = originalCFrame
			if originalSubject and originalSubject.Parent then camera.CameraSubject = originalSubject end
			camera.CameraType = originalType
		end
		showing = false
		CinematicLease.release(lease)
	end
	shade.Activated:Connect(finish)
	table.insert(interrupted, player.CharacterRemoving:Connect(finish))
	table.insert(interrupted, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(finish))
	table.insert(interrupted, player:GetAttributeChangedSignal("SettingSkipAnimations"):Connect(function()
		if player:GetAttribute("SettingSkipAnimations") then
			finish()
			Notification.show(playerGui, {{text = "A reveal animation was skipped because Skip Animations is on in Settings."}}, 3)
			task.defer(showNext)
		end
	end))
	table.insert(interrupted, gui.Destroying:Connect(finish))
end

local function makeNotification(payload)
	if typeof(payload) ~= "table" or payload.kind ~= "BoxUnlocked" then return nil end
	local form = Board.tiers[payload.tier]
	if not form then return nil end
	local tierColor = colors[form.tier]
	return {
		{text = "LUCKY BOX UNLOCKED!  ", color = Color3.new(1, 1, 1)},
		{text = form.label, color = tierColor},
		{text = "  ·  TIER " .. form.tier .. " " .. string.rep(utf8.char(0x2605), form.stars), color = tierColor},
	}
end

reveal.OnClientEvent:Connect(function(discoveries, notification)
	for _, discovery in discoveries do
		if Board.tiers[discovery.tier] then table.insert(queue, discovery) end
	end
	local segments = makeNotification(notification)
	if segments then table.insert(notificationQueue, segments) end
	showNext()
end)

local available = CinematicLease.released:Connect(function() task.defer(showNext) end)
script.Destroying:Once(function() available:Disconnect() end)
