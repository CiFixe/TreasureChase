--// Démarre les services serveur de l'interface (équipement d'une seule arme + sauvegarde des positions des contrôles)
local ServerScriptService = game:GetService("ServerScriptService")

local EquipService = require(ServerScriptService.Modules.EquipService)
local UISettingsService = require(ServerScriptService.Modules.UISettingsService)

EquipService.Init()
UISettingsService.Init()

print("[UI] services serveur prêts")
