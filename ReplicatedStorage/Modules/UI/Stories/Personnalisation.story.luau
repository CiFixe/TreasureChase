local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local StoryKit = require(ReplicatedStorage.Modules.UI.Stories.StoryKit)

return StoryKit.ViewStory({
	name = "Personnalisation des contrôles",
	summary = "Mode déplacement : glisse la hotbar et les boutons. (Zones joystick/saut : estimées sur appareil tactile réel.)",
	controls = {
		Touch = UILabs.Boolean(true),
		Customizing = UILabs.Boolean(true),
	},
})
