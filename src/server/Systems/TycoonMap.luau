-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Currency = require(ReplicatedStorage.Shared.Modules.Currency)
local SaleSign = require(script.Parent.SaleSign)

local Map = {}
local labelDistances = { Action = 40, Catcher = 34, BuyTier = 44, Premium = 28 }
local buttonNames = { ["Really red"] = "Sell", ["Lime green"] = "Claim", ["Pastel blue-green"] = "Upgrades" }
local tierNumerals = { "I", "II", "III", "IV", "V" }

-- // FUNCTIONS // --
--[[ Makes a nearby plot control or status readable in the world. ]]
local function label(part, name, value, maxDistance)
	local gui = part:FindFirstChild(name)
	if not gui then
		gui = Instance.new("BillboardGui")
		gui.Name = name
		gui.Size = UDim2.fromOffset(165, 30)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		gui.Parent = part
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.GothamBold
		text.TextSize = 16
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Parent = gui
	end
	gui.MaxDistance = maxDistance
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0.08
	local text = gui.TextLabel
	text.TextStrokeColor3 = Color3.fromRGB(18, 28, 36)
	text.TextStrokeTransparency = 0.12
	text.Text = value
	return text
end

--[[ Rebuilds a step button layer while retaining its world placement and interactions. ]]
local function squareStepLayer(source, studded)
	if source:IsA("Part") and source.Shape == Enum.PartType.Block then return source end
	local model = source.Parent
	local width = math.max(source.Size.X, source.Size.Z)
	local size = Vector3.new(width, source.Size.Y, width)
	local layer = Map.part(model, source.Name, size, source.CFrame, source.Color)
	layer.Material = if studded then Enum.Material.Plastic else Enum.Material.SmoothPlastic
	layer.TopSurface = if studded then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
	layer.BottomSurface = Enum.SurfaceType.Smooth
	layer.CanCollide = source.CanCollide
	layer.CanTouch = source.CanTouch
	layer.CanQuery = source.CanQuery
	layer.CollisionGroup = source.CollisionGroup
	layer.CustomPhysicalProperties = source.CurrentPhysicalProperties
	layer.PivotOffset = source.PivotOffset
	for name, value in source:GetAttributes() do
		layer:SetAttribute(name, value)
	end
	for _, child in source:GetChildren() do
		child.Parent = layer
	end
	if model.PrimaryPart == source then
		model.PrimaryPart = layer
	end
	source:Destroy()
	return layer
end

--[[ Removes the original circular trim beneath the plot buttons. ]]
local function removeButtonPlinths(model, buttons)
	local architecture = model:FindFirstChild("Architecture")
	if not architecture then return end
	for _, part in architecture:GetChildren() do
		if part.Name ~= "Button Plinth" or not part:IsA("Part") or part.Shape ~= Enum.PartType.Cylinder then
			continue
		end
		for _, button in buttons do
			local offset = button.CFrame:PointToObjectSpace(part.Position)
			if Vector2.new(offset.X, offset.Z).Magnitude < 1 and offset.Y < 0 and offset.Y >= -1 then
				part:Destroy()
				break
			end
		end
	end
end

