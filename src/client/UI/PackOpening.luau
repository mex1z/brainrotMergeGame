-- // VARIABLES // --
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CinematicLease = require(script.Parent.CinematicLease)
local GameSfx = require(script.Parent.GameSfx)
local Notification = require(script.Parent.Notification)
local Stage = require(script.Parent.PackCinematicStage)
local shared = ReplicatedStorage:WaitForChild("Shared")
local ReleaseBox = require(shared:WaitForChild("Modules"):WaitForChild("ReleaseBox"))
local Board = require(shared.Modules.Board)
local Currency = require(shared.Modules.Currency)

local PackOpening = {}
local white = Color3.fromRGB(255, 255, 244)
local ink = Color3.fromRGB(16, 22, 36)
local easyOut = Enum.EasingDirection.Out
local quad = Enum.EasingStyle.Quad
local sine = Enum.EasingStyle.Sine

-- // FUNCTIONS // --
--[[ Creates the cinematic caption and its skip control. ]]
local function createOverlay(playerGui)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ReleasePackCinematic"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.DisplayOrder = 120
	gui.Enabled = false

	local function label(class, name, size, position, maxSize)
		local item = Instance.new(class)
		item.Name = name
		item.Size = size
		item.Position = position
		item.AnchorPoint = Vector2.new(0.5, 0.5)
		item.BackgroundTransparency = 1
		item.Font = Enum.Font.GothamBlack
		item.Text = ""
		item.TextColor3 = white
		item.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = maxSize
		limit.Parent = item
		local stroke = Instance.new("UIStroke")
		stroke.Color = ink
		stroke.Thickness = if class == "TextButton" then 1.6 else 2.5
		stroke.Parent = item
		item.Parent = gui
		return item, stroke
	end

	local name, nameStroke = label("TextLabel", "BrainrotName", UDim2.fromScale(0.82, 0.075), UDim2.fromScale(0.5, 0.83), 43)
	local rarity, rarityStroke = label("TextLabel", "ReleaseStars", UDim2.fromScale(0.78, 0.043), UDim2.fromScale(0.5, 0.883), 24)
	local yield, yieldStroke = label("TextLabel", "ShardYield", UDim2.fromScale(0.78, 0.033), UDim2.fromScale(0.5, 0.923), 19)
	local skip = label("TextButton", "Skip", UDim2.fromScale(0.108, 0.12), UDim2.fromScale(0.917, 0.105), 17)
	local size = Instance.new("UISizeConstraint")
	size.MinSize = Vector2.new(58, 44)
	size.MaxSize = Vector2.new(94, 46)
	size.Parent = skip
	skip.Text = "Skip"
	skip.ZIndex = 4
	skip.BackgroundTransparency = 0.22
	skip.BackgroundColor3 = ink
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.4, 0)
	corner.Parent = skip
	local open = Instance.new("TextButton")
	open.Name = "OpenChest"
	open.Size = UDim2.fromScale(1, 1)
	open.BackgroundTransparency = 1
	open.AutoButtonColor = false
	open.Text = ""
	open.ZIndex = 2
	open.Visible = false
	open.Parent = gui
	local prompt = label("TextLabel", "OpenPrompt", UDim2.fromScale(0.65, 0.105), UDim2.fromScale(0.5, 0.84), 27)
	prompt.Text = "OPEN CHEST"
	prompt.BackgroundColor3 = ink
	prompt.BackgroundTransparency = 0.14
	prompt.ZIndex = 3
	prompt.Parent = open
	local promptCorner = Instance.new("UICorner")
	promptCorner.CornerRadius = UDim.new(0.25, 0)
	promptCorner.Parent = prompt
	local close = Instance.new("TextButton")
	close.Name = "TapToClose"
	close.Size = UDim2.fromScale(1, 1)
	close.BackgroundTransparency = 1
	close.AutoButtonColor = false
	close.Text = ""
	close.ZIndex = 5
	close.Visible = false
	close.Parent = gui
	local instruction = label("TextLabel", "CloseInstruction", UDim2.fromScale(0.75, 0.046), UDim2.fromScale(0.5, 0.961), 17)
	instruction.Text = "Tap to close"
	instruction.ZIndex = 6
	instruction.Parent = close
	local letterbox = Instance.new("Frame")
	letterbox.Name = "RareLetterbox"
	letterbox.Size = UDim2.fromScale(1, 1)
	letterbox.BackgroundTransparency = 1
	letterbox.Visible = false
	letterbox.Parent = gui
	for _, edge in { 0, 1 } do
		local bar = Instance.new("Frame")
		bar.AnchorPoint = Vector2.new(0, edge)
		bar.Position = UDim2.fromScale(0, edge)
		bar.Size = UDim2.fromScale(1, 0.105)
		bar.BackgroundColor3 = Color3.new(0, 0, 0)
		bar.BorderSizePixel = 0
		bar.ZIndex = 3
		bar.Parent = letterbox
	end
	local fade = Instance.new("Frame")
	fade.Name = "RareFade"
	fade.Size = UDim2.fromScale(1, 1)
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 1
	fade.BorderSizePixel = 0
	fade.ZIndex = 3
	fade.Parent = letterbox
	gui.Parent = playerGui
	return {
		gui = gui, name = name, rarity = rarity, nameStroke = nameStroke, rarityStroke = rarityStroke,
		yield = yield, yieldStroke = yieldStroke,
		open = open, skip = skip, close = close, letterbox = letterbox, fade = fade,
	}
