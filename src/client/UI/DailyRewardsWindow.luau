-- // VARIABLES // --
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameSfx = require(script.Parent.GameSfx)
local Icons = require(script.Parent.PackIcons)
local MenuMotion = require(script.Parent.MenuMotion)
local MenuWindows = require(script.Parent.MenuWindows)
local Notification = require(script.Parent.Notification)
local shared = ReplicatedStorage:WaitForChild("Shared")
local Currency = require(shared.Modules.Currency)
local DailyRewards = require(shared.Modules.DailyRewards)
local ReleaseBox = require(shared.Modules.ReleaseBox)
local remote = shared.Remotes:WaitForChild("DailyRewards")

local DailyRewardsWindow = {}
local assets = {
	studs = "rbxassetid://90209837303824",
	closeGradient = "rbxassetid://116539994634771",
	ray = "rbxassetid://133299134587213",
	header = "rbxassetid://93673240705543",
	gift = "rbxassetid://111220133881153",
	toggle = "rbxassetid://84492419280177",
	coin = "rbxassetid://85780481775634",
	["coin-stack-left"] = "rbxassetid://81362708293077",
	["coin-stack-right"] = "rbxassetid://98305297733283",
	lightning = "rbxassetid://140553476963656",
	crown = "rbxassetid://126599428616945",
}
local ink = Color3.fromHex("#100C15")
local cream = Color3.fromHex("#FFF8F2")
local gold = Color3.fromHex("#FFD36B")
local muted = Color3.fromHex("#E0D0DE")
local displayFont = Enum.Font.LuckiestGuy
local detailFont = Enum.Font.GothamMedium
local windowPosition = UDim2.fromScale(0.5, 487 / 1080)
local designMilestones = {
	[3] = { background = "#3A2936", header = "#A04728", tile = "#513324", accent = "#FFAB56" },
	[7] = { background = "#342A43", header = "#624699", tile = "#46345E", accent = "#BBABFF" },
	[30] = { background = "#402D31", header = "#A76B20", tile = "#604026", accent = "#FFD36B" },
}

-- // FUNCTIONS // --
--[[ Places an element in the scaled design canvas. ]]
local function place(parent, class, name, x, y, width, height)
	local item = Instance.new(class)
	item.Name = name
	item.Position = UDim2.fromOffset(x, y)
	item.Size = UDim2.fromOffset(width, height)
	item.BackgroundTransparency = 1
	item.BorderSizePixel = 0
	item.ZIndex = parent.ZIndex + 1
	item.Parent = parent
	return item
end

--[[ Applies a flat tinted surface and its border. ]]
local function surface(item, color, alpha, thickness, edgeColor)
	item.BackgroundColor3 = Color3.fromHex(color)
	item.BackgroundTransparency = 1 - alpha
	if thickness then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = edgeColor or ink
		stroke.Thickness = thickness
		stroke.Parent = item
	end
end

--[[ Places an image in its design slot. ]]
local function image(parent, name, asset, x, y, width, height)
	local item = place(parent, "ImageLabel", name, x, y, width, height)
	item.Image = asset
	return item
end

--[[ Adds the shared translucent stud texture. ]]
local function studs(parent, opacity, tile)
	local item = image(parent, "Studs", assets.studs, 0, 0, 0, 0)
	item.Size = UDim2.fromScale(1, 1)
	item.ImageTransparency = 1 - opacity
	if tile then
		item.ScaleType = Enum.ScaleType.Tile
		item.TileSize = UDim2.fromOffset(tile, tile)
	end
end

--[[ Creates a label with alignment relative to its own slot. ]]
local function label(parent, name, value, x, y, width, height, font, textSize, color, alignment)
	local item = place(parent, "TextLabel", name, x, y, width, height)
	item.Text = value
	item.TextColor3 = color
	item.Font = font
	item.TextXAlignment = alignment or Enum.TextXAlignment.Center
	item.TextYAlignment = Enum.TextYAlignment.Center
	item.TextScaled = true
	item.TextWrapped = true
	item.ZIndex = parent.ZIndex + 3
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.Parent = item
	return item
