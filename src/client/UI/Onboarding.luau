-- // VARIABLES // --
local PlotButtonMarkers = require(script.Parent.Parent.Controllers:WaitForChild("PlotButtonMarkers"))

local Onboarding = {}
local ink = Color3.fromRGB(22, 37, 49)
local cream = Color3.fromRGB(255, 248, 218)
local teal = Color3.fromRGB(157, 239, 223)
local yellow = Color3.fromRGB(255, 224, 110)
local steps = {
	Collect = { number = 1, message = "Walk over the shard in the blue catcher.", target = "Collect" },
	Sell = { number = 2, message = "Step on the red Sell button.", target = "Sell" },
	Claim = { number = 3, message = "Step on the green Claim button.", target = "Claim" },
	Buy = { number = 4 },
	Merge = { number = 5, message = "Step on the purple Merge button.", target = "Merge" },
}

-- // FUNCTIONS // --
--[[ Adds an outline to tutorial art. ]]
local function outline(item, color, thickness, radius)
	if radius > 0 then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(radius, 0)
		corner.Parent = item
	end
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = item
end

--[[ Creates readable text for a short instruction. ]]
local function label(parent, name, value, size, position, color, maxSize)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Size = size
	text.Position = position
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextColor3 = color
	text.Text = value
	text.TextScaled = true
	text.ZIndex = parent.ZIndex + 1
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = text
	text.Parent = parent
	return text
end

--[[ Creates a small HUD control with a large tap area. ]]
local function button(parent, name, value, size, position, color)
	local hit = Instance.new("TextButton")
	hit.Name = name
	hit.Text = value
	hit.Font = Enum.Font.FredokaOne
	hit.TextColor3 = ink
	hit.TextScaled = true
	hit.Size = size
	hit.Position = position
	hit.BackgroundColor3 = color
	hit.BorderSizePixel = 0
	hit.ZIndex = parent.ZIndex + 2
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.1, 0)
	padding.PaddingRight = UDim.new(0.1, 0)
	padding.PaddingTop = UDim.new(0.2, 0)
	padding.PaddingBottom = UDim.new(0.2, 0)
	padding.Parent = hit
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 15
	limit.Parent = hit
	outline(hit, ink, 2, 0.24)
	hit.Parent = parent
	return hit
end

--[[ Reuses the exact studded artwork from the recycle prompt. ]]
local function choice(source, parent, name, caption, size, position)
	local copy = source:Clone()
	copy.Name = name
	copy.Size = size
	copy.Position = position
	copy.AnchorPoint = Vector2.zero
	copy.Interactable = true
	copy.Active = true
	copy.ZIndex = parent.ZIndex + 2
	local text = copy:FindFirstChild("Caption")
	text.ZIndex = copy.ZIndex + 2
	text.Text = caption
	text.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 20
	limit.Parent = text
	copy.Parent = parent
	return copy
end

--[[ Mounts the compact first-merge prompt and lesson card. ]]
local function createCard(hud)
	local root = hud.purchase.frame.Parent
	local card = Instance.new("Frame")
	card.Name = "FirstMergeTutorial"
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.fromScale(0.5, 0.14)
	card.Size = UDim2.new(0.72, 0, 0, 93)
	card.BackgroundColor3 = ink
	card.BackgroundTransparency = 0.06
	card.Visible = false
	card.ZIndex = 16
	local width = Instance.new("UISizeConstraint")
	width.MaxSize = Vector2.new(405, 130)
	width.Parent = card
	outline(card, teal, 2, 0)

	local title = label(card, "Title", "FIRST MERGE", UDim2.fromScale(0.69, 0.30), UDim2.fromScale(0.055, 0.09), teal, 17)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local message = label(card, "Instruction", "Want help with your first merge?", UDim2.fromScale(0.89, 0.39), UDim2.fromScale(0.055, 0.44), cream, 24)
	message.TextWrapped = true
	message.TextXAlignment = Enum.TextXAlignment.Left
	local skip = button(card, "SkipTutorial", "Skip", UDim2.fromScale(0.19, 0.40), UDim2.fromScale(0.76, 0.055), cream)
	local no = choice(hud.recycle.close, card, "DeclineTutorial", "NO", UDim2.fromScale(0.19, 0.31), UDim2.fromScale(0.755, 0.605))
	local yes = choice(hud.recycle.confirm, card, "StartTutorial", "SHOW ME", UDim2.fromScale(0.33, 0.31), UDim2.fromScale(0.055, 0.605))
	card.Parent = root
	return { frame = card, title = title, message = message, start = yes, decline = no, skip = skip }
end

--[[ Marks the purchase control during its tutorial step. ]]
local function createPurchaseFocus(purchase)
	local focus = Instance.new("Frame")
	focus.Name = "TutorialBuyHighlight"
	focus.Size = UDim2.fromOffset(245, 60)
	focus.Position = UDim2.fromOffset(10, 5)
	focus.BackgroundTransparency = 1
	focus.Visible = false
	focus.ZIndex = 12
	outline(focus, yellow, 4, 0.28)
	focus.Parent = purchase
	return focus
end

--[[ Connects the local tutorial to confirmed progress and plot ownership. ]]
function Onboarding.create(player, hud, remote)
	local markers = PlotButtonMarkers.create(player)
	local card = createCard(hud)
	local purchase = hud.purchase.frame
	local purchaseFocus = createPurchaseFocus(purchase)

	local function refresh()
		local step = player:GetAttribute("OnboardingStep")
		local lesson = steps[step]
		local offering = step == "Offer"
		local visible = hud.gui.Enabled and purchase.Visible
		card.frame.Visible = visible and (offering or lesson ~= nil)
		card.frame.Size = UDim2.new(0.72, 0, 0, if offering then 119 else 83)
		card.title.Text = if lesson then "FIRST MERGE  " .. lesson.number .. "/5" else "FIRST MERGE"
		card.start.Visible = offering
		card.decline.Visible = offering
		card.skip.Visible = lesson ~= nil
		card.message.Position = UDim2.fromScale(0.055, if offering then 0.29 else 0.45)
		card.message.Size = UDim2.fromScale(0.89, if offering then 0.28 else 0.42)
		if step == "Buy" then
			local bought = player:GetAttribute("OnboardingBuys") or 0
			card.message.Text = "Buy Guffo at ×1  (" .. bought .. "/2)"
		else
			card.message.Text = if lesson then lesson.message else "Want help with your first merge?"
		end
		purchaseFocus.Visible = visible and step == "Buy"
		markers.set(if visible and lesson then lesson.target else nil, visible and not lesson)
	end

	card.start.Activated:Connect(function() remote:FireServer("Start") end)
	for _, skip in { card.decline, card.skip } do
		skip.Activated:Connect(function() remote:FireServer("Skip") end)
	end
	local connections = {
		player:GetAttributeChangedSignal("OnboardingStep"):Connect(refresh),
		player:GetAttributeChangedSignal("OnboardingBuys"):Connect(refresh),
		hud.gui:GetPropertyChangedSignal("Enabled"):Connect(refresh),
		purchase:GetPropertyChangedSignal("Visible"):Connect(refresh),
	}
	hud.gui.Destroying:Once(function()
		for _, connection in connections do connection:Disconnect() end
		markers.destroy()
	end)
	refresh()
end

return Onboarding
