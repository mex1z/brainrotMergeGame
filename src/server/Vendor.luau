local Vendor = {}

local speed = 6
local promptDistance = 11
local apron = Color3.fromRGB(41, 96, 78)
local straw = Color3.fromRGB(235, 185, 83)
local skin = Color3.fromRGB(206, 150, 107)
local boots = Color3.fromRGB(72, 53, 51)

local function createBody(parent, position)
	local model = Instance.new("Model")
	model.Name = "Shard Buyer"
	local pieces = {}
	local function piece(name, size, offset, color, swing, joint)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color
		part.Position = position + offset
		part.Parent = model
		table.insert(pieces, { part = part, offset = offset, swing = swing, joint = joint })
		return part
	end
	local shirt = Color3.fromRGB(250, 231, 184)
	piece("Shirt", Vector3.new(1.55, 1.55, .78), Vector3.new(0, 2.3, 0), shirt)
	piece("Apron", Vector3.new(1.25, 1.42, .12), Vector3.new(0, 2.2, -.42), apron)
	local head = piece("Head", Vector3.new(1.05, 1.03, .96), Vector3.new(0, 3.52, 0), skin)
	piece("Hat brim", Vector3.new(1.68, .13, 1.5), Vector3.new(0, 4.04, 0), straw)
	piece("Hat crown", Vector3.new(1.02, .49, .89), Vector3.new(0, 4.29, 0), straw)
	for _, side in { -1, 1 } do
		piece("Eye", Vector3.new(.12, .15, .04), Vector3.new(side * .22, 3.59, -.49), boots)
		piece("Leg", Vector3.new(.57, 1.4, .64), Vector3.new(side * .39, .74, 0), boots, side, .65)
		piece("Arm", Vector3.new(.38, 1.41, .46), Vector3.new(side * 1, 2.22, 0), skin, -side, .6)
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "VendorName"
	billboard.Size = UDim2.fromOffset(115, 24)
	billboard.StudsOffset = Vector3.new(0, 1.6, 0)
	billboard.MaxDistance = 36
	billboard.Parent = head
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.16
	label.BackgroundColor3 = apron
	label.TextColor3 = shirt
	label.Font = Enum.Font.GothamBold
	label.Text = "Shard Buyer"
	label.TextSize = 13
	label.Parent = billboard
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	model.Parent = parent
	return model, pieces
end

local function pose(vendor, stride)
	local frame = CFrame.lookAlong(vendor.position, vendor.direction)
	for _, piece in vendor.pieces do
		local offset = piece.offset
		if piece.swing then
			local hinge = Vector3.new(0, piece.joint, 0)
			piece.part.CFrame = frame * CFrame.new(offset + hinge)
				* CFrame.Angles(stride * piece.swing, 0, 0) * CFrame.new(-hinge)
		else
			piece.part.CFrame = frame * CFrame.new(offset)
		end
	end
end

function Vendor.new(plot, owner, onSale, notify)
	local counter = plot.vendorCounter
	local junction = plot.vendorSidewalk
	local prompt = Instance.new("ProximityPrompt")
	prompt.ObjectText = "Shard Market"
	prompt.ActionText = "Sell shards"
	prompt.MaxActivationDistance = promptDistance
	prompt.MaxIndicatorDistance = 28
	prompt.ClickablePrompt = true
	prompt.RequiresLineOfSight = false
	prompt.Parent = plot.vendorPrompt

	local model, pieces = createBody(plot.model, counter.Position)
	local vendor = {
		model = model, pieces = pieces, prompt = prompt, counter = counter, junction = junction,
		position = counter.Position, direction = -counter.CFrame.LookVector,
		route = {}, index = 1, phase = 0, waitUntil = os.clock() + 5, notify = notify,
	}
	function vendor:canSellHere(player)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return player == owner and root and humanoid and humanoid.Health > 0
			and (root.Position - plot.vendorPrompt.Position).Magnitude <= promptDistance
	end

	prompt.Triggered:Connect(function(player)
		if not vendor:canSellHere(player) or vendor.pending then return end
		if (vendor.position - counter.Position).Magnitude < .35 then
			onSale()
			vendor.waitUntil = os.clock() + 5
			return
		end
		vendor.pending = onSale
		vendor.index = 1
		local awayFromJunction = math.abs((vendor.position - junction.Position):Dot(junction.CFrame.RightVector)) > .4
		vendor.route = if awayFromJunction then { junction.Position, counter.Position } else { counter.Position }
		prompt.ActionText = "Buyer returning"
		notify("The buyer is walking back to your stall")
	end)
	pose(vendor, 0)
	return vendor
end

function Vendor.update(vendor, owner, now, elapsed)
	local target = vendor.route[vendor.index]
	if not target then
		if now < vendor.waitUntil then return end
		local road = vendor.junction.Position
		local along = vendor.junction.CFrame.RightVector * 15
		vendor.route = { road, road + along, road - along, road, vendor.counter.Position }
		vendor.index = 1
		target = road
	end

	local delta = target - vendor.position
	local distance = delta.Magnitude
	local travel = speed * math.min(elapsed, 0.12)
	if distance > travel then
		local heading = Vector3.new(delta.X, 0, delta.Z)
		if heading.Magnitude > .01 then vendor.direction = heading.Unit end
		vendor.position += delta.Unit * travel
		vendor.phase += travel * 2
		pose(vendor, math.sin(vendor.phase) * .55)
		return
	end

	vendor.position = target
	vendor.index += 1
	if vendor.index <= #vendor.route then return end
	vendor.direction = -vendor.counter.CFrame.LookVector
	vendor.waitUntil = now + 7
	pose(vendor, 0)
	local sale = vendor.pending
	vendor.pending = nil
	vendor.prompt.ActionText = "Sell shards"
	if sale then
		if vendor:canSellHere(owner) then
			sale()
		else
			vendor.notify("The buyer is at your stall. Return to sell your shards")
		end
	end
end

function Vendor.destroy(vendor)
	vendor.prompt:Destroy()
	vendor.model:Destroy()
end

return Vendor
