local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StoryKit = require(ReplicatedStorage.Modules.UI.Stories.StoryKit)

return StoryKit.ViewStory({
	name = "Hotbar",
	summary = "Slot d'arme unique + objets. Règle le nombre d'armes / d'objets et ce qui est équipé.",
})
