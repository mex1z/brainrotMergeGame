-- // VARIABLES // --
local Players = game:GetService("Players")

local Stage = {}
local origin = Vector3.new(0, 4000, 0)
local backdrop = Color3.fromRGB(12, 24, 43)
local basalt = Color3.fromRGB(20, 36, 57)
local slate = Color3.fromRGB(34, 57, 78)
local blueSteel = Color3.fromRGB(48, 77, 105)
local teal = Color3.fromRGB(27, 156, 186)
local cyan = Color3.fromRGB(73, 208, 235)
local aqua = Color3.fromRGB(119, 247, 243)
local gold = Color3.fromRGB(247, 182, 69)
local amber = Color3.fromRGB(180, 109, 36)
local cream = Color3.fromRGB(255, 239, 168)
local white = Color3.fromRGB(242, 253, 255)
local metal = Enum.Material.Metal
local neon = Enum.Material.Neon
local markRows = { ".###.", "##.##", "...##", "..##.", "..#..", ".....", "..#.." }
local pedestalColumns = { -12, -6, 0, 6, 12 }

-- // FUNCTIONS // --

--[[ Builds stationary scenery that never interacts with gameplay physics. ]]
local function part(parent, name, size, frame, color, material)
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Size = size
	piece.CFrame = frame
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanTouch = false
	piece.CanQuery = false
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Color = color
	piece.Material = material or Enum.Material.SmoothPlastic
	piece.Parent = parent
	return piece
end

--[[ Creates a round tier aligned to the stage floor. ]]
local function disc(parent, name, center, diameter, height, color, material)
	local vertical = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
	local round = part(parent, name, Vector3.new(height, diameter, diameter), vertical, color, material)
	round.Shape = Enum.PartType.Cylinder
	return round
end

--[[ Makes a raised display plinth and returns its standing point. ]]
local function pedestal(parent, label, x, z, height, diameter, accent)
	local position = origin + Vector3.new(x, 0, z)
	disc(parent, label .. " Foot", position + Vector3.yAxis * 0.11, diameter + 0.48, 0.22, basalt)
	disc(parent, label .. " Riser", position + Vector3.yAxis * (height / 2), diameter, height - 0.22, slate, metal)
	disc(parent, label .. " Light Trim", position + Vector3.yAxis * (height - 0.18), diameter + 0.12, 0.08, accent, neon)
	disc(parent, label .. " Deck", position + Vector3.yAxis * (height - 0.065), diameter - 0.14, 0.13, blueSteel)
	return position + Vector3.yAxis * height
end

--[[ Shapes the isolated set behind the pack and reward displays. ]]
local function showroom(parent)
	local space = CFrame.new(origin)
	part(parent, "Studio Floor", Vector3.new(84, 1, 82), space * CFrame.new(0, -0.5, -13), basalt)
	part(parent, "Backdrop", Vector3.new(84, 32, 1.6), space * CFrame.new(0, 15, 24), backdrop)
	for _, side in { -1, 1 } do
		part(parent, "Wing", Vector3.new(1, 27, 58), space * CFrame.new(side * 41, 13, -5), backdrop)
		part(parent, "Track", Vector3.new(0.26, 0.035, 39), space * CFrame.new(side * 17.35, 0.025, -5), teal, neon)
		part(parent, "Track Border", Vector3.new(0.6, 0.035, 39), space * CFrame.new(side * 17.85, 0.025, -5), slate)
		for index = 1, 3 do
			local x = side * (16 + index * 7)
			local pillar = space * CFrame.new(x, 10, 22.55) * CFrame.Angles(0, 0, side * math.rad(8))
			part(parent, "Backdrop Rib", Vector3.new(2.5, 26, 1.1), pillar, slate)
			part(parent, "Rib Accent", Vector3.new(0.18, 23, 0.12), pillar * CFrame.new(0, 0, -0.6), teal, neon)
		end
	end

	local center = origin + Vector3.new(0, 9.4, 22.7)
	for index = 0, 7 do
		local firstAngle = (index + 0.5) * math.pi / 4
		local secondAngle = firstAngle + math.pi / 4
		local first = center + Vector3.new(10 * math.cos(firstAngle), 6.2 * math.sin(firstAngle), 0)
		local second = center + Vector3.new(10 * math.cos(secondAngle), 6.2 * math.sin(secondAngle), 0)
		local segment = second - first
		local frame = CFrame.fromMatrix((first + second) / 2, segment.Unit, Vector3.zAxis:Cross(segment.Unit), Vector3.zAxis)
		part(parent, "Rear Seal", Vector3.new(segment.Magnitude + 0.2, 0.48, 0.2), frame, blueSteel, metal)
		part(parent, "Rear Seal Inlay", Vector3.new(segment.Magnitude - 0.1, 0.095, 0.06), frame * CFrame.new(0, 0, -0.12), teal, neon)
	end
	local crest = CFrame.new(center - Vector3.zAxis * 0.22) * CFrame.Angles(0, 0, math.pi / 4)
	part(parent, "Studio Crest", Vector3.new(1.55, 1.55, 0.23), crest, blueSteel, metal)
	part(parent, "Studio Crest Inlay", Vector3.new(0.88, 0.88, 0.08), crest * CFrame.new(0, 0, -0.15), teal, neon)
