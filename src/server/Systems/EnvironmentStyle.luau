-- // VARIABLES // --
local Lighting = game:GetService("Lighting")

local EnvironmentArchitecture = require(script.Parent.EnvironmentArchitecture)
local EnvironmentFoliage = require(script.Parent.EnvironmentFoliage)
local FoundersFountain = require(script.Parent.FoundersFountain)

local EnvironmentStyle = {}
local smooth = Enum.Material.SmoothPlastic
local plastic = Enum.Material.Plastic

local palette = {
	paths = {
		["Grass Bank"] = Color3.fromRGB(107, 194, 88),
		["Canal Bedrock"] = Color3.fromRGB(154, 201, 181),
		["Canal Promenade"] = Color3.fromRGB(188, 217, 198),
		["Workshop Avenue"] = Color3.fromRGB(216, 199, 166),
		["Promenade Border"] = Color3.fromRGB(244, 249, 223),
		["Promenade Joint"] = Color3.fromRGB(179, 207, 184),
		["Avenue Joint"] = Color3.fromRGB(200, 181, 151),
	},
	boundary = {
		["Cliff Boundary"] = Color3.fromRGB(139, 183, 180),
		["Rock Stratum"] = Color3.fromRGB(169, 204, 192),
		["Higher Stratum"] = Color3.fromRGB(138, 177, 196),
		["Ridge Rock"] = Color3.fromRGB(165, 197, 190),
		["Moss Shelf"] = Color3.fromRGB(116, 206, 83),
		["Green Ridge"] = Color3.fromRGB(102, 193, 86),
		["End Bank"] = Color3.fromRGB(146, 191, 173),
	},
	plot = {
		["Lot Foundation"] = Color3.fromRGB(82, 195, 174),
		["Courtyard Paving"] = Color3.fromRGB(224, 208, 174),
		["Entry Walk"] = Color3.fromRGB(247, 227, 179),
		["Courtyard Threshold"] = Color3.fromRGB(126, 211, 192),
		["Boundary Curb"] = Color3.fromRGB(92, 195, 180),
		["Paving Joint"] = Color3.fromRGB(209, 192, 158),
		["Terrace 1"] = Color3.fromRGB(139, 203, 180),
		["Terrace 2"] = Color3.fromRGB(150, 211, 186),
		["Terrace 3"] = Color3.fromRGB(158, 216, 191),
		["Terrace 4"] = Color3.fromRGB(169, 221, 196),
		["Terrace Crown"] = Color3.fromRGB(212, 237, 207),
		["Terrace Reveal"] = Color3.fromRGB(113, 194, 179),
		["Sandstone Apron"] = Color3.fromRGB(242, 221, 168),
		["Upper Deck"] = Color3.fromRGB(177, 221, 202),
		["Upper Apron"] = Color3.fromRGB(243, 221, 173),
		["Mezzanine Bracket"] = Color3.fromRGB(103, 199, 184),
		["Button Plinth"] = Color3.fromRGB(228, 246, 229),
	},
	machinery = {
		["Station Base"] = Color3.fromRGB(108, 190, 183),
		["Feeder Edge"] = Color3.fromRGB(202, 248, 235),
		["Rail"] = Color3.fromRGB(179, 242, 237),
		["Drive Slat"] = Color3.fromRGB(104, 175, 206),
		["Feeder Slat"] = Color3.fromRGB(113, 181, 207),
		["Collector Chute"] = Color3.fromRGB(134, 195, 216),
	},
	gantry = {
		["Crossbeam"] = Color3.fromRGB(71, 190, 196),
		["Workshop Wing"] = Color3.fromRGB(104, 193, 221),
		["Roof Standing Seam"] = Color3.fromRGB(155, 232, 221),
		["Sandstone Pier"] = Color3.fromRGB(248, 237, 203),
		["Pier Cap"] = Color3.fromRGB(250, 244, 222),
		["Pier Foot"] = Color3.fromRGB(239, 200, 127),
	},
	stairs = {
		["Handrail"] = Color3.fromRGB(100, 200, 210),
		["Guard Post"] = Color3.fromRGB(125, 212, 214),
		["Upper Terrace Step"] = Color3.fromRGB(231, 223, 182),
		["Lower Terrace Step"] = Color3.fromRGB(239, 224, 180),
	},
	bridges = {
		["Stone Span"] = Color3.fromRGB(191, 224, 214),
		["Deck"] = Color3.fromRGB(241, 225, 178),
		["Deck Joint"] = Color3.fromRGB(221, 203, 163),
		["Parapet"] = Color3.fromRGB(98, 197, 195),
		["Parapet Column"] = Color3.fromRGB(240, 246, 216),
	},
	pad = Color3.fromRGB(173, 239, 198),
	exclusive = Color3.fromRGB(255, 208, 65),
	belt = Color3.fromRGB(125, 193, 220),
	curbInlay = Color3.fromRGB(234, 255, 222),
	entryInlay = Color3.fromRGB(255, 212, 106),
}