end

--[[ Plays a transition owned by the active cinematic. ]]
local function tween(run, object, seconds, style, goal)
	local transition = TweenService:Create(object, TweenInfo.new(seconds, style, easyOut), goal)
	table.insert(run.tweens, transition)
	transition:Play()
	return transition
end

--[[ Creates a tweenable property for a model pose or procedural motion. ]]
local function driver(run, class, value, apply)
	local state = Instance.new(class)
	state.Value = value
	table.insert(run.drivers, state)
	table.insert(run.connections, state:GetPropertyChangedSignal("Value"):Connect(function() apply(state.Value) end))
	return state
end

--[[ Animates the camera to a stage-local viewpoint and updates its focus. ]]
local function shot(run, seconds, eye, target, field)
	local origin = run.stage.origin
	local focus = origin + target
	local frame = CFrame.lookAt(origin + eye, focus)
	local goal = { CFrame = frame, Focus = CFrame.new(focus), FieldOfView = field }
	if seconds > 0 then
		tween(run, run.camera, seconds, sine, goal)
	else
		run.camera.CFrame = frame
		run.camera.Focus = goal.Focus
		run.camera.FieldOfView = field
	end
end

--[[ Clears the previous caption and fades in the revealed reward. ]]
local function caption(run, reward)
	local overlay = run.overlay
	overlay.name.Text = if reward then reward.name else ""
	overlay.rarity.Text = if reward then "RELEASE  " .. string.rep("★", reward.stars) else ""
	overlay.yield.Text = ""
	if reward then overlay.rarity.TextColor3 = reward.color end
	for _, label in { overlay.name, overlay.rarity, overlay.nameStroke, overlay.rarityStroke } do
		local property = if label:IsA("UIStroke") then "Transparency" else "TextTransparency"
		label[property] = 1
		if reward then tween(run, label, 0.13, quad, { [property] = 0 }) end
	end
end