end

--[[ Adds an extruded question mark to a side of the pack. ]]
local function faceMark(parent, frame)
	local pixel = 0.255
	for row, marks in markRows do
		for first, after in string.gmatch(marks, "()#+()") do
			local length = after - first
			local x = ((first + after - 1) / 2 - 3) * pixel
			local y = (4 - row) * pixel
			local glyph = frame * CFrame.new(x, y, 0)
			part(parent, "Mark Outline", Vector3.new(length * pixel + 0.065, pixel + 0.065, 0.065), glyph, slate)
			part(parent, "Mark Enamel", Vector3.new(length * pixel, pixel, 0.08), glyph * CFrame.new(0, 0, -0.04), white)
		end
	end
end

--[[ Builds the solid pack shell and its independently movable lid. ]]
local function buildPack(parent, position)
	local pivot = CFrame.new(position)
	local pack = Instance.new("Model")
	pack.Name = "Lucky Pack"
	local lid = Instance.new("Model")
	lid.Name = "Lucky Pack Lid"

	part(pack, "Base Bumper", Vector3.new(3.58, 0.32, 3.58), pivot * CFrame.new(0, 0.17, 0), slate, metal)
	part(pack, "Base Inset", Vector3.new(3.15, 0.14, 3.15), pivot * CFrame.new(0, 0.35, 0), blueSteel, metal)
	part(pack, "Inner Deck", Vector3.new(2.86, 0.05, 2.86), pivot * CFrame.new(0, 0.43, 0), aqua, neon)
	for index = 0, 3 do
		local face = pivot * CFrame.Angles(0, index * math.pi / 2, 0)
		part(pack, "Shell", Vector3.new(3.44, 2.54, 0.22), face * CFrame.new(0, 1.60, -1.61), teal)
		part(pack, "Inset Face", Vector3.new(2.79, 2.14, 0.09), face * CFrame.new(0, 1.63, -1.75), cyan)
		part(pack, "Face Reflection", Vector3.new(2.34, 0.11, 0.035), face * CFrame.new(0, 2.58, -1.81), aqua)
		part(pack, "Lower Rail", Vector3.new(3.46, 0.10, 0.18), face * CFrame.new(0, 0.42, -1.73), gold, metal)
		part(pack, "Upper Rail", Vector3.new(3.46, 0.13, 0.15), face * CFrame.new(0, 2.86, -1.72), gold, metal)
		faceMark(pack, face * CFrame.new(0, 1.66, -1.82))

		local corner = face * CFrame.new(1.59, 1.62, -1.59) * CFrame.Angles(0, -math.pi / 4, 0)
		part(pack, "Corner Band", Vector3.new(0.46, 2.75, 0.46), corner, gold, metal)
		part(pack, "Corner Foot", Vector3.new(0.62, 0.26, 0.62), corner * CFrame.new(0, -1.34, 0), amber, metal)
		part(pack, "Corner Stud", Vector3.new(0.16, 0.34, 0.16), corner * CFrame.new(0, 0.89, -0.26), cream, metal)

		part(lid, "Lid Rim", Vector3.new(3.66, 0.36, 0.14), face * CFrame.new(0, 3.15, -1.77), gold, metal)
		part(lid, "Latch", Vector3.new(0.47, 0.42, 0.19), face * CFrame.new(0, 3.08, -1.81), amber, metal)
		part(lid, "Latch Inlay", Vector3.new(0.19, 0.14, 0.06), face * CFrame.new(0, 3.09, -1.94), cream)
		part(lid, "Corner Cap", Vector3.new(0.58, 0.25, 0.58), corner * CFrame.new(0, 1.79, 0), cream, metal)
	end

	part(lid, "Lid Core", Vector3.new(3.48, 0.49, 3.48), pivot * CFrame.new(0, 3.16, 0), slate, metal)
	part(lid, "Crown Panel", Vector3.new(2.98, 0.12, 2.98), pivot * CFrame.new(0, 3.44, 0), cyan)
	local crown = pivot * CFrame.new(0, 3.52, 0) * CFrame.Angles(0, math.pi / 4, 0)
	part(lid, "Crown Seal", Vector3.new(1.29, 0.08, 1.29), crown, gold, metal)
	part(lid, "Crown Seal Inlay", Vector3.new(0.72, 0.07, 0.72), crown * CFrame.new(0, 0.055, 0), aqua, neon)

	pack.WorldPivot = pivot
	lid.WorldPivot = pivot
	pack.Parent = parent
	lid.Parent = parent
	return pack, lid
