-- Raster samples from the supplied Icons Pack, at the HUD display size.
local Icon = {}

local art = {
	Cash = {
		palette = { 0x000045, 0x010136, 0x050433, 0x3C2932, 0xD95D22, 0xE08327, 0xFC9A23, 0xFDAA22, 0xFDC028, 0xFDCC3E, 0xFEB71F, 0xFF8421, 0xFF9122 },
		rows = {
			"........................",
			"........................",
			"............111.........",
			"...........135321.......",
			"........1024A7A53311....",
			"......125998CBC7AA5311..",
			"....11358A87AAAAA6AA5322",
			"....248AAAAAAA8886BCA841",
			"...13A7A888888AA8ACA7B41",
			"..1357677AAAAAAAAAA64B41",
			"223A7C7A7667AAAAAA7B4B41",
			"148A6CCA88A7799996CB4B41",
			"2467AA77A77A67996C6BBB31",
			"246CC7AA7CBCA7B9CCCB431.",
			"246CCCC789896BB6CC6421..",
			"256CCCCCC69B4BBCC6C31...",
			"13C6CCCCCCB4B4BC6531....",
			"2134566CCCBB4BB6421.....",
			"...123566CB4B4331.......",
			".....12346CB4211........",
			".......113431...........",
			".........111............",
			"........................",
			"........................",
		},
	},
	Shards = {
		palette = { 0x000023, 0x010036, 0x060C3F, 0x163A7E, 0x297BDA, 0x31A5FD, 0x31B3FD, 0x338FFA, 0x33A8FE, 0x36B7FF, 0x38B0FE, 0x3FC3FF, 0x4DC9FF, 0x66D0FF },
		rows = {
			"........................",
			".........000000.........",
			".....00223344332200.....",
			"....034769BBBB967430....",
			"...03AB6966666699B730...",
			".1136DD9666999996657311.",
			".246CDDCB99696668887742.",
			"036ACBBCCCCBA88888887730",
			"039CCCCCCCCC888888885730",
			"04CCCCCCCCCCA58888888A40",
			"13CBCCCCCCCDA58888885530",
			".03B9BBCCCBDA5888577730.",
			"..14B669CDDDC557777730..",
			"...14B6669CD777777741...",
			"....14B6966677777741....",
			"....1249699A77777421....",
			".....02496967777420.....",
			"......025966777420......",
			".......0259677420.......",
			"........02697720........",
			".........036730.........",
			"..........0330..........",
			"...........00...........",
			"........................",
		},
	},
}

function Icon.draw(key, parent, size, position)
	local frame = Instance.new("Frame")
	frame.Name = key .. "Icon"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromOffset(size, size)
	frame.Position = position
	frame.Parent = parent
	local sprite = art[key]
	local width = #sprite.rows[1]
	local height = #sprite.rows
	for y, row in sprite.rows do
		local x = 1
		while x <= width do
			local color = string.sub(row, x, x)
			local last = x
			while last < width and string.sub(row, last + 1, last + 1) == color do
				last += 1
			end
			if color ~= "." then
				local run = Instance.new("Frame")
				run.BackgroundColor3 = Color3.fromHex(string.format("%06X", sprite.palette[tonumber(color, 16) + 1]))
				run.BorderSizePixel = 0
				run.Position = UDim2.fromOffset(math.floor((x - 1) * size / width), math.floor((y - 1) * size / height))
				run.Size = UDim2.fromOffset(
					math.floor(last * size / width) - run.Position.X.Offset,
					math.floor(y * size / height) - run.Position.Y.Offset
				)
				run.Parent = frame
			end
			x = last + 1
		end
	end
	return frame
end

return Icon