--[[ Retrieves a sanitized brainrot clone for one of the stage pedestals. ]]
local function borrowReward(state, run, reward, dimension)
	local pool = state.pool[reward.name]
	local entry = pool and table.remove(pool)
	if entry then
		state.idle -= 1
	else
		local models = ReplicatedStorage:FindFirstChild("ReleaseModels")
		local template = models and models:FindFirstChild(reward.name)
		if not template or not template:IsA("Model") then return nil end
		local model = template:Clone()
		local emitters = {}
		for _, item in model:GetDescendants() do
			if item:IsA("ParticleEmitter") and reward.stars >= 3 and item.Enabled then
				item.Enabled = false
				table.insert(emitters, item)
			elseif item:IsA("BaseScript") or item:IsA("Sound") or item:IsA("ParticleEmitter") or item:IsA("BillboardGui")
				or item:IsA("Beam") or item:IsA("Trail") or item:IsA("Light") then
				item:Destroy()
			elseif item:IsA("BasePart") then
				item.Anchored = true
				item.CanCollide = false
				item.CanTouch = false
				item.CanQuery = false
			end
		end
		local _, size = model:GetBoundingBox()
		entry = { model = model, name = reward.name, emitters = emitters, scale = model:GetScale(), extent = math.max(size.X, size.Y, size.Z, 0.01) }
	end
	local model = entry.model
	model:PivotTo(CFrame.identity)
	model:ScaleTo(entry.scale * dimension / entry.extent)
	local bounds, size = model:GetBoundingBox()
	local centerPart = if reward.name == "Money Money Puggy" or reward.name == "Burrito Bandito" then model:FindFirstChild("FakeRootPart") else nil
	local centerPosition = if centerPart and centerPart:IsA("BasePart") then centerPart.Position else bounds.Position
	entry.offset = CFrame.new(centerPosition.X, bounds.Position.Y - size.Y / 2, centerPosition.Z):Inverse()
	table.insert(run.rewards, entry)
	return entry
end

--[[ Launches a reward, spins it in the air and settles it onto the stage. ]]
local function flyReward(run, entry, from, landing, duration, height, turn)
	if not entry then return end
	local model = entry.model
	local function pose(progress)
		local arc = math.sin(progress * math.pi)
		local position = from:Lerp(landing, progress) + Vector3.yAxis * arc * height
		local spin = turn * (1 - (1 - progress) ^ 1.28)
		model:PivotTo(CFrame.new(position) * CFrame.Angles(0.13 * arc, spin, -0.13 * arc) * entry.offset)
	end
	pose(0)
	model.Parent = run.stage.model
	local progress = driver(run, "NumberValue", 0, pose)
	tween(run, progress, duration, Enum.EasingStyle.Linear, { Value = 1 })
end

--[[ Gives the landed hero a small rebound before it comes to rest. ]]
local function settleReward(run, entry, landing)
	if not entry then return end
	local motion = driver(run, "NumberValue", 0, function(progress)
		local bounce = math.sin(progress * math.pi)
		local sway = math.sin(progress * 2 * math.pi) * (1 - progress)
		entry.model:PivotTo(CFrame.new(landing + Vector3.yAxis * (bounce * 0.26)) * CFrame.Angles(0, 0, -0.14 * sway) * entry.offset)
	end)
	tween(run, motion, 0.24, sine, { Value = 1 })
end

--[[ Pushes a brief colored light and particle burst out of the stage. ]]
local function flash(run, position, reward, hero)
	local stage = run.stage
	local rare = reward.stars >= 3
	local light = stage.light
	stage.emitterPart.Position = position
	light.Color = reward.color
	light.Enabled = true
	light.Brightness = if rare then 5.8 elseif hero then 3.2 else 1.8
	light.Range = if hero then 19 else 11
	tween(run, light, if rare then 0.34 else 0.19, quad, { Brightness = 0 })
	stage.particles.Color = ColorSequence.new(white, reward.color)
	if not Players.LocalPlayer:GetAttribute("SettingReducedEffects") then
		stage.particles:Emit(if hero then (if rare then 64 else 37) else (if rare then 22 else 9))
	end
	if hero then
		local pulse = stage.pulse
		pulse.Color = reward.color
		pulse.Transparency = 0.34
		tween(run, pulse, 0.32, quad, { Size = Vector3.new(pulse.Size.X, 12, 12), Transparency = 1 })
	end
end

