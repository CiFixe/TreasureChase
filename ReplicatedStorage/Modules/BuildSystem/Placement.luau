local Placement = {}

-- Shared build settings: keep preview and server values in sync here.
Placement.SNAP = 2
Placement.EDGE_MARGIN = 2
Placement.PREVIEW_VALIDATION_INTERVAL = 0.1
Placement.PREVIEW_SMOOTHING_RATE = 40
Placement.PLOTS_FOLDER = "Plots"
Placement.OWNER_ATTR = "OwnerUserId"
Placement.EPS = 0.05

function Placement.snapValue(v)
	local g = Placement.SNAP
	return math.floor(v / g + 0.5) * g
end

function Placement.snapVector(pos)
	local g = Placement.SNAP
	return Vector3.new(math.floor(pos.X / g + 0.5) * g, pos.Y, math.floor(pos.Z / g + 0.5) * g)
end

function Placement.findPlot(player)
	local plots = workspace:FindFirstChild(Placement.PLOTS_FOLDER)
	if not plots then
		return nil
	end

	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute(Placement.OWNER_ATTR) == player.UserId then
			return plot
		end
	end
	return nil
end

function Placement.overlapsAt(pos, size, assetsFolder)
	if not assetsFolder then return false end
	local hx, hz = size.X * 0.5, size.Z * 0.5
	local minAx, maxAx = pos.X - hx, pos.X + hx
	local minAz, maxAz = pos.Z - hz, pos.Z + hz
	local eps = Placement.EPS
	for _, other in ipairs(assetsFolder:GetChildren()) do
		if other:IsA("Model") then
			local cf, sz = other:GetBoundingBox()
			local ominx, omaxx = cf.Position.X - sz.X * 0.5, cf.Position.X + sz.X * 0.5
			local ominz, omaxz = cf.Position.Z - sz.Z * 0.5, cf.Position.Z + sz.Z * 0.5
			if minAx < omaxx - eps and maxAx > ominx + eps and minAz < omaxz - eps and maxAz > ominz + eps then
				return true
			end
		end
	end
	return false
end

return Placement
