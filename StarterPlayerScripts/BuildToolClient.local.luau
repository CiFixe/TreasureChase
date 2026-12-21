-- BuildToolClient : outils + aperçu fantôme (portable, multi-plateforme)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local assest = ReplicatedStorage:WaitForChild("Assets")
local eventFolder = ReplicatedStorage:WaitForChild("Events")
local sys = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BuildSystem")
local ItemConfig = require(ReplicatedStorage.Lists:WaitForChild("ItemConfig"))
local AssetBuilder = require(sys:WaitForChild("AssetBuilder"))
local Placement = require(sys:WaitForChild("Placement"))

local Request = eventFolder:WaitForChild("RemoteEvents"):WaitForChild("PlacementRequest")

local function getCam()
	return workspace.CurrentCamera
end

local mouse = player:GetMouse()
local touchPos = nil
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		touchPos = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

-- Rayon de visée : souris (PC) / doigt (tactile) / centre écran (manette)
local function getAimRay()
	local cam = getCam()
	if not cam then return nil end
	local input = UserInputService:GetLastInputType()
	if input == Enum.UserInputType.Touch and touchPos then
		return cam:ViewportPointToRay(touchPos.X, touchPos.Y)
	elseif input == Enum.UserInputType.Gamepad1 or input == Enum.UserInputType.Gamepad2
		or input == Enum.UserInputType.Gamepad3 or input == Enum.UserInputType.Gamepad4 then
		return cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	else
		-- PC : rayon unitaire calculé par Roblox a travers le curseur (le plus fiable)
		return mouse.UnitRay
	end
end

-- Calcule la position visée sur le plan du sol du plot (snap grille)
local function computeTarget()
	local plot = Placement.findPlot(player)
	if not plot then return nil, nil, nil end
	local base = plot:FindFirstChild("Base")
	if not base then return nil, nil, nil end
	local ray = getAimRay()
	if not ray then return nil, nil, nil end
	local planeY = base.Position.Y + base.Size.Y / 2
	if math.abs(ray.Direction.Y) < 1e-5 then return nil, nil, nil end
	local t = (planeY - ray.Origin.Y) / ray.Direction.Y
	if t <= 0 or t > 2000 then return nil, nil, nil end
	local point = ray.Origin + ray.Direction * t
	local localPos = base.CFrame:PointToObjectSpace(point)
	local limitX = base.Size.X / 2 - Placement.EDGE_MARGIN
	local limitZ = base.Size.Z / 2 - Placement.EDGE_MARGIN
	local inBounds = math.abs(localPos.X) <= limitX and math.abs(localPos.Z) <= limitZ
	-- PAS de clamp : le fantome suit le curseur partout (rouge si hors plot)
	local sx = Placement.snapValue(localPos.X)
	local sz = Placement.snapValue(localPos.Z)
	local world = base.CFrame:PointToWorldSpace(Vector3.new(sx, 0, sz))
	world = Vector3.new(world.X, planeY, world.Z)
	return world, inBounds, plot
end

local ghost = nil
local ghostSize = nil
local smoothed = nil
local lastGhostValidity = nil
local lastValidationPosition = nil
local lastValidationPlot = nil
local nextValidationTime = 0
local cachedOverlapFree = false

local function clearGhost()
	if ghost then ghost:Destroy() ghost = nil end
	ghostSize = nil
	smoothed = nil
	lastGhostValidity = nil
	lastValidationPosition = nil
	lastValidationPlot = nil
	nextValidationTime = 0
	cachedOverlapFree = false
end