--[[ Keeps the closed chest alive while the player decides when to open it. ]]
local function idleChest(run)
	local stage = run.stage
	local previousAngle = 0
	local phase = driver(run, "NumberValue", 0, function(angle)
		if angle < previousAngle then GameSfx.play("PackBounce") end
		previousAngle = angle
		local bob = (1 - math.cos(angle)) * 0.15
		local shake = math.sin(angle * 4) * (0.041 + bob * 0.12)
		local motion = CFrame.new(0, bob, 0) * CFrame.Angles(shake * 0.48, math.sin(angle) * 0.065, shake)
		stage.pack:PivotTo(run.packRest * motion)
		stage.lid:PivotTo(run.lidRest * motion * CFrame.new(0, 0.06 + bob * 0.34, 0))
		stage.chargeLight.Brightness = 1.7 + bob * 9
	end)
	local loop = TweenService:Create(phase, TweenInfo.new(1.32, Enum.EasingStyle.Linear, easyOut, -1), { Value = 2 * math.pi })
	table.insert(run.tweens, loop)
	loop:Play()
	return loop
end

--[[ Brings in a single piece of reward information. ]]
local function revealLine(run, label, stroke, value)
	label.TextTransparency = 1
	stroke.Transparency = 1
	label.Text = value
	tween(run, label, 0.22, quad, { TextTransparency = 0 })
	tween(run, stroke, 0.22, quad, { Transparency = 0 })
end

--[[ Follows a top rarity reward from the airborne chest to its pedestal. ]]
local function rareDescent(run, entry, reward, landing)
	local stage = run.stage
	local camera = run.camera
	local overlay = run.overlay
	caption(run)
	overlay.fade.BackgroundTransparency = 1
	overlay.letterbox.Visible = true
	tween(run, overlay.fade, 0.18, sine, { BackgroundTransparency = 0 })
	task.wait(0.18)
	stage.pack:PivotTo(run.packRest * CFrame.new(0, -9, 0))
	local scene, lid, glow, aura, chestPosition = Stage.beginDescent(stage, reward, landing)
	local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local portraitPullback = math.max(0, 1.1 - aspect) * 9
	local chestTarget = chestPosition + Vector3.yAxis * 2.1
	local chestEye = chestTarget + Vector3.new(-5, -1.2, -15 - portraitPullback)
	camera.CFrame = CFrame.lookAt(chestEye, chestTarget)
	camera.Focus = CFrame.new(chestTarget)
	camera.FieldOfView = 43
	GameSfx.play("PackHeavensGates")
	tween(run, overlay.fade, 0.32, sine, { BackgroundTransparency = 1 })
	task.wait(0.52)

	GameSfx.play("PackLid")
	local lidStart = lid:GetPivot()
	local lidPose = driver(run, "CFrameValue", lidStart, function(frame) lid:PivotTo(frame) end)
	tween(run, lidPose, 0.55, quad, { Value = lidStart * CFrame.new(4.2, 2.8, 2.4) * CFrame.Angles(-0.55, 1.1, -0.72) })
	local mouth = chestPosition + Vector3.new(0, 3.1, 0)
	local apex = mouth + Vector3.new(0, 2.4, -2.8)
	flyReward(run, entry, mouth, apex, 0.42, 1.25, 2 * math.pi)
	glow.Position = mouth
	if not Players.LocalPlayer:GetAttribute("SettingReducedEffects") then aura:Emit(28) end
	local apexFocus = apex + Vector3.yAxis * 2
	tween(run, camera, 0.42, sine, {
		CFrame = CFrame.lookAt(apexFocus + Vector3.new(-4, 1, -14 - portraitPullback), apexFocus),
		Focus = CFrame.new(apexFocus),
	})
	task.wait(0.42)
	aura.Rate = if reward.stars == 5 then 36 else 23

	--[[ Keeps the descending reward framed until it reaches the display. ]]
	local function pose(progress)
		local point = apex:Lerp(landing, progress)
		local sway = math.sin(progress * math.pi)
		if entry then
			entry.model:PivotTo(CFrame.new(point) * CFrame.Angles(0, 0.28 * sway, -0.08 * sway) * entry.offset)
		end
		glow.Position = point + Vector3.yAxis * 1.1
		local target = point + Vector3.yAxis * 2
		local eye = target + Vector3.new(-4 + 5.8 * progress, 1 + progress * 1.8, -14 - portraitPullback + progress * 2.5)
		camera.CFrame = CFrame.lookAt(eye, target)
		camera.Focus = CFrame.new(target)
		camera.FieldOfView = 43 - 5 * progress
	end

	local descent = driver(run, "NumberValue", 0, pose)
	local travel = tween(run, descent, 2.75, sine, { Value = 1 })
	task.wait(0.63)
	revealLine(run, overlay.name, overlay.nameStroke, reward.name)
	task.wait(1.39)
	stage.scenery.Parent = stage.model
	if travel.PlaybackState == Enum.PlaybackState.Playing then travel.Completed:Wait() end
	pose(1)
	scene:Destroy()
	overlay.letterbox.Visible = false
	flash(run, landing + Vector3.yAxis * 0.5, reward, true)
	settleReward(run, entry, landing)
	if entry then
		Stage.aura(stage, entry.model, landing, reward)
		for _, emitter in entry.emitters do emitter.Enabled = true end
	end
	overlay.rarity.TextColor3 = reward.color
	revealLine(run, overlay.rarity, overlay.rarityStroke, "RELEASE  " .. string.rep("★", reward.stars))
	task.wait(0.48)
	local production = Currency.format(reward.shards) .. " shards / " .. Board.dropInterval .. "s"
	revealLine(run, overlay.yield, overlay.yieldStroke, production)
	task.wait(0.8)
