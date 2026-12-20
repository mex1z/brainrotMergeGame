-- // VARIABLES // --
local Architecture = {}

local plastic = Enum.Material.SmoothPlastic
local pearl = Color3.fromRGB(246, 253, 250)
local vanilla = Color3.fromRGB(255, 239, 198)
local mintTrim = Color3.fromRGB(188, 233, 226)
local marigold = Color3.fromRGB(255, 196, 63)
local doorBlue = Color3.fromRGB(46, 153, 217)
local windowGlass = Color3.fromRGB(106, 201, 244)
local cherryAwning = Color3.fromRGB(229, 43, 72)
local skyAwning = Color3.fromRGB(47, 171, 239)
local mintAwning = Color3.fromRGB(140, 246, 222)
local canalWater = Color3.fromRGB(49, 221, 239)
local collectorWater = Color3.fromRGB(70, 232, 226)
local submergedStone = Color3.fromRGB(122, 225, 232)
local deepWater = Color3.fromRGB(58, 191, 224)
local foam = Color3.fromRGB(199, 255, 244)
local waterReflectance = 0.035
local canalTransparency = 0.28
local collectorTransparency = 0.34
local fountainTransparency = 0.25
local buildings = {
	TallRedHouse = {
		body = "Crimson",
		wall = Color3.fromRGB(242, 61, 69),
		upper = Color3.fromRGB(255, 98, 106),
		pilaster = Color3.fromRGB(255, 199, 151),
		roof = Color3.fromRGB(255, 160, 72),
		monitor = true,
		stripedAwning = true,
	},
	ShortFatBlueHouse = {
		body = "Steel blue",
		wall = Color3.fromRGB(45, 163, 247),
		upper = Color3.fromRGB(89, 192, 255),
		pilaster = Color3.fromRGB(185, 240, 248),
		roof = Color3.fromRGB(51, 197, 204),
	},
}

-- // FUNCTIONS // --
--[[ Adds a shaped architectural detail outside the physical world. ]]
local function detail(parent, name, size, frame, color, castsShadow)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Material = plastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = castsShadow ~= false
	part.Parent = parent
	return part
end

--[[ Shapes a deep surround around an existing door or window. ]]
local function frameOpening(folder, opening, wall)
	local size = opening.Size
	local side = if wall.CFrame:PointToObjectSpace(opening.Position).X >= 0 then 1 else -1
	local direction = wall.CFrame.RightVector * side
	local front = opening.CFrame + direction * (size.X / 2 + 0.04)
	local isDoor = size.Y > 4.5
	local lip = if isDoor then marigold else vanilla
	opening.Color = if isDoor then doorBlue else windowGlass
	opening.Reflectance = if isDoor then 0 else 0.045
	detail(folder, "Opening Surround", Vector3.new(0.14, size.Y + 0.48, size.Z + 0.48), front - direction * 0.19, pearl)
	detail(folder, "Opening Reveal", Vector3.new(0.12, size.Y + 0.19, size.Z + 0.19), front - direction * 0.14, mintTrim)
	detail(folder, "Opening Lintel", Vector3.new(0.34, 0.19, size.Z + 0.65), front * CFrame.new(0, size.Y / 2 + 0.29, 0), lip)
	if isDoor then return end
	detail(folder, "Window Sill", Vector3.new(0.40, 0.19, size.Z + 0.68), front * CFrame.new(0, -size.Y / 2 - 0.12, 0), pearl)
	detail(folder, "Window Mullion", Vector3.new(0.065, size.Y, 0.095), front, pearl, false)
end

--[[ Breaks up the entrance-facing rear wall with a shallow glazed bay. ]]
local function addRearBay(folder, wall)
	local width = math.min(wall.Size.Z * 0.53, 6.1)
	local height = math.min(wall.Size.Y * 0.24, 2.4)
	local face = wall.CFrame * CFrame.new(-wall.Size.X / 2, wall.Size.Y * 0.16, 0)
	detail(folder, "Rear Bay Stone Surround", Vector3.new(0.22, height + 0.40, width + 0.42), face * CFrame.new(-0.09, 0, 0), vanilla)
	detail(folder, "Rear Bay Dark Rebate", Vector3.new(0.08, height + 0.13, width + 0.17), face * CFrame.new(-0.22, 0, 0), mintTrim, false)
	local pane = detail(folder, "Rear Bay Glazing", Vector3.new(0.075, height, width), face * CFrame.new(-0.27, 0, 0), windowGlass, false)
	pane.Reflectance = 0.04
	for _, divider in { -1, 1 } do
		detail(folder, "Rear Bay Mullion", Vector3.new(0.09, height, 0.08), face * CFrame.new(-0.32, 0, divider * width / 6), pearl, false)
	end
	detail(folder, "Rear Bay Projecting Sill", Vector3.new(0.44, 0.18, width + 0.58), face * CFrame.new(-0.17, -height / 2 - 0.16, 0), pearl)
