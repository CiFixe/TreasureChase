--// Sauvegarde des réglages d'interface (positions des contrôles tactiles) dans le profil du joueur,
--// via DataManager (ProfileStore). Aucune donnée n'est stockée ailleurs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local DataManager = require(ServerScriptService.Data.DataManager)
local EquipService = require(ServerScriptService.Modules.EquipService)
local UIControls = require(ReplicatedStorage.Lists.UIControls)

local UISettingsService = {}

local PROFILE_WAIT_TIMEOUT = 20
local SAVE_INTERVAL = 0.25

local lastSaveAt: {[Player]: number} = {}

local function waitForProfile(Player: Player): boolean
	local Deadline = os.clock() + PROFILE_WAIT_TIMEOUT
	while Player.Parent == Players and not DataManager.HasProfile(Player) and os.clock() < Deadline do
		task.wait(0.2)
	end
	return Player.Parent == Players and DataManager.HasProfile(Player)
end

function UISettingsService.Init()
	local RemoteEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("RemoteEvents")
	local LoadRemote = EquipService.GetOrCreateRemote(RemoteEvents, "RemoteFunction", UIControls.Remotes.SettingsLoad) :: RemoteFunction
	local SaveRemote = EquipService.GetOrCreateRemote(RemoteEvents, "RemoteEvent", UIControls.Remotes.SettingsSave) :: RemoteEvent

	LoadRemote.OnServerInvoke = function(Player: Player)
		if not waitForProfile(Player) then
			return nil
		end
		local Positions = DataManager.GetUIPositions(Player)
		return Positions
	end

	SaveRemote.OnServerEvent:Connect(function(Player: Player, Positions: any)
		local Now = os.clock()
		if Now - (lastSaveAt[Player] or 0) < SAVE_INTERVAL then
			return
		end
		lastSaveAt[Player] = Now

		if type(Positions) ~= "table" then
			return
		end
		local Ok, ErrorMessage = DataManager.SetUIPositions(Player, Positions)
		if not Ok then
			warn(string.format("[UISettings] Could not save positions for %s: %s", Player.Name, tostring(ErrorMessage)))
		end
	end)

	Players.PlayerRemoving:Connect(function(Player)
		lastSaveAt[Player] = nil
	end)
end

return UISettingsService