end

--[[ Rocks and compresses the unopened cube before the lid breaks free. ]]
local function anticipate(run)
	local stage = run.stage
	local pack, lid = stage.pack, stage.lid
	local scale = driver(run, "NumberValue", 1, function(value)
		pack:ScaleTo(run.packScale * value)
		lid:ScaleTo(run.lidScale * value)
	end)
	local pivot = driver(run, "CFrameValue", run.packRest, function(value)
		pack:PivotTo(value)
		lid:PivotTo(value)
	end)
	for _, angle in { -0.13, 0.17, -0.075 } do
		GameSfx.play("PackRattle")
		tween(run, pivot, 0.092, quad, { Value = run.packRest * CFrame.Angles(0, angle * 0.8, angle) })
		tween(run, scale, 0.092, quad, { Value = 1 - math.abs(angle) * 0.34 })
		task.wait(0.092)
	end
	tween(run, scale, 0.12, Enum.EasingStyle.Back, { Value = 1 })
	tween(run, pivot, 0.12, sine, { Value = run.packRest })
	task.wait(0.12)
end

--[[ Films the single-pack hero reveal from anticipation to landing. ]]
local function hero(state, run, reward)
	local stage = run.stage
	local rare = reward.stars >= 3
	local entry = borrowReward(state, run, reward, 5.7)
	if reward.stars >= 4 then
		stage.lid:PivotTo(run.lidRest * CFrame.new(0, -6, 0))
		rareDescent(run, entry, reward, stage.pedestals[1])
		return
	end
	shot(run, 0, Vector3.new(8, 6.2, -16), Vector3.new(0, 2.9, -0.3), 45)
	shot(run, 0.55, Vector3.new(4.2, 5.2, -13.3), Vector3.new(0, 2.9, -0.4), 43)
	anticipate(run)
	local charge = if rare then 0.37 else 0.16
	GameSfx.play("PackRise")
	stage.light.Color = reward.color
	stage.light.Enabled = true
	tween(run, stage.light, charge, sine, { Brightness = if rare then 3.3 else 1.5 })
	shot(run, charge, Vector3.new(2.6, 4.8, if rare then -11.8 else -13.2), Vector3.new(0, 3.1, -0.8), 43)
	task.wait(charge)

	GameSfx.play("PackLid")
	stage.charge:Destroy()
	flash(run, stage.origin + Vector3.new(0, 3.8, 0), reward, true)
	if stage.beam then stage.beam.Enabled = true end
	local lid = stage.lid
	local lidPose = driver(run, "CFrameValue", lid:GetPivot(), function(frame) lid:PivotTo(frame) end)
	local lidBase = run.lidRest
	tween(run, lidPose, 0.21, quad, { Value = lidBase * CFrame.new(3.05, 4.5, 1.6) * CFrame.Angles(-0.55, 0.96, -0.73) })
	local landing = stage.pedestals[1]
	GameSfx.play("PackCharacter")
	flyReward(run, entry, stage.mouth, landing, 0.73, 3.4, 2 * math.pi)
	shot(run, 0.73, Vector3.new(-2.65, 5.3, -15.8), Vector3.new(0, 3.2, -3), 46)
	task.wait(0.27)
	if stage.beam then stage.beam.Enabled = false end
	tween(run, lidPose, 0.46, sine, { Value = lidBase * CFrame.new(4.6, -0.5, 1.8) * CFrame.Angles(1.31, 0.95, -0.12) })
	caption(run, reward)
	task.wait(0.46)
	settleReward(run, entry, landing)
	GameSfx.play("PackComplete")
	if rare and entry then
		Stage.aura(stage, entry.model, landing, reward)
		for _, emitter in entry.emitters do emitter.Enabled = true end
	end
	shot(run, 0.62, Vector3.new(-3.6, 5.45, -15.5), Vector3.new(0, 3.1, -3.4), 42)
	task.wait(3.3)
