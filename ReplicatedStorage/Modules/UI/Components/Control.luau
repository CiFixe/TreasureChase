-- Conteneur d'un contrôle personnalisable : se positionne via ControlLayout et, en mode personnalisation,
-- affiche un calque de déplacement (le contenu devient inerte pour éviter les actions accidentelles).
-- Props : Id (voir Lists/UIControls), Size (UsedAs<Vector2> pixels), Visible (UsedAs<boolean>), Content (enfants)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local UIControls = require(ReplicatedStorage.Lists.UIControls)

local Children, OnEvent = Fusion.Children, Fusion.OnEvent

return function(scope, ctx, props)
	local layout = ctx.Layout
	local id: string = props.Id
	layout:RegisterSize(id, props.Size)

	local label = UIControls.Controls[id].Label
	local customizing = layout.Customizing
	local invalid = layout.DragInvalid[id]
	local dragging = scope:Computed(function(use)
		return use(layout.DragCenters[id]) ~= nil
	end)

	local overlayColor = scope:Computed(function(use)
		return if use(invalid) then Theme.Colors.Danger else Theme.Colors.Accent
	end)

	local overlay = scope:New "TextButton" {
		Name = "DragOverlay",
		Text = "",
		AutoButtonColor = false,
		Active = true, -- absorbe les touches : ni attaque ni clic sur le contenu pendant la personnalisation
		Visible = customizing,
		BackgroundColor3 = overlayColor,
		BackgroundTransparency = scope:Computed(function(use)
			return if use(dragging) then 0.55 else 0.78
		end),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 50,
		[OnEvent "InputBegan"] = function(input: InputObject)
			layout:BeginDrag(id, input)
		end,
		[Children] = {
			scope:New "UICorner" { CornerRadius = Theme.CornerRadius },
			scope:New "UIStroke" {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = overlayColor,
				Thickness = 3,
			},
			scope:New "TextLabel" {
				Name = "Label",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(1, 1),
				Text = label,
				Font = Theme.Font,
				TextColor3 = Theme.Colors.Text,
				TextSize = 13,
				TextWrapped = true,
				TextStrokeTransparency = 0.4,
				ZIndex = 51,
			},
		},
	}

	local children = {}
	if props.Content then
		table.insert(children, props.Content)
	end
	table.insert(children, overlay)

	return scope:New "Frame" {
		Name = id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = Theme.Z.Controls,
		Size = scope:Computed(function(use)
			local size: Vector2 = use(props.Size)
			return UDim2.fromOffset(size.X, size.Y)
		end),
		Position = scope:Computed(function(use)
			local center: Vector2 = layout:CenterPx(use, id)
			return UDim2.fromOffset(center.X, center.Y)
		end),
		Visible = if props.Visible == nil then true else props.Visible,
		[Children] = children,
	}
end
