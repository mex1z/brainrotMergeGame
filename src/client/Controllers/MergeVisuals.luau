-- // VARIABLES // --
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CinematicLease = require(script.Parent.Parent.UI.CinematicLease)

local MergeVisuals = {}
local player = Players.LocalPlayer
local pullTime = 0.12
local burstTime = 0.21
local pullTween = TweenInfo.new(pullTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local burstTween = TweenInfo.new(burstTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local ivory = Color3.fromRGB(255, 244, 215)
local active

-- // FUNCTIONS // --
--[[ Removes the current local effect and its animations. ]]
local function clear(run)
	if active ~= run then return end
	active = nil
	for _, tween in run.tweens do tween:Destroy() end
	run.folder:Destroy()
end

--[[ Adds a nonphysical piece of merge feedback. ]]
local function piece(run, name, shape, color, size, pose, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Size = size
	part.CFrame = pose
	part.Transparency = transparency
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = run.folder
	return part
end

--[[ Animates a detail for the lifetime of the merge effect. ]]
local function animate(run, item, info, goal)
	local tween = TweenService:Create(item, info, goal)
	table.insert(run.tweens, tween)
	tween:Play()
end

--[[ Draws the original pads inward toward the result. ]]
local function converge(run, effect)
	local target = effect.position + Vector3.yAxis * 1.8
	for _, origin in effect.from do
		if (origin - target).Magnitude < 0.5 then continue end
		local pose = CFrame.lookAt(origin, target)
		local spark = piece(run, "MergeStreak", Enum.PartType.Block, ivory:Lerp(effect.color, 0.38), Vector3.new(0.16, 0.16, 0.9), pose, 0.18)
		animate(run, spark, pullTween, { CFrame = CFrame.new(target) * pose.Rotation, Size = Vector3.one * 0.14, Transparency = 1 })
	end
end

--[[ Accents the resulting brainrot where it lands. ]]
local function burst(run, effect, reduced)
	local center = effect.position
	local faceUp = CFrame.new(center) * CFrame.Angles(0, 0, math.pi / 2)
	local pulse = piece(run, "MergePulse", Enum.PartType.Cylinder, effect.color, Vector3.new(0.07, 1.2, 1.2), faceUp, if reduced then 0.82 else 0.65)
	local diameter = if reduced then 2.6 else 4.8
	animate(run, pulse, burstTween, { Size = Vector3.new(0.02, diameter, diameter), Transparency = 1 })
	if reduced then return end

	for index = 1, 6 do
		local angle = math.pi * index / 3
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local origin = center + direction * 0.75 + Vector3.yAxis * 0.55
		local pose = CFrame.new(origin) * CFrame.Angles(angle * 0.45, angle, math.pi / 4)
		local color = if index % 2 == 0 then effect.color else ivory
		local spark = piece(run, "MergeSpark", Enum.PartType.Block, color, Vector3.new(0.22, 0.22, 0.22), pose, 0.17)
		local offset = direction * 1.65 + Vector3.yAxis * (0.9 + (index % 2) * 0.5)
		animate(run, spark, burstTween, { CFrame = pose + offset, Size = Vector3.one * 0.07, Transparency = 1 })
	end

	local result = effect.model
	if result and result:IsDescendantOf(workspace) then
		local outline = Instance.new("Highlight")
		outline.Name = "MergeOutline"
		outline.Adornee = result
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.FillColor = effect.color
		outline.OutlineColor = ivory
		outline.FillTransparency = 0.88
		outline.OutlineTransparency = 0.30
		outline.Parent = run.folder
		animate(run, outline, burstTween, { FillTransparency = 1, OutlineTransparency = 1 })
	end
end

--[[ Plays a single local celebration without interrupting gameplay. ]]
function MergeVisuals.play(effects)
	if #effects == 0 or player:GetAttribute("SettingSkipAnimations") or CinematicLease.isBusy() then return end
	if active then clear(active) end
	local reduced = player:GetAttribute("SettingReducedEffects") == true
	local folder = Instance.new("Folder")
	folder.Name = "LocalMergeEffects"
	folder.Parent = workspace
	local run = { folder = folder, tweens = {} }
	active = run

	if reduced then
		burst(run, effects[1], true)
		task.delay(burstTime, clear, run)
		return
	end
	for _, effect in effects do converge(run, effect) end
	task.delay(pullTime, function()
		if active ~= run then return end
		for _, effect in effects do burst(run, effect, false) end
		task.delay(burstTime, clear, run)
	end)
end

return MergeVisuals
