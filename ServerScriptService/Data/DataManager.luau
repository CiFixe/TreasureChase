local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

--Modules
local ItemInfo = require(ReplicatedStorage.Lists.WeaponInfo)
local ChestInfo = require(ReplicatedStorage.Lists.ChestInfo)
local DataTemplate = require(ServerScriptService.Data.DataTemplate)
local UIControls = require(ReplicatedStorage.Lists.UIControls)
---Tables
local DataManager = {}
DataManager.Profiles = {}

local function getProfileData(Player : Player)
	local Profile = DataManager.Profiles[Player]
	if not Profile or type(Profile.Data) ~= "table" then
		return nil
	end
	return Profile.Data
end

local function isFiniteNumber(Value)
	return type(Value) == "number" and Value == Value and Value ~= math.huge and Value ~= -math.huge
end

local function normalizePlacedChestRecord(Record)
	if type(Record) ~= "table" or type(Record.Id) ~= "string" or Record.Id == ""
		or type(Record.ChestType) ~= "string" or not ChestInfo.ChestTypes[Record.ChestType]
		or not isFiniteNumber(Record.X) or not isFiniteNumber(Record.Z)
		or not isFiniteNumber(Record.UnlockAt) then
		return nil
	end
	return {
		Id = Record.Id,
		ChestType = Record.ChestType,
		X = Record.X,
		Z = Record.Z,
		UnlockAt = Record.UnlockAt,
	}
end

--LocalFunctions

----Functions
function DataManager.RemoveData (Player : Player)--La fonction sert à éffacer les data du joueur
	local Profile = DataManager.Profiles[Player]
	if not Profile then return end
	Profile.Data = DataTemplate
	print(Profile.Data)
end


function DataManager.AddItem(Player : Player, Item : string, Amount : number)--La fonction sert à ajouter des items au joueur
	local Profile = DataManager.Profiles[Player]
	if not Profile then return end
	
	if Profile.Data.Inventory[Item] ~= nil then --Si le joueur a des item du meme nom
		local ItemNumber : number = Profile.Data.Inventory[Item].Number
		local OldItemNumber = ItemNumber
		local Gived = math.clamp(ItemNumber + Amount, 0, ItemInfo[Item].MaxNumber)
		Profile.Data.Inventory[Item].Number = Gived
		print(Profile.Data)
		return string.format("%d %s successfully donated to %s", Gived - OldItemNumber, tostring(Item), Player.Name)
		
	else --Si le n'a pas item du meme nom
		local Gived = math.clamp(Amount, 0, ItemInfo[Item].MaxNumber)
		local NewItem = {}
		NewItem.Name = tostring(Item)
		NewItem.Number = Gived
		Profile.Data.Inventory[Item] = NewItem
		print(Profile.Data)
		return string.format("%d %s successfully donated to %s", Gived, tostring(Item), Player.Name)
		
	end
end

function DataManager.RemoveItem(Player : Player, Item : string, Amount : number, NegativeAccepted : boolean)--La fonction sert à enlever des items au joueur
	local Profile = DataManager.Profiles[Player]
	if not Profile then return end
	
	local ItemToRemove = Profile.Data.Inventory[Item]
	if ItemToRemove ~= nil then
		if ItemToRemove.Number - Amount < 0 and NegativeAccepted == false then-- Le joeur n'a pas assez d'items
			print(Profile.Data)
			return string.format("Need %d Item", ItemToRemove.Number - Amount)
		elseif ItemToRemove.Number - Amount <= 0 and NegativeAccepted == true then -- Le joueur n'a pas assez d'item mais la supression peut se faire
			local RemoveNumber = math.clamp(ItemToRemove.Number - Amount, 0, ItemInfo[Item].MaxNumber)
			ItemToRemove.Number = RemoveNumber
			if RemoveNumber == 0 then
				Profile.Data.Inventory[Item] = nil
			end
			print(Profile.Data)
			return string.format("%d %s have been successfully removed from %s's inventory", RemoveNumber, Item, Player.Name)
			
		else -- Le joueur a assez d'item pour les suprimer
			ItemToRemove.Number -= Amount
			if ItemToRemove.Number == 0 then
				table.remove(Profile.Inventory, ItemToRemove)
			end
			print(Profile.Data)
			return string.format("%d %s have been successfully removed from %s's inventory", Amount, Item, Player.Name)			
		end
	else
		print(Profile.Data)
		return string.format("Need %d Item", Amount)
	end
