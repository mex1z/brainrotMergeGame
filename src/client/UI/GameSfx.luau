-- // VARIABLES // --
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local CinematicLease = require(script.Parent.CinematicLease)

local GameSfx = {}
local masterVolume = 0.68
local screens = { MergeHUD = true, BrainrotIndex = true, CashAdmin = true, SettingsUI = true, DailyRewardsUI = true, AfkRewardsUI = true, ReturnToPlot = true }
local cues = {
	Tap = { id = 74427550318851, volume = 0.19, speed = 1, cooldown = 0.08 },
	Step = { id = 74427550318851, volume = 0.19, speed = 1, cooldown = 0.08 },
	Hover = { id = 88469088553802, volume = 0.14, speed = 1, cooldown = 0.07 },
	Error = { id = 2865228231, volume = 0.30, speed = 1, cooldown = 0.29 },
	Drop = { id = 10128760939, volume = 0.27, speed = 0.82, duration = 0.16, cooldown = 0.24 },
	Pickup = { id = 6044781309, volume = 0.13, speed = 0.92, duration = 0.21, cooldown = 0.23 },
	Buy = { id = 3785105076, volume = 0.16, speed = 0.92, cooldown = 0.2 },
	Merge = { id = 9119668788, volume = 0.14, speed = 0.89, duration = 0.31, cooldown = 0.36 },
	Sell = { id = 6044781309, volume = 0.17, speed = 0.75, duration = 0.29, cooldown = 0.35 },
	Claim = { id = 72960419376251, volume = 0.21, speed = 1, cooldown = 0.36 },
	CashPurchase = { id = 98437165737216, volume = 0.21, speed = 1, cooldown = 0.36 },
	ExclusiveSale = { id = 98437165737216, volume = 0.21, speed = 1, cooldown = 0.36 },
	CashPurchaseLevelUp = { id = 100359091277062, volume = 0.21, speed = 1 },
	Upgrade = { id = 115916891254154, volume = 0.21, speed = 0.89, cooldown = 0.35 },
	Chest = { id = 2506451136, volume = 0.12, speed = 0.80, cooldown = 0.33 },
	Discovery = { id = 115916891254154, volume = 0.21, speed = 0.93, cinematic = true },
	PackRattle = { id = 6773548504, volume = 0.13, speed = 0.69, duration = 0.22, cooldown = 0.18, cinematic = true },
	PackBounce = { id = 79586188126156, volume = 0.25, speed = 1, cinematic = true },
	PackRise = { id = 9120742716, volume = 0.14, speed = 0.84, cinematic = true },
	PackHeavensGates = { id = 73758708458300, volume = 0.42, speed = 1, cinematic = true },
	PackLid = { id = 9119668788, volume = 0.22, speed = 0.83, duration = 0.32, cinematic = true },
	PackLand = { id = 10128760939, volume = 0.30, speed = 0.70, duration = 0.14, cooldown = 0.17, cinematic = true },
	PackReveal = { id = 115916891254154, volume = 0.20, speed = 0.88, cinematic = true },
	PackRare = { id = 3785105076, volume = 0.23, speed = 0.76, cinematic = true },
	PackCharacter = { id = 83328930688500, volume = 0.25, speed = 1, cinematic = true },
	PackComplete = { id = 132064835115076, volume = 0.25, speed = 1, cinematic = true },
}

local voices = {}
local graph

-- // FUNCTIONS // --
--[[ Connects two nodes in the local mixer. ]]
local function wire(parent, source, target)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = parent
end

--[[ Prepares a private, reusable mixer for the game's short cues. ]]
local function startMixer()
	if graph then return end
	graph = Instance.new("Folder")
	graph.Name = "LocalGameSfx"
	local master = Instance.new("AudioFader")
	master.Name = "SfxVolume"
	master.Volume = if Players.LocalPlayer:GetAttribute("SettingSoundEffects") == false then 0 else masterVolume
	master.Parent = graph
	local settingConnection = Players.LocalPlayer:GetAttributeChangedSignal("SettingSoundEffects"):Connect(function()
		master.Volume = if Players.LocalPlayer:GetAttribute("SettingSoundEffects") == false then 0 else masterVolume
	end)
	graph.Destroying:Once(function() settingConnection:Disconnect() end)
	local output = Instance.new("AudioDeviceOutput")
	output.Player = Players.LocalPlayer
	output.Parent = graph
	wire(graph, master, output)

	for name, cue in cues do
		local voice = Instance.new("AudioPlayer")
		voice.Name = name
		voice.Volume = cue.volume
		voice.PlaybackSpeed = cue.speed
		voice.AutoLoad = true
		if cue.duration then voice.PlaybackRegion = NumberRange.new(0, cue.duration) end
		voice.Asset = "rbxassetid://" .. cue.id
		voice.Parent = graph
		wire(voice, voice, master)
		voices[name] = { player = voice, lastPlayed = -math.huge }
	end
	voices.CashPurchase.player.Ended:Connect(function()
		GameSfx.play("CashPurchaseLevelUp")
	end)
	graph.Parent = SoundService
end

--[[ Plays a cue when its asset is ready and its cooldown has elapsed. ]]
function GameSfx.play(name)
	local cue = cues[name]
	if not cue or Players.LocalPlayer:GetAttribute("SettingSoundEffects") == false or (not cue.cinematic and CinematicLease.isBusy()) then return end
	startMixer()
	local voice = voices[name]
	local player = voice.player
	local now = os.clock()
	if not player.IsReady or now - voice.lastPlayed < (cue.cooldown or 0.1) then return end
	voice.lastPlayed = now
	if player.IsPlaying then player:Stop() end
	player.TimePosition = 0
	player:Play()
end

--[[ Stops a cue when its owning presentation ends. ]]
function GameSfx.stop(name)
	local voice = voices[name]
	if voice then
		voice.player:Stop()
		voice.lastPlayed = -math.huge
	end
end

--[[ Clears the pack's audio so it cannot carry into gameplay or the next pack. ]]
function GameSfx.stopPack()
	for name in voices do
		if name:sub(1, 4) == "Pack" then GameSfx.stop(name) end
	end
end

--[[ Gives the game's interactive HUD controls audio feedback. ]]
function GameSfx.watchHud(playerGui)
	startMixer()
	local buttons = {}

	--[[ Releases the audio listeners for a control. ]]
	local function unbind(item)
		local connections = buttons[item]
		if not connections then return end
		for _, connection in connections do
			connection:Disconnect()
		end
		buttons[item] = nil
	end

	--[[ Adds sound feedback to a game control. ]]
	local function bind(item)
		if not item:IsA("GuiButton") or buttons[item] then return end
		local screen = item:FindFirstAncestorWhichIsA("ScreenGui")
		if not screen or not screens[screen.Name] then return end
		local hover = item.MouseEnter:Connect(function()
			if item.Active and item.Interactable then
				GameSfx.play("Hover")
			end
		end)
		local tap = item.Activated:Connect(function()
			if not item:GetAttribute("SuppressTapSound") then GameSfx.play("Tap") end
		end)
		buttons[item] = { hover, tap }
	end
	local added = playerGui.DescendantAdded:Connect(bind)
	local removed = playerGui.DescendantRemoving:Connect(unbind)
	for _, item in playerGui:GetDescendants() do bind(item) end
	playerGui.Destroying:Once(function()
		added:Disconnect()
		removed:Disconnect()
		for item in buttons do unbind(item) end
	end)
end

-- // INITIALIZATION // --
script.Destroying:Once(function()
	if graph then graph:Destroy() end
end)

return GameSfx
