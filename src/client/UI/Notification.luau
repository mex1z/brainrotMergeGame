local TweenService = game:GetService("TweenService")

local Notification = {}
local queue = {}
local showing = false
local gui
local label
local scale

local function escapeText(value)
	local escaped = value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	return escaped:gsub('"', "&quot;"):gsub("'", "&apos;")
end

local function renderSegments(segments)
	local output = {}
	for _, segment in segments do
		if typeof(segment) ~= "table" or typeof(segment.text) ~= "string" then continue end
		local content = escapeText(segment.text)
		if typeof(segment.color) == "Color3" then
			local color = segment.color
			local hex = string.format("#%02X%02X%02X", math.round(color.R * 255), math.round(color.G * 255), math.round(color.B * 255))
			table.insert(output, '<font color="' .. hex .. '">' .. content .. "</font>")
		else
			table.insert(output, content)
		end
	end
	return table.concat(output)
end

local function createGui(playerGui)
	if gui and gui.Parent then return end
	gui = Instance.new("ScreenGui")
	gui.Name = "GameNotifications"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 110
	label = Instance.new("TextLabel")
	label.Name = "Message"
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.17)
	label.Size = UDim2.new(0.84, 0, 0, 68)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = Color3.fromRGB(16, 22, 34)
	label.TextStrokeTransparency = 1
	label.TextTransparency = 1
	label.TextScaled = true
	label.TextWrapped = true
	label.RichText = true
	label.Visible = false
	label.Parent = gui
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.MinTextSize = 16
	sizeLimit.MaxTextSize = 32
	sizeLimit.Parent = label
	scale = Instance.new("UIScale")
	scale.Scale = 0.85
	scale.Parent = label
	gui.Parent = playerGui
end

local function playQueue(playerGui)
	if showing or #queue == 0 then return end
	showing = true
	createGui(playerGui)
	while #queue > 0 do
		local item = table.remove(queue, 1)
		label.Text = renderSegments(item.segments)
		label.Visible = true
		scale.Scale = 0.85
		label.TextTransparency = 1
		label.TextStrokeTransparency = 1
		local fadeIn = TweenService:Create(label, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			TextTransparency = 0,
			TextStrokeTransparency = 0,
		})
		local scaleIn = TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
		fadeIn:Play()
		scaleIn:Play()
		fadeIn.Completed:Wait()
		task.wait(item.duration)
		local fadeOut = TweenService:Create(label, TweenInfo.new(0.22), {
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		})
		fadeOut:Play()
		fadeOut.Completed:Wait()
		label.Visible = false
	end
	showing = false
end

function Notification.show(playerGui, segments, duration)
	if typeof(playerGui) ~= "Instance" or not playerGui:IsA("PlayerGui") or typeof(segments) ~= "table" then return end
	if #queue >= 8 then table.remove(queue, 1) end
	table.insert(queue, {
		segments = segments,
		duration = math.clamp(if typeof(duration) == "number" then duration else 3, 1, 8),
	})
	task.spawn(playQueue, playerGui)
end

return Notification
