-- // VARIABLES // --
local PlotButtonMarkers = {}

local white = Color3.fromRGB(255, 255, 255)
local ownerAttribute = "PlotOwnerUserId"
local capName = "Meshes/Button2"
local markerDistance = 116
local targets = {
	{ key = "Collect", name = "ShardCatcher", label = "Collect Shards", color = Color3.fromRGB(116, 225, 255), height = 2.65, legacy = "CatcherStatus" },
	{ key = "Sell", name = "SellButton", label = "Sell", color = Color3.fromRGB(255, 112, 103), height = 2.1, legacy = "ActionLabel" },
	{ key = "Claim", name = "ClaimButton", label = "Claim", color = Color3.fromRGB(154, 244, 131), height = 1.65, legacy = "ActionLabel" },
	{ key = "Merge", name = "MergeButton", label = "Merge", color = Color3.fromRGB(211, 157, 255), height = 2.2, legacy = "ActionLabel" },
	{ key = "Upgrades", name = "UpgradesButton", label = "Upgrades", color = Color3.fromRGB(141, 211, 255), height = 2.3, legacy = "ActionLabel", liveLabel = true },
	{ key = "BuyTier", name = "BuyTierButton", label = "Upgrade", size = UDim2.fromOffset(186, 61), color = Color3.fromRGB(137, 249, 232), height = 4.5, legacy = "BuyTierLabel", liveLabel = true, richText = true },
	{ key = "AutoClaim", name = "AutoClaimButton", label = "Auto-claim", color = Color3.fromRGB(255, 226, 118), height = 3.25, legacy = "ActionLabel", liveLabel = true },
	{ key = "SellMultiplier", name = "SellMultiplierButton", label = "Sell Boost", color = Color3.fromRGB(255, 194, 105), height = 3.25, legacy = "ActionLabel", liveLabel = true },
}

-- // FUNCTIONS // --
--[[ Locates the part that players step on. ]]
local function findPad(plot, target)
	local object = plot:FindFirstChild(target.name)
	if not object then return nil end
	if object:IsA("BasePart") then return object end
	local cap = object:FindFirstChild(capName)
	return if cap and cap:IsA("BasePart") then cap else nil
end

