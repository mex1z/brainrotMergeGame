-- // VARIABLES // --
local FoundersFountain = {}

local landmarkName = "Fountain Water Crown"
local referenceRadius = 9.15
local pearl = Color3.fromRGB(255, 248, 217)
local sunshine = Color3.fromRGB(255, 196, 68)
local deepAqua = Color3.fromRGB(41, 176, 210)
local aqua = Color3.fromRGB(65, 218, 241)
local foam = Color3.fromRGB(193, 255, 248)
local tierRise = 9
local streamHeight = tierRise + 0.25
local flowCount = 4
local segmentsPerFlow = 6
local upright = CFrame.Angles(0, 0, math.pi / 2)

-- // FUNCTIONS // --
--[[ Adds a decorative piece within the fountain's footprint. ]]
local function makePiece(parent, name, size, frame, color, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Shape = shape
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
end

--[[ Adds a horizontal layer to a fountain tier or ripple. ]]
local function addDisc(parent, name, center, height, diameter, thickness, scale, color)
	local frame = CFrame.new(center + Vector3.yAxis * height * scale) * upright
	local size = Vector3.new(thickness, diameter, diameter) * scale
	makePiece(parent, name, size, frame, color, Enum.PartType.Cylinder)
end

--[[ Draws a curved stream from the upper water tier to its landing point. ]]
local function addFlow(parent, surface, direction, scale)
	local previous = surface + (direction * 3.9 + Vector3.yAxis * streamHeight) * scale
	for index = 1, segmentsPerFlow do
		local progress = index / segmentsPerFlow
		local rise = streamHeight - (streamHeight - 0.09) * progress * progress
		local current = surface + (direction * (3.9 + 3.65 * progress) + Vector3.yAxis * rise) * scale
		local span = (current - previous).Magnitude
		local diameter = (0.31 - progress * 0.08) * scale
		local frame = CFrame.lookAt((current + previous) * 0.5, current) * CFrame.Angles(0, math.pi / 2, 0)
		makePiece(parent, "Water Ribbon", Vector3.new(span + 0.06 * scale, diameter, diameter), frame, aqua:Lerp(foam, progress * 0.5), Enum.PartType.Cylinder)
		previous = current
	end
	local landing = surface + direction * (7.55 * scale)
	addDisc(parent, "Ripple Edge", landing, 0.045, 1.36, 0.045, scale, foam)
	addDisc(parent, "Ripple Center", landing, 0.07, 0.78, 0.035, scale, aqua)
end

--[[ Makes the existing plaza fountain readable as a landmark along the canal. ]]
function FoundersFountain.apply(world)
	local district = world:FindFirstChild("Shardworks")
	local plaza = district and district:FindFirstChild("Founders Plaza")
	local fountain = plaza and plaza:FindFirstChild("Keystone Fountain")
	if not fountain or fountain:FindFirstChild(landmarkName) then return end
	local basin = fountain:FindFirstChild("Sandstone Basin")
	local water = fountain:FindFirstChild("Inner Water")
	if not basin or not basin:IsA("BasePart") or not water or not water:IsA("BasePart") then return end

	local scale = math.min(basin.Size.Y, basin.Size.Z) / (referenceRadius * 2)
	local surface = water.Position + Vector3.yAxis * (water.Size.X * 0.5)
	local crown = Instance.new("Model")
	crown.Name = landmarkName
	addDisc(crown, "Pearl Tier Foot", surface, tierRise - 0.71, 5.65, 0.52, scale, pearl)
	addDisc(crown, "Turquoise Upper Bowl", surface, tierRise - 0.44, 7.15, 0.46, scale, deepAqua)
	addDisc(crown, "Sunshine Collar", surface, tierRise - 0.2, 7.98, 0.19, scale, sunshine)
	addDisc(crown, "Pearl Upper Coping", surface, tierRise, 8.56, 0.26, scale, pearl)
	addDisc(crown, "Upper Water", surface, tierRise + 0.15, 7.9, 0.13, scale, aqua)
	for index = 1, flowCount do
		local angle = math.rad(60) + (index - 1) * (2 * math.pi / flowCount)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		addFlow(crown, surface, direction, scale)
	end
	crown.Parent = fountain
end

return FoundersFountain
