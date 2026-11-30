local Icon = {}

local images = {
	Cash = "rbxassetid://121870232384675",
	Shards = "rbxassetid://118627350710926",
	Premium = "rbxassetid://116174810559605",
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

return Icon
