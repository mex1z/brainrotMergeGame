-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared")
local Currency = require(shared:WaitForChild("Modules"):WaitForChild("Currency"))

local tiers = {
	{ minimum = 1e9, color = Color3.fromRGB(255, 103, 166), rate = 24, outline = 0.35 },
	{ minimum = 1e7, color = Color3.fromRGB(255, 195, 75), rate = 18, outline = 0.5 },
	{ minimum = 1e5, color = Color3.fromRGB(190, 129, 255), rate = 13, outline = 0.66 },
	{ minimum = 1e3, color = Color3.fromRGB(84, 166, 255), rate = 9 },
	{ minimum = 10, color = Color3.fromRGB(109, 234, 125), rate = 6 },
	{ minimum = 0, color = Color3.fromRGB(144, 231, 241), rate = 3 },
}
local badgeColor = Color3.fromRGB(18, 28, 46)
local states = {}

-- // FUNCTIONS // --
--[[ Formats a player's current shard production for their badge. ]]
local function formatProduction(production)
	if production < 1000 then
		return tostring(math.floor(production * 10 + 0.5) / 10)
	end
	return string.upper(Currency.format(production))
end

--[[ Updates the badge and aura to reflect the player's production. ]]
local function refresh(player, state)
	if not state.badge then return end
	local production = player:GetAttribute("ShardProduction")
	if type(production) ~= "number" then
		state.text.Text = "0 SPS"
		production = 0
	else
		state.text.Text = formatProduction(production) .. " SPS"
	end
	for _, tier in tiers do
		if production < tier.minimum then continue end
		if state.tier ~= tier then
			state.tier = tier
			state.text.TextColor3 = tier.color:Lerp(Color3.new(1, 1, 1), 0.22)
			state.border.Color = tier.color
			state.aura.Color = ColorSequence.new(tier.color, tier.color:Lerp(Color3.new(1, 1, 1), 0.25))
			state.aura.Rate = tier.rate
			state.glow.OutlineColor = tier.color
			state.glow.OutlineTransparency = tier.outline or 1
			state.glow.Enabled = tier.outline ~= nil
		end
		break
	end
end

--[[ Creates the overhead display once the avatar is ready. ]]
local function attachDisplay(player, state)
	if state.badge then return end
	local character = state.character
	local head = character:FindFirstChild("Head")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not head or not head:IsA("BasePart") or not root or not root:IsA("BasePart") then return end

	local badge = Instance.new("BillboardGui")
	badge.Name = "ShardProductionBadge"
	badge.Size = UDim2.fromOffset(136, 28)
	badge.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 1.75, 0)
	badge.MaxDistance = 42
	badge.AlwaysOnTop = false
	badge.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.Name = "SPS"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = badgeColor
	label.BackgroundTransparency = 0.12
	label.Font = Enum.Font.GothamBold
	label.TextSize = 17
	label.Parent = badge
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 9)
	corner.Parent = label
	local border = Instance.new("UIStroke")
	border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	border.Thickness = 1.5
	border.Parent = label

	local aura = Instance.new("ParticleEmitter")
	aura.Name = "ShardProductionAura"
	aura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	aura.Shape = Enum.ParticleEmitterShape.Sphere
	aura.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	aura.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	aura.SpreadAngle = Vector2.new(55, 55)
	aura.Speed = NumberRange.new(1.4, 3)
	aura.Acceleration = Vector3.new(0, 1.5, 0)
	aura.Lifetime = NumberRange.new(0.65, 1.05)
	aura.LightEmission = 0.8
	aura.Rotation = NumberRange.new(-180, 180)
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.22, 0.46),
		NumberSequenceKeypoint.new(1, 0),
	})
	aura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.35, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})

	local glow = Instance.new("Highlight")
	glow.Name = "ShardProductionGlow"
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.FillTransparency = 1
	glow.Adornee = character
	state.badge, state.text, state.border, state.aura = badge, label, border, aura
	state.glow = glow
	refresh(player, state)
	badge.Parent = head
	aura.Parent = root
	glow.Parent = character
end

--[[ Releases the display and listeners belonging to the previous avatar. ]]
local function detachDisplay(state)
	for _, connection in state.characterConnections do connection:Disconnect() end
	table.clear(state.characterConnections)
	if state.badge then state.badge:Destroy() end
	if state.aura then state.aura:Destroy() end
	if state.glow then state.glow:Destroy() end
	state.badge, state.text, state.border, state.aura = nil, nil, nil, nil
	state.character, state.tier, state.glow = nil, nil, nil
end

--[[ Keeps a player's display up to date through respawns. ]]
local function trackPlayer(player)
	if states[player] then return end
	local state = { characterConnections = {} }
	states[player] = state
	local function setCharacter(character)
		detachDisplay(state)
		state.character = character
		table.insert(state.characterConnections, character.ChildAdded:Connect(function(child)
			if child.Name == "Head" or child.Name == "HumanoidRootPart" then attachDisplay(player, state) end
		end))
		attachDisplay(player, state)
	end
	state.connections = {
		player.CharacterAdded:Connect(setCharacter),
		player.CharacterRemoving:Connect(function(character)
			if state.character == character then detachDisplay(state) end
		end),
		player:GetAttributeChangedSignal("ShardProduction"):Connect(function()
			refresh(player, state)
		end),
	}
	if player.Character then setCharacter(player.Character) end
end

--[[ Removes a departing player's display and listeners. ]]
local function untrackPlayer(player)
	local state = states[player]
	if not state then return end
	for _, connection in state.connections do connection:Disconnect() end
	detachDisplay(state)
	states[player] = nil
end

-- // INITIALIZATION // --
local added = Players.PlayerAdded:Connect(trackPlayer)
local removing = Players.PlayerRemoving:Connect(untrackPlayer)
for _, player in Players:GetPlayers() do trackPlayer(player) end

script.Destroying:Once(function()
	added:Disconnect()
	removing:Disconnect()
	for player in states do untrackPlayer(player) end
end)
