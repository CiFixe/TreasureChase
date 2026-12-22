-- Liste partagée (client + serveur) des contrôles de l'interface déplaçables et des remotes de l'UI.
-- Position par défaut : centre du contrôle, en proportion (0..1) de l'écran utilisable.
-- Le serveur s'en sert pour valider les positions reçues avant de les sauvegarder.

return {
	Remotes = {
		EquipWeapon = "EquipWeapon", -- RemoteEvent  Client -> Serveur : équiper / déséquiper une arme
		SettingsLoad = "UISettingsLoad", -- RemoteFunction Client -> Serveur : lire les positions sauvegardées
		SettingsSave = "UISettingsSave", -- RemoteEvent  Client -> Serveur : sauvegarder les positions
	},

	-- Ordre d'affichage dans l'UI de personnalisation
	Order = { "Hotbar", "Inventory", "Emotes", "Block" },

	Controls = {
		Hotbar = {
			Label = "Hotbar",
			Default = { X = 0.5, Y = 0.92 },
		},
		Inventory = {
			Label = "Inventaire",
			Default = { X = 0.93, Y = 0.18 },
		},
		Emotes = {
			Label = "Emotes",
			Default = { X = 0.93, Y = 0.32 },
		},
		Block = {
			Label = "Blocage",
			Default = { X = 0.84, Y = 0.46 },
			TouchOnly = true, -- bouton d'action tactile (remplace le bouton ContextActionService)
		},
	},
}
