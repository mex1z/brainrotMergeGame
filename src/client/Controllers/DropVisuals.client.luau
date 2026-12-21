-- // VARIABLES // --
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Currency = require(shared:WaitForChild("Modules"):WaitForChild("Currency"))
local GameSfx = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("GameSfx"))
local remote = shared:WaitForChild("Remotes"):WaitForChild("DropVisuals")
local shardImage = "rbxassetid://118627350710926"
local playbackDelay = 0.28
local dropWindup = 0.06
local dropShiftDuration = 0.37
local dropAnimationDistance = 95
local idleAnimationDistance = 105
local idleInterval = 1 / 30
local modelTag = "PlotDisplayBrainrot"
local visuals = {}
local poses = {}
local movingParts = {}
local movingFrames = {}
local localDropPrefix = tostring(Players.LocalPlayer.UserId) .. ":"
local nextIdleAt = 0
local displayFolder
local shardTemplate

-- // FUNCTIONS // --
--[[
	Creates an anchored piece for a client-only drop.
]]
local function createPiece(name, size, material, wedge)
	local part = Instance.new(if wedge then "WedgePart" else "Part")
	part.Name = name
	part.Size = size
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

--[[
	Creates the faceted crystal used for shard drops.
]]
local function buildShardTemplate()
	local model = Instance.new("Model")
	model.Name = "LocalShard"
	local crystal = createPiece("Crystal", Vector3.new(0.56, 0.56, 0.44), Enum.Material.SmoothPlastic)
	local tip = createPiece("Tip", Vector3.new(0.56, 0.31, 0.44), Enum.Material.SmoothPlastic, true)
	local base = createPiece("Base", tip.Size, Enum.Material.SmoothPlastic, true)
	local facet = createPiece("Light Facet", Vector3.new(0.1, 0.48, 0.018), Enum.Material.Neon)
	crystal.CFrame = CFrame.identity
	tip.CFrame = CFrame.new(0, 0.43, 0)
	base.CFrame = CFrame.new(0, -0.43, 0) * CFrame.Angles(math.pi, 0, 0)
	facet.CFrame = CFrame.new(-0.13, 0, -0.227)
	for _, piece in {crystal, tip, base, facet} do
		piece.Parent = model
	end
	model.PrimaryPart = crystal
	return model
end

--[[
	Creates the visual for a lucky box in transit.
]]
local function createChest(color)
	local part = createPiece("LocalBeltChest", Vector3.one * 1.08, Enum.Material.SmoothPlastic)
	part.Color = color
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
	return part
end

