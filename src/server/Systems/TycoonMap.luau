local Map = {}
local Currency = require(game:GetService("ReplicatedStorage").Shared.Modules.Currency)

function Map.part(parent, name, size, cf, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Parent = parent
	return part
end

local function label(part, name, value)
	local gui = part:FindFirstChild(name)
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = name
		gui.Size = UDim2.fromOffset(165, 30)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		gui.MaxDistance = 55
		gui.Parent = part
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamBold
		text.TextSize = 16
		text.TextColor3 = Color3.new(1, 1, 1)
		text.TextStrokeTransparency = 0.2
		text.Parent = gui
	end
	gui.TextLabel.Text = value
	return gui.TextLabel
end

local buttonNames = { ["Really red"] = "Sell", ["Lime green"] = "Claim", ["Pastel blue-green"] = "Upgrades" }

local function createSaleSign(plot)
	local panel
	for _, piece in plot.model.Model:GetChildren() do
		if piece:IsA("BasePart") and piece.BrickColor.Name == "Institutional white" then
			panel = piece
			break
		end
	end
	assert(panel, "Missing wooden sign panel in " .. plot.vacantLabel)

	local gui = panel:FindFirstChild("SaleDisplay")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "SaleDisplay"
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 48
		gui.LightInfluence = 0.2
		gui.MaxDistance = 65
		gui.Parent = panel
	end
	local claimPosition = panel.CFrame:PointToObjectSpace(plot.claim.Position)
	gui.Face = if claimPosition.Z < 0 then Enum.NormalId.Front else Enum.NormalId.Back

	for index, name in {"Owner", "Selling", "ShardQueue", "Claimable"} do
		local row = gui:FindFirstChild(name)
		if not row then
			row = Instance.new("TextLabel")
			row.Name = name
			row.BackgroundTransparency = 1
			row.TextScaled = true
			row.Font = Enum.Font.GothamBold
			row.TextColor3 = if name == "Claimable" then Color3.fromRGB(28, 100, 50) else Color3.fromRGB(53, 38, 28)
			row.Parent = gui
		end
		row.Size = UDim2.fromScale(0.9, 0.21)
		row.Position = UDim2.fromScale(0.05, 0.055 + (index - 1) * 0.235)
	end
	local oldLabel = plot.claim:FindFirstChild("OwnerLabel")
	if oldLabel then oldLabel:Destroy() end
	return gui
end

function Map.updateSign(plot, sellRate, queuedShards, readyCash)
	plot.sign.Owner.Text = if plot.owner then plot.owner.DisplayName .. "'s plot" else plot.vacantLabel
	local unit = if sellRate == 1 then " shard/s" else " shards/s"
	plot.sign.Selling.Text = "Selling " .. Currency.format(sellRate) .. unit
	plot.sign.ShardQueue.Text = "Shards left to sell: " .. Currency.format(queuedShards)
	plot.sign.Claimable.Text = "Claim $" .. Currency.format(readyCash)
end

function Map.updateMerge(plot, slots, maxTier)
	local counts = {}
	local available = false
	for _, tier in slots do
		if tier then
			counts[tier] = (counts[tier] or 0) + 1
			if tier < maxTier and counts[tier] >= 3 then available = true end
		end
	end
	plot.merge.Color = if available
		then Color3.fromRGB(156, 102, 226)
		else Color3.fromRGB(125, 130, 138)
	plot.merge:SetAttribute("StepBaseColor", plot.merge.Color)
	plot.merge:SetAttribute("MergeAvailable", available)
end

function Map.updateBuyTier(plot, currentTier, nextTier)
	plot.buyTierLabel.Text = if nextTier
		then "Upgrade Buy Tier\n" .. currentTier.label .. " → " .. nextTier.label .. "\n$" .. Currency.format(nextTier.unlockPrice)
		else "Buy Tier • Max\n" .. currentTier.label
end

function Map.load(world, capacity, maxTier)
	local plots = {}
	for _, model in world:GetChildren() do
		if model.Name ~= "PLOT" then continue end
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then item.Anchored = true end
		end
		local plot = { model = model, pads = {}, exclusivePads = {}, sides = {}, centers = {}, routes = {} }
		for _, p in model:GetChildren() do
			if not p:IsA("BasePart") then continue end
			local role = p:GetAttribute("PlotRole")
			local color = p.BrickColor.Name
			if role == "Pad" then table.insert(plot.pads, p)
			elseif role == "ExclusivePad" then table.insert(plot.exclusivePads, p)
			elseif role == "Catcher" then plot.tray = p
			elseif role == "Feeder" then table.insert(plot.sides, p)
			elseif role == "Conveyor" then table.insert(plot.centers, p)
			elseif role ~= nil then continue
			elseif color == "Copper" then table.insert(plot.pads, p)
			elseif color == "Gold" then table.insert(plot.exclusivePads, p)
			elseif color == "Medium blue" then plot.tray = p
			elseif color == "Dark stone grey" then
				if p.Size.X > 20 then table.insert(plot.sides, p)
				elseif p.Size.Z > 2 then table.insert(plot.centers, p) end
			end
		end
		assert(plot.tray and #plot.pads == capacity, "Incomplete handmade plot")
		table.insert(plots, plot)
	end
	assert(#plots == 8, "Expected eight PLOT models")
	table.sort(plots, function(a,b)
		local x,y = a.tray.Position,b.tray.Position
		return if x.Z == y.Z then x.X < y.X else x.Z < y.Z
	end)
	local templates = {}
	for _, model in world:GetChildren() do
		local cap = model:FindFirstChild("Meshes/Button2")
		if cap and buttonNames[cap.BrickColor.Name] then
			templates[buttonNames[cap.BrickColor.Name]] = model
		end
	end
	for i, plot in plots do
		local model, tray = plot.model, plot.tray
		local frame = tray.CFrame
		local function coords(p) return frame:PointToObjectSpace(p.Position) end
		table.sort(plot.pads, function(a,b)
			local x,y = coords(a),coords(b)
			if math.abs(x.Y-y.Y)>0.3 then return x.Y<y.Y end
			return x.X<y.X
		end)
		for k,p in plot.pads do p.Name = string.format("BrainrotPad%02d",k) end
		tray.Name = "ShardCatcher"
		plot.catcherStatus = label(tray, "CatcherStatus", "Collect shards to resume")
		plot.catcherStatus.Visible = false
		-- Two feeder pieces are stacked on the third row in the original build.
		for j,p in plot.sides do
			for k=1,j-1 do
				if (p.Position-plot.sides[k].Position).Magnitude<0.25 then
					local high = coords(plot.pads[capacity])
					local old = coords(p)
					p.Position = frame:PointToWorldSpace(Vector3.new(old.X,high.Y,high.Z+6))
					break
				end
			end
			p.Name = "FeederConveyor"
		end
		for _,p in plot.centers do p.Name = "MainConveyor" end
		table.sort(plot.centers,function(a,b) return coords(a).Z < coords(b).Z end)
		table.sort(plot.exclusivePads, function(a, b)
			local left, right = coords(a), coords(b)
			if math.abs(left.Z - right.Z) > 0.1 then return left.Z > right.Z end
			return left.X < right.X
		end)
		local routePads = table.clone(plot.pads)
		for index, pad in plot.exclusivePads do routePads[capacity + index] = pad end
		for k,p in routePads do
			local pos = coords(p)
			local feeder, best
			for _,f in plot.sides do
				local q = coords(f)
				local score = math.abs(pos.Y-q.Y)*4 + math.abs(pos.Z+6-q.Z) + math.abs(pos.X-q.X)*0.1
				if not best or score<best then feeder,best = f,score end
			end
			local q = coords(feeder)
			local route = {}
			local function point(x,y,z)
				table.insert(route,frame:PointToWorldSpace(Vector3.new(x,y,z)))
			end
			if pos.Y - q.Y > 5 then
				point(pos.X,pos.Y+2,q.Z)
			else
				point(pos.X,pos.Y+2,pos.Z)
			end
			point(pos.X,q.Y+1,q.Z)
			point(0,q.Y+1,q.Z)
			for _,belt in plot.centers do
				local b = coords(belt)
				local front = b.Z+belt.Size.Z/2
				if front>q.Z then point(0,b.Y+1,front) end
			end
			point(0, 2.2, 0)
			plot.routes[k]=route
		end
		for _,role in {"Sell","Claim","Upgrades"} do
			local button = model:FindFirstChild(role.."Button")
			if not button then
				local template = assert(templates[role],"Missing button template: "..role)
				local nearest = plots[1]
				for _,other in plots do
					if (other.tray.Position-template:GetPivot().Position).Magnitude < (nearest.tray.Position-template:GetPivot().Position).Magnitude then nearest=other end
				end
				button = if nearest == plot then template else template:Clone()
				button.Name = role.."Button"
				button:PivotTo(frame * nearest.tray.CFrame:ToObjectSpace(template:GetPivot()))
				button.Parent = model
			end
			for _, piece in button:GetDescendants() do
				if piece:IsA("BasePart") then piece.Anchored = true end
			end
			local cap = button["Meshes/Button2"]
			plot[string.lower(role)] = cap
			label(cap,"ActionLabel",role)
		end
		local merge = model:FindFirstChild("MergeButton")
		local mergePosition = if merge and merge:IsA("BasePart") then merge.Position else (frame * CFrame.new(-14, 0.15, 0)).Position
		if merge and merge:IsA("BasePart") then
			merge:Destroy()
			merge = nil
		end
		if not merge then
			merge = plot.sell.Parent:Clone()
			merge.Name = "MergeButton"
			local cap = merge["Meshes/Button2"]
			local oldLabel = cap:FindFirstChild("ActionLabel")
			if oldLabel then oldLabel:Destroy() end
			merge:PivotTo(merge:GetPivot() + (mergePosition - cap.Position))
			merge.Parent = model
		end
		plot.merge = merge["Meshes/Button2"]
		label(plot.merge,"ActionLabel","Merge")
		Map.updateMerge(plot, {}, maxTier)
		local tierButton = model:FindFirstChild("BuyTierButton")
		if not tierButton then
			tierButton = plot.sell.Parent:Clone()
			tierButton.Name = "BuyTierButton"
			local cap = tierButton["Meshes/Button2"]
			local oldLabel = cap:FindFirstChild("ActionLabel")
			if oldLabel then oldLabel:Destroy() end
			local target = frame * CFrame.new(14, 0.15, 0)
			tierButton:PivotTo(tierButton:GetPivot() + (target.Position - cap.Position))
			tierButton.Parent = model
		end
		plot.buyTierButton = tierButton["Meshes/Button2"]
		plot.buyTierButton.Color = Color3.fromRGB(40, 222, 218)
		plot.buyTierLabel = label(plot.buyTierButton, "BuyTierLabel", "")
		plot.buyTierLabel.TextColor3 = Color3.fromRGB(157, 255, 245)
		plot.buyTierLabel.TextScaled = true
		local textLimit = plot.buyTierLabel:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
		textLimit.MaxTextSize = 16
		textLimit.Parent = plot.buyTierLabel
		plot.buyTierLabel.Parent.Size = UDim2.fromOffset(230, 65)
		plot.buyTierLabel.Parent.StudsOffsetWorldSpace = Vector3.new(0, 3.3, 0)
		for _, config in {
			{ role = "AutoClaim", source = plot.claim, text = "Auto-claim\n30 Robux" },
			{ role = "SellMultiplier", source = plot.sell, text = "2× sell\n7 Robux" },
		} do
			local button = model:FindFirstChild(config.role .. "Button")
			if not button then
				button = config.source.Parent:Clone()
				button.Name = config.role .. "Button"
				local cap = button["Meshes/Button2"]
				local old = cap:FindFirstChild("ActionLabel")
				if old then old:Destroy() end
				button:PivotTo(button:GetPivot() + frame.RightVector * 7)
				button.Parent = model
			end
			local cap = button["Meshes/Button2"]
			cap.Color = Color3.fromRGB(255, 195, 55)
			plot[config.role] = cap
			plot[config.role .. "Label"] = label(cap, "ActionLabel", config.text)
			plot[config.role .. "Label"].TextWrapped = true
			plot[config.role .. "Label"].Parent.Size = UDim2.fromOffset(165, 52)
		end
		plot.stepButtons = {
			plot.merge, plot.sell, plot.claim, plot.upgrades, plot.buyTierButton,
			plot.AutoClaim, plot.SellMultiplier,
		}
		for _, button in plot.stepButtons do
			button:SetAttribute("StepBaseColor", button.Color)
		end
		local decoration = model:FindFirstChild("PlotDecoration") or Instance.new("Folder")
		decoration.Name = "PlotDecoration"
		decoration.Parent = model
		for _, pad in plot.pads do
			if pad:GetAttribute("PlotRole") then continue end
			pad.Material = Enum.Material.SmoothPlastic
			pad.Color = Color3.fromRGB(226, 168, 155)
			local trim = Map.part(decoration, "PadTrim", Vector3.new(pad.Size.X + 0.35, 0.14, pad.Size.Z + 0.35), pad.CFrame * CFrame.new(0, -pad.Size.Y / 2 - 0.04, 0), Color3.fromRGB(91, 59, 68))
			trim.Material = Enum.Material.SmoothPlastic
			trim.CanCollide = false
			trim.CanTouch = false
			trim.CanQuery = false
		end
		for _, pad in plot.exclusivePads do
			if pad:GetAttribute("PlotRole") then continue end
			pad.Material = Enum.Material.SmoothPlastic
			pad.Color = Color3.fromRGB(255, 208, 74)
		end
		for _, belt in plot.sides do
			if belt:GetAttribute("PlotRole") then continue end
			belt.Material = Enum.Material.Metal
			belt.Color = Color3.fromRGB(75, 86, 102)
		end
		for _, belt in plot.centers do
			if belt:GetAttribute("PlotRole") then continue end
			belt.Material = Enum.Material.Metal
			belt.Color = Color3.fromRGB(75, 86, 102)
		end
		local spawn = model:FindFirstChild("PlotSpawn") or Instance.new("SpawnLocation")
		spawn.Name = "PlotSpawn"
		spawn.Size = Vector3.new(4, 0.2, 4)
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanTouch = false
		spawn.CanQuery = false
		spawn.Transparency = 1
		spawn.Neutral = true
		spawn.Duration = 0
		-- The catcher faces uphill. Place the spawn on the path immediately downhill.
		spawn.CFrame = frame * CFrame.new(0, -(tray.Size.Y + spawn.Size.Y) / 2, tray.Size.Z / 2 + 4)
		spawn.Parent = model
		plot.spawn = spawn
		plot.vacantLabel = "Plot "..i
		plot.sign = createSaleSign(plot)
		Map.updateSign(plot, 0, 0, 0)
	end
	return plots
end

return Map
