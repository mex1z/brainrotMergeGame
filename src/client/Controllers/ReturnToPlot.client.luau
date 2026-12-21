-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("ReturnToPlot")
local playerGui = player:WaitForChild("PlayerGui")

-- // FUNCTIONS // --
--[[ Finds the player's assigned plot. ]]
local function findPlot()
	for _, model in workspace:GetChildren() do
		if model.Name == "PLOT" and model:GetAttribute("PlotOwnerUserId") == player.UserId then return model end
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

-- // INITIALIZATION // --
local gui = Instance.new("ScreenGui")
gui.Name = "ReturnToPlot"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "ReturnButton"
button.AnchorPoint = Vector2.new(0.5, 0)
button.Position = UDim2.new(0.5, 0, 0, 4)
button.Size = UDim2.fromOffset(150, 34)
button.BackgroundColor3 = Color3.fromRGB(31, 45, 69)
button.TextColor3 = Color3.fromRGB(247, 250, 255)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.Text = "Return to Plot"
button.Visible = false
button.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = button

button.Activated:Connect(function()
	remote:FireServer()
end)

task.spawn(function()
	while gui.Parent do
		button.Visible = isAway()
		task.wait(0.4)
	end
end)