--[[
	Prepares a drop for playback on this client.
]]
local function createDrop(data)
	local object
	local parts = {}
	local offsets = {}
	if data.chest then
		object = createChest(data.color)
		parts[1] = object
		offsets[1] = CFrame.identity
	else
		object = shardTemplate:Clone()
		object.Crystal.Color = data.color
		object.Tip.Color = data.color:Lerp(Color3.new(1, 1, 1), 0.32)
		object.Base.Color = data.color:Lerp(Color3.new(0, 0, 0), 0.28)
		object["Light Facet"].Color = object.Tip.Color
		local pivot = object:GetPivot()
		for _, part in object:GetChildren() do
			table.insert(parts, part)
			table.insert(offsets, pivot:ToObjectSpace(part.CFrame))
		end
	end
	return {
		object = object, parts = parts, offsets = offsets, isChest = data.chest, samples = {}, rotation = CFrame.Angles(0.15, 0.4, 0.28), axis = Vector3.xAxis,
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

--[[
	Keeps the latest motion samples for every active drop.
]]
local function receiveSnapshot(snapshot, sampledAt)
	local seen = {}
	local reducedEffects = Players.LocalPlayer:GetAttribute("SettingReducedEffects")
	local renderShards = Players.LocalPlayer:GetAttribute("SettingRenderShards") ~= false
	for _, data in snapshot do
		if not renderShards and not data.chest then continue end
		if reducedEffects and string.sub(data.key, 1, #localDropPrefix) ~= localDropPrefix then continue end
		seen[data.key] = true
		local visual = visuals[data.key]
		if not visual then
			visual = createDrop(data)
			visuals[data.key] = visual
		end
		data.time = sampledAt
		local samples = visual.samples
		if #samples == 4 then table.remove(samples, 1) end
		table.insert(samples, data)
		visual.removedAt = nil
	end
	for key, visual in visuals do
		if not seen[key] then
			visual.removedAt = visual.removedAt or sampledAt
		end
	end
end

--[[
	Updates a drop at the current playback time.
]]
local function renderDrop(visual, playbackTime)
	local samples = visual.samples
	local before = samples[1]
	if playbackTime < before.time then return end
	local after = before
	for _, sample in samples do
		after = sample
		if sample.time >= playbackTime then break end
		before = sample
	end
	local duration = after.time - before.time
	local alpha = if duration > 0 then math.clamp((playbackTime - before.time) / duration, 0, 1) else 0
	local position = before.position:Lerp(after.position, alpha)
	local spin = before.spin + (after.spin - before.spin) * alpha
	if position == visual.position and spin == visual.spin then return end
	if visual.position then
		local axis = Vector3.yAxis:Cross(position - visual.position)
		if axis.Magnitude > 0.001 then visual.axis = axis.Unit end
		visual.rotation = CFrame.fromAxisAngle(visual.axis, (spin - visual.spin) * 1.4) * visual.rotation
	end
	visual.position = position
	visual.spin = spin
	local object = visual.object
	if not object.Parent then object.Parent = displayFolder end
	local frame = CFrame.new(position) * visual.rotation
	for index, part in visual.parts do
		table.insert(movingParts, part)
		table.insert(movingFrames, frame * visual.offsets[index])
	end
end

--[[ Records the display's resting transform before animation starts. ]]
local function trackModel(model)
	if poses[model] or not model:IsA("Model") then return end
	local pad = model.Parent
	if not pad or not pad:IsA("BasePart") then return end
	local rest = model:GetPivot()
	local foot = pad.CFrame * CFrame.new(0, pad.Size.Y * 0.5, 0)
	local flying = model:GetAttribute("FlyingIdle") == true
	local seed = math.floor(pad.Position.X * 13 + pad.Position.Z * 19)
	poses[model] = {
		pad = pad, rest = rest, foot = foot, offset = foot:ToObjectSpace(rest),
		side = if seed % 2 == 0 then 1 else -1,
		phase = (seed % 113) / 113 * 2 * math.pi,
		hoverAxis = if flying then foot:VectorToObjectSpace(Vector3.yAxis) else nil,
	}
end

--[[ Returns a display to its original pose when its animation ends. ]]
local function untrackModel(model)
	local pose = poses[model]
	if pose and pose.moving and model.Parent == pose.pad then model:PivotTo(pose.rest) end
	poses[model] = nil
end

--[[ Queues the brainrot's reaction to a confirmed drop. ]]
local function queueDropPoses(sources, sampledAt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local cameraPosition = camera.CFrame.Position
	for _, model in sources do
		trackModel(model)
		local pose = poses[model]
		if not pose then continue end
		local distance = (pose.foot.Position - cameraPosition).Magnitude
		if distance > dropAnimationDistance then continue end
		pose.startedAt = sampledAt - dropWindup
		pose.soundPending = distance < 30
	end
end

--[[ Combines idle and shard-drop motion without moving the pad. ]]
local function animateModel(model, pose, time, elapsed)
	local phase = time * (if pose.hoverAxis then 1.6 else 2.15) + pose.phase
	local sway = math.sin(phase)
	if pose.hoverAxis then
		local turn = CFrame.fromAxisAngle(pose.hoverAxis, sway * 0.055)
		model:PivotTo(pose.foot * turn * pose.offset)
	else
		local shift = if elapsed then math.sin(math.pi * elapsed / dropShiftDuration) ^ 2 * pose.side else 0
		local slide = CFrame.new(0.035 * sway + 0.025 * shift, 0, 0)
		local turn = CFrame.Angles(0, 0.055 * sway + 0.030 * shift, 0)
		model:PivotTo(pose.foot * slide * turn * pose.offset)
	end
	pose.moving = true
end

-- // INITIALIZATION // --
displayFolder = Instance.new("Folder")
displayFolder.Name = "LocalDropVisuals"
displayFolder.Parent = workspace
shardTemplate = buildShardTemplate()
local modelAdded = CollectionService:GetInstanceAddedSignal(modelTag):Connect(trackModel)
local modelRemoved = CollectionService:GetInstanceRemovedSignal(modelTag):Connect(untrackModel)
for _, model in CollectionService:GetTagged(modelTag) do trackModel(model) end

local shardSettingChanged = Players.LocalPlayer:GetAttributeChangedSignal("SettingRenderShards"):Connect(function()
	if Players.LocalPlayer:GetAttribute("SettingRenderShards") ~= false then return end
	for key, visual in visuals do
		if not visual.isChest then
			visual.object:Destroy()
			visuals[key] = nil
		end
	end
end)

local snapshotConnection = remote.OnClientEvent:Connect(function(kind, data, sampledAt, sources)
	if kind == "Snapshot" then
		receiveSnapshot(data, sampledAt)
		if sources then queueDropPoses(sources, sampledAt) end
	elseif kind == "Pickup" then
		if #data > 0 then GameSfx.play("Pickup") end
		for _, pickup in data do showPickup(pickup) end
	end
end)

local renderConnection = RunService.PreRender:Connect(function()
	table.clear(movingParts)
	table.clear(movingFrames)
	local playbackTime = workspace:GetServerTimeNow() - playbackDelay
	for key, visual in visuals do
		if visual.removedAt and playbackTime >= visual.removedAt then
			visual.object:Destroy()
			visuals[key] = nil
		else
			renderDrop(visual, playbackTime)
		end
	end
	if #movingParts > 0 then workspace:BulkMoveTo(movingParts, movingFrames, Enum.BulkMoveMode.FireCFrameChanged) end
	local camera = workspace.CurrentCamera
	local cameraPosition = camera and camera.CFrame.Position
	local idleStep = playbackTime >= nextIdleAt
	if idleStep then nextIdleAt = playbackTime + idleInterval end
	for model, pose in poses do
		local elapsed = pose.startedAt and playbackTime - pose.startedAt
		if model.Parent ~= pose.pad then
			untrackModel(model)
			continue
		end
		if elapsed and elapsed >= dropShiftDuration then
			pose.startedAt = nil
			pose.soundPending = nil
			elapsed = nil
		end
		local reacting = elapsed ~= nil and elapsed >= 0
		if not idleStep and not reacting then continue end
		if not cameraPosition or (pose.foot.Position - cameraPosition).Magnitude > idleAnimationDistance then
			if pose.moving then
				model:PivotTo(pose.rest)
				pose.moving = false
			end
			continue
		end
		if reacting and pose.soundPending and elapsed >= dropWindup then
			pose.soundPending = false
			GameSfx.play("Drop")
		end
		animateModel(model, pose, playbackTime, if reacting then elapsed else nil)
	end
end)

script.Destroying:Connect(function()
	snapshotConnection:Disconnect()
	shardSettingChanged:Disconnect()
	renderConnection:Disconnect()
	modelAdded:Disconnect()
	modelRemoved:Disconnect()
	for _, visual in visuals do visual.object:Destroy() end
	for model in poses do untrackModel(model) end
	displayFolder:Destroy()
	shardTemplate:Destroy()
end)
