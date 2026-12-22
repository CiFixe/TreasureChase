local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local StoryKit = require(ReplicatedStorage.Modules.UI.Stories.StoryKit)

return StoryKit.ViewStory({
	name = "Roue d'emotes",
	summary = "S'ouvre avec la touche B (bouton sur tactile). Indicateur B sur le bouton Emotes quand Touch est désactivé.",
	controls = { Open = UILabs.Choose({ "Aucune", "Inventory", "Emotes", "Settings" }, 3) },
})
