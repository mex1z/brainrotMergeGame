-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ui = script.Parent.Parent:WaitForChild("UI")
local CinematicLease = require(ui:WaitForChild("CinematicLease"))
local MenuMotion = require(ui:WaitForChild("MenuMotion"))

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("ReturnToPlot")
local playerGui = player:WaitForChild("PlayerGui")
local studsImage = "rbxassetid://90209837303824"
local promptPosition = UDim2.fromScale(0.5, 137 / 1080)
local white = Color3.new(1, 1, 1)
local black = Color3.new(0, 0, 0)

local assignedPlot
local returningUntil = 0
local dismissedAway = false

-- // FUNCTIONS // --
--[[ Finds the player's assigned plot. ]]
local function findPlot()
	if assignedPlot and assignedPlot.Parent == workspace and assignedPlot:GetAttribute("PlotOwnerUserId") == player.UserId then
		return assignedPlot
	end
	assignedPlot = nil
	for _, model in workspace:GetChildren() do
		if model.Name == "PLOT" and model:GetAttribute("PlotOwnerUserId") == player.UserId then
			assignedPlot = model
			return model
		end
	end
end

--[[ Shows whether the player has left their plot. ]]
local function isAway()
	local plot = findPlot()
	local architecture = plot and plot:FindFirstChild("Architecture")
	local foundation = architecture and architecture:FindFirstChild("Lot Foundation")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not foundation or not foundation:IsA("BasePart") or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then return false end
	local position = foundation.CFrame:PointToObjectSpace(root.Position)
	return math.abs(position.X) > foundation.Size.X / 2 + 4 or math.abs(position.Z) > foundation.Size.Z / 2 + 4
end

--[[ Centers the prompt lettering and keeps it readable over the world. ]]
local function caption(parent, name, text, height, size, strokeWidth)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.new(1, 0, 0, height)
	label.BackgroundTransparency = 1
	label.Text = text
	label.Font = Enum.Font.LuckiestGuy
	label.TextSize = size
	label.TextColor3 = white
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.ZIndex = parent.ZIndex + 2
	local stroke = Instance.new("UIStroke")
	stroke.Color = black
	stroke.Thickness = strokeWidth
	stroke.Parent = label
	label.Parent = parent
end

--[[ Builds a studded response button from the confirmation design. ]]
local function createChoice(prompt, text, offset, color)
	local button = Instance.new("TextButton")
	button.Name = text
	button.AnchorPoint = Vector2.new(0.5, 0)
	button.Position = UDim2.new(0.5, offset, 0, 47)
	button.Size = UDim2.fromOffset(112, 51)
	button.BackgroundColor3 = white
	button.BackgroundTransparency = 1 - 179 / 255
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.Text = ""
	button.ZIndex = prompt.ZIndex + 1

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color),
		ColorSequenceKeypoint.new(0.5625, color),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#FFFFFE")),
	})
	gradient.Parent = button
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = black
	edge.Thickness = 2
	edge.Parent = button

	local studs = Instance.new("ImageLabel")
	studs.Name = "Studs"
	studs.Size = UDim2.fromScale(1, 1)
	studs.BackgroundTransparency = 1
	studs.Image = studsImage
	studs.ImageTransparency = 0.5
	studs.ScaleType = Enum.ScaleType.Tile
	studs.TileSize = UDim2.fromOffset(62.68, 62.68)
	studs.ZIndex = button.ZIndex + 1
	studs.Parent = button
	caption(button, "Caption", text, 46, 36, 3)

	button.Parent = prompt
	MenuMotion.button(prompt, button)
	return button
end

--[[ Keeps the prompt proportional with usable controls on small screens. ]]
local function fit(viewport, promptScale)
	local size = viewport.AbsoluteSize
	local scale = math.min(size.X / 1669, size.Y / 1080)
	if size.X < 640 then scale = math.max(scale, 0.86) end
	promptScale.Scale = math.max(0.01, math.min(scale, size.X / 344))
end

--[[ Offers a return once per outing unless the request needs to be retried. ]]
local function refresh(prompt)
	local away = isAway()
	if not away then dismissedAway = false end
	prompt.Visible = away and not dismissedAway and os.clock() >= returningUntil and not CinematicLease.isBusy()
end

-- // INITIALIZATION // --
local gui = Instance.new("ScreenGui")
gui.Name = "ReturnToPlot"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

local viewport = Instance.new("Frame")
viewport.Name = "Viewport"
viewport.Size = UDim2.fromScale(1, 1)
viewport.BackgroundTransparency = 1
viewport.Parent = gui
local prompt = Instance.new("Frame")
prompt.Name = "Confirmation"
prompt.AnchorPoint = Vector2.new(0.5, 0)
prompt.Position = promptPosition
prompt.Size = UDim2.fromOffset(320, 98)
prompt.BackgroundTransparency = 1
prompt.Visible = false
prompt.Parent = viewport
local promptScale = Instance.new("UIScale")
promptScale.Parent = prompt
caption(prompt, "Title", "RETURN TO PLOT?", 32, 32, 2)
local yes = createChoice(prompt, "YES", -77.5, Color3.fromHex("#36FF43"))
local no = createChoice(prompt, "NO", 77.5, Color3.fromHex("#FF3636"))

no.Activated:Connect(function()
	dismissedAway = true
	refresh(prompt)
end)
yes.Activated:Connect(function()
	if not prompt.Visible then return end
	if CinematicLease.isBusy() or not isAway() then
		refresh(prompt)
		return
	end
	returningUntil = os.clock() + 1.2
	remote:FireServer()
	refresh(prompt)
end)

viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	fit(viewport, promptScale)
end)
gui.Parent = playerGui
fit(viewport, promptScale)
task.spawn(function()
	while gui.Parent do
		refresh(prompt)
		task.wait(0.4)
	end
end)