end

--[[ Extends the striped shop awning over a blank facade. ]]
local function addStripedAwning(folder, wall, side, height, width)
	local facade = wall.CFrame * CFrame.new(side * wall.Size.X / 2, height, 0)
	local stripeWidth = width / 7
	local pitch = CFrame.Angles(0, 0, math.rad(-side * 19))
	local valanceTilt = CFrame.Angles(0, 0, math.rad(90 + side * 9))
	for stripe = 1, 7 do
		local across = (stripe - 4) * stripeWidth
		local color = if stripe % 2 == 1 then cherryAwning else pearl
		local panel = facade * CFrame.new(side * 0.86, -0.28, across) * pitch
		detail(folder, "Candy Stripe Panel", Vector3.new(1.86, 0.18, stripeWidth), panel, color)
		local valance = facade * CFrame.new(side * 1.75, -0.74, across) * valanceTilt
		detail(folder, "Candy Stripe Valance", Vector3.new(0.48, 0.16, stripeWidth * 0.97), valance, color)
	end
	detail(folder, "Cherry Awning Mount", Vector3.new(0.22, 0.24, width + 0.14), facade, cherryAwning)
end

--[[ Gives the blue shop a shallow canopy with a framed blue roof. ]]
local function addGlazedAwning(folder, wall, side, height, width)
	local facade = wall.CFrame * CFrame.new(side * wall.Size.X / 2, height, 0)
	local pitch = CFrame.Angles(0, 0, math.rad(-side * 9))
	local center = facade * CFrame.new(side * 1.16, -0.18, 0) * pitch
	local paneWidth = width / 3
	for index = -1, 1 do
		local size = Vector3.new(2.36, 0.13, paneWidth)
		local color = if index == 0 then windowGlass else skyAwning
		local pane = detail(folder, "Blue Canopy Glazing", size, center * CFrame.new(0, 0, index * paneWidth), color, false)
		pane.Transparency = 0.18
		pane.Reflectance = 0.045
	end
	for _, division in { -0.5, -1 / 6, 1 / 6, 0.5 } do
		local frame = center * CFrame.new(0, 0.05, width * division)
		detail(folder, "Mint Canopy Rib", Vector3.new(2.52, 0.22, 0.16), frame, mintAwning)
	end
	detail(folder, "Mint Canopy Fascia", Vector3.new(0.24, 0.30, width + 0.24), center * CFrame.new(side * 1.19, -0.04, 0), mintAwning)
	detail(folder, "Blue Canopy Mount", Vector3.new(0.22, 0.25, width + 0.20), facade, skyAwning)
end