end

--[[ Places the reusable flash, light and particle sources around the pack. ]]
local function effects(parent, position)
	local pulse = disc(parent, "Burst Sweep", position + Vector3.yAxis * 0.09, 4.6, 0.08, aqua, neon)
	pulse.Transparency = 1
	pulse.CastShadow = false
	local center = part(parent, "Reveal Effects", Vector3.one * 0.1, CFrame.new(position + Vector3.yAxis * 2.7), aqua)
	center.Transparency = 1
	center.CastShadow = false

	local light = Instance.new("PointLight")
	light.Enabled = false
	light.Brightness = 0
	light.Range = 22
	light.Color = aqua
	light.Parent = center

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "Pack Sparks"
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Rate = 0
	particles.Lifetime = NumberRange.new(0.32, 0.65)
	particles.Speed = NumberRange.new(5, 11)
	particles.Drag = 2.1
	particles.Acceleration = Vector3.new(0, -11, 0)
	particles.SpreadAngle = Vector2.new(165, 165)
	particles.Rotation = NumberRange.new(-180, 180)
	particles.RotSpeed = NumberRange.new(-85, 85)
	particles.Color = ColorSequence.new(white, aqua)
	particles.LightEmission = 1
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(0.4, 0.29),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.56, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Parent = center

	local base = Instance.new("Attachment")
	base.Position = Vector3.new(0, -1.4, 0)
	base.Parent = center
	local tip = Instance.new("Attachment")
	tip.Position = Vector3.new(0, 8, 0)
	tip.Parent = center
	local beam = Instance.new("Beam")
	beam.Name = "Reveal Beam"
	beam.Attachment0 = base
	beam.Attachment1 = tip
	beam.FaceCamera = true
	beam.Width0 = 0.6
	beam.Width1 = 2.1
	beam.Color = ColorSequence.new(white, aqua)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.27),
		NumberSequenceKeypoint.new(0.45, 0.53),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.LightEmission = 1
	beam.Enabled = false
	beam.Parent = center
	return pulse, light, particles, beam, center
end

--[[ Gives an especially rare reward a lasting pedestal effect. ]]
function Stage.aura(stage, rewardModel, landing, reward)
	if Players.LocalPlayer:GetAttribute("SettingReducedEffects") then return end
	local color = reward.color
	local stars = reward.stars
	local halo = disc(stage.model, "Rare Halo", landing + Vector3.yAxis * 0.035, 3.75, 0.045, color, neon)
	halo.Transparency = 0.54 - (stars - 3) * 0.12
	halo.CastShadow = false

	local highlight = Instance.new("Highlight")
	highlight.Adornee = rewardModel
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = color
	highlight.OutlineColor = color:Lerp(white, 0.35)
	highlight.FillTransparency = 0.91 - (stars - 3) * 0.06
	highlight.OutlineTransparency = 0.3 - (stars - 3) * 0.12
	highlight.Parent = halo

	local sparks = stage.particles:Clone()
	sparks.Name = "Aura Sparks"
	sparks.Color = ColorSequence.new(color, white)
	sparks.Acceleration = Vector3.yAxis * 2
	sparks.Speed = NumberRange.new(1.2, 3.3)
	sparks.Lifetime = NumberRange.new(0.55, 1.05)
	sparks.EmissionDirection = Enum.NormalId.Right
	sparks.SpreadAngle = Vector2.new(32, 32)
	sparks.Rate = 8 + (stars - 3) * 5
	sparks.Parent = halo
	sparks:Emit(14 + (stars - 3) * 8)
end