end


function DataManager.HasProfile(Player : Player)
	return getProfileData(Player) ~= nil
end

function DataManager.AddWeapon(Player : Player, Weapon : string, Amount : number?)
	Amount = Amount or 1
	if type(Weapon) ~= "string" or not ItemInfo[Weapon] then
		return false, string.format("Unknown weapon '%s'", tostring(Weapon))
	end
	if not isFiniteNumber(Amount) or Amount <= 0 or Amount % 1 ~= 0 then
		return false, "Amount must be a positive whole number"
	end
	local Result, ErrorMessage = DataManager.AddItem(Player, Weapon, Amount)
	if not Result then
		return false, ErrorMessage or "Weapon could not be saved"
	end
	return true, Result
end

function DataManager.GetWeaponInventory(Player : Player)
	local Data = getProfileData(Player)
	if not Data then
		return nil, "Profile data is unavailable"
	end

	local Inventory = Data.Inventory
	if type(Inventory) ~= "table" then
		return nil, "Player inventory data is invalid"
	end

	local Weapons = {}
	for WeaponName, Entry in pairs(Inventory) do
		if type(WeaponName) == "string" and ItemInfo[WeaponName] and type(Entry) == "table"
			and isFiniteNumber(Entry.Number) and Entry.Number > 0 and Entry.Number % 1 == 0 then
			table.insert(Weapons, {
				Name = WeaponName,
				Number = math.floor(Entry.Number),
			})
		end
	end
	table.sort(Weapons, function(Left, Right)
		return Left.Name < Right.Name
	end)
	return Weapons
end

--Réglages de l'interface (positions des contrôles personnalisables)
local function normalizeUIPositions(Positions)
	local Result = {}
	if type(Positions) ~= "table" then
		return Result
	end
	for ControlId in pairs(UIControls.Controls) do
		local Position = Positions[ControlId]
		if type(Position) == "table" and isFiniteNumber(Position.X) and isFiniteNumber(Position.Y)
			and Position.X >= 0 and Position.X <= 1 and Position.Y >= 0 and Position.Y <= 1 then
			Result[ControlId] = {X = Position.X, Y = Position.Y}
		end
	end
	return Result
end

function DataManager.GetUIPositions(Player : Player)
	local Data = getProfileData(Player)
	if not Data then
		return nil, "Profile data is unavailable"
	end
	local Settings = Data.UISettings
	return normalizeUIPositions(type(Settings) == "table" and Settings.Positions or nil)
end

function DataManager.SetUIPositions(Player : Player, Positions)
	local Data = getProfileData(Player)
	if not Data then
		return false, "Profile data is unavailable"
	end
	if type(Positions) ~= "table" then
		return false, "Positions must be a table"
	end
	if type(Data.UISettings) ~= "table" then
		Data.UISettings = {}
	end
	Data.UISettings.Positions = normalizeUIPositions(Positions) -- les ids inconnus et valeurs invalides sont ignorés
	return true
end

function DataManager.AddChest(Player : Player, ChestTypeName : string)
	local Data = getProfileData(Player)
	if not Data then
		return false, "Profile data is unavailable"
	end
	if type(ChestTypeName) ~= "string" or not ChestInfo.ChestTypes[ChestTypeName] then
		return false, string.format("Unknown chest type '%s'", tostring(ChestTypeName))
	end
	if type(Data.Inventory) ~= "table" then
		Data.Inventory = {}
	end
	local CurrentChest = Data.Inventory.Chest
	if type(CurrentChest) == "table" and type(CurrentChest.Number) == "number" and CurrentChest.Number > 0 then
		return false, "Player already has a chest"
	end
	Data.Inventory.Chest = {
		Name = "Chest",
		Number = 1,
		ChestType = ChestTypeName,
	}
	return true
