local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")
local DataManager = require(ServerScriptService:WaitForChild("Data"):WaitForChild("DataManager"))

local sys = ReplicatedStorage:WaitForChild("Modules"):WaitForChild("BuildSystem")
local ItemConfig = require(ReplicatedStorage:WaitForChild("Lists"):WaitForChild("ItemConfig"))
local assest = ReplicatedStorage:WaitForChild("Assets")
local eventFolder = ReplicatedStorage:WaitForChild("Events")
local AssetBuilder = require(sys:WaitForChild("AssetBuilder"))
local Placement = require(sys:WaitForChild("Placement"))
local ChestSystem = require(ServerScriptService.Modules.ChestSystem)
local WeaponTools = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Tools")

local Request = eventFolder:WaitForChild("RemoteEvents"):WaitForChild("PlacementRequest")

local plotsFolder = Workspace:WaitForChild(Placement.PLOTS_FOLDER)
local plotByPlayer = {}
local occupantByPlot = {}

-- Plot assignment
local function findFreePlot()
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:IsA("Model") and not occupantByPlot[plot] then return plot end
	end
	return nil
end

local function setSign(plot, player)
	local sign = plot:FindFirstChild("Sign")
	local gui = sign and sign:FindFirstChild("SignGui")
	local lbl = gui and gui:FindFirstChild("OwnerLabel")
	if not lbl then return end
	if player then
		lbl.Text = player.Name
		lbl.TextColor3 = Color3.fromRGB(120, 255, 180)
	else
		lbl.Text = "PLOT " .. tostring(plot:GetAttribute("Index")) .. " - LIBRE"
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	end
end

local function assignPlot(player)
	local plot = findFreePlot()
	if not plot then return nil end
	occupantByPlot[plot] = player
	plotByPlayer[player] = plot
	plot:SetAttribute("Occupied", true)
	plot:SetAttribute("OwnerUserId", player.UserId)
	plot:SetAttribute("OwnerName", player.Name)
	setSign(plot, player)
	local mark = plot:FindFirstChild("PlotSpawn")
	local char = player.Character
	if char and char.PrimaryPart and mark then
		char:PivotTo(CFrame.new(mark.Position + Vector3.new(0, 4, 0)))
	end
	return plot
end

local function releasePlot(player)
	local plot = plotByPlayer[player]
	if not plot then return end
	local assets = plot:FindFirstChild("Assets")
	if assets then
		for _, asset in ipairs(assets:GetChildren()) do
			asset:Destroy()
		end
	end
	plot:SetAttribute("Occupied", false)
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("OwnerName", "")
	setSign(plot, nil)
	occupantByPlot[plot] = nil
	plotByPlayer[player] = nil
end

local function getPlayerPlot(player)
	local plot = plotByPlayer[player]
	if not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then return nil end
	return plot
end

-- Player tools and item recovery
local function makeTool(item)
	local tool = Instance.new("Tool")
	tool.Name = item.name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool:SetAttribute("BuildTool", true)
	tool:SetAttribute("ItemId", item.id)
	if item.chestType then
		tool:SetAttribute("ChestType", item.chestType)
	end

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Material = Enum.Material.SmoothPlastic
	handle.Color = item.color
	handle.Anchored = false
	handle.CanCollide = false
	handle.Massless = true
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	if item.template then
		handle.Size = Vector3.new(0.2, 0.2, 0.2)
		handle.Transparency = 1
	else
		handle.Size = Vector3.new(1.2, 1.2, 1.2)
	end
	handle.Parent = tool

	-- Pour les items TEMPLATE : cloner le model et le souder au Handle pour
	-- qu'il apparaisse dans la main du joueur (les Models ne suivent pas la main).
	if item.template then
		local model = AssetBuilder.build(item)
		local _, size = model:GetBoundingBox()
		model:PivotTo(CFrame.new(0, size.Y / 2 + 0.5, -0.5))
		for _, part in ipairs(model:GetDescendants()) do
			if part:IsA("BasePart") then
				part.Anchored = false
				part.CanCollide = false
				part.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = part
				weld.Parent = handle
			end
		end
		model.Parent = tool
	end
	return tool
end

local function returnTool(player, itemId)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end
	local containers = {backpack}
	if player.Character then
		table.insert(containers, player.Character)
	end
	for _, container in ipairs(containers) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") and tool:GetAttribute("ItemId") == itemId then return end
		end
	end
	local item = ItemConfig.get(itemId)
	if item then makeTool(item).Parent = backpack end
end

