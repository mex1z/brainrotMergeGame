local Icon = {}

local images = {
	Cash = "rbxassetid://121870232384675",
	Shards = "rbxassetid://118627350710926",
	Premium = "rbxassetid://116174810559605",
	Chest = "rbxassetid://96708397678076",
	Cart = "rbxassetid://108053068355583",
	Backpack = "rbxassetid://134578100066017",
}

local frames = {
	Cyan = "rbxassetid://129925876001312",
	Green = "rbxassetid://80912012872598",
	Purple = "rbxassetid://93813842162446",
	Red = "rbxassetid://116995207185147",
	Yellow = "rbxassetid://80607876511296",
}

function Icon.draw(key, parent, size, position)
	local image = Instance.new("ImageLabel")
	image.Name = key .. "Icon"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromOffset(size, size)
	image.Position = position
	image.Image = images[key]
	image.ScaleType = Enum.ScaleType.Fit
	image.Parent = parent
	return image
end

function Icon.frame(key)
	return frames[key]
end

return Icon
