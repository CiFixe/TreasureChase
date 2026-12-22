local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fusion = require(ReplicatedStorage.Modules.Fusion)
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)

return {
	name = "Composant - Button",
	summary = "Bouton réutilisable : texte, couleur, taille, désactivé, rond.",
	use = "fusion",
	fusion = Fusion,
	controls = {
		Text = UILabs.String("Équiper"),
		TextSize = UILabs.Number(18, 10, 40, 1),
		Width = UILabs.Number(180, 44, 400, 1),
		Height = UILabs.Number(52, 44, 200, 1),
		Color = UILabs.RGBA(Theme.Colors.Accent),
		Disabled = UILabs.Boolean(false),
	},
	story = function(props)
		local scope, controls = props.scope, props.controls
		return scope:New "Frame" {
			BackgroundColor3 = Color3.fromRGB(38, 44, 60),
			Size = UDim2.fromScale(1, 1),
			[Fusion.Children] = Button(scope, {
				Text = controls.Text,
				TextSize = controls.TextSize,
				Color = scope:Computed(function(use)
					return use(controls.Color).Color
				end),
				Disabled = controls.Disabled,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = scope:Computed(function(use)
					return UDim2.fromOffset(use(controls.Width), use(controls.Height))
				end),
			}),
		}
	end,
}
