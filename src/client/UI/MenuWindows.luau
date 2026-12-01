local MenuWindows = {}
local windows = {}
local purchase

function MenuWindows.register(window)
	table.insert(windows, window)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then
			for _, other in windows do
				if other ~= window then other.Visible = false end
			end
		end
		if purchase then
			local anyOpen = false
			for _, other in windows do
				if other.Visible then anyOpen = true break end
			end
			purchase.Visible = not anyOpen
		end
	end)
end

function MenuWindows.setPurchase(frame)
	purchase = frame
end

return MenuWindows
