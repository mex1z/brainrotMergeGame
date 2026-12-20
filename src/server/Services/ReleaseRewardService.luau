-- // VARIABLES // --
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReleaseBox = require(ReplicatedStorage.Shared.Modules.ReleaseBox)

local ReleaseRewardService = {}
local random = Random.new()

-- // FUNCTIONS // --
--[[ Grants the contents of a release pack and returns them in reveal order. ]]
function ReleaseRewardService.grant(data, count)
	local inventory = data.releaseOwned or {}
	data.releaseOwned = inventory
	local results = table.create(count)
	for _ = 1, count do
		local roll = random:NextInteger(1, 10000)
		for index, reward in ReleaseBox.rewards do
			roll -= reward.weight
			if roll <= 0 then
				local key = tostring(index)
				inventory[key] = (inventory[key] or 0) + 1
				table.insert(results, index)
				break
			end
		end
	end
	return results
end

-- // INITIALIZATION // --
return ReleaseRewardService