--[[ Gives the workshops layered roofs, pier bases, and articulated facades. ]]
local function styleBuilding(house, palette)
	if house:FindFirstChild("Architectural Detailing") then return end
	local wall, roof, foundation
	local openings, bodies, trim = {}, {}, {}
	for _, part in house:GetChildren() do
		if not part:IsA("BasePart") then continue end
		local originalColor = part.BrickColor.Name
		if originalColor == palette.body and part.Size.Y > 4 then
			table.insert(bodies, part)
			if not wall or part.Position.Y < wall.Position.Y then wall = part end
		elseif originalColor == "Medium stone grey" and part.Size.X >= 10 and part.Size.Z >= 10 then
			if not roof or part.Position.Y > roof.Position.Y then roof = part end
			if not foundation or part.Position.Y < foundation.Position.Y then foundation = part end
		elseif originalColor == "Fog" and part.Size.Y > 2 and part.Size.X <= 0.5 then
			table.insert(openings, part)
		elseif originalColor == "Cocoa" or originalColor == "Dark stone grey" then
			part.Color = palette.pilaster
		elseif originalColor == "Really black" then
			part.Color = marigold
		elseif originalColor == "Institutional white" or originalColor == "Bright red" or originalColor == "Fossil" then
			table.insert(trim, part)
		end
	end
	if not wall or not roof or not foundation or roof == foundation then return end

	local folder = Instance.new("Folder")
	folder.Name = "Architectural Detailing"
	for _, body in bodies do
		if body:IsA("UnionOperation") then body.UsePartColor = true end
		body.Color = if body == wall then palette.wall else palette.upper
	end
	local authoredAwning = false
	for _, piece in trim do
		local offset = wall.CFrame:PointToObjectSpace(piece.Position)
		if palette.stripedAwning and offset.X > wall.Size.X / 2 + 0.2 and math.abs(piece.Size.X - 1.5) < 0.05 and piece.Size.Y < 0.3 then
			local stripe = math.floor(offset.Z + wall.Size.Z / 2 + 0.05)
			piece.Color = if stripe % 2 == 0 then pearl else cherryAwning
			authoredAwning = true
		else
			piece.Color = if piece.BrickColor.Name == "Bright red" then palette.wall else pearl
		end
	end
	if roof:IsA("UnionOperation") then roof.UsePartColor = true end
	roof.Color = palette.roof
	foundation.Color = mintTrim

	local foot = foundation.Size
	local crown = roof.Size
	detail(folder, "Foundation Chamfer", Vector3.new(foot.X + 0.19, 0.20, foot.Z + 0.19), foundation.CFrame * CFrame.new(0, foot.Y / 2 - 0.13, 0), pearl)
	detail(folder, "Stone Plinth", Vector3.new(wall.Size.X + 0.22, 0.44, wall.Size.Z + 0.24), wall.CFrame * CFrame.new(0, -wall.Size.Y / 2 + 0.25, 0), vanilla)
	detail(folder, "Deep Roof Cornice", Vector3.new(crown.X + 0.34, 0.29, crown.Z + 0.34), roof.CFrame * CFrame.new(0, -crown.Y / 2 + 0.04, 0), pearl)
	detail(folder, "Zinc Roof Cap", Vector3.new(crown.X + 0.54, 0.22, crown.Z + 0.54), roof.CFrame * CFrame.new(0, crown.Y / 2 + 0.07, 0), palette.roof)

	local top = roof.Position.Y - crown.Y / 2
	local bottom = wall.Position.Y - wall.Size.Y / 2
	local height = top - bottom
	for _, side in { -1, 1 } do
		for _, endcap in { -1, 1 } do
			local x = side * (wall.Size.X / 2 - 0.10)
			local z = endcap * (wall.Size.Z / 2 - 0.11)
			local base = wall.CFrame * CFrame.new(x, -wall.Size.Y / 2 + 0.06, z)
			detail(folder, "Corner Pilaster", Vector3.new(0.68, height - 0.42, 0.70), base * CFrame.new(0, height / 2, 0), palette.pilaster)
			detail(folder, "Pilaster Foot", Vector3.new(0.90, 0.38, 0.93), base * CFrame.new(0, 0.35, 0), vanilla)
			detail(folder, "Pilaster Cap", Vector3.new(0.92, 0.28, 0.94), base * CFrame.new(0, height - 0.45, 0), pearl)
		end
		if palette.monitor then
			local face = wall.CFrame * CFrame.new(0, 0, side * (wall.Size.Z / 2 + 0.06))
			detail(folder, "Side Brick Accent", Vector3.new(3.1, 0.38, 0.14), face * CFrame.new(-1.5, 1.8, 0), palette.pilaster)
			detail(folder, "Side Brick Accent", Vector3.new(2.1, 0.33, 0.14), face * CFrame.new(1.08, 1.26, 0), palette.pilaster)
		end
	end
	if palette.monitor then
		local monitor = roof.CFrame * CFrame.new(-1.35, crown.Y / 2 + 0.67, 0)
		detail(folder, "Roof Monitor", Vector3.new(4.3, 1.24, 5.3), monitor, vanilla)
		detail(folder, "Monitor Zinc Hood", Vector3.new(4.70, 0.20, 5.73), monitor * CFrame.new(0, 0.70, 0), pearl)
		for _, side in { -1, 1 } do
			detail(folder, "Monitor Louver", Vector3.new(0.10, 0.25, 4.65), monitor * CFrame.new(side * 2.18, 0.03, 0), marigold, false)
		end
	end
	for _, opening in openings do frameOpening(folder, opening, wall) end
	addRearBay(folder, wall)
	if palette.stripedAwning then
		if authoredAwning then
			local edge = wall.CFrame * CFrame.new(wall.Size.X / 2 + 1.65, wall.Size.Y / 2 - 1.5, 0)
			detail(folder, "Cherry Awning Lower Bead", Vector3.new(0.14, 0.16, wall.Size.Z + 0.1), edge, pearl)
		else
			addStripedAwning(folder, wall, 1, wall.Size.Y / 2 - 0.2, wall.Size.Z)
		end
		addStripedAwning(folder, wall, -1, wall.Size.Y * 0.16 + 2.06, math.min(wall.Size.Z * 0.64, 7.2))
	else
		addGlazedAwning(folder, wall, 1, 0.58, wall.Size.Z * 0.90)
		addGlazedAwning(folder, wall, -1, wall.Size.Y * 0.16 + 1.95, math.min(wall.Size.Z * 0.52, 7.6))
	end
	folder.Parent = house
