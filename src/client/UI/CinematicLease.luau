-- // VARIABLES // --
local released = Instance.new("BindableEvent")
local CinematicLease = { released = released.Event }
local owner

-- // FUNCTIONS // --
--[[ Reports whether a local cinematic owns the camera. ]]
function CinematicLease.isBusy()
	return owner ~= nil
end

--[[ Gives the caller exclusive access to cinematic camera controls. ]]
function CinematicLease.acquire()
	if owner then return nil end
	owner = {}
	return owner
end

--[[ Relinquishes camera ownership and allows waiting cinematics to start. ]]
function CinematicLease.release(token)
	if not token or owner ~= token then return end
	owner = nil
	released:Fire()
end

return CinematicLease
