local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fusion = require(ReplicatedStorage.Modules.Fusion)
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local Panel = require(ReplicatedStorage.Modules.UI.Components.Panel)

return {
	name = "Composant - Panel",
	summary = "Fenêtre modale : titre, taille, ouverture / fermeture.",
	use = "fusion",
	fusion = Fusion,
	controls = {
		Title = UILabs.String("Titre de la fenêtre"),
		Width = UILabs.Number(460, 200, 900, 1),
		Height = UILabs.Number(300, 160, 600, 1),
		Visible = UILabs.Boolean(true),
	},
	story = function(props)
		local scope, controls = props.scope, props.controls
		return scope:New "Frame" {
			BackgroundColor3 = Color3.fromRGB(38, 44, 60),
			Size = UDim2.fromScale(1, 1),
			[Fusion.Children] = Panel(scope, {
				Title = controls.Title,
				Visible = controls.Visible,
				Size = scope:Computed(function(use)
					return UDim2.fromOffset(use(controls.Width), use(controls.Height))
				end),
				OnClose = function()
					controls.Visible:set(false)
				end,
			}),
		}
	end,
}