end

--[[ Films the ordered batch as a sweep over ten physical pedestals. ]]
local function montage(state, run)
	local stage = run.stage
	local origin = stage.origin
	local cameraSize = run.camera.ViewportSize
	local narrow = math.max(0, 1.5 - cameraSize.X / math.max(1, cameraSize.Y))
	local wideZ = -31 - narrow * 15
	local best = 1
	for index, rewardIndex in run.results do
		if rewardIndex > run.results[best] then best = index end
	end
	shot(run, 0, Vector3.new(-5.8, 18.5, wideZ), Vector3.new(0, 1.6, 5.5), 48)
	local lid = stage.lid
	local lidPose = driver(run, "CFrameValue", lid:GetPivot(), function(frame) lid:PivotTo(frame) end)
	local pack = stage.pack
	local packPose = driver(run, "CFrameValue", pack:GetPivot(), function(frame) pack:PivotTo(frame) end)
	anticipate(run)
	GameSfx.play("PackLid")
	stage.charge:Destroy()
	flash(run, origin + Vector3.new(0, 3.8, 0), ReleaseBox.rewards[run.results[best]], false)
	tween(run, lidPose, 0.16, quad, { Value = run.lidRest * CFrame.new(3.5, 2.1, 0.1) * CFrame.Angles(0.53, 1.6, -0.67) })
	task.wait(0.16)
	tween(run, lidPose, 0.31, sine, { Value = run.lidRest * CFrame.new(5, -5, 0.1) * CFrame.Angles(0.53, 1.8, -0.67) })
	for index, rarity in run.results do
		local reward = ReleaseBox.rewards[rarity]
		local landing = stage.pedestals[index]
		local entry = borrowReward(state, run, reward, 4.05)
		if reward.stars >= 4 then
			rareDescent(run, entry, reward, landing)
			shot(run, 0, Vector3.new(4.9, 18, wideZ + 1.7), Vector3.new(0, 2, 5.8), 47)
			pack:PivotTo(run.packRest)
			continue
		end
		if index == best and reward.stars >= 3 then
			GameSfx.play("PackRise")
		end
		local flightTime = if reward.stars >= 3 then 0.53 else 0.36
		GameSfx.play("PackCharacter")
		flyReward(run, entry, stage.mouth, landing, flightTime, if reward.stars >= 3 then 4 else 2.55, 2 * math.pi)
		task.wait(flightTime)
		settleReward(run, entry, landing)
		flash(run, landing + Vector3.yAxis * 0.45, reward, false)
		if reward.stars >= 3 then
			if entry then
				Stage.aura(stage, entry.model, landing, reward)
				for _, emitter in entry.emitters do emitter.Enabled = true end
			end
			caption(run, reward)
		end
	end
	tween(run, packPose, 0.34, sine, { Value = run.packRest * CFrame.new(0, -5, 0) })
	caption(run, ReleaseBox.rewards[run.results[best]])
	GameSfx.play("PackComplete")
	task.wait(3.3)
