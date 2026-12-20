-- // VARIABLES // --
local EnvironmentFoliage = {}

local scaleMin = 0.93
local scaleMax = 1.07
local hueVariation = 0.018
local valueVariation = 0.045
local bark = Color3.fromRGB(157, 107, 70)
local upright = CFrame.Angles(0, 0, math.pi / 2)
local silhouettes = {
	{
		trunk = 0.90,
		color = Color3.fromRGB(84, 193, 85),
		crowns = {
			{ offset = Vector3.new(0, 1.10, 0), size = Vector3.new(0.90, 0.66, 0.82), value = 0 },
			{ offset = Vector3.new(-0.28, 0.98, 0.10), size = Vector3.new(0.61, 0.54, 0.61), value = -0.07 },
			{ offset = Vector3.new(0.27, 0.98, -0.11), size = Vector3.new(0.59, 0.53, 0.62), value = 0.06 },
			{ offset = Vector3.new(0.05, 0.94, 0.22), size = Vector3.new(0.56, 0.49, 0.60), value = -0.04 },
			{ offset = Vector3.new(-0.09, 1.31, -0.13), size = Vector3.new(0.60, 0.52, 0.59), value = 0.11 },
		},
	},
	{
		trunk = 1.17,
		color = Color3.fromRGB(52, 176, 125),
		crowns = {
			{ offset = Vector3.new(-0.04, 1.00, 0), size = Vector3.new(0.66, 0.50, 0.60), value = -0.05 },
			{ offset = Vector3.new(0.09, 1.16, 0.07), size = Vector3.new(0.61, 0.54, 0.60), value = 0.03 },
			{ offset = Vector3.new(-0.11, 1.31, -0.08), size = Vector3.new(0.57, 0.55, 0.54), value = 0 },
			{ offset = Vector3.new(0.02, 1.47, -0.04), size = Vector3.new(0.45, 0.53, 0.45), value = 0.09 },
			{ offset = Vector3.new(0.05, 1.63, -0.03), size = Vector3.new(0.33, 0.44, 0.34), value = 0.15 },
		},
	},
	{
		trunk = 1.03,
		color = Color3.fromRGB(138, 198, 68),
		branches = {
			Vector3.new(-0.27, 1.10, 0.02),
			Vector3.new(0.28, 1.19, -0.12),
		},
		crowns = {
			{ offset = Vector3.new(-0.30, 1.17, 0.04), size = Vector3.new(0.64, 0.56, 0.56), value = -0.03 },
			{ offset = Vector3.new(0.28, 1.27, -0.12), size = Vector3.new(0.70, 0.63, 0.64), value = 0.04 },
			{ offset = Vector3.new(-0.38, 1.15, 0.17), size = Vector3.new(0.42, 0.47, 0.45), value = -0.05 },
			{ offset = Vector3.new(0.42, 1.33, -0.10), size = Vector3.new(0.43, 0.48, 0.50), value = 0.13 },
			{ offset = Vector3.new(0.05, 1.16, -0.19), size = Vector3.new(0.44, 0.44, 0.48), value = 0.01 },
		},
	},
}

local styled = setmetatable({}, { __mode = "k" })

-- // FUNCTIONS // --
--[[ Checks whether a tree piece can be safely reshaped. ]]
local function isDecorative(part)
	return part:IsA("Part") and part.Anchored and not (part.CanCollide or part.CanTouch or part.CanQuery)
end

--[[ Connects an offset leaf cluster to its trunk. ]]
local function addBranch(tree, root, height, thickness, tip, color)
	local start = root:PointToWorldSpace(Vector3.yAxis * (height * 0.65))
	local finish = root:PointToWorldSpace(tip * height)
	local branch = Instance.new("Part")
	branch.Name = "Orchard Branch"
	branch.Shape = Enum.PartType.Cylinder
	branch.Size = Vector3.new((finish - start).Magnitude, thickness * 0.56, thickness * 0.56)
	branch.CFrame = CFrame.lookAt((start + finish) * 0.5, finish) * CFrame.Angles(0, math.pi / 2, 0)
	branch.Color = color
	branch.Material = Enum.Material.SmoothPlastic
	branch.Anchored = true
	branch.CanCollide = false
	branch.CanTouch = false
	branch.CanQuery = false
	branch.Parent = tree
end

--[[ Fits a varied silhouette around the existing tree's ground anchor. ]]
local function styleTree(tree)
	local trunk = tree:FindFirstChild("Trunk")
	if not trunk or not isDecorative(trunk) or trunk.Shape ~= Enum.PartType.Cylinder then return false end
	if trunk.CFrame.RightVector:Dot(Vector3.yAxis) < 0.99 then return false end
	local crowns = {}
	for _, part in tree:GetChildren() do
		if part.Name ~= "Canopy" then continue end
		if not isDecorative(part) then return false end
		table.insert(crowns, part)
	end
	if #crowns ~= #silhouettes[1].crowns then return false end

	local base = trunk.Position - Vector3.yAxis * (trunk.Size.X / 2)
	local seed = (math.floor(base.X * 10) * 73856093 + math.floor(base.Z * 10) * 19349663) % 2147483647
	local random = Random.new(seed)
	local form = silhouettes[random:NextInteger(1, #silhouettes)]
	local scale = random:NextNumber(scaleMin, scaleMax)
	local root = CFrame.new(base) * CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
	local height = trunk.Size.X * scale
	local thickness = trunk.Size.Y * scale
	local barkColor = bark:Lerp(form.color, random:NextNumber(0.02, 0.09))
	trunk.Size = Vector3.new(height * form.trunk, thickness, thickness)
	trunk.CFrame = root * CFrame.new(0, height * form.trunk / 2, 0) * upright
	trunk.Color = barkColor
	trunk.Material = Enum.Material.SmoothPlastic
	local hue, saturation, value = form.color:ToHSV()
	hue = (hue + random:NextNumber(-hueVariation, hueVariation)) % 1
	value = value + random:NextNumber(-valueVariation, valueVariation)
	for index, part in crowns do
		local crown = form.crowns[index]
		part.Size = crown.size * height
		part.CFrame = root * CFrame.new(crown.offset * height) * CFrame.Angles(0, 0, random:NextNumber(-0.14, 0.14))
		part.Color = Color3.fromHSV(hue, saturation, math.clamp(value + crown.value, 0, 1))
		part.Material = Enum.Material.SmoothPlastic
	end
	if form.branches then
		for _, tip in form.branches do addBranch(tree, root, height, thickness, tip, barkColor) end
	end
	styled[tree] = true
	return true
end

--[[ Styles the authored ornamental trees in a map region. ]]
local function styleRegion(region)
	if not region then return 0 end
	local count = 0
	for _, tree in region:GetChildren() do
		if tree.Name == "Orchard Tree" and tree:IsA("Model") and not styled[tree] and styleTree(tree) then
			count += 1
		end
	end
	return count
end

--[[ Gives the orchard, perimeter and plot gardens a varied tree line. ]]
function EnvironmentFoliage.apply(world)
	local count = 0
	local shardworks = world:FindFirstChild("Shardworks")
	if shardworks then
		count += styleRegion(shardworks:FindFirstChild("Orchard Gardens"))
		count += styleRegion(shardworks:FindFirstChild("Cliffs and Boundary"))
	end
	for _, plot in world:GetChildren() do
		if plot.Name == "PLOT" and plot:IsA("Model") then count += styleRegion(plot:FindFirstChild("Gardens")) end
	end
	return count
end

return EnvironmentFoliage
