--// Roblox Services
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

--// Module Requirements
local ProfileStore = require(ServerScriptService.Modules.DataModules.ProfileStore)
local DataTemplate = require(script.Parent.DataTemplate)
local DataManager = require(script.Parent.DataManager)

--Sépare les data de roblox studio et de roblox pour éviter de tout casser
local function GetStoreName()
	return RunService:IsStudio() and "Test" or "Live"
end



--// Primary Variables
local PlayerStore = ProfileStore.New(GetStoreName(), DataTemplate)

--// Secondary Variables

--// Remotes

--// Setting Variables

--// Table Variables

--// -------------------------------------------------------

--// Local Functions


local function PlayerAdded(Player : Player)
	print(Player.Name)
	
	local Profile = PlayerStore:StartSessionAsync(`{"Player_" ..Player.UserId}`, {
		Cancel = function()
			return Player.Parent ~= Players
		end,
	})
	
	if Profile ~= nil then
		Profile:AddUserId(Player.UserId) -- GDPR compliance
		Profile:Reconcile() -- Fill in missing variables from PROFILE_TEMPLATE (optional)
		
		Profile.OnSessionEnd:Connect(function()
			DataManager.Profiles[Player] = nil
			Player:Kick("Data Session end - Please Rejoin")
		end)
		
		if Player.Parent == Players then
			DataManager.Profiles[Player] = Profile
			print(DataManager.Profiles[Player])
		else
			Profile:EndSession()
		end
		
	else
		print(Profile)
		warn("ProfileExisting")
		Player:Kick("DataError : Data dosent load corectly please rejoin.If issue persiste please, contact us with discord")
	end
	
end

--// Connection Functions

for _, Player in Players:GetPlayers() do
	task.spawn(PlayerAdded(Player))
end

Players.PlayerAdded:Connect(PlayerAdded)

Players.PlayerRemoving:Connect(function(Player)
	local Profile = DataManager.Profiles[Player]
	if not Profile then return end
	Profile:EndSession()
	DataManager.Profiles[Player] = nil
end)


--New Profile Store

