local ShardPhysics = {}

ShardPhysics.capacity = 36

local diameter = 1.08
local beltSpeed = 12
local beltHalfWidth = 0.85
local gravity = 46
local pickupRadius = 3
local zero = Vector3.zero

local function horizontal(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

local function prepareRoute(points)
	local segments = {}
	local length = 0
	for index = 1, #points - 1 do
		local delta = points[index + 1] - points[index]
		local distance = delta.Magnitude
		if distance < 0.01 then continue end
		local flat = horizontal(delta)
		local forward = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
		table.insert(segments, {
			start = points[index],
			direction = delta.Unit,
			forward = forward,
			side = forward:Cross(Vector3.yAxis),
			from = length,
			to = length + distance,
		})
		length += distance
	end
	return { segments = segments, length = length, exit = points[#points] }
end

function ShardPhysics.new(plot, folder)
	local paths = {}
	for slot, route in plot.routes do
		paths[slot] = prepareRoute(route)
	end
	return { tray = plot.tray, folder = folder, paths = paths, drops = {}, random = Random.new() }
end

local function updateBeltPosition(drop)
	local segments = drop.path.segments
	for _, segment in segments do
		if drop.distance <= segment.to then
			drop.segment = segment
			break
		end
	end
	local segment = drop.segment
	drop.position = segment.start + segment.direction * (drop.distance - segment.from)
		+ segment.side * drop.lateral + Vector3.yAxis * drop.hop
end

function ShardPhysics.add(state, slot, value, color, chestTier)
	if #state.drops >= ShardPhysics.capacity then return false end
	local path = state.paths[slot]
	local part = Instance.new("Part")
	part.Name = if chestTier then "BeltChest" else "Shard"
	part.Size = Vector3.one * diameter
	part.Color = color
	part.Material = if chestTier then Enum.Material.SmoothPlastic else Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	if chestTier then
		local rim = Instance.new("SelectionBox")
		rim.Adornee = part
		rim.Color3 = Color3.fromRGB(255, 204, 110)
		rim.LineThickness = 0.045
		rim.Parent = part
		for _, face in {Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Top, Enum.NormalId.Left, Enum.NormalId.Right} do
			local surface = Instance.new("SurfaceGui")
			surface.Face = face
			surface.PixelsPerStud = 50
			surface.LightInfluence = 0.15
			surface.Parent = part
			local seal = Instance.new("TextLabel")
			seal.BackgroundTransparency = 1
			seal.Size = UDim2.fromScale(1, 1)
			seal.Text = "◆"
			seal.Font = Enum.Font.GothamBlack
			seal.TextScaled = true
			seal.TextColor3 = rim.Color3
			seal.Parent = surface
		end
	end
	local drop = {
		part = part, value = value, chestTier = chestTier, path = path, segment = path.segments[1],
		distance = 0, lateral = 0, hop = 0, verticalSpeed = 0,
		shove = 0, slide = 0, velocity = zero, spin = 0,
	}
	updateBeltPosition(drop)
	part.Position = drop.position
	part.Parent = state.folder
	table.insert(state.drops, drop)
	return true
end

local function confineToTray(drop, tray)
	local frame = tray.CFrame
	local p = frame:PointToObjectSpace(drop.position)
	local v = frame:VectorToObjectSpace(drop.velocity)
	local xLimit = tray.Size.X / 2 - diameter
	local zLimit = tray.Size.Z / 2 - diameter
	local floor = tray.Size.Y / 2 + diameter * 0.8
	local x = math.clamp(p.X, -xLimit, xLimit)
	local z = math.clamp(p.Z, -zLimit, zLimit)
	if x ~= p.X and v.X * p.X > 0 then v = Vector3.new(-v.X * 0.55, v.Y, v.Z) end
	if z ~= p.Z and v.Z * p.Z > 0 then v = Vector3.new(v.X, v.Y, -v.Z * 0.55) end
	if p.Y < floor and v.Y < 0 then
		local bounce = if v.Y < -2 then -v.Y * 0.48 else 0
		v = Vector3.new(v.X, bounce, v.Z)
	end
	drop.position = frame:PointToWorldSpace(Vector3.new(x, math.max(floor, p.Y), z))
	drop.velocity = frame:VectorToWorldSpace(v)
end

local function advance(drop, state, dt)
	local tray = state.tray
	if drop.arrived then
		local damping = math.exp(-2.7 * dt)
		drop.velocity = Vector3.new(drop.velocity.X * damping, drop.velocity.Y - gravity * dt, drop.velocity.Z * damping)
		drop.position += drop.velocity * dt
		confineToTray(drop, tray)
		return
	end

	local damping = math.exp(-4 * dt)
	drop.shove *= damping
	drop.slide *= damping
	drop.distance = math.clamp(drop.distance + (beltSpeed + drop.shove) * dt, 0, drop.path.length)
	local lateral = drop.lateral + drop.slide * dt
	drop.lateral = math.clamp(lateral, -beltHalfWidth, beltHalfWidth)
	if lateral ~= drop.lateral then drop.slide *= -0.55 end
	drop.verticalSpeed -= gravity * dt
	drop.hop = math.max(0, drop.hop + drop.verticalSpeed * dt)
	if drop.hop == 0 then drop.verticalSpeed = 0 end
	updateBeltPosition(drop)
	if drop.distance >= drop.path.length then
		drop.arrived = true
		drop.position = drop.path.exit + Vector3.yAxis * drop.hop
		-- Aim each drop at an independent point across the whole tray. A fixed
		-- rotating launch vector made arrivals trace a ring and leave the center empty.
		local frame = tray.CFrame
		local exit = frame:PointToObjectSpace(drop.position)
		local xLimit = math.max(0, tray.Size.X / 2 - diameter)
		local zLimit = math.max(0, tray.Size.Z / 2 - diameter)
		local targetX = state.random:NextNumber(-xLimit, xLimit)
		local targetZ = state.random:NextNumber(-zLimit, zLimit)
		local flightTime = state.random:NextNumber(0.65, 1.1)
		local velocity = Vector3.new(
			(targetX - exit.X) / flightTime,
			gravity * flightTime / 2,
			(targetZ - exit.Z) / flightTime
		)
		drop.velocity = frame:VectorToWorldSpace(velocity)
		confineToTray(drop, tray)
	end
end

local function planarVelocity(drop)
	if drop.arrived then return horizontal(drop.velocity) end
	return drop.segment.forward * (beltSpeed + drop.shove) + drop.segment.side * drop.slide
end

local function push(drop, tray, shift, impulse, lift)
	if drop.arrived then
		drop.position += shift
		drop.velocity += impulse + Vector3.yAxis * lift
		confineToTray(drop, tray)
		return
	end
	local forward, side = drop.segment.forward, drop.segment.side
	-- Contacts can slow a shard down, but opposing lanes must keep feeding the belt.
	drop.distance = math.min(drop.path.length, drop.distance + math.max(0, shift:Dot(forward)))
	drop.lateral = math.clamp(drop.lateral + shift:Dot(side), -beltHalfWidth, beltHalfWidth)
	drop.shove = math.clamp(drop.shove + impulse:Dot(forward), -beltSpeed * 0.5, beltSpeed * 0.5)
	drop.slide = math.clamp(drop.slide + impulse:Dot(side), -8, 8)
	drop.verticalSpeed = math.max(drop.verticalSpeed, lift)
	updateBeltPosition(drop)
end

local function bump(first, second, tray)
	local delta = second.position - first.position
	if math.abs(delta.Y) >= diameter then return end
	local flat = horizontal(delta)
	local squared = flat:Dot(flat)
	local contact = math.sqrt(diameter ^ 2 - delta.Y ^ 2)
	if squared >= contact ^ 2 then return end
	local distance = math.sqrt(squared)
	local normal = if distance > 0.001 then flat / distance else first.segment.side
	local closing = (planarVelocity(first) - planarVelocity(second)):Dot(normal)
	local impulse = normal * (math.max(0, closing) * 0.67)
	local separation = normal * ((contact - distance) / 2)
	local lift = math.clamp(closing * 0.3, 0, 4)
	push(first, tray, -separation, -impulse, lift)
	push(second, tray, separation, impulse, lift)
end

function ShardPhysics.step(state, elapsed, pickupPosition, chestSpace)
	local drops, tray = state.drops, state.tray
	if #drops == 0 then return 0, {} end
	local simulated = math.min(elapsed, 0.15)
	local steps = math.max(1, math.ceil(simulated / 0.04))
	local dt = simulated / steps
	for _ = 1, steps do
		for _, drop in drops do advance(drop, state, dt) end
		for index, first in drops do
			for other = index + 1, #drops do bump(first, drops[other], tray) end
		end
	end
	local collected = 0
	local chests = {}
	for index = #drops, 1, -1 do
		local drop = drops[index]
		local offset = pickupPosition and (pickupPosition - drop.position)
		if offset and math.abs(offset.Y) <= 6
			and horizontal(offset).Magnitude <= pickupRadius
			and (not drop.chestTier or #chests < (chestSpace or 0)) then
			if drop.chestTier then table.insert(chests, drop.chestTier) else collected += drop.value end
			drop.part:Destroy()
			table.remove(drops, index)
		else
			drop.spin += planarVelocity(drop).Magnitude * simulated
			drop.part.CFrame = CFrame.new(drop.position) * CFrame.Angles(drop.spin, drop.spin * 0.6, math.pi / 4)
		end
	end
	return collected, chests
end

return ShardPhysics
