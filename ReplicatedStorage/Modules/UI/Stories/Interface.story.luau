local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StoryKit = require(ReplicatedStorage.Modules.UI.Stories.StoryKit)

return StoryKit.ViewStory({
	name = "Interface complète",
	summary = "Hotbar, boutons, inventaire, emotes et réglages comme en jeu (fausses données). Essaie I, B et 1-9.",
})
