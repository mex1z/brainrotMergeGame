-- // VARIABLES // --
local EnvironmentCollision = {}

local landmarkParts = {
	["Sculpture Plinth"] = true,
	["Sculpture Base"] = true,
	["Canal Crystal"] = true,
}
local fountainParts = {
	["Sandstone Basin"] = true,
	["Basalt Ring"] = true,
	["Plinth"] = true,
	["Fluted Collar"] = true,
	["Sculpted Rib"] = true,
	["Prism"] = true,
}

-- // FUNCTIONS // --
--[[ Makes the world's trees and solid landmarks block characters. ]]
function EnvironmentCollision.apply(world)
	if world:GetAttribute("EnvironmentCollisionAuthored") == true then return end
	for _, item in world:GetDescendants() do
		if item:IsA("Model") and item.Name == "Orchard Tree" then
			for _, part in item:GetDescendants() do
				if part:IsA("BasePart") then part.CanCollide = true end
			end
		end
	end

	local district = world:FindFirstChild("Shardworks")
	local landmarks = district and district:FindFirstChild("Canal Landmarks")
	if landmarks then
		for _, part in landmarks:GetDescendants() do
			if part:IsA("BasePart") and landmarkParts[part.Name] then part.CanCollide = true end
		end
	end
	local plaza = district and district:FindFirstChild("Founders Plaza")
	local fountain = plaza and plaza:FindFirstChild("Keystone Fountain")
	if fountain then
		for _, part in fountain:GetDescendants() do
			if part:IsA("BasePart") and fountainParts[part.Name] then part.CanCollide = true end
		end
	end
end

-- // INITIALIZATION // --
return EnvironmentCollision