local function syncChestInventoryTool(player, backpack)
	local chestTypeName = ChestSystem.GetInventoryChestType(player)
	local foundTool = false
	local containers = {backpack}
	if player.Character then
		table.insert(containers, player.Character)
	end

	for _, container in ipairs(containers) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") then
				local item = ItemConfig.get(tool:GetAttribute("ItemId"))
				if item and item.chestOnly then
					if chestTypeName == tool:GetAttribute("ChestType")
						and ChestSystem.IsBuildItemForChestType(item.id, chestTypeName) and not foundTool then
						foundTool = true
					else
						tool:Destroy()
					end
				end
			end
		end
	end

	if chestTypeName and not foundTool then
		for _, item in ipairs(ItemConfig.Items) do
			if item.chestOnly and ChestSystem.IsBuildItemForChestType(item.id, chestTypeName) then
				local tool = makeTool(item)
				tool:SetAttribute("ChestType", chestTypeName)
				tool.Parent = backpack
				return
			end
		end
		warn(string.format("[BuildSystem] No build item exists for saved chest type '%s'", chestTypeName))
	end
end

local function syncWeaponInventoryTools(player, backpack)
	local weaponInventory, errorMessage = DataManager.GetWeaponInventory(player)
	if not weaponInventory then
		warn(string.format("[BuildSystem] Cannot restore weapon inventory for %s: %s", player.Name, tostring(errorMessage)))
		return
	end

	local character = player.Character
	local containers = {backpack}
	if character then
		table.insert(containers, character)
	end

	local totalByName = {}
	local managedByName = {}
	for _, container in ipairs(containers) do
		for _, tool in ipairs(container:GetChildren()) do
			if tool:IsA("Tool") then
				totalByName[tool.Name] = (totalByName[tool.Name] or 0) + 1
				if tool:GetAttribute("PersistentInventoryWeapon") == true then
					managedByName[tool.Name] = managedByName[tool.Name] or {}
					table.insert(managedByName[tool.Name], tool)
				end
			end
		end
	end

	local desiredByName = {}
	for _, entry in ipairs(weaponInventory) do
		desiredByName[entry.Name] = entry.Number
	end

	for weaponName, managedTools in pairs(managedByName) do
		local desiredCount = desiredByName[weaponName] or 0
		local untaggedCount = (totalByName[weaponName] or 0) - #managedTools
		local managedLimit = math.max(0, desiredCount - untaggedCount)
		for index = #managedTools, managedLimit + 1, -1 do
			managedTools[index]:Destroy()
		end
	end

	for _, entry in ipairs(weaponInventory) do
		local currentCount = 0
		for _, container in ipairs(containers) do
			for _, tool in ipairs(container:GetChildren()) do
				if tool:IsA("Tool") and tool.Name == entry.Name then
					currentCount += 1
				end
			end
		end

		local missingCount = entry.Number - currentCount
		if missingCount > 0 then
			local template = WeaponTools:FindFirstChild(entry.Name)
			if not template or not template:IsA("Tool") then
				warn(string.format("[BuildSystem] Missing weapon Tool template '%s' for %s", entry.Name, player.Name))
			else
				for _ = 1, missingCount do
					local tool = template:Clone()
					tool:SetAttribute("PersistentInventoryWeapon", true)
					tool.Parent = backpack
				end
			end
		end
	end
end