end

--[[ Gives shallow water a tint and soft surface reflection. ]]
local function waterSurface(part, color, transparency)
	part.Color = color
	part.Reflectance = waterReflectance
	part.Transparency = transparency
	part.CastShadow = false
end

--[[ Defines the collector perimeter and makes the catch surface read as a basin. ]]
local function styleCollector(model, tray)
	local machinery = model:FindFirstChild("Machinery")
	if not machinery or machinery:FindFirstChild("Collector Detailing") then return end
	local folder = Instance.new("Folder")
	folder.Name = "Collector Detailing"
	waterSurface(tray, collectorWater, collectorTransparency)
	local size = tray.Size
	local belowSurface = tray.CFrame * CFrame.new(0, size.Y / 2 - 0.15, 0)
	detail(folder, "Basin Liner", Vector3.new(size.X, 0.05, size.Z), belowSurface, submergedStone, false)
	detail(folder, "Basin Deep Panel", Vector3.new(size.X - 2.0, 0.04, size.Z - 2.0), belowSurface * CFrame.new(0, 0.057, 0), deepWater, false)
	for _, rim in machinery:GetChildren() do
		if not rim:IsA("BasePart") then continue end
		if rim.Name == "Collector Frame" or rim.Name == "Walkover Collector Rim" or rim.Name == "Collector Back Rim" then
			rim.Color = mintTrim
			local coping = Vector3.new(rim.Size.X, 0.054, rim.Size.Z)
			detail(folder, "Collector Metal Coping", coping, rim.CFrame * CFrame.new(0, (rim.Size.Y + coping.Y) / 2, 0), pearl)
		elseif rim.Name == "Collector Edge Light" or rim.Name == "Collector Guide" then
			rim.Color = foam
			rim.Material = plastic
			rim.CastShadow = false
		end
	end
	folder.Parent = machinery
end

--[[ Refines the waterfront and gives the fountain a darker inner basin. ]]
local function styleWaterfront(world)
	local landmarks = world:FindFirstChild("Shardworks")
	local canal = landmarks and landmarks:FindFirstChild("Canal and Footbridges")
	if not canal or canal:FindFirstChild("Waterfront Detailing") then return end
	local folder = Instance.new("Folder")
	folder.Name = "Waterfront Detailing"
	for _, part in canal:GetChildren() do
		if not part:IsA("BasePart") then continue end
		if part.Name == "Canal Water" then
			waterSurface(part, canalWater, canalTransparency)
			local depth = Vector3.new(part.Size.X * 0.61, 0.11, part.Size.Z - 1.0)
			detail(folder, "Submerged Channel", depth, part.CFrame * CFrame.new(0, -0.21, 0), deepWater, false)
		elseif part.Name == "Canal Floor" then
			part.Color = submergedStone
		elseif part.Name == "Canal Coping" then
			part.Color = vanilla
			local cap = Vector3.new(part.Size.X, 0.10, part.Size.Z)
			detail(folder, "Canal Coping Cap", cap, part.CFrame * CFrame.new(0, (part.Size.Y + cap.Y) / 2, 0), pearl)
		elseif part.Name == "Waterline" or part.Name == "Water Ripple" then
			part.Color = foam
			part.Transparency = if part.Name == "Waterline" then 0.47 else 0.64
			part.CastShadow = false
		end
	end
	folder.Parent = canal
	local plaza = landmarks:FindFirstChild("Founders Plaza")
	local fountain = plaza and plaza:FindFirstChild("Keystone Fountain")
	local ring = fountain and fountain:FindFirstChild("Basalt Ring")
	local water = fountain and fountain:FindFirstChild("Inner Water")
	if ring and ring:IsA("BasePart") then ring.Color = mintTrim end
	if water and water:IsA("BasePart") then waterSurface(water, collectorWater, fountainTransparency) end
end

--[[ Applies the map's architectural finish without replacing physical parts. ]]
function Architecture.apply(world, plots)
	for _, plot in plots do
		for name, palette in buildings do
			local house = plot.model:FindFirstChild(name)
			if house and house:IsA("Model") then styleBuilding(house, palette) end
		end
		styleCollector(plot.model, plot.tray)
	end
	styleWaterfront(world)
end

return Architecture
