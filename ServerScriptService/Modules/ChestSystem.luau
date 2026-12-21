local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPack = game:GetService("StarterPack")
local Workspace = game:GetService("Workspace")

local Zone = require(ServerScriptService.Modules.Zone)
local DataManager = require(ServerScriptService.Data.DataManager)
local BuildPlacement = require(ReplicatedStorage.Modules.BuildSystem.Placement)
local BuildItemConfig = require(ReplicatedStorage.Lists.ItemConfig)
local AssetBuilder = require(ReplicatedStorage.Modules.BuildSystem.AssetBuilder)
local Settings = require(ReplicatedStorage.Lists.ChestInfo)
local GameConfig = require(ReplicatedStorage.Lists.GameConfig)
local ChestEffects = ReplicatedStorage:WaitForChild("Events"):WaitForChild("RemoteEvents"):WaitForChild("ChestEffects")

local ChestSystem = {}
local random = Random.new()
local ChestsFolder = ReplicatedStorage.Assets.Chests
local activeFolder = game.Workspace:WaitForChild(Settings.ActiveFolderName)
local carriers = {}
local fightZonePart
local fightZone = Zone.new(game.Workspace.Zones:WaitForChild(Settings.FightZone))
local started = false

--Fonction issue du Data Manager

function ChestSystem.GetInventoryChestType(player)
	return DataManager.GetChestType(player)
end

function ChestSystem.HasChestInventory(player, chestTypeName)
	return ChestSystem.GetInventoryChestType(player) == chestTypeName
end

function ChestSystem.IsBuildItemForChestType(itemId, chestTypeName)
	local chestType = Settings.ChestTypes[chestTypeName]
	return chestType ~= nil and chestType.BuildItemId == itemId
end

local function removeSavedChestRecord(player, persistenceId)
	local record, removed, errorMessage = DataManager.RemovePlacedChest(player, persistenceId)
	if errorMessage then
		warn(string.format("[ChestSystem] Cannot remove saved chest for %s: %s", player.Name, errorMessage))
	end
	return record, removed
end

local function restoreSavedChestRecord(player, record)
	local restored, errorMessage = DataManager.RestorePlacedChest(player, record)
	if not restored then
		warn(string.format("[ChestSystem] Cannot restore saved chest record for %s: %s", player.Name, tostring(errorMessage)))
	end
	return restored
end

-- Model and status helpers
local function getRoot(model)
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end


local function isPlayerInsideFightZone(player : Player)
	local playersInFightZone  = fightZone:getPlayers()
	if table.find(playersInFightZone, player) then
		return true
	end
end

local function setStatusText(model, text)
	local root = getRoot(model)
	local billboard = root and root:FindFirstChild("ChestStatus")
	local label = billboard and billboard:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local remainder = seconds % 60

	if days > 0 then
		return string.format("%dj %02d:%02d:%02d", days, hours, minutes, remainder)
	elseif hours > 0 then
		return string.format("%02d:%02d:%02d", hours, minutes, remainder)
	end
	return string.format("%02d:%02d", minutes, remainder)
end

local function getUnlockDuration(chestType)
	local time = chestType.UnlockTime
	if type(time) ~= "table" then
		warn(string.format("[ChestSystem] UnlockTime is missing for chest type '%s'", tostring(chestType.TypeName)))
		return nil
	end

	local function getComponent(name, maxValue)
		local value = time[name]
		if value == nil then
			return 0
		end
		if typeof(value) ~= "number" or value < 0 or value >= math.huge or value % 1 ~= 0
			or (maxValue and value > maxValue) then
			return nil
		end
		return value
	end

	local days = getComponent("Days")
	local hours = getComponent("Hours", 23)
	local minutes = getComponent("Minutes", 59)
	local seconds = getComponent("Seconds", 59)
	if days == nil or hours == nil or minutes == nil or seconds == nil then
		warn(string.format("[ChestSystem] Invalid UnlockTime components for chest type '%s'", tostring(chestType.TypeName)))
		return nil
	end

	return days * 86400 + hours * 3600 + minutes * 60 + seconds
end

