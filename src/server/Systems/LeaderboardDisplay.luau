-- // VARIABLES // --
local LeaderboardDisplay = {}
local rowDepth = 26
local boardSpacing = 14
local boardSize = Vector3.new(8.15, 9.15, 0.44)
local canvasSize = Vector2.new(480, 520)
local paper = Color3.fromRGB(249, 249, 235)
local ink = Color3.fromRGB(24, 40, 63)
local lightInk = Color3.fromRGB(52, 68, 91)
local rim = Color3.fromRGB(230, 241, 245)
local rankColors = { Color3.fromHex("FFD76C"), Color3.fromHex("C1E2FA"), Color3.fromHex("FFC39E") }
local themes = {
	{ name = "BestSPS", title = "BEST SPS", light = Color3.fromHex("77EFFF"), dark = Color3.fromHex("269DDB") },
	{ name = "MostRebirths", title = "MOST REBIRTHS", light = Color3.fromHex("DAC1FF"), dark = Color3.fromHex("9870DF") },
	{ name = "LifetimeShards", title = "MOST LIFETIME SHARDS", light = Color3.fromHex("9CFAAF"), dark = Color3.fromHex("3FC59D") },
}

-- // FUNCTIONS // --
--[[ Creates fixed scenery that leaves the path clear. ]]
local function piece(parent, name, size, frame, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = frame
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Parent = parent
	return part
end

--[[ Styles a rounded panel in the rankings display. ]]
local function panel(parent, name, position, size, color, radius)
	local item = Instance.new("Frame")
	item.Name = name
	item.Position = position
	item.Size = size
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = item
	item.Parent = parent
	return item
end

--[[ Places readable type on a board. ]]
local function text(parent, name, value, position, size, textSize, color, alignment)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = value
	label.TextColor3 = color
	label.TextSize = textSize
	label.Font = Enum.Font.GothamBold
	label.TextXAlignment = alignment
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.Parent = parent
	return label
end

--[[ Builds a themed world board with reusable ranking rows. ]]
local function build(world, folder, catcher, index, theme)
	local origin = catcher.CFrame:PointToWorldSpace(Vector3.new((2 - index) * boardSpacing, 0, rowDepth))
	local ground = world:Raycast(origin + Vector3.yAxis * 3, Vector3.yAxis * -8)
	local baseY = if ground then ground.Position.Y else origin.Y - catcher.Size.Y * 0.5
	local height = boardSize.Y * 0.5 + 0.83
	local middle = Vector3.new(origin.X, baseY + height, origin.Z)
	local frame = CFrame.lookAt(middle, middle + catcher.CFrame.LookVector)
	local model = Instance.new("Model")
	model.Name = theme.name
	model.Parent = folder

	piece(model, "Base", Vector3.new(8.35, 0.45, 2.4), frame * CFrame.new(0, 0.225 - height, 0), rim)
	for _, postX in { -2.7, 2.7 } do
		piece(model, "Support", Vector3.new(0.56, 1.55, 0.64), frame * CFrame.new(postX, 0.93 - height, 0.1), theme.dark)
	end
	piece(model, "Frame", boardSize + Vector3.new(0.37, 0.34, 0.22), frame * CFrame.new(0, 0, 0.18), theme.dark)
	local face = piece(model, "Face", boardSize, frame, rim)

	local surface = Instance.new("SurfaceGui")
	surface.Name = "Rankings"
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = canvasSize
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	surface.LightInfluence = 0
	surface.MaxDistance = 95
	surface.Parent = face

	local body = panel(surface, "Body", UDim2.fromOffset(5, 5), UDim2.fromOffset(470, 510), ink, 15)
	local header = panel(body, "Header", UDim2.fromOffset(10, 10), UDim2.fromOffset(450, 63), Color3.new(1, 1, 1), 10)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(theme.light, theme.dark)
	gradient.Rotation = 90
	gradient.Parent = header
	local title = text(header, "Title", theme.title, UDim2.fromOffset(4, 2), UDim2.new(1, -8, 1, -4), 32, ink, Enum.TextXAlignment.Center)
	title.Font = Enum.Font.LuckiestGuy

	local rows = table.create(10)
	for rank = 1, 10 do
		local row = panel(body, "Rank" .. rank, UDim2.fromOffset(10, 82 + (rank - 1) * 42), UDim2.fromOffset(450, 37), paper, 6)
		row.BackgroundTransparency = if rank % 2 == 0 then 0.12 else 0
		row.Visible = false
		local badge = panel(row, "RankBadge", UDim2.fromOffset(5, 4), UDim2.fromOffset(34, 29), rankColors[rank] or rim, 6)
		text(badge, "Rank", tostring(rank), UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1), 20, ink, Enum.TextXAlignment.Center)
		local name = text(row, "PlayerName", "", UDim2.fromOffset(48, 0), UDim2.fromOffset(255, 37), 20, ink, Enum.TextXAlignment.Left)
		local value = text(row, "Score", "", UDim2.fromOffset(305, 0), UDim2.fromOffset(134, 37), 21, lightInk, Enum.TextXAlignment.Right)
		rows[rank] = { frame = row, name = name, value = value }
	end
	local empty = text(body, "Empty", "Waiting for ranked scores", UDim2.fromOffset(16, 189), UDim2.fromOffset(438, 60), 24, rim, Enum.TextXAlignment.Center)
	return { rows = rows, empty = empty }
end

--[[ Connects ranking updates to an existing authored board. ]]
local function bind(model)
	local face = model:FindFirstChild("Face")
	local rankings = face and face:FindFirstChild("Rankings")
	local body = rankings and rankings:FindFirstChild("Body")
	if not body then
		warn("Leaderboard is missing its rankings display:", model:GetFullName())
		return nil
	end
	local rows = {}
	for rank = 1, 10 do
		local row = body:FindFirstChild("Rank" .. rank)
		local name = row and row:FindFirstChild("PlayerName")
		local value = row and row:FindFirstChild("Score")
		if row and row:IsA("GuiObject") and name and name:IsA("TextLabel") and value and value:IsA("TextLabel") then
			rows[rank] = {frame = row, name = name, value = value}
		end
	end
	local empty = body:FindFirstChild("Empty")
	if empty and not empty:IsA("GuiObject") then empty = nil end
	return {rows = rows, empty = empty}
end

--[[ Mounts a set of rankings between the shops on each plot. ]]
function LeaderboardDisplay.mount(world, plots)
	local boards = table.create(#themes)
	for index in themes do boards[index] = {} end
	for _, plot in plots do
		local folder = plot.model:FindFirstChild("Leaderboards")
		if not folder and plot.model:GetAttribute("LeaderboardsAuthored") then continue end
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Leaderboards"
			folder.Parent = plot.model
		end
		for index, theme in themes do
			local model = folder:FindFirstChild(theme.name)
			local board = if model then bind(model) elseif not plot.model:GetAttribute("LeaderboardsAuthored")
				then build(world, folder, plot.tray, index, theme) else nil
			if board then table.insert(boards[index], board) end
		end
	end
	return boards
end

--[[ Updates the existing rows with the latest visible rankings. ]]
function LeaderboardDisplay.update(board, scores)
	if board.empty then board.empty.Visible = #scores == 0 end
	for index, row in board.rows do
		local score = scores[index]
		row.frame.Visible = score ~= nil
		if score then
			row.name.Text = score.name
			row.value.Text = score.value
		end
	end
end

return LeaderboardDisplay
