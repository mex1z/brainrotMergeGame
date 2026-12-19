-- // VARIABLES // --

local Board = require(script.Parent.Board)

local ReleaseBox = {}

ReleaseBox.price = 59
ReleaseBox.bundlePrice = 499
ReleaseBox.productId = 3737728875
ReleaseBox.bundleProductId = 3738043718
ReleaseBox.padCount = 4
ReleaseBox.rewards = {
	{ name = "Chimpanzini Bananini", stars = 1, weight = 6500, color = Color3.fromRGB(130, 225, 85) },
	{ name = "Money Money Puggy", stars = 2, weight = 2500, color = Color3.fromRGB(85, 194, 255) },
	{ name = "Burrito Bandito", stars = 3, weight = 800, color = Color3.fromRGB(157, 112, 255) },
	{ name = "Blackhole Goat", stars = 4, weight = 150, color = Color3.fromRGB(255, 220, 76) },
	{ name = "67", stars = 5, weight = 50, color = Color3.fromRGB(255, 119, 119) },
}

-- // FUNCTIONS // --

--[[ Returns the one-time cash value of an exclusive brainrot. ]]
function ReleaseBox.sellValue(rarity)
	return math.floor(ReleaseBox.rewards[rarity].shards * 100 / Board.dropInterval)
end

-- // INITIALIZATION // --

for _, reward in ReleaseBox.rewards do
	reward.shards = 0
	for _, form in Board.tiers do
		if form.tier == reward.stars then
			reward.shards = math.max(reward.shards, form.shards * 2)
		end
	end
end

return ReleaseBox
