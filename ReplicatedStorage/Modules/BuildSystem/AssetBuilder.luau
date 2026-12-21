local AssetBuilder = {}

local function anchorAll(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true end
	end
end

-- Place le pivot au centre-bas du modele et recentre ce point a l'origine.
-- Ainsi PivotTo(pos) pose l'objet au sol, centre sous le curseur.
local function normalizePivot(model)
	local cf, size = model:GetBoundingBox()
	local bottomCenter = Vector3.new(cf.Position.X, cf.Position.Y - size.Y/2, cf.Position.Z)
	local delta = -bottomCenter
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then d.CFrame = d.CFrame + delta end
	end
	model.WorldPivot = CFrame.new(0,0,0)
end

function AssetBuilder.build(item)
	if not item or typeof(item.template) ~= "string" then
		error("Build item must define a template")
	end

	local templates = script.Parent:FindFirstChild("Templates")
	local template = templates and templates:FindFirstChild(item.template)
	if not template or not template:IsA("Model") then
		error(string.format("Build template '%s' was not found", item.template))
	end

	local clone = template:Clone()
	anchorAll(clone)
	if not clone.PrimaryPart then
		clone.PrimaryPart = clone:FindFirstChildWhichIsA("BasePart")
	end
	normalizePivot(clone)
	clone:SetAttribute("AssetId", item.id)
	return clone
end

return AssetBuilder