end

--[[ Restores gameplay and releases every active stage resource. ]]
local function finish(state, run)
	if state.active ~= run then return end
	state.active = nil
	GameSfx.stopPack()
	if run.worker then task.cancel(run.worker) end
	for _, connection in run.connections do connection:Disconnect() end
	for _, transition in run.tweens do
		transition:Cancel()
		transition:Destroy()
	end
	for _, value in run.drivers do value:Destroy() end
	state.overlay.open.Visible = false
	state.overlay.letterbox.Visible = false
	state.overlay.gui.Enabled = false

	if run.cameraState and run.camera.Parent then
		local camera, saved = run.camera, run.cameraState
		camera.CFrame = saved.frame
		camera.Focus = saved.focus
		camera.FieldOfView = saved.field
		local character = state.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local subject = humanoid or saved.subject
		if subject and subject.Parent then camera.CameraSubject = subject end
		camera.CameraType = Enum.CameraType.Custom
	end
	if run.controlsDisabled then state.controls:Enable() end
	for gui, enabled in run.hiddenGuis do
		if gui.Parent then gui.Enabled = enabled end
	end
	for _, entry in run.rewards do
		for _, emitter in entry.emitters do
			emitter.Enabled = false
			emitter:Clear()
		end
		entry.model.Parent = nil
		if state.idle >= 15 then
			entry.model:Destroy()
		else
			local pool = state.pool[entry.name] or {}
			state.pool[entry.name] = pool
			table.insert(pool, entry)
			state.idle += 1
		end
	end
	if run.stage then
		if not run.stage.scenery.Parent then run.stage.scenery:Destroy() end
		run.stage.model:Destroy()
	end
	CinematicLease.release(run.lease)
end

--[[ Takes over the viewer and runs the film on the isolated local stage. ]]
local function film(state, run)
	if workspace.CurrentCamera ~= run.camera then return end
	local camera = run.camera
	run.cameraState = { frame = camera.CFrame, focus = camera.Focus, field = camera.FieldOfView, subject = camera.CameraSubject }
	local isSingle = #run.results == 1
	run.stage = Stage.create(isSingle)
	local stage = run.stage
	run.packRest, run.lidRest = stage.pack:GetPivot(), stage.lid:GetPivot()
	run.packScale, run.lidScale = stage.pack:GetScale(), stage.lid:GetScale()
	stage.model.Parent = workspace
	local function hide(gui)
		if gui:IsA("ScreenGui") and gui ~= state.overlay.gui then
			run.hiddenGuis[gui] = gui.Enabled
			gui.Enabled = false
		end
	end
	table.insert(run.connections, state.playerGui.ChildAdded:Connect(hide))
	for _, gui in state.playerGui:GetChildren() do hide(gui) end
	state.controls:Disable()
	run.controlsDisabled = true
	caption(run)
	state.overlay.skip.Visible = true
	state.overlay.close.Visible = false
	state.overlay.gui.Enabled = true
	camera.CameraType = Enum.CameraType.Scriptable
	shot(run, 0, Vector3.new(6.6, 5.2, -15), Vector3.new(0, 2.6, 0), 46)
	local idle = idleChest(run)
	state.overlay.open.Visible = true
	state.overlay.open.Activated:Wait()
	idle:Cancel()
	stage.pack:PivotTo(run.packRest)
	stage.lid:PivotTo(run.lidRest)
	state.overlay.open.Visible = false
	if isSingle then hero(state, run, ReleaseBox.rewards[run.results[1]]) else montage(state, run) end
	return true
end

