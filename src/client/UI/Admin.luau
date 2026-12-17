local Players = game:GetService("Players")
local Icons = require(script.Parent.PackIcons)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local action = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"):WaitForChild("BoardAction")

local function showPanel()
	if player:GetAttribute("IsAdmin") ~= true or player.PlayerGui:FindFirstChild("CashAdmin") then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "CashAdmin"
	gui.ResetOnSpawn = false
	gui.Parent = player.PlayerGui

	local function corner(parent)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = parent
	end
	local function widget(class, parent, name, size, position)
		local w = Instance.new(class)
		w.Name = name
		w.Size = size
		w.Position = position
		w.BackgroundColor3 = Color3.fromRGB(36, 52, 78)
		w.TextColor3 = Color3.fromRGB(245, 248, 255)
		w.Font = Enum.Font.GothamBold
		w.TextSize = 15
		w.Parent = parent
		corner(w)
		return w
	end
	local open = widget("TextButton", gui, "Open", UDim2.fromOffset(88, 36), UDim2.new(1, -14, 0, 12))
	open.AnchorPoint = Vector2.new(1, 0)
	open.Text = "Admin"
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.fromOffset(300, 284)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(20, 30, 48)
	panel.Visible = false
	panel.Parent = gui
	local panelScale = Instance.new("UIScale")
	panelScale.Parent = panel
	local function fitPanel()
		local viewport = gui.AbsoluteSize
		panelScale.Scale = math.clamp(math.min((viewport.X - 24) / 300, (viewport.Y - 24) / 284), 0.01, 1)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPanel)
	fitPanel()
	corner(panel)
	local title = widget("TextLabel", panel, "Title", UDim2.fromOffset(190, 32), UDim2.fromOffset(12, 10))
	title.Text = "Player admin"
	title.BackgroundTransparency = 1
	local close = widget("TextButton", panel, "Close", UDim2.fromOffset(36, 32), UDim2.fromOffset(250, 10))
	close.Text = "×"
	Icons.close(close)
	local username = widget("TextBox", panel, "Username", UDim2.fromOffset(274, 38), UDim2.fromOffset(13, 49))
	username.PlaceholderText = "Exact username"
	username.PlaceholderColor3 = Color3.fromRGB(170, 184, 205)
	username.Text = ""
	username.ClearTextOnFocus = false
	local amount = widget("TextBox", panel, "Amount", UDim2.fromOffset(274, 38), UDim2.fromOffset(13, 95))
	amount.PlaceholderText = "Cash amount"
	amount.PlaceholderColor3 = username.PlaceholderColor3
	amount.Text = ""
	amount.ClearTextOnFocus = false
	local setCash = widget("TextButton", panel, "SetCash", UDim2.fromOffset(274, 40), UDim2.fromOffset(13, 141))
	setCash.Text = "Set cash"
	setCash.BackgroundColor3 = Color3.fromRGB(100, 176, 89)
	local wipe = widget("TextButton", panel, "WipeProgress", UDim2.fromOffset(274, 36), UDim2.fromOffset(13, 187))
	wipe.Text = "Wipe progress"
	wipe.BackgroundColor3 = Color3.fromRGB(177, 66, 72)
	local status = widget("TextLabel", panel, "Status", UDim2.fromOffset(274, 42), UDim2.fromOffset(13, 228))
	status.BackgroundTransparency = 1
	status.TextWrapped = true
	status.TextSize = 12
	status.Text = "Enter a player currently in this server."
	open.Activated:Connect(function() panel.Visible = not panel.Visible end)
	close.Activated:Connect(function() panel.Visible = false end)
	local function getTarget()
		local name = username.Text:match("^%s*(.-)%s*$")
		local target
		for _, candidate in Players:GetPlayers() do
			if candidate.Name:lower() == name:lower() then target = candidate break end
		end
		return target
	end
	setCash.Activated:Connect(function()
		local target = getTarget()
		local value = tonumber(amount.Text)
		if not target or not value or value ~= value or value % 1 ~= 0 or value < 0 or value > 1000000000 then
			status.Text = "Enter an online username and a whole amount from 0 to 1,000,000,000."
			return
		end
		action:FireServer("AdminSetCash", target.UserId, value)
	end)
	local pendingWipeUserId
	local wipeConfirmationId = 0
	wipe.Activated:Connect(function()
		local target = getTarget()
		if not target then
			status.Text = "Enter the exact username of a player in this server."
			return
		end
		if pendingWipeUserId ~= target.UserId then
			pendingWipeUserId = target.UserId
			wipeConfirmationId += 1
			local confirmationId = wipeConfirmationId
			wipe.Text = "Confirm wipe?"
			status.Text = "Click again to permanently reset " .. target.Name .. "."
			task.delay(5, function()
				if wipe.Parent and wipeConfirmationId == confirmationId then
					pendingWipeUserId = nil
					wipeConfirmationId += 1
					wipe.Text = "Wipe progress"
				end
			end)
			return
		end
		pendingWipeUserId = nil
		wipeConfirmationId += 1
		wipe.Text = "Wipe progress"
		action:FireServer("AdminWipeProgress", target.UserId)
	end)
	action.OnClientEvent:Connect(function(message, _, event)
		if event == "AdminResult" then status.Text = message end
	end)
end

player:GetAttributeChangedSignal("IsAdmin"):Connect(showPanel)
showPanel()

return true