local function giveTools(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then return end
	for _, t in ipairs(backpack:GetChildren()) do
		if t:IsA("Tool") and t:GetAttribute("BuildTool") then
			local item = ItemConfig.get(t:GetAttribute("ItemId"))
			if not item or not item.chestOnly then
				t:Destroy()
			end
		end
	end
	for _, item in ipairs(ItemConfig.Items) do
		if not item.chestOnly then
			makeTool(item).Parent = backpack
		end
	end
	syncChestInventoryTool(player, backpack)
	syncWeaponInventoryTools(player, backpack)
end

-- Server-authoritative placement and removal
Request.OnServerEvent:Connect(function(player, action, data)
	if typeof(data) ~= "table" then return end

	if action == "place" then
		local plot = getPlayerPlot(player)
		if not plot then return end
		local item = ItemConfig.get(data.id)
		if not item then return end
		local chestTypeName
		if item.chestOnly then
			local character = player.Character
			local tool = typeof(data.toolName) == "string" and character and character:FindFirstChild(data.toolName)
			if not tool or not tool:IsA("Tool") or tool:GetAttribute("BuildTool") ~= true
				or tool:GetAttribute("ItemId") ~= item.id then
				return
			end
			chestTypeName = tool:GetAttribute("ChestType")
			if type(chestTypeName) ~= "string" or not ChestSystem.HasChestInventory(player, chestTypeName)
				or not ChestSystem.IsBuildItemForChestType(item.id, chestTypeName) then
				return
			end
		end
		local base = plot:FindFirstChild("Base")
		local assets = plot:FindFirstChild("Assets")
		if not base or not assets then return end
		local pos = data.position
		if typeof(pos) ~= "Vector3" then return end
		local localPos = base.CFrame:PointToObjectSpace(pos)
		local halfX = base.Size.X / 2 - Placement.EDGE_MARGIN
		local halfZ = base.Size.Z / 2 - Placement.EDGE_MARGIN
		if math.abs(localPos.X) > halfX or math.abs(localPos.Z) > halfZ then
			return
		end
		local sx = Placement.snapValue(localPos.X)
		local sz = Placement.snapValue(localPos.Z)
		local world = base.CFrame:PointToWorldSpace(Vector3.new(sx, 0, sz))
		local topY = base.Position.Y + base.Size.Y / 2
		world = Vector3.new(world.X, topY, world.Z)

		local asset = AssetBuilder.build(item)
		asset:PivotTo(CFrame.new(world))
		local cf, size = asset:GetBoundingBox()
		if Placement.overlapsAt(cf.Position, size, assets) then
			asset:Destroy()
			return
		end
		asset.Parent = assets
		asset:SetAttribute("ItemId", item.id)
		if item.chestOnly then
			asset:SetAttribute("ChestType", chestTypeName)
			if not ChestSystem.RegisterPlacedChest(player, asset)
				or not ChestSystem.SavePlacedChest(player, asset, Vector3.new(sx, 0, sz)) then
				asset:Destroy()
				return
			end
		end

		-- Les coffres placés sont définitifs; les autres objets restent récupérables.
		local handle = asset.PrimaryPart or asset:FindFirstChildWhichIsA("BasePart")
		if handle and not item.chestOnly then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Reprendre"
			prompt.ObjectText = item.name
			prompt.HoldDuration = 0.25
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = handle
			prompt.Triggered:Connect(function(plr)
				if plotByPlayer[plr] ~= plot then return end
				if plot:GetAttribute("OwnerUserId") ~= plr.UserId then return end
				local id = asset:GetAttribute("ItemId")
				asset:Destroy()
				if id then returnTool(plr, id) end
			end)
		end

		local toolName = data.toolName
		if typeof(toolName) == "string" then
			local char = player.Character
			local tool = char and char:FindFirstChild(toolName)
			if tool and tool:IsA("Tool") and tool:GetAttribute("ItemId") == item.id then
				tool:Destroy()
			else
				local bp = player:FindFirstChildOfClass("Backpack")
				local t2 = bp and bp:FindFirstChild(toolName)
				if t2 and t2:IsA("Tool") and t2:GetAttribute("ItemId") == item.id then t2:Destroy() end
			end
		end

	elseif action == "remove" then
		local plot = getPlayerPlot(player)
		if not plot then return end
		local target = data.target
		if typeof(target) ~= "Instance" then return end
		local assets = plot:FindFirstChild("Assets")
		if not assets then return end
		local cur = target
		local ok = false
		while cur do
			if cur == assets then ok = true break end
			cur = cur.Parent
		end
		if not ok then return end
		local model = target
		while model and model.Parent ~= assets do model = model.Parent end
		if not model then return end
		local item = ItemConfig.get(model:GetAttribute("ItemId"))
		if item and item.chestOnly then return end
		model:Destroy()
	end
end)

-- Player lifecycle
local setupToken = {}

local function waitForProfile(player)
	while player.Parent == Players and not DataManager.Profiles[player] do
		task.wait(0.1)
	end
	return DataManager.Profiles[player]
end

local function onPlayerAdded(player)
	local function setup()
		-- verrou : une seule distribution a la fois par joueur
		local my = (setupToken[player] or 0) + 1
		setupToken[player] = my
		task.wait(0.3)
		if setupToken[player] ~= my then return end
		local plot = plotByPlayer[player] or assignPlot(player)
		local profile = waitForProfile(player)
		if setupToken[player] ~= my or player.Parent ~= Players then return end
		if plot and profile then
			ChestSystem.RestorePlacedChests(player, plot)
		end
		if setupToken[player] ~= my or player.Parent ~= Players then return end
		giveTools(player)
	end
	if player.Character then task.spawn(setup) end
	player.CharacterAdded:Connect(function() task.spawn(setup) end)
end

for _, p in ipairs(Players:GetPlayers()) do onPlayerAdded(p) end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(releasePlot)

print("[BuildSystem] serveur prêt")