--[[ Adds an outline and a world label to a target. ]]
local function createMarker(folder, target, pad)
	local outline = Instance.new("Highlight")
	outline.Name = target.key .. "Outline"
	outline.Adornee = pad
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.FillColor = target.color
	outline.FillTransparency = 0.8
	outline.OutlineColor = white
	outline.OutlineTransparency = 0.06
	outline.Parent = folder

	local gui = Instance.new("BillboardGui")
	gui.Name = target.key .. "Guide"
	gui.Adornee = pad
	gui.Size = target.size or (if target.liveLabel then UDim2.fromOffset(112, 49) else UDim2.fromOffset(math.max(60, #target.label * 8 + 20), 34))
	gui.AlwaysOnTop = false
	gui.MaxDistance = markerDistance
	gui.LightInfluence = 0

	local pointer = Instance.new("Frame")
	pointer.Name = "Pointer"
	pointer.AnchorPoint = Vector2.new(0.5, 0.5)
	pointer.Position = UDim2.new(0.5, 0, 1, -8)
	pointer.Size = UDim2.fromOffset(10, 10)
	pointer.Rotation = 45
	pointer.BackgroundColor3 = target.color
	pointer.BorderSizePixel = 0
	pointer.Parent = gui

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.new(1, 0, 1, -8)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.RichText = target.richText == true
	label.Text = target.label
	label.TextColor3 = white
	label.TextSize = if target.liveLabel then 13 else 15
	label.TextWrapped = target.liveLabel == true
	label.Font = Enum.Font.GothamBold
	label.ZIndex = 2

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Color = target.color
	border.Thickness = 2
	border.Parent = label
	label.Parent = gui
	gui.Parent = folder

	return { pad = pad, outline = outline, gui = gui, label = label }
end

--[[ Keeps the styled label current with the original button's details. ]]
local function updateCaption(entry, target)
	local text = entry.legacyText and entry.legacyText.Text or ""
	entry.label.Text = if text ~= "" then text else target.label
end

--[[ Restores the original world label when a guide is removed. ]]
local function restoreLegacy(entry)
	if entry.legacyConnection then entry.legacyConnection:Disconnect() end
	if entry.legacy and entry.legacy.Parent and entry.legacyWasEnabled then
		entry.legacy.Enabled = true
	end
	entry.legacyText = nil
	entry.legacyConnection = nil
	entry.legacy = nil
	entry.legacyWasEnabled = nil
end

--[[ Keeps an authored label from drawing underneath the guide. ]]
local function muteLegacy(entry, target)
	local legacy = entry.pad:FindFirstChild(target.legacy)
	local source = if target.liveLabel and legacy then legacy:FindFirstChildOfClass("TextLabel") else nil
	if legacy == entry.legacy and source == entry.legacyText then
		if target.liveLabel then updateCaption(entry, target) end
		return
	end
	restoreLegacy(entry)
	if legacy and legacy:IsA("BillboardGui") then
		entry.legacy = legacy
		entry.legacyWasEnabled = legacy.Enabled
		legacy.Enabled = false
	end
	if target.liveLabel then
		entry.legacyText = source
		if source then
			entry.legacyConnection = source:GetPropertyChangedSignal("Text"):Connect(function() updateCaption(entry, target) end)
		end
		updateCaption(entry, target)
	end
end

--[[ Removes a guide and releases ownership of its original world label. ]]
local function removeMarker(entry)
	restoreLegacy(entry)
	entry.outline:Destroy()
	entry.gui:Destroy()
end

--[[ Checks whether a streamed object can change a marker. ]]
local function affectsMarkers(item)
	if item.Name == capName then return true end
	for _, target in targets do
		if item.Name == target.name or item.Name == target.legacy then return true end
		if target.liveLabel and item:IsA("TextLabel") and item.Parent and item.Parent.Name == target.legacy then return true end
	end
	return false
end

--[[ Releases a plot's streaming listeners when its markers are idle. ]]
local function disconnectPlot(state)
	for _, connection in state.plotConnections do connection:Disconnect() end
	table.clear(state.plotConnections)
	state.plot = nil
end

--[[ Resolves the current plot and reconciles its visible local markers. ]]
local function refresh(state)
	local plot
	if state.stepTarget or state.showAll then
		for candidate in state.ownerConnections do
			if candidate:GetAttribute(ownerAttribute) == state.userId then
				plot = candidate
				break
			end
		end
	end
	if plot ~= state.plot then
		disconnectPlot(state)
		state.plot = plot
		if plot then
			local function plotChanged(item)
				if affectsMarkers(item) then state.schedule() end
			end
			table.insert(state.plotConnections, plot.DescendantAdded:Connect(plotChanged))
			table.insert(state.plotConnections, plot.DescendantRemoving:Connect(plotChanged))
		end
	end

	for _, target in targets do
		local wanted = if state.stepTarget then state.stepTarget == target.key else state.showAll and target.key ~= "Collect"
		local pad = if wanted and plot then findPad(plot, target) else nil
		local entry = state.entries[target.key]
		if entry and entry.pad ~= pad then
			removeMarker(entry)
			state.entries[target.key] = nil
			entry = nil
		end
		if not pad then continue end
		if not entry then
			entry = createMarker(state.folder, target, pad)
			state.entries[target.key] = entry
		end
		local height = if state.stepTarget then math.max(target.height, 2.65) else target.height
		entry.gui.StudsOffsetWorldSpace = Vector3.new(0, height + pad.Size.Y * 0.5, 0)
		muteLegacy(entry, target)
	end
end

--[[ Owns all local guidance markers for a player. ]]
function PlotButtonMarkers.create(player)
	local folder = Instance.new("Folder")
	folder.Name = "LocalPlotButtonMarkers"
	folder.Parent = workspace
	local state = {
		userId = player.UserId,
		folder = folder,
		ownerConnections = {},
		plotConnections = {},
		entries = {},
	}
	function state.schedule()
		if state.destroyed or state.pending or not (state.stepTarget or state.showAll) then return end
		state.pending = true
		task.defer(function()
			state.pending = false
			if not state.destroyed then refresh(state) end
		end)
	end
	local function observe(model)
		if not model:IsA("Model") or model.Name ~= "PLOT" or state.ownerConnections[model] then return end
		state.ownerConnections[model] = model:GetAttributeChangedSignal(ownerAttribute):Connect(state.schedule)
		state.schedule()
	end
	local added = workspace.ChildAdded:Connect(observe)
	local removed = workspace.ChildRemoved:Connect(function(model)
		local connection = state.ownerConnections[model]
		if not connection then return end
		connection:Disconnect()
		state.ownerConnections[model] = nil
		state.schedule()
	end)
	for _, model in workspace:GetChildren() do observe(model) end

	return {
		set = function(stepTarget, showAll)
			if state.destroyed or (state.stepTarget == stepTarget and state.showAll == showAll) then return end
			state.stepTarget, state.showAll = stepTarget, showAll
			refresh(state)
		end,
		destroy = function()
			if state.destroyed then return end
			state.destroyed = true
			added:Disconnect()
			removed:Disconnect()
			disconnectPlot(state)
			for _, connection in state.ownerConnections do connection:Disconnect() end
			for _, entry in state.entries do removeMarker(entry) end
			table.clear(state.ownerConnections)
			table.clear(state.entries)
			folder:Destroy()
		end,
	}
end

return PlotButtonMarkers