--[[ Lets light escape through the closed chest's seams. ]]
local function chestCharge(pack)
	local seam = pack:GetPivot() * CFrame.new(0, 2.95, 0)
	local source = part(pack, "Chest Charge", Vector3.one * 0.1, seam, aqua)
	source.Transparency = 1
	source.CastShadow = false
	local light = Instance.new("PointLight")
	light.Name = "SeamLight"
	light.Color = aqua
	light.Brightness = 2
	light.Range = 11
	light.Parent = source
	for side = 0, 3 do
		local face = CFrame.Angles(0, side * math.pi / 2, 0)
		local start = Instance.new("Attachment")
		start.Position = face:PointToWorldSpace(Vector3.new(0, 0, -1.77))
		start.Parent = source
		local tip = Instance.new("Attachment")
		tip.Position = face:PointToWorldSpace(Vector3.new(0.5, 2.5, -5))
		tip.Parent = source
		local ray = Instance.new("Beam")
		ray.Name = "SeamRay"
		ray.Attachment0 = start
		ray.Attachment1 = tip
		ray.Color = ColorSequence.new(cream, aqua)
		ray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.18),
			NumberSequenceKeypoint.new(0.4, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		ray.Width0 = 0.25
		ray.Width1 = 1.15
		ray.FaceCamera = true
		ray.LightEmission = 1
		ray.Parent = source
	end
	return source, light
end

--[[ Sets up the airborne chest and the reward's trail. ]]
function Stage.beginDescent(stage, reward, landing)
	stage.scenery.Parent = nil
	local scene = Instance.new("Model")
	scene.Name = "Rare Descent"
	scene.Parent = stage.model
	local color = reward.color
	part(scene, "Backdrop", Vector3.new(180, 140, 1), CFrame.new(origin + Vector3.new(0, 24, 24)), Color3.fromRGB(7, 10, 23))
	part(scene, "Floor", Vector3.new(180, 1, 140), CFrame.new(origin + Vector3.new(0, -4, 0)), Color3.fromRGB(9, 14, 30))
	local chestPosition = landing + Vector3.new(0, 17, 3.5)
	local pack, lid = buildPack(scene, chestPosition)
	local _, light = chestCharge(pack)
	light.Color = color
	light.Brightness = 4.5
	local glow = part(scene, "Descending Aura", Vector3.one * 0.1, CFrame.new(chestPosition), color)
	glow.Transparency = 1
	glow.CastShadow = false
	local aura = stage.particles:Clone()
	aura.Name = "Descent Aura"
	aura.Color = ColorSequence.new(white, color)
	aura.EmissionDirection = Enum.NormalId.Top
	aura.Speed = NumberRange.new(1.4, 4.4)
	aura.Lifetime = NumberRange.new(0.65, 1.25)
	aura.Acceleration = Vector3.yAxis * 2
	aura.Rate = 0
	aura.Parent = glow
	return scene, lid, glow, aura, chestPosition
end

--[[ Builds the local set with the reward platforms needed for the reveal. ]]
function Stage.create(isSingle)
	local model = Instance.new("Model")
	model.Name = "ReleasePackCinematicStage"
	local scenery = Instance.new("Folder")
	scenery.Name = "Showroom"
	scenery.Parent = model
	showroom(scenery)
	local hero = pedestal(scenery, "Hero", 0, 0, 0.8, 5.55, cyan)
	local positions = table.create(10)
	if isSingle then
		positions[1] = pedestal(scenery, "Reveal 1", 0, -5.2, 0.62, 4.8, cyan)
	else
		for row = 1, 2 do
			local z = if row == 1 then 5.6 else 11.1
			local height = if row == 1 then 0.8 else 2.15
			for _, x in pedestalColumns do
				local label = "Reveal " .. (#positions + 1)
				local point = pedestal(scenery, label, x, z, height, 3.9, if row == 1 then teal else Color3.fromRGB(87, 144, 237))
				table.insert(positions, point)
			end
		end
	end
	local pack, lid = buildPack(model, hero)
	local charge, chargeLight = chestCharge(pack)
	local pulse, light, particles, beam, emitterPart = effects(model, hero)
	return {
		model = model,
		scenery = scenery,
		origin = origin,
		pack = pack,
		lid = lid,
		charge = charge,
		chargeLight = chargeLight,
		mouth = hero + Vector3.yAxis * 3.02,
		light = light,
		particles = particles,
		beam = beam,
		emitterPart = emitterPart,
		pulse = pulse,
		pedestals = positions,
	}
end

return Stage