end

function DataManager.GetChestType(Player : Player)
	local Data = getProfileData(Player)
	local Inventory = Data and Data.Inventory
	local Chest = type(Inventory) == "table" and Inventory.Chest
	if type(Chest) ~= "table" or type(Chest.Number) ~= "number" or Chest.Number < 1
		or type(Chest.ChestType) ~= "string" or not ChestInfo.ChestTypes[Chest.ChestType] then
		return nil
	end
	return Chest.ChestType
end

function DataManager.CommitChestPlacement(Player : Player, ChestTypeName : string, Record)
	local Data = getProfileData(Player)
	if not Data then
		return false, "Profile data is unavailable"
	end
	if type(ChestTypeName) ~= "string" or not ChestInfo.ChestTypes[ChestTypeName]
		or type(Record) ~= "table" or not isFiniteNumber(Record.X)
		or not isFiniteNumber(Record.Z) or not isFiniteNumber(Record.UnlockAt) then
		return false, "Placed chest record is invalid"
	end
	if DataManager.GetChestType(Player) ~= ChestTypeName then
		return false, "Chest inventory does not match the placed chest"
	end
	if type(Data.PlacedChests) ~= "table" then
		Data.PlacedChests = {}
	end

	local PersistenceId = HttpService:GenerateGUID(false)
	local SavedRecord = {
		Id = PersistenceId,
		ChestType = ChestTypeName,
		X = Record.X,
		Z = Record.Z,
		UnlockAt = Record.UnlockAt,
	}
	table.insert(Data.PlacedChests, SavedRecord)
	Data.Inventory.Chest = nil
	return true, PersistenceId
end

function DataManager.GetPlacedChests(Player : Player)
	local Data = getProfileData(Player)
	if not Data then
		return nil, "Profile data is unavailable"
	end
	if type(Data.PlacedChests) ~= "table" then
		return nil, "Placed chest data is invalid"
	end

	local Records = {}
	for _, Record in ipairs(Data.PlacedChests) do
		local NormalizedRecord = normalizePlacedChestRecord(Record)
		if NormalizedRecord then
			table.insert(Records, NormalizedRecord)
		else
			warn(string.format("[DataManager] Skipped an invalid saved chest for %s", Player.Name))
		end
	end
	return Records
end

function DataManager.RemovePlacedChest(Player : Player, PersistenceId : string)
	local Data = getProfileData(Player)
	if not Data then
		return nil, false, "Profile data is unavailable"
	end
	if type(Data.PlacedChests) ~= "table" then
		return nil, false, "Placed chest data is invalid"
	end
	for Index, Record in ipairs(Data.PlacedChests) do
		if type(Record) == "table" and Record.Id == PersistenceId then
			return table.remove(Data.PlacedChests, Index), true
		end
	end
	return nil, false
end

function DataManager.RestorePlacedChest(Player : Player, Record)
	local Data = getProfileData(Player)
	local SavedRecord = normalizePlacedChestRecord(Record)
	if not Data then
		return false, "Profile data is unavailable"
	end
	if not SavedRecord then
		return false, "Placed chest record is invalid"
	end
	if type(Data.PlacedChests) ~= "table" then
		Data.PlacedChests = {}
	end
	for _, ExistingRecord in ipairs(Data.PlacedChests) do
		if type(ExistingRecord) == "table" and ExistingRecord.Id == SavedRecord.Id then
			return false, "Placed chest ID already exists"
		end
	end
	table.insert(Data.PlacedChests, SavedRecord)
	return true
end

function DataManager.UpdatePlacedChestUnlockAt(Player : Player, PersistenceId : string, UnlockAt : number)
	local Data = getProfileData(Player)
	if not Data or not isFiniteNumber(UnlockAt) or type(Data.PlacedChests) ~= "table" then
		return false
	end
	for _, Record in ipairs(Data.PlacedChests) do
		if type(Record) == "table" and Record.Id == PersistenceId then
			Record.UnlockAt = UnlockAt
			return true
		end
	end
	return false
end

return DataManager