local function setGhostLook(valid)
	if not ghost or lastGhostValidity == valid then return end
	lastGhostValidity = valid
	local col = valid and Color3.fromRGB(70, 255, 120) or Color3.fromRGB(255, 55, 55)
	local tr = valid and 0.55 or 0.65
	for _, d in ipairs(ghost:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = col
			d.Material = Enum.Material.Neon
			d.Transparency = tr
		end
	end
	local highlight = ghost:FindFirstChild("PlacementHighlight")
	if highlight then
		highlight.FillColor = col
		highlight.OutlineColor = col
	end
end

local function makeGhost(item)
	clearGhost()
	ghost = AssetBuilder.build(item)
	ghost.Name = "__Ghost"
	for _, d in ipairs(ghost:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Anchored = true
			d.Material = Enum.Material.Neon
			d.Transparency = 0.55
		elseif d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
			d:Destroy()
		end
	end
	local highlight = Instance.new("Highlight")
	highlight.Name = "PlacementHighlight"
	highlight.Adornee = ghost
	highlight.FillTransparency = 0.7
	highlight.OutlineTransparency = 0.05
	highlight.Parent = ghost
	ghost.Parent = workspace
	local _, sz = ghost:GetBoundingBox()
	ghostSize = sz
end

RunService.RenderStepped:Connect(function(dt)
	if not ghost then return end
	local world, inBounds, plot = computeTarget()
	if world then
		-- lissage léger et rapide (déplacement satisfaisant)
		if not smoothed then
			smoothed = world
		else
			local alpha = 1 - math.exp(-dt * Placement.PREVIEW_SMOOTHING_RATE)
			smoothed = smoothed:Lerp(world, alpha)
		end
		ghost:PivotTo(CFrame.new(smoothed))
	end
	-- validité : dans le plot ET pas d'empilement
	local valid = false
	if world and inBounds and plot and ghostSize then
		local now = os.clock()
		if world ~= lastValidationPosition or plot ~= lastValidationPlot or now >= nextValidationTime then
			local assets = plot:FindFirstChild("Assets")
			cachedOverlapFree = assets ~= nil and not Placement.overlapsAt(world, ghostSize, assets)
			lastValidationPosition = world
			lastValidationPlot = plot
			nextValidationTime = now + Placement.PREVIEW_VALIDATION_INTERVAL
		end
		valid = cachedOverlapFree
	else
		lastValidationPosition = nil
		lastValidationPlot = nil
		nextValidationTime = 0
		cachedOverlapFree = false
	end
	setGhostLook(valid)
end)

local function raycastAssets()
	local plot = Placement.findPlot(player)
	if not plot then return nil end
	local assets = plot:FindFirstChild("Assets")
	if not assets then return nil end
	local ray = getAimRay()
	if not ray then return nil end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {assets}
	return workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
end

local function setupTool(tool)
	if not tool:IsA("Tool") then return end
	if not tool:GetAttribute("BuildTool") then return end
	if tool:GetAttribute("__wired") then return end
	tool:SetAttribute("__wired", true)

	tool.Equipped:Connect(function()
		local id = tool:GetAttribute("ItemId")
		if id then
			local item = ItemConfig.get(id)
			if item then makeGhost(item) end
		end
	end)
	tool.Unequipped:Connect(function() clearGhost() end)
	tool.Activated:Connect(function()
		if tool:GetAttribute("Delete") then
			local result = raycastAssets()
			if result and result.Instance then
				Request:FireServer("remove", {target = result.Instance})
			end
		else
			local id = tool:GetAttribute("ItemId")
			if not id then return end
			local world, inBounds, plot = computeTarget()
			if not (world and inBounds and plot) then return end
			local assets = plot:FindFirstChild("Assets")
			if not assets or not ghostSize then return end
			if Placement.overlapsAt(world, ghostSize, assets) then return end -- pas de message, fantôme conservé
			Request:FireServer("place", {id = id, position = world, toolName = tool.Name})
			clearGhost()
		end
	end)
end

local function scan(container)
	for _, c in ipairs(container:GetChildren()) do setupTool(c) end
	container.ChildAdded:Connect(setupTool)
end

local backpack = player:WaitForChild("Backpack")
scan(backpack)
player.CharacterAdded:Connect(function(char) scan(char) end)
if player.Character then scan(player.Character) end