local function addStatusGui(model, displayName)
	local root = getRoot(model)
	if not root then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ChestStatus"
	billboard.Size = UDim2.fromScale(3, 0.7)
	billboard.StudsOffset = Settings.StatusOffset
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = Settings.StatusMaxDistance
	billboard.Parent = root

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.Arimo
	label.Text = displayName
	label.Parent = billboard

end

local function getSurfaceY(part)
	return part.Position.Y + part.Size.Y / 2
end

local function createFolders()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local chests = assets and assets:FindFirstChild("Chests")
	if not chests then
		error("[ChestSystem] ReplicatedStorage.Assets.Chests is missing")
	end


	for typeName, chestType in pairs(Settings.ChestTypes) do
		local template = chests:FindFirstChild(chestType.ModelName)
		local item = BuildItemConfig.get(chestType.BuildItemId)
		if not template or not template:IsA("Model") then
			warn(string.format("[ChestSystem] Missing build template '%s' for chest type '%s'", tostring(chestType.ModelName), typeName))
		elseif not item or item.template ~= chestType.ModelName then
			warn(string.format("[ChestSystem] BuildItemId for chest type '%s' must match its template", typeName))
		else
			local root = getRoot(template)
			if not root then
				warn(string.format("[ChestSystem] Template '%s' needs a BasePart named Root or a PrimaryPart", chestType.ModelName))
			else
				template.PrimaryPart = root
			end
		end
	end
end

local function placeModelOnSurface(model, surfacePosition, surfaceRotation, surfaceY)
	local originalPivot = model:GetPivot()
	local boundsCFrame, boundsSize = model:GetBoundingBox()
	local bottomOffset = originalPivot.Position.Y - (boundsCFrame.Position.Y - boundsSize.Y / 2)
	local pivotPosition = Vector3.new(surfacePosition.X, surfaceY + bottomOffset, surfacePosition.Z)
	model:PivotTo(CFrame.new(pivotPosition) * surfaceRotation * originalPivot.Rotation)
end


local function clearCarrier(model)
	local carrier = carriers[model]
	if not carrier then
		return
	end

	if carrier.deathConnection then
		carrier.deathConnection:Disconnect()
		carrier.deathConnection = nil
	end

	carrier.player:SetAttribute("CarryingChest", false)

	local humanoid = carrier.humanoid
	if humanoid and humanoid.Parent then
		humanoid.WalkSpeed = carrier.originalWalkSpeed
	end

	carriers[model] = nil
end

