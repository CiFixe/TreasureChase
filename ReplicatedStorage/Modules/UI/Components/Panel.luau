-- Fenêtre modale réutilisable : fond assombri (un tap à l'extérieur ferme), titre, bouton de fermeture,
-- zone de contenu. Props : Name, Title, Visible (UsedAs<boolean>), Size (UsedAs<UDim2>), OnClose, Content, Unit (UsedAs<number>)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)

local Children, OnEvent = Fusion.Children, Fusion.OnEvent

return function(scope, props)
	local unit = props.Unit or 1
	local headerHeight = scope:Computed(function(use)
		return math.max(44, math.round(48 * use(unit)))
	end)
	local visible = props.Visible

	local windowScale = scope:Spring(
		scope:Computed(function(use)
			return if use(visible) then 1 else 0.92
		end),
		35,
		0.9
	)

	local contentHolder = scope:New "Frame" {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = scope:Computed(function(use)
			return UDim2.fromOffset(0, use(headerHeight))
		end),
		Size = scope:Computed(function(use)
			return UDim2.new(1, 0, 1, -use(headerHeight))
		end),
		[Children] = props.Content,
	}

	local window = scope:New "Frame" {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = props.Size,
		BackgroundColor3 = Theme.Colors.Panel,
		Active = true, -- absorbe les touches : un tap dans la fenêtre ne ferme pas le fond
		[Children] = {
			scope:New "UICorner" { CornerRadius = UDim.new(0, 14) },
			scope:New "UIStroke" {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Colors.Accent,
				Thickness = 2,
				Transparency = 0.2,
			},
			scope:New "UIScale" { Scale = windowScale },

			-- Barre de titre
			scope:New "Frame" {
				Name = "Header",
				BackgroundColor3 = Theme.Colors.PanelDark,
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, use(headerHeight))
				end),
				[Children] = {
					scope:New "UICorner" { CornerRadius = UDim.new(0, 14) },
					scope:New "TextLabel" {
						Name = "Title",
						BackgroundTransparency = 1,
						Text = props.Title or "",
						Font = Theme.Font,
						TextColor3 = Theme.Colors.Text,
						TextSize = scope:Computed(function(use)
							return math.max(16, math.round(20 * use(unit)))
						end),
						TextXAlignment = Enum.TextXAlignment.Left,
						Position = UDim2.fromOffset(16, 0),
						Size = UDim2.new(1, -76, 1, 0),
					},
					Button(scope, {
						Name = "Close",
						Text = "X",
						TextSize = 18,
						Color = Theme.Colors.Danger,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -6, 0.5, 0),
						Size = scope:Computed(function(use)
							local side = math.max(40, use(headerHeight) - 8)
							return UDim2.fromOffset(side, side)
						end),
						OnClick = props.OnClose,
					}),
				},
			},
			contentHolder,
		},
	}

	return scope:New "TextButton" {
		Name = props.Name or "Panel",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Colors.Backdrop,
		BackgroundTransparency = 0.45,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Theme.Z.Panel,
		Visible = visible,
		[OnEvent "Activated"] = function()
			if props.OnClose then
				props.OnClose()
			end
		end,
		[Children] = window,
	}
end