end

--[[ Describes a configured reward using the game's inventory names. ]]
local function rewardText(reward)
	if type(reward) ~= "table" or type(reward.amount) ~= "number" then return nil end
	local amount = Currency.format(reward.amount)
	if reward.kind == "Cash" or reward.kind == "Shards" then return "+" .. amount .. " " .. reward.kind end
	if reward.kind == "ReleasePack" then return "Free " .. amount .. "× Release Pack" end
	if reward.kind == "Rebirth" then return if reward.amount > 0 then "Free rebirth" else "Max rebirth reached" end
	local exclusive = reward.kind == "Exclusive" and ReleaseBox.rewards[reward.index]
	if exclusive then return amount .. "× " .. exclusive.name end
	return nil
end

--[[ Builds the original header and its close control. ]]
local function buildHeader(window)
	local header = place(window, "Frame", "Header", 0, 0, 876, 98)
	header.ZIndex = 33
	surface(header, "#8F3F3F", 166 / 255, 6, Color3.new(0, 0, 0))
	local face = image(header, "Gradient", assets.header, 0, 0, 876, 90)
	studs(face, 0.5, 90)
	local title = label(header, "Title", "DAILY REWARDS", 108, 13, 705, 64, Enum.Font.Arcade, 80, cream)
	title.TextScaled = false
	title.TextSize = 88
	title.TextStrokeTransparency = 0
	local gift = image(header, "Gift", assets.gift, -35, -21, 165, 165)
	gift.ZIndex = title.ZIndex + 1
	MenuMotion.icon(window, gift, gift)

	local close = place(window, "TextButton", "Close", 883, 0, 82, 98)
	close.ZIndex = 34
	close.AutoButtonColor = false
	surface(close, "#FF0000", 166 / 255, 6, Color3.new(0, 0, 0))
	local closeFace = image(close, "Gradient", assets.closeGradient, 0, 0, 82, 90)
	studs(closeFace, 0.5, 90)
	Icons.close(close)
	close.CloseIcon.Position = UDim2.fromOffset(40.5, 44.5)
	close.CloseIcon.Size = UDim2.fromOffset(57, 57)
	close.CloseIcon.ZIndex = 38
	MenuMotion.icon(window, close, close.CloseIcon)
	close.Activated:Connect(function() window.Visible = false end)
end

--[[ Builds the amount, claim control and availability caption. ]]
local function buildClaim(window, body)
	local area = place(body, "Frame", "DailyClaim", 29, 29, 911, 156)
	surface(area, "#372639", 0.4, 4)
	local tile = place(area, "Frame", "GiftTile", 24, 27, 102, 102)
	surface(tile, "#A74D22", 1, 4, Color3.fromHex("#20111D"))
	studs(tile, 0.49)
	local coin = image(tile, "Coin", assets.coin, 8, 8, 86, 86)
	coin.ZIndex = tile.ZIndex + 3
	local left = Enum.TextXAlignment.Left
	label(area, "Today", "TODAY’S REWARD", 146, 36, 468, 24, displayFont, 22, gold, left)
	local amount = label(area, "RewardAmount", rewardText(DailyRewards.rewards.normal) or "COMING SOON", 146, 64, 468, 56, displayFont, 54, cream, left)
	local button = place(area, "TextButton", "ClaimReward", 634, 31.5, 253, 63)
	button.Text = ""
	button.AutoButtonColor = false
	button.Interactable = false
	surface(button, "#74E320", 1, 4, Color3.fromHex("#141216"))
	local shade = place(button, "Frame", "BottomEdge", 0, 57, 253, 6)
	surface(shade, "#141216", 1)
	studs(button, 0.56, 63.5)
	local title = label(button, "Title", "LOADING…", 6, 0, 241, 58, displayFont, 32, cream)
	title.TextStrokeTransparency = 0
	local detail = label(area, "ClaimStatus", "", 626, 102, 269, 33, detailFont, 17, muted)
	MenuMotion.button(window, button)
	return { button = button, title = title, detail = detail, amount = amount, pulse = MenuMotion.pulse(coin) }
end

--[[ Displays one exact streak milestone and its progress. ]]
local function buildMilestone(list, day)
	local style = designMilestones[day] or designMilestones[30]
	local card = place(list, "Frame", "Day" .. day, 0, 0, 294.333, 198)
	card.LayoutOrder = day
	surface(card, style.background, 0.5, 3, if day == 30 then Color3.fromHex("#DA9B41") else ink)
	local header = place(card, "Frame", "Header", 6, 6, 282.333, 42)
	surface(header, style.header, 1)
	studs(header, if day >= 30 then 0.58 else 0.4, 90)
	local left, right = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
	local accent = Color3.fromHex(style.accent)
	local title = label(header, "Milestone", day .. " DAY STREAK", 11, 0, 166, 42, displayFont, 23, cream, left)
	title.TextStrokeTransparency = 0
	if day == 30 then
		local badge = label(header, "Legendary", "LEGENDARY", 181, 9, 91, 23, detailFont, 12, Color3.fromHex("#43250F"))
		surface(badge, "#FFDA86", 1, 1, Color3.fromHex("#5E3920"))
	end

	local tile = place(card, "Frame", "RewardIcon", 19, 61, 56, 56)
	surface(tile, style.tile, 1, 2)
	if day == 3 then
		image(tile, "FirstCoin", assets["coin-stack-left"], 9, 9.8, 24, 24)
		image(tile, "SecondCoin", assets["coin-stack-right"], 20, 20.8, 24.9, 24.9)
	else
		image(tile, "RewardArt", if day == 7 then assets.lightning else assets.crown, 7, 9, 42, 38)
	end
	local reward = DailyRewards.rewards.milestones[day]
	local prize = rewardText(reward) or "REWARD TBD"
	if reward and reward.kind == "ReleasePack" then
		prize = "FREE " .. Currency.format(reward.amount) .. "X\nRELEASE PACK"
	end
	local keepsProgress = reward and reward.kind == "Rebirth"
	label(card, "Prize", prize, 86, 61, 180, if keepsProgress then 29 else 56, displayFont, 26, if day >= 30 then Color3.fromHex("#FFE194") else cream, left)
	if keepsProgress then
		label(card, "RewardDetail", "Keeps progress", 86, 91, 180, 20, detailFont, 15, muted, left)
	end
	local remaining = label(card, "Remaining", "", 19, 144, 162, 20, detailFont, 15, cream, left)
	local count = label(card, "ProgressCount", "", 186, 144, 89, 20, detailFont, 15, accent, right)
	local track = place(card, "Frame", "ProgressTrack", 19, 170, 256.333, 10)
	surface(track, "#1C1423", 1, 1)
	local fill = place(track, "Frame", "ProgressFill", 2, 2, 0, 6)
	fill.BackgroundColor3 = accent
	fill.BackgroundTransparency = 0
	return { day = day, remaining = remaining, count = count, fill = fill }
end

--[[ Creates the streak summary and milestone cards. ]]
local function buildStreak(body)
	local section = place(body, "Frame", "Streak", 29, 207, 911, 274)
	local left = Enum.TextXAlignment.Left
	label(section, "Title", "STREAK REWARDS", 0, 0, 367, 38, Enum.Font.Arcade, 38, cream, left)
	label(section, "Rule", "Claim every day to keep your streak.", 0, 41, 280, 19, detailFont, 16, muted, left)
	local badge = place(section, "Frame", "CurrentStreak", 675, 7.5, 236, 45)
	surface(badge, "#362639", 0.5, 3, Color3.fromHex("#130C17"))
	local badgeTitle = label(badge, "Title", "CURRENT STREAK", 13, 0, 130, 45, detailFont, 13, muted)
	badgeTitle.TextWrapped = false
	local streak = label(badge, "Days", "0 DAYS", 149, 0, 73, 45, displayFont, 23, gold)
	local list = place(section, "ScrollingFrame", "Milestones", -3, 73, 917, 204)
	list.CanvasSize = UDim2.fromOffset(0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.X
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.ScrollBarThickness = 0
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 3)
	padding.PaddingRight = UDim.new(0, 3)
	padding.PaddingTop = UDim.new(0, 3)
	padding.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 14)
	layout.Parent = list
	local days = { 3, 7, 30 }
	for day in DailyRewards.rewards.milestones do
		if not designMilestones[day] then table.insert(days, day) end
	end
	local cards = {}
	for _, day in days do table.insert(cards, buildMilestone(list, day)) end
	return streak, cards
end

--[[ Creates the bare gift toggle and the claim-ready rays behind it. ]]
local function buildToggle(root)
	local toggle = place(root, "TextButton", "DailyRewardsToggle", 0, 0, 36, 36)
	toggle.AnchorPoint = Vector2.new(1, 0)
	toggle.Position = UDim2.new(1, -56, 0, 8)
	toggle.Text = ""
	toggle.AutoButtonColor = false
	local rays = place(toggle, "Frame", "ReadyRays", -8, -8, 52, 52)
	rays.Visible = false
	for angle = 0, 315, 45 do
		local direction = place(rays, "Frame", "RayDirection", 0, 0, 52, 52)
		direction.Rotation = angle
		local ray = image(direction, "Ray", assets.ray, 26, 20, 26, 12)
		ray.ImageColor3 = gold
		ray.ImageTransparency = 0.16
	end
	local gift = image(toggle, "Gift", assets.toggle, 0, 0, 36, 36)
	gift.ZIndex = rays.ZIndex + 3
	MenuMotion.icon(toggle, toggle, gift)
	local spin = TweenService:Create(rays, TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
	toggle.Destroying:Once(function() spin:Destroy() end)
	return toggle, rays, spin
end

--[[ Formats a remaining wait using synchronized server time. ]]
local function countdown(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
end

--[[ Connects the daily rewards screen to server-confirmed claims. ]]
function DailyRewardsWindow.create(playerGui)
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "DailyRewardsUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 4
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui
	local toggle, rays, spin = buildToggle(root)
	local window = place(root, "Frame", "DailyRewardsWindow", 0, 0, 969, 606)
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = windowPosition
	window.Visible = false
	window.ZIndex = 30
	surface(window, "#000000", 77 / 255)
	buildHeader(window)
	local body = place(window, "Frame", "DailyRewardsPanel", 0, 106, 969, 500)
	surface(body, "#201825", 0.2, 5, Color3.fromHex("#100A13"))
	local claim = buildClaim(window, body)
	local streak, cards = buildStreak(body)
	MenuWindows.register(window)
	MenuMotion.entrance(window, windowPosition)

	local scale = Instance.new("UIScale")
	scale.Parent = window
	local function fit()
		local viewport = root.AbsoluteSize
		local design = if viewport.X < viewport.Y then Vector2.new(969 / 0.94, 606 / 0.74) else Vector2.new(1669, 1080)
		scale.Scale = math.max(0.01, math.min(viewport.X / design.X, viewport.Y / design.Y))
	end

	local status
	local submittingUntil
	local notice, noticeUntil
	local nextRefresh
	local lastRequest = -math.huge
	local function requestStatus()
		if os.clock() - lastRequest < 0.55 then return end
		lastRequest = os.clock()
		remote:FireServer("GetStatus")
	end

	--[[ Keeps claim controls and the gift's indicator aligned with server status. ]]
	local function updateClaim()
		local ready = status ~= nil and status.configured and status.available and not status.saving and not submittingUntil
		local retry = status ~= nil and status.saving and not submittingUntil
		local showRays = ready and not player:GetAttribute("SettingReducedEffects")
		if rays.Visible ~= showRays then
			rays.Visible = showRays
			if showRays then spin:Play() else spin:Cancel() end
		end
		claim.button.Interactable = ready or retry
		claim.button.BackgroundColor3 = Color3.fromHex(if ready or retry then "#74E320" else "#5E5863")
		claim.title.Text = if submittingUntil then "SAVING…"
			elseif retry then "RETRY SAVE"
			elseif not status then "LOADING…"
			elseif not status.configured then "COMING SOON"
			elseif ready then "CLAIM REWARD" else "CLAIMED"
		local remaining = status and status.nextClaimAt - workspace:GetServerTimeNow() or 0
		claim.detail.Text = if notice and os.clock() < noticeUntil then notice
			elseif submittingUntil or retry then "Saving your reward"
			elseif not status then "Checking your rewards…"
			elseif not status.configured then "Rewards aren’t configured yet"
			elseif ready then "One reward every 24 hours"
			elseif remaining > 0 then "Next reward in " .. countdown(remaining)
			else "Checking availability…"
	end

	--[[ Shows saved streak progress and preserves the design's exact milestones. ]]
	local function updateStreak(days)
		streak.Text = days .. (if days == 1 then " DAY" else " DAYS")
		for _, card in cards do
			local progress = math.min(days, card.day)
			local remaining = card.day - progress
			card.count.Text = progress .. " / " .. card.day
			card.remaining.Text = if remaining == 0 then "Completed" else remaining .. (if remaining == 1 then " day to go" else " days to go")
			card.fill.Size = UDim2.new(progress / card.day, -4 * progress / card.day, 0, 6)
		end
	end

	local response = remote.OnClientEvent:Connect(function(kind, payload)
		if kind == "Status" then
			status = payload
			local now = workspace:GetServerTimeNow()
			local resetAt = status.nextClaimAt + DailyRewards.streakGrace - DailyRewards.claimInterval
			nextRefresh = if status.configured and status.nextClaimAt > now then status.nextClaimAt
				elseif status.streak > 0 and resetAt > now then resetAt else nil
			updateStreak(status.streak)
		elseif kind == "Claimed" then
			submittingUntil = nil
			status = nil
			notice, noticeUntil = "Reward claimed!", os.clock() + 4
			local rewards = {}
			for _, reward in payload.rewards do
				local description = rewardText(reward)
				if description then table.insert(rewards, description) end
			end
			updateStreak(payload.streak)
			GameSfx.play("Claim")
			if window.Visible then claim.pulse() end
			Notification.show(playerGui, {{ text = table.concat(rewards, "  •  ") }}, 3)
		elseif kind == "Error" then
			submittingUntil = nil
			notice, noticeUntil = payload, os.clock() + 4
			GameSfx.play("Error")
		end
		updateClaim()
	end)
	claim.button.Activated:Connect(function()
		if not claim.button.Interactable then return end
		submittingUntil = os.clock() + 18
		notice = nil
		updateClaim()
		local delayTime = math.max(0, 0.55 - (os.clock() - lastRequest))
		task.delay(delayTime, function()
			if not gui.Parent then return end
			lastRequest = os.clock()
			remote:FireServer("Claim")
		end)
	end)
	toggle.Activated:Connect(function()
		window.Visible = not window.Visible
		if window.Visible and not status and not submittingUntil then requestStatus() end
	end)

	local resized = root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local effectsChanged = player:GetAttributeChangedSignal("SettingReducedEffects"):Connect(updateClaim)
	gui.Parent = playerGui
	fit()
	updateStreak(0)
	updateClaim()
	requestStatus()
	local clock = task.spawn(function()
		while gui.Parent do
			task.wait(1)
			if not gui.Parent then return end
			if submittingUntil and os.clock() >= submittingUntil then submittingUntil = nil end
			if not submittingUntil and (not status or (nextRefresh and workspace:GetServerTimeNow() >= nextRefresh)) then
				requestStatus()
			end
			updateClaim()
		end
	end)
	gui.Destroying:Once(function()
		response:Disconnect()
		resized:Disconnect()
		effectsChanged:Disconnect()
		task.cancel(clock)
	end)
end

-- // INITIALIZATION // --
return DailyRewardsWindow