local studdedSurfaces = {
	["Grass Bank"] = true,
	["Canal Promenade"] = true,
	["Workshop Avenue"] = true,
	["Lot Foundation"] = true,
	["Courtyard Paving"] = true,
	["Entry Walk"] = true,
	["Courtyard Threshold"] = true,
	["Terrace Crown"] = true,
	["Upper Deck"] = true,
	["Deck"] = true,
}

local entranceColors = {
	Color3.fromRGB(39, 191, 140),
	Color3.fromRGB(141, 199, 42),
	Color3.fromRGB(246, 128, 52),
	Color3.fromRGB(246, 195, 39),
	Color3.fromRGB(36, 188, 214),
	Color3.fromRGB(65, 110, 225),
	Color3.fromRGB(149, 92, 223),
	Color3.fromRGB(230, 91, 154),
}
local entranceCream = Color3.fromRGB(248, 242, 214)

-- // FUNCTIONS // --
--[[ Changes surface appearance while keeping the part's physical response. ]]
local function coat(part, color)
	local studs = studdedSurfaces[part.Name] and part:IsA("Part") and part.Shape == Enum.PartType.Block
	local material = if studs then plastic else smooth
	if part.Material ~= material then
		if part.CanCollide and not part.CustomPhysicalProperties then
			part.CustomPhysicalProperties = part.CurrentPhysicalProperties
		end
		part.Material = material
	end
	part.Color = color
	if studs then
		part.TopSurface = Enum.SurfaceType.Studs
		for _, child in part:GetChildren() do
			if child:IsA("Texture") and child.Face == Enum.NormalId.Top then
				child.Color3 = color:Lerp(Color3.new(1, 1, 1), 0.4)
				child.Transparency = math.max(child.Transparency, 0.97)
			end
		end
	end
end

--[[ Applies a palette to known world geometry. ]]
local function coatGroup(group, styles)
	if not group then return end
	for _, part in group:GetChildren() do
		local color = styles[part.Name]
		if color and part:IsA("BasePart") then coat(part, color) end
	end
end

--[[ Adds a decorative detail without changing the playable floor. ]]
local function trimPart(parent, name, size, pose, color, castsShadow)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = pose
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = castsShadow == true
	part.Material = smooth
	part.Color = color
	part.Parent = parent
end

--[[ Marks a plot approach from the canal promenade. ]]
local function styleApproach(trim, threshold, avenues, accent)
	local nearest, minimum = nil, math.huge
	for _, avenue in avenues do
		local distance = (avenue.Position - threshold.Position).Magnitude
		if distance < minimum then nearest, minimum = avenue, distance end
	end
	if not nearest or minimum > 30 then return end

	local frame, size = nearest.CFrame, nearest.Size
	local towardPlot = if frame:PointToObjectSpace(threshold.Position).X > 0 then 1 else -1
	local approachEdge = -towardPlot * (size.X / 2 - 8)
	local surface = size.Y / 2
	for _, side in { -1, 1 } do
		local edge = side * (size.Z / 2 - 0.75)
		trimPart(trim, "Approach Stripe", Vector3.new(size.X - 1, 0.055, 0.40), frame * CFrame.new(0, surface + 0.043, edge), accent)
		local marker = frame * CFrame.new(approachEdge, surface, edge)
		trimPart(trim, "Marker Foot", Vector3.new(1.18, 0.19, 1.18), marker * CFrame.new(0, 0.095, 0), entranceCream, true)
		trimPart(trim, "Marker Post", Vector3.new(0.69, 1.60, 0.69), marker * CFrame.new(0, 0.93, 0), entranceCream, true)
		trimPart(trim, "Marker Collar", Vector3.new(0.85, 0.25, 0.85), marker * CFrame.new(0, 1.65, 0), accent, true)
		local cap = marker * CFrame.new(0, 2.18, 0) * CFrame.Angles(0, math.pi / 4, math.pi / 4)
		trimPart(trim, "Entrance Gem", Vector3.new(0.75, 0.75, 0.75), cap, accent, true)
	end
end

--[[ Emphasizes entrances, walkable rows and the boundaries of a plot. ]]
local function stylePlot(plot, avenues, accent)
	local model = plot.model
	local architecture = model:FindFirstChild("Architecture")
	if not architecture or model:FindFirstChild("EnvironmentPlotTrim") then return end
	coatGroup(architecture, palette.plot)
	local gantry = architecture:FindFirstChild("Workshop Gantry")
	coatGroup(gantry, palette.gantry)
	coatGroup(gantry, { ["Crest Top Trim"] = accent, ["Crest Bottom Trim"] = accent, ["Pier Stripe"] = accent })
	coatGroup(architecture, { ["Courtyard Stripe"] = accent })
	coatGroup(architecture:FindFirstChild("Service Stairs"), palette.stairs)
	coatGroup(model:FindFirstChild("Machinery"), palette.machinery)
	for _, pad in plot.pads do coat(pad, pad.Color:Lerp(palette.pad, 0.24)) end
	for _, pad in plot.exclusivePads do coat(pad, palette.exclusive) end
	for _, belt in plot.sides do coat(belt, palette.belt) end
	for _, belt in plot.centers do coat(belt, palette.belt) end

	local trim = Instance.new("Folder")
	trim.Name = "EnvironmentPlotTrim"
	for _, curb in architecture:GetChildren() do
		if curb.Name ~= "Boundary Curb" or not curb:IsA("BasePart") then continue end
		local size = Vector3.new(curb.Size.X * 0.28, 0.065, curb.Size.Z * 0.98)
		local offset = CFrame.new(0, curb.Size.Y / 2 + size.Y / 2, 0)
		trimPart(trim, "Curb Cap", size, curb.CFrame * offset, palette.curbInlay)
	end
	local threshold = architecture:FindFirstChild("Courtyard Threshold")
	if threshold and threshold:IsA("BasePart") then
		local size = Vector3.new(threshold.Size.X * 0.35, 0.045, 0.27)
		for _, side in { -1, 1 } do
			local offset = CFrame.new(side * threshold.Size.X * 0.3, threshold.Size.Y / 2 + size.Y / 2, 0)
			trimPart(trim, "Entrance Inlay", size, threshold.CFrame * offset, accent)
		end
		styleApproach(trim, threshold, avenues, accent)
	end
	trim.Parent = model
end

--[[ Keeps a single clean sky when loading an older authored place. ]]
local function styleSky()
	local sky = Lighting:FindFirstChild("ShardworksSky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Name = "ShardworksSky"
		sky.StarCount = 0
		sky.SunAngularSize = 11
		sky.Parent = Lighting
	end
	for _, item in Lighting:GetChildren() do
		if item.Name == "FreeSky" and item:IsA("Sky") then item:Destroy() end
	end
end

--[[ Styles the existing environment after the gameplay plots are resolved. ]]
function EnvironmentStyle.apply(world, plots)
	if world:GetAttribute("EnvironmentAuthored") == true then return end
	styleSky()
	local district = world:FindFirstChild("Shardworks")
	local avenues = {}
	if district then
		local paths = district:FindFirstChild("Ground and Paths")
		coatGroup(paths, palette.paths)
		if paths then
			for _, part in paths:GetChildren() do
				if part:IsA("BasePart") and part.Name == "Workshop Avenue" then table.insert(avenues, part) end
			end
		end
		coatGroup(district:FindFirstChild("Cliffs and Boundary"), palette.boundary)
		local canal = district:FindFirstChild("Canal and Footbridges")
		if canal then
			for _, bridge in canal:GetChildren() do
				if bridge.Name == "Garden Bridge" or bridge.Name == "Founders Bridge" then coatGroup(bridge, palette.bridges) end
			end
		end
	end
	for index, plot in plots do
		local number = plot.model:GetAttribute("PlotNumber") or index
		stylePlot(plot, avenues, entranceColors[number] or palette.entryInlay)
	end
	EnvironmentArchitecture.apply(world, plots)
	FoundersFountain.apply(world)
	EnvironmentFoliage.apply(world)
end

return EnvironmentStyle
