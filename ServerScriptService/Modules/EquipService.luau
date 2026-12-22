--// Équipement d'armes côté serveur : UNE seule arme équipée à la fois.
--// - Le client demande « équipe l'arme X » via un RemoteEvent ; le serveur vérifie que le joueur la possède
--//   (DataManager.GetWeaponInventory = source de vérité) puis utilise Humanoid:EquipTool.
--// - Un garde-fou surveille le personnage : si une deuxième arme se retrouve dans le Character
--//   (commande admin, autre script...), les autres armes repartent dans le Backpack.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataManager = require(ServerScriptService.Data.DataManager)
local WeaponInfo = require(ReplicatedStorage.Lists.WeaponInfo)
local UIControls = require(ReplicatedStorage.Lists.UIControls)

local EquipService = {}

local REQUEST_INTERVAL = 0.15 -- secondes minimum entre deux demandes d'un même joueur

local lastRequestAt: {[Player]: number} = {}
local characterConnections: {[Player]: {RBXScriptConnection}} = {}

local function isWeaponTool(Instance_: Instance): boolean
	return Instance_:IsA("Tool") and WeaponInfo[Instance_.Name] ~= nil
end

local function getOrCreateRemote(Folder: Instance, ClassName: string, Name: string): Instance
	local Existing = Folder:FindFirstChild(Name)
	if Existing and Existing:IsA(ClassName) then
		return Existing
	end
	if Existing then
		Existing:Destroy()
	end
	local Remote = Instance.new(ClassName)
	Remote.Name = Name
	Remote.Parent = Folder
	return Remote
end

local function playerOwnsWeapon(Player: Player, WeaponName: string): boolean
	local Inventory = DataManager.GetWeaponInventory(Player)
	if not Inventory then
		return false
	end
	for _, Entry in ipairs(Inventory) do
		if Entry.Name == WeaponName then
			return true
		end
	end
	return false
end

local function findWeaponTool(Player: Player, WeaponName: string): Tool?
	local Character = Player.Character
	local Backpack = Player:FindFirstChildOfClass("Backpack")
	-- On préfère l'exemplaire déjà en main, puis celui du Backpack
	for _, Container in ipairs({Character, Backpack}) do
		if Container then
			for _, Child in ipairs(Container:GetChildren()) do
				if Child:IsA("Tool") and Child.Name == WeaponName then
					return Child
				end
			end
		end
	end
	return nil
end

--// Demande du client : WeaponName = nom de l'arme, ou nil / "" pour tout déséquiper
local function onEquipRequest(Player: Player, WeaponName: any)
	local Now = os.clock()
	if Now - (lastRequestAt[Player] or 0) < REQUEST_INTERVAL then
		return
	end
	lastRequestAt[Player] = Now

	if WeaponName ~= nil and type(WeaponName) ~= "string" then
		return
	end

	local Character = Player.Character
	local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
	if not Humanoid or Humanoid.Health <= 0 then
		return
	end

	if WeaponName == nil or WeaponName == "" then
		Humanoid:UnequipTools()
		return
	end

	if not WeaponInfo[WeaponName] or not playerOwnsWeapon(Player, WeaponName) then
		return
	end

	local Tool = findWeaponTool(Player, WeaponName)
	if not Tool then
		return
	end
	if Tool.Parent == Character then
		return -- déjà équipée
	end

	Humanoid:EquipTool(Tool) -- déséquipe automatiquement l'outil précédent
end

--// Garde-fou : une seule arme dans le Character
local function enforceSingleWeapon(Player: Player, Character: Model, NewTool: Instance)
	if not isWeaponTool(NewTool) then
		return
	end
	local Backpack = Player:FindFirstChildOfClass("Backpack")
	if not Backpack then
		return
	end
	for _, Child in ipairs(Character:GetChildren()) do
		if Child ~= NewTool and isWeaponTool(Child) then
			Child.Parent = Backpack
		end
	end
end

local function disconnectCharacter(Player: Player)
	local Connections = characterConnections[Player]
	if Connections then
		for _, Connection in ipairs(Connections) do
			Connection:Disconnect()
		end
		characterConnections[Player] = nil
	end
end

local function watchCharacter(Player: Player, Character: Model)
	disconnectCharacter(Player)
	characterConnections[Player] = {
		Character.ChildAdded:Connect(function(Child)
			enforceSingleWeapon(Player, Character, Child)
		end),
	}
end

function EquipService.Init()
	local Events = ReplicatedStorage:WaitForChild("Events")
	local RemoteEvents = Events:WaitForChild("RemoteEvents")
	local EquipRemote = getOrCreateRemote(RemoteEvents, "RemoteEvent", UIControls.Remotes.EquipWeapon) :: RemoteEvent
	EquipRemote.OnServerEvent:Connect(onEquipRequest)

	local function setupPlayer(Player: Player)
		Player.CharacterAdded:Connect(function(Character)
			watchCharacter(Player, Character)
		end)
		if Player.Character then
			watchCharacter(Player, Player.Character)
		end
	end

	Players.PlayerAdded:Connect(setupPlayer)
	for _, Player in ipairs(Players:GetPlayers()) do
		setupPlayer(Player)
	end

	Players.PlayerRemoving:Connect(function(Player)
		disconnectCharacter(Player)
		lastRequestAt[Player] = nil
	end)
end

EquipService.GetOrCreateRemote = getOrCreateRemote

return EquipService