function ChestSystem.dropChest(model)
	local carrier = carriers[model]
	if not carrier then
		return
	end

	local root = getRoot(model)
	local weld = root and root:FindFirstChild("CarryWeld")
	if weld then
		weld:Destroy()
	end
	clearCarrier(model)

	if not root or not model.Parent then
		return
	end

	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	model:SetAttribute("State", "Available")
	model:SetAttribute("OwnerUserId", nil)
	local prompt = root:FindFirstChild("ChestPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ActionText = "Ramasser"
		prompt.Enabled = true
	end
	setStatusText(model, "Ramassez le coffre et apportez-le à votre terrain")
end

-- Spawn selection and shared world helpers
local function chooseWeighted(options, weightKey)
	local totalWeight = 0
	for _, option in ipairs(options) do
		local weight = option[weightKey]
		if typeof(weight) == "number" and weight > 0 then
			totalWeight += weight
		end
	end

	if totalWeight <= 0 then
		return nil
	end

	local roll = random:NextNumber(0, totalWeight)
	for _, option in ipairs(options) do
		local weight = option[weightKey]
		if typeof(weight) == "number" and weight > 0 then
			roll -= weight
			if roll <= 0 then
				return option
			end
		end
	end
	return options[#options]
end

local function getChestTypesInOrder()
	local typeNames = {}
	for typeName in pairs(Settings.ChestTypes) do
		table.insert(typeNames, typeName)
	end
	table.sort(typeNames)

	local chestTypes = {}
	for _, typeName in ipairs(typeNames) do
		local chestType = Settings.ChestTypes[typeName]
		chestType.TypeName = typeName
		table.insert(chestTypes, chestType)
	end
	return chestTypes
end

local function getSpawnSurface()
	local spawnPoint = Workspace:FindFirstChild(Settings.SpawnPointName)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	local surfaceY = 0

	if spawnPoint and spawnPoint:IsA("BasePart") then
		surfaceY = getSurfaceY(spawnPoint)
	elseif baseplate and baseplate:IsA("BasePart") then
		surfaceY = getSurfaceY(baseplate)
	end

	if spawnPoint and spawnPoint:IsA("BasePart") then
		return spawnPoint.Position, spawnPoint.CFrame.Rotation, surfaceY
	end
	if baseplate and baseplate:IsA("BasePart") then
		return baseplate.Position, baseplate.CFrame.Rotation, surfaceY
	end

	warn("[ChestSystem] No spawn point or Baseplate was found; spawning at the world origin")
	return Vector3.zero, CFrame.identity, surfaceY
end

local function getActiveTemplate(chestType)
	local template = ChestsFolder and ChestsFolder:FindFirstChild(chestType.ModelName)
	if not template or not template:IsA("Model") then
		warn(string.format("[ChestSystem] Cannot spawn '%s': model template '%s' is missing", chestType.TypeName, tostring(chestType.ModelName)))
		return nil
	end
	return template
end

local function getPlotForPlayer(player)
	return BuildPlacement.findPlot(player)
end

-- Reward and opening flow
local function findRewardTool(reward)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local tools = assets and assets:FindFirstChild("Tools")

	local tool = tools and tools:FindFirstChild(reward.Name)

	if not tool then
		tool = StarterPack:FindFirstChild(reward.Name)
	end

	if not tool then
		local rewardTools = ServerStorage:FindFirstChild("RewardTools")
		tool = rewardTools and rewardTools:FindFirstChild(reward.Name)
	end

	if tool and tool:IsA("Tool") then
		return tool
	end

	return nil
end

local function grantReward(player, reward)
	if reward.Kind ~= "Tool" then
		warn(string.format("[ChestSystem] Unsupported reward kind '%s'", tostring(reward.Kind)))
		return false
	end

	local tool = findRewardTool(reward)
	if not tool then
		warn(string.format("[ChestSystem] Reward tool '%s' was not found in StarterPack or ServerStorage.RewardTools", tostring(reward.Name)))
		return false
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		warn(string.format("[ChestSystem] Cannot grant '%s' to %s: Backpack is missing", reward.Name, player.Name))
		return false
	end

	local added, errorMessage = DataManager.AddWeapon(player, reward.Name, 1)
	if not added then
		warn(string.format("[ChestSystem] Cannot save weapon '%s' for %s: %s", tostring(reward.Name), player.Name, tostring(errorMessage)))
		return false
	end

	local grantedTool = tool:Clone()
	grantedTool:SetAttribute("PersistentInventoryWeapon", true)
	grantedTool.Parent = backpack
	return true
end


local function openChest(player, model, chestType)
	if model:GetAttribute("State") ~= "ReadyToOpen" then
		return
	end
	local character = player.Character
	local characterRoot = character and character:FindFirstChild("HumanoidRootPart")
	local chestRoot = getRoot(model)
	if not characterRoot or not chestRoot
		or (characterRoot.Position - chestRoot.Position).Magnitude > Settings.OpenDistance then
		return
	end
	local ownerUserId = model:GetAttribute("OwnerUserId")
	if ownerUserId and ownerUserId ~= 0 and ownerUserId ~= player.UserId then
		return
	end

	local root = getRoot(model)
	local prompt = root and root:FindFirstChild("ChestPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = false
	end
	model:SetAttribute("State", "Opening")
	setStatusText(model, "Ouverture...")
	ChestEffects:FireAllClients("Open", model)
	task.wait(Settings.OpenAnimationSeconds)

	local reward = chooseWeighted(chestType.Rewards, "Weight")
	if not reward then
		warn(string.format("[ChestSystem] Chest type '%s' has no valid weighted rewards", tostring(model:GetAttribute("ChestType"))))
		model:SetAttribute("State", "ReadyToOpen")
		if prompt and prompt.Parent then
			prompt.ActionText = "Réessayer"
			prompt.Enabled = true
		end
		setStatusText(model, "Reward impossible")
		return
	end

	local savedRecord
	local persistenceId = model:GetAttribute("PersistenceId")
	if persistenceId then
		local removed
		savedRecord, removed = removeSavedChestRecord(player, persistenceId)
		if not removed or not savedRecord then
			warn(string.format("[ChestSystem] Could not remove saved chest '%s' before opening", tostring(persistenceId)))
			model:SetAttribute("State", "ReadyToOpen")
			if prompt and prompt.Parent then
				prompt.ActionText = "Réessayer"
				prompt.Enabled = true
			end
			setStatusText(model, "Sauvegarde impossible")
			return
		end
	end

	if player.Parent ~= Players or not grantReward(player, reward) then
		if savedRecord then
			restoreSavedChestRecord(player, savedRecord)
		end
		model:SetAttribute("State", "ReadyToOpen")
		if prompt and prompt.Parent then
			prompt.ActionText = "Réessayer"
			prompt.Enabled = true
		end
		setStatusText(model, "Reward impossible")
		return
	end

	model:SetAttribute("State", "Opened")
	setStatusText(model, "Récompense : " .. (reward.DisplayName or reward.Name))
	ChestEffects:FireAllClients("Reveal", model, reward.Name, reward.DisplayName or reward.Name, reward.Rarity or "Common")
	task.delay(Settings.RevealDurationSeconds, function()
		if model.Parent then
			model:Destroy()
		end
	end)
end

local pickUpChest

local function createChestPrompt(model, chestType, actionText)
	local root = getRoot(model)
	if not root then
		return nil
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ChestPrompt"
	prompt.ActionText = actionText
	prompt.ObjectText = chestType.DisplayName or "Coffre"
	prompt.HoldDuration = Settings.PromptHoldDuration
	prompt.MaxActivationDistance = Settings.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	prompt.Triggered:Connect(function(player)
		local state = model:GetAttribute("State")
		if state == "Available" then
			pickUpChest(player, model)
		elseif state == "ReadyToOpen" then
			openChest(player, model, chestType)
		end
	end)
	return prompt
end

local function startUnlockCountdown(model, chestType, prompt)
	local durationSeconds = getUnlockDuration(chestType)
	if durationSeconds == nil then
		return false
	end

	local now = Workspace:GetServerTimeNow()
	local unlockAt = model:GetAttribute("UnlockAt")
	if typeof(unlockAt) ~= "number" or unlockAt ~= unlockAt or unlockAt == math.huge or unlockAt == -math.huge then
		unlockAt = now + durationSeconds
	end
	model:SetAttribute("UnlockAt", unlockAt)

	local remaining = math.max(0, math.ceil(unlockAt - now))
	if remaining <= 0 then
		model:SetAttribute("State", "ReadyToOpen")
		prompt.ActionText = "Ouvrir"
		prompt.Enabled = true
		setStatusText(model, "Ready !")
		return true
	end

	model:SetAttribute("State", "Unlocking")
	prompt.ActionText = "Verrouillé"
	prompt.Enabled = false
	setStatusText(model, formatTime(remaining))

	task.spawn(function()
		while model.Parent and model:GetAttribute("State") == "Unlocking" do
			local secondsRemaining = math.max(0, math.ceil(unlockAt - Workspace:GetServerTimeNow()))
			if secondsRemaining <= 0 then
				break
			end
			setStatusText(model, formatTime(secondsRemaining))
			task.wait(Settings.CountdownUpdateSeconds)
		end

		if model.Parent and model:GetAttribute("State") == "Unlocking" then
			model:SetAttribute("State", "ReadyToOpen")
			if prompt.Parent then
				prompt.ActionText = "Ouvrir"
				prompt.Enabled = true
			end
			setStatusText(model, "Ready !")
		end
	end)
	return true
end

-- Carry and build-system integration
function ChestSystem.ConvertCarriedChestToTool(player)
	if not DataManager.HasProfile(player) then
		warn(string.format("[ChestSystem] Cannot convert carried chest for %s: profile is unavailable", player.Name))
		return false
	end
	if ChestSystem.GetInventoryChestType(player) then
		warn(string.format("[ChestSystem] %s already has a chest in inventory", player.Name))
		return false
	end

	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		warn(string.format("[ChestSystem] Cannot convert carried chest for %s: Backpack is missing", player.Name))
		return false
	end

	for model, carrier in pairs(carriers) do
		if carrier.player == player and model:GetAttribute("State") == "Carried" then
			local root = getRoot(model)
			local chestTypeName = model:GetAttribute("ChestType")
			local chestType = typeof(chestTypeName) == "string" and Settings.ChestTypes[chestTypeName]
			if not root or not chestType then
				warn("[ChestSystem] Cannot convert carried chest: model or chest type is invalid")
				return false
			end
			local itemId = chestType.BuildItemId
			if not itemId or not BuildItemConfig.get(itemId) then
				warn(string.format("[ChestSystem] Build item '%s' is missing from the build system", tostring(itemId)))
				return false
			end
			local added, errorMessage = DataManager.AddChest(player, chestTypeName)
			if not added then
				warn(string.format("[ChestSystem] Cannot save chest for %s: %s", player.Name, tostring(errorMessage)))
				return false
			end

			local carryWeld = root:FindFirstChild("CarryWeld")
			if carryWeld then
				carryWeld:Destroy()
			end
			local prompt = root:FindFirstChild("ChestPrompt")
			if prompt then
				prompt:Destroy()
			end
			local statusGui = root:FindFirstChild("ChestStatus")
			if statusGui then
				statusGui:Destroy()
			end
			clearCarrier(model)

			local tool = Instance.new("Tool")
			tool.Name = "Coffre"
			tool.RequiresHandle = true
			tool.CanBeDropped = false
			tool.ToolTip = "Place le coffre sur ton terrain"
			tool:SetAttribute("BuildTool", true)
			tool:SetAttribute("ItemId", itemId)
			tool:SetAttribute("ChestType", chestTypeName)

			for _, child in ipairs(model:GetChildren()) do
				if child:IsA("BasePart") then
					child.Parent = tool
				else
					child:Destroy()
				end
			end

			root.Name = "Handle"
			for _, part in ipairs(tool:GetDescendants()) do
				if part:IsA("BasePart") then
					part.Anchored = false
					part.CanCollide = false
					part.CanTouch = false
					part.Massless = true
				end
			end

			tool.Parent = backpack
			model:Destroy()
			return true
		end
	end

	return false
end

function ChestSystem.RegisterPlacedChest(player, model)
	if not model or not model:IsA("Model") then
		return false
	end

	local plot = getPlotForPlayer(player)
	if not plot or not model:IsDescendantOf(plot) or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		return false
	end

	local chestTypeName = model:GetAttribute("ChestType") or "Wooden"
	local chestType = typeof(chestTypeName) == "string" and Settings.ChestTypes[chestTypeName]
	local root = getRoot(model)
	if not chestType or not root then
		warn(string.format("[ChestSystem] Cannot initialize placed chest '%s': type or root is invalid", model.Name))
		return false
	end
	
	local existingPrompt = root:FindFirstChild("ChestPrompt")
	if existingPrompt then
		existingPrompt:Destroy()
	end

	local existingStatus = root:FindFirstChild("ChestStatus")
	if existingStatus then
		existingStatus:Destroy()
	end
	addStatusGui(model, chestType.DisplayName or "Coffre")

	chestType.TypeName = chestTypeName
	model:SetAttribute("ChestType", chestTypeName)
	model:SetAttribute("OwnerUserId", player.UserId)
	local prompt = createChestPrompt(model, chestType, "Verrouillé")
	if not prompt or not startUnlockCountdown(model, chestType, prompt) then
		if prompt then
			prompt:Destroy()
		end
		return false
	end
	return true
end

function ChestSystem.SavePlacedChest(player, model, baseLocalPosition)
	if typeof(baseLocalPosition) ~= "Vector3" then
		warn(string.format("[ChestSystem] Cannot save placed chest for %s: position is invalid", player.Name))
		return false
	end

	local plot = getPlotForPlayer(player)
	local chestTypeName = model and model:GetAttribute("ChestType")
	if not plot or not model or not model:IsA("Model") or not model:IsDescendantOf(plot)
		or plot:GetAttribute("OwnerUserId") ~= player.UserId
		or not ChestSystem.HasChestInventory(player, chestTypeName) then
		warn(string.format("[ChestSystem] Refused to save placed chest for %s: ownership or inventory check failed", player.Name))
		return false
	end

	local unlockAt = model:GetAttribute("UnlockAt")
	if typeof(unlockAt) ~= "number" or unlockAt ~= unlockAt or unlockAt == math.huge or unlockAt == -math.huge then
		warn(string.format("[ChestSystem] Cannot save chest for %s: unlock timestamp is invalid", player.Name))
		return false
	end

	local saved, persistenceId = DataManager.CommitChestPlacement(player, chestTypeName, {
		X = baseLocalPosition.X,
		Z = baseLocalPosition.Z,
		UnlockAt = unlockAt,
	})
	if not saved then
		warn(string.format("[ChestSystem] Cannot save placed chest for %s: %s", player.Name, tostring(persistenceId)))
		return false
	end

	model:SetAttribute("PersistenceId", persistenceId)
	return true
end

function ChestSystem.RestorePlacedChests(player, plot)
	local records, dataError = DataManager.GetPlacedChests(player)
	plot = plot or getPlotForPlayer(player)
	if not records or not plot or plot:GetAttribute("OwnerUserId") ~= player.UserId then
		warn(string.format("[ChestSystem] Cannot restore placed chests for %s: %s", player.Name, tostring(dataError or "plot is unavailable")))
		return false
	end

	local base = plot:FindFirstChild("Base")
	local assets = plot:FindFirstChild("Assets")
	if not base or not base:IsA("BasePart") or not assets then
		warn(string.format("[ChestSystem] Cannot restore placed chests for %s: plot Base or Assets is missing", player.Name))
		return false
	end
	local existingIds = {}
	for _, asset in ipairs(assets:GetChildren()) do
		local id = asset:GetAttribute("PersistenceId")
		if type(id) == "string" then
			existingIds[id] = true
		end
	end

	local restored = 0
	for _, record in ipairs(records) do
		if type(record) ~= "table" or type(record.Id) ~= "string"
			or type(record.ChestType) ~= "string" or type(record.X) ~= "number" or type(record.Z) ~= "number"
			or record.X ~= record.X or record.Z ~= record.Z
			or math.abs(record.X) > base.Size.X / 2 or math.abs(record.Z) > base.Size.Z / 2 then
			warn(string.format("[ChestSystem] Skipped an invalid saved chest for %s", player.Name))
		elseif not existingIds[record.Id] then
			local chestType = Settings.ChestTypes[record.ChestType]
			local item = chestType and BuildItemConfig.get(chestType.BuildItemId)
			if not chestType or not item then
				warn(string.format("[ChestSystem] Cannot restore unknown chest type '%s'", record.ChestType))
			else
				local model = AssetBuilder.build(item)
				model:SetAttribute("ItemId", item.id)
				model:SetAttribute("ChestType", record.ChestType)
				model:SetAttribute("PersistenceId", record.Id)
				if typeof(record.UnlockAt) == "number" and record.UnlockAt == record.UnlockAt
					and record.UnlockAt ~= math.huge and record.UnlockAt ~= -math.huge then
					model:SetAttribute("UnlockAt", record.UnlockAt)
				end
				local worldPosition = base.CFrame:PointToWorldSpace(Vector3.new(record.X, 0, record.Z))
				local topY = base.Position.Y + base.Size.Y / 2
				model:PivotTo(CFrame.new(worldPosition.X, topY, worldPosition.Z))
				local boundsCFrame, boundsSize = model:GetBoundingBox()
				if BuildPlacement.overlapsAt(boundsCFrame.Position, boundsSize, assets) then
					warn(string.format("[ChestSystem] Saved chest '%s' overlaps another asset and was not restored", record.Id))
					model:Destroy()
				else
					model.Parent = assets
					if ChestSystem.RegisterPlacedChest(player, model) then
						if DataManager.UpdatePlacedChestUnlockAt(player, record.Id, model:GetAttribute("UnlockAt")) then
							existingIds[record.Id] = true
							restored += 1
						else
							model:Destroy()
							warn(string.format("[ChestSystem] Failed to update saved chest '%s'", record.Id))
						end
					else
						model:Destroy()
						warn(string.format("[ChestSystem] Failed to initialize saved chest '%s'", record.Id))
					end
				end
			end
		end
	end
	return restored
end

pickUpChest = function(player, model)
	if model:GetAttribute("State") ~= "Available" or player:GetAttribute("CarryingChest") == true then
		return
	end
	if not DataManager.HasProfile(player) then
		warn(string.format("[ChestSystem] %s cannot pick up a chest because profile data is unavailable", player.Name))
		return
	end
	if ChestSystem.GetInventoryChestType(player) then
		return
	end
	if not getPlotForPlayer(player) then
		warn(string.format("[ChestSystem] %s cannot pick up a chest because no plot is assigned", player.Name))
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local characterRoot = character and character:FindFirstChild("HumanoidRootPart")
	local chestRoot = getRoot(model)
	if not humanoid or humanoid.Health <= 0 or not characterRoot or not chestRoot then
		return
	end
	if (characterRoot.Position - chestRoot.Position).Magnitude > Settings.PickupDistance
		or not isPlayerInsideFightZone(player) then
		return
	end

	local prompt = chestRoot:FindFirstChild("ChestPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = false
	end

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.Massless = true
		end
	end

	chestRoot.CFrame = characterRoot.CFrame * CFrame.new(Settings.CarryOffset)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = characterRoot
	weld.Part1 = chestRoot
	weld.Parent = chestRoot
	
	player:SetAttribute("CarryingChest", true)
	model:SetAttribute("State", "Carried")
	local originalWalkSpeed = humanoid.WalkSpeed
	humanoid.WalkSpeed = 10
	setStatusText(model, "Bring it to your base")
	carriers[model] = {
		player = player,
		humanoid = humanoid,
		originalWalkSpeed = originalWalkSpeed,
		deathConnection = humanoid.Died:Connect(function()
			ChestSystem.dropChest(model)
		end),
	}
end


-- Spawn loop and player lifecycle



local function spawnChest(typeName)
	local chestType
	if typeName then
		chestType = Settings.ChestTypes[typeName]
		if not chestType then
			warn(string.format("[ChestSystem] Unknown chest type '%s'", tostring(typeName)))
			return nil
		end
		chestType.TypeName = typeName
	else
		chestType = chooseWeighted(getChestTypesInOrder(), "SpawnWeight")
	end

	if not chestType then
		warn("[ChestSystem] No chest type has a positive SpawnWeight")
		return nil
	end

	local template = getActiveTemplate(chestType)
	if not template then
		return nil
	end

	local model = template:Clone()
	model.Name = "Chest_" .. chestType.TypeName
	model.Parent = activeFolder
	local root = getRoot(model)
	if not root then
		model:Destroy()
		warn(string.format("[ChestSystem] Spawned chest '%s' has no root part", chestType.TypeName))
		return nil
	end

	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.Massless = true
			descendant.Anchored = descendant == root
		end
	end

	local spawnPosition, spawnRotation, spawnSurfaceY = getSpawnSurface()
	placeModelOnSurface(model, spawnPosition, spawnRotation, spawnSurfaceY)
	model:SetAttribute("ChestType", chestType.TypeName)
	model:SetAttribute("State", "Available")
	model:SetAttribute("OwnerUserId", nil)

	createChestPrompt(model, chestType, "Ramasser")
	addStatusGui(model, chestType.DisplayName or "Coffre")
	setStatusText(model, "Ramassez le coffre et apportez-le à votre terrain")
	return model
end

local function releasePlayer(player)
	player.Character:SetAttribute("InFightZone", true)
	for model, carrier in pairs(carriers) do
		if carrier.player == player then
			ChestSystem.dropChest(model)
		end
	end

end

function ChestSystem.SpawnChest(typeName)
	if not started then
		warn("[ChestSystem] Start must be called before spawning a chest")
		return nil
	end
	return spawnChest(typeName)
end

function ChestSystem.GetPlotForPlayer(player)
	return getPlotForPlayer(player)
end

function ChestSystem.Start()
	if started then
		return
	end
	


	started = true
	createFolders()

	fightZone.playerExited:Connect(function(player)
		player.Character:SetAttribute("InFightZone", false)
		if player:GetAttribute("CarryingChest") == true then
			ChestSystem.ConvertCarriedChestToTool(player)
		end
	end)
	Players.PlayerRemoving:Connect(releasePlayer)

	task.spawn(function()
		while started do
			task.wait(Settings.SpawnIntervalSeconds)
			if started then
				spawnChest()
			end
		end
	end)
end

return ChestSystem