--[[ Connects the plot's sale display to its collection area. ]]
local function createSaleSign(plot)
	local model = plot.model:FindFirstChild("ConversionSign") or plot.model.Model
	local oldLabel = plot.claim:FindFirstChild("OwnerLabel")
	if oldLabel then oldLabel:Destroy() end
	return SaleSign.mount(model, plot.claim)
end

--[[ Formats a brainrot's tier and stars for the upgrade sign. ]]
local function tierCaption(tier, colors)
	local title = "Tier " .. (tierNumerals[tier.tier] or tostring(tier.tier))
	local color = colors[tier.tier]
	if color then
		local highlight = color:Lerp(Color3.new(1, 1, 1), 0.5)
		local letters = table.create(#title)
		for index = 1, #title do
			local tint = highlight:Lerp(color, (index - 1) / (#title - 1))
			letters[index] = string.format('<font color="#%s">%s</font>', tint:ToHex(), title:sub(index, index))
		end
		title = table.concat(letters)
	end
	return title .. " " .. string.rep("⭐", tier.stars)
end

--[[ Creates a fixed piece of plot geometry. ]]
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

function Map.updateSign(plot, sellRate, queuedShards, readyCash)
	plot.sign.Owner.Text = if plot.owner then plot.owner.DisplayName .. "'s plot" else plot.vacantLabel
	plot.sign.Selling.Text = Currency.format(sellRate) .. "/s"
	plot.sign.ShardQueue.Text = Currency.format(queuedShards)
	plot.sign.Claimable.Text = "$" .. Currency.format(readyCash)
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

--[[ Displays the current tier and the next available upgrade. ]]
function Map.updateBuyTier(plot, currentTier, nextTier)
	local current = tierCaption(currentTier, plot.tierColors)
	plot.buyTierLabel.Text = if nextTier
		then "Upgrade\n" .. current .. " → " .. tierCaption(nextTier, plot.tierColors) .. "\n$" .. Currency.format(nextTier.unlockPrice)
		else "Upgrade\n" .. current .. "\nMax tier"
end

--[[ Displays the next sell-speed upgrade. ]]
function Map.updateUpgrade(plot, gain, cost)
	plot.upgradeLabel.Text = "Sell Speed\n+" .. Currency.format(gain) .. "/s   $" .. Currency.format(cost)
end

function Map.load(world, capacity, maxTier, tierColors)
	local plots = {}
	for _, model in world:GetChildren() do
		if model.Name ~= "PLOT" then continue end
		for _, item in model:GetDescendants() do
			if item:IsA("BasePart") then item.Anchored = true end
		end
		local plot = { model = model, pads = {}, exclusivePads = {}, sides = {}, centers = {}, routes = {}, tierColors = tierColors }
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
		local authored = model:GetAttribute("MapAuthored") == true
		local frame = tray.CFrame
		local function coords(p) return frame:PointToObjectSpace(p.Position) end
		table.sort(plot.pads, function(a,b)
			local x,y = coords(a),coords(b)
			if math.abs(x.Y-y.Y)>0.3 then return x.Y<y.Y end
			return x.X<y.X
		end)
		for k,p in plot.pads do p.Name = string.format("BrainrotPad%02d",k) end
		tray.Name = "ShardCatcher"
		plot.catcherStatus = label(tray, "CatcherStatus", "Collect shards to resume", labelDistances.Catcher)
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
			local actionLabel = label(cap, "ActionLabel", role, labelDistances.Action)
			if role == "Upgrades" then plot.upgradeLabel = actionLabel end
			if role == "Claim" then actionLabel.Parent.StudsOffsetWorldSpace = Vector3.new(0, 0.95, 0) end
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
		label(plot.merge, "ActionLabel", "Merge", labelDistances.Action)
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
		if not authored then plot.buyTierButton.Color = Color3.fromRGB(40, 222, 218) end
		plot.buyTierLabel = label(plot.buyTierButton, "BuyTierLabel", "", labelDistances.BuyTier)
		plot.buyTierLabel.RichText = true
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
			if not authored then cap.Color = Color3.fromRGB(255, 195, 55) end
			plot[config.role] = cap
			plot[config.role .. "Label"] = label(cap, "ActionLabel", config.text, labelDistances.Premium)
			plot[config.role .. "Label"].TextWrapped = true
			plot[config.role .. "Label"].Parent.Size = UDim2.fromOffset(165, 52)
			if config.role == "AutoClaim" then
				plot.AutoClaimLabel.Parent.StudsOffsetWorldSpace = Vector3.new(0, 0.95, 0)
			end
		end
		plot.stepButtons = {}
		for _, role in { "merge", "sell", "claim", "upgrades", "buyTierButton", "AutoClaim", "SellMultiplier" } do
			local cap = plot[role]
			squareStepLayer(cap.Parent["Meshes/Button"], false)
			local button = squareStepLayer(cap, true)
			button:SetAttribute("StepBaseColor", button.Color)
			plot[role] = button
			table.insert(plot.stepButtons, button)
		end
		removeButtonPlinths(model, plot.stepButtons)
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
		local spawn = model:FindFirstChild("PlotSpawn")
		local newSpawn = spawn == nil
		if not spawn then spawn = Instance.new("SpawnLocation") end
		spawn.Name = "PlotSpawn"
		if newSpawn or not authored then spawn.Size = Vector3.new(4, 0.2, 4) end
		spawn.Anchored = true
		spawn.CanCollide = false
		spawn.CanTouch = false
		spawn.CanQuery = false
		spawn.Transparency = 1
		spawn.Neutral = true
		spawn.Duration = 0
		-- The catcher faces uphill. Place the spawn on the path immediately downhill.
		if newSpawn or not authored then
			spawn.CFrame = frame * CFrame.new(0, -(tray.Size.Y + spawn.Size.Y) / 2, tray.Size.Z / 2 + 4)
		end
		spawn.Parent = model
		plot.spawn = spawn
		plot.vacantLabel = "Plot "..i
		plot.sign = createSaleSign(plot)
		Map.updateSign(plot, 0, 0, 0)
	end
	return plots
end

-- // INITIALIZATION // --
return Map