--[[ Starts the next confirmed purchase after the camera becomes available. ]]
local function startNext(state)
	if state.active or state.promptProduct or #state.queue == 0 then return end
	if state.player:GetAttribute("SettingSkipAnimations") then
		while #state.queue > 0 do
			local results = table.remove(state.queue, 1)
			Notification.show(state.playerGui, {{text = "Pack animation skipped (Settings). " .. #results .. " reward(s) added to your backpack!"}}, 3)
		end
		return
	end
	if not workspace.CurrentCamera or not state.player.Character then return end
	local lease = CinematicLease.acquire()
	if not lease then return end
	local run = {
		lease = lease, results = table.remove(state.queue, 1), camera = workspace.CurrentCamera, overlay = state.overlay,
		tweens = {}, drivers = {}, connections = {}, rewards = {}, hiddenGuis = {},
	}
	state.active = run
	local function interrupt()
		table.clear(state.queue)
		finish(state, run)
	end
	table.insert(run.connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(interrupt))
	table.insert(run.connections, state.player.CharacterRemoving:Connect(interrupt))
	run.worker = task.defer(function()
		local ok, result = xpcall(film, debug.traceback, state, run)
		run.worker = nil
		if ok and result then
			state.overlay.skip.Visible = false
			state.overlay.close.Visible = true
		else
			finish(state, run)
			if not ok then warn("Release pack cutscene: " .. result) end
		end
	end)
end

--[[ Queues a client cinematic for server-confirmed shop results. ]]
function PackOpening.create(playerGui)
	local player = Players.LocalPlayer
	local playerModule = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"))
	local state = {
		player = player, playerGui = playerGui, controls = playerModule:GetControls(), overlay = createOverlay(playerGui),
		queue = {}, received = {}, pool = {}, idle = 0,
	}
	local function resume()
		if state.overlay.gui.Parent then startNext(state) end
	end
	local function clearPrompt()
		state.promptProduct = nil
		if state.promptTimeout then
			task.cancel(state.promptTimeout)
			state.promptTimeout = nil
		end
	end
	local function completePrompt(productId)
		if not state.promptProduct or state.promptProduct ~= productId then return end
		clearPrompt()
		resume()
	end
	local remote = shared:WaitForChild("Remotes"):WaitForChild("ReleaseOpening")
	local connection = remote.OnClientEvent:Connect(function(receiptId, rewards)
		if receiptId == "PromptStarted" then
			clearPrompt()
			state.promptProduct = rewards
			state.promptTimeout = task.delay(60, function()
				state.promptTimeout = nil
				completePrompt(rewards)
			end)
			return
		end
		if receiptId == "PromptFailed" then
			completePrompt(rewards)
			return
		end
		if type(receiptId) ~= "string" or type(rewards) ~= "table" or state.received[receiptId] then return end
		if #rewards ~= 1 and #rewards ~= 10 then return end
		for _, index in rewards do
			if not ReleaseBox.rewards[index] then return end
		end
		state.received[receiptId] = true
		table.insert(state.queue, rewards)
		resume()
	end)
	local promptFinished = MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId)
		if userId == player.UserId then completePrompt(productId) end
	end)
	local released = CinematicLease.released:Connect(function() task.defer(resume) end)
	local spawned = player.CharacterAdded:Connect(function() task.defer(resume) end)
	local settingChanged = player:GetAttributeChangedSignal("SettingSkipAnimations"):Connect(function()
		if player:GetAttribute("SettingSkipAnimations") and state.active then
			finish(state, state.active)
			Notification.show(playerGui, {{text = "Pack animation skipped because Skip Animations is on in Settings. Rewards are in your backpack!"}}, 3)
			resume()
		end
	end)
	state.overlay.skip.Activated:Connect(function()
		table.clear(state.queue)
		if state.active then finish(state, state.active) end
	end)
	state.overlay.close.Activated:Connect(function()
		if state.active then finish(state, state.active) end
	end)
	state.overlay.gui.Destroying:Once(function()
		connection:Disconnect()
		promptFinished:Disconnect()
		released:Disconnect()
		spawned:Disconnect()
		settingChanged:Disconnect()
		clearPrompt()
		table.clear(state.queue)
		if state.active then finish(state, state.active) end
		for _, list in state.pool do
			for _, entry in list do entry.model:Destroy() end
		end
	end)
end

return PackOpening
