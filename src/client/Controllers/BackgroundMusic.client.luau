-- // VARIABLES // --
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local musicVolume = 0.14
local tracks = {
	{name = "Happy Adventure", asset = "rbxassetid://9047876673", gain = 0.65},
	{name = "Happy Forever Ukulele", asset = "rbxassetid://1839580471", gain = 0.57},
	{name = "Feel The Breeze", asset = "rbxassetid://1839844012", gain = 1},
	{name = "Feels Easy", asset = "rbxassetid://1841004403", gain = 0.60},
}
local voices = {}
local connections = {}
local currentTrack = 1
local graph

-- // FUNCTIONS // --
--[[ Connects two nodes in the local music mixer. ]]
local function wire(source, target)
	local connection = Instance.new("Wire")
	connection.SourceInstance = source
	connection.TargetInstance = target
	connection.Parent = graph
end

--[[ Applies the player's music preference to the current track. ]]
local function updatePlayback()
	local voice = voices[currentTrack]
	if not voice then return end
	if player:GetAttribute("SettingMusic") == true then
		if not voice.IsPlaying then voice:Play() end
	elseif voice.IsPlaying then
		voice:Stop()
	end
end

-- // INITIALIZATION // --
graph = Instance.new("Folder")
graph.Name = "LocalBackgroundMusic"
local master = Instance.new("AudioFader")
master.Name = "MusicVolume"
master.Volume = musicVolume
master.Parent = graph
local output = Instance.new("AudioDeviceOutput")
output.Player = player
output.Parent = graph
wire(master, output)
for index, track in tracks do
	local voice = Instance.new("AudioPlayer")
	voice.Name = track.name
	voice.Volume = track.gain
	voice.AutoLoad = true
	voice.Asset = track.asset
	voice.Parent = graph
	voices[index] = voice
	wire(voice, master)
	table.insert(connections, voice.Ended:Connect(function()
		if currentTrack ~= index then return end
		currentTrack = currentTrack % #voices + 1
		voices[currentTrack].TimePosition = 0
		updatePlayback()
	end))
end
graph.Parent = SoundService
local original = workspace:FindFirstChild("Happy Adventure")
if original and original:IsA("Sound") and original.Playing then original:Stop() end
table.insert(connections, player:GetAttributeChangedSignal("SettingMusic"):Connect(updatePlayback))
updatePlayback()
script.Destroying:Once(function()
	for _, connection in connections do connection:Disconnect() end
	graph:Destroy()
end)
