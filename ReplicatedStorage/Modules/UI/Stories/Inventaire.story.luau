local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local StoryKit = require(ReplicatedStorage.Modules.UI.Stories.StoryKit)

return StoryKit.ViewStory({
	name = "Inventaire",
	summary = "Grille d'armes, détails et bouton Équiper / Déséquiper.",
	controls = { Open = UILabs.Choose({ "Aucune", "Inventory", "Emotes", "Settings" }, 2) },
})
