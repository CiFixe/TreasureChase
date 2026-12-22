-- Bouton Fusion réutilisable (zone tactile confortable, retour visuel à l'appui).
-- Props : Name, Text, TextSize, Size, Position, AnchorPoint, LayoutOrder, ZIndex, Visible,
--         Color (UsedAs<Color3>), Disabled (UsedAs<boolean>), OnClick, Content (liste d'enfants), Circle (bool)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)

local Children, OnEvent, peek = Fusion.Children, Fusion.OnEvent, Fusion.peek

local function isPointerStart(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

return function(scope, props)
	local pressed = scope:Value(false)
	local color = props.Color or Theme.Colors.PanelLight
	local disabled = props.Disabled or false

	local background = scope:Computed(function(use)
		if use(disabled) then
			return Theme.Colors.Disabled
		end
		local base: Color3 = use(color)
		if use(pressed) then
			return base:Lerp(Color3.new(0, 0, 0), 0.3)
		end
		return base
	end)

	local scale = scope:Spring(
		scope:Computed(function(use)
			return if use(pressed) and not use(disabled) then 0.94 else 1
		end),
		40,
		0.8
	)

	local children = {
		scope:New "UICorner" {
			CornerRadius = if props.Circle then UDim.new(0.5, 0) else Theme.CornerRadius,
		},
		scope:New "UIStroke" {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = scope:Computed(function(use)
				return if use(disabled) then Theme.Colors.Stroke else Theme.Colors.Accent
			end),
			Thickness = Theme.StrokeThickness,
			Transparency = 0.35,
		},
		scope:New "UIScale" {
			Scale = scale,
		},
	}
	if props.Content then
		table.insert(children, props.Content)
	end

	return scope:New "TextButton" {
		Name = props.Name or "Button",
		AutoButtonColor = false,
		Text = props.Text or "",
		Font = Theme.Font,
		TextColor3 = Theme.Colors.Text,
		TextSize = props.TextSize or 16,
		TextWrapped = true,
		BackgroundColor3 = background,
		Size = props.Size or UDim2.fromOffset(120, 48),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		ZIndex = props.ZIndex or 1,
		Visible = if props.Visible == nil then true else props.Visible,

		[OnEvent "Activated"] = function()
			if not peek(disabled) and props.OnClick then
				props.OnClick()
			end
		end,
		[OnEvent "InputBegan"] = function(input: InputObject)
			if isPointerStart(input) then
				pressed:set(true)
			end
		end,
		[OnEvent "InputEnded"] = function(input: InputObject)
			if isPointerStart(input) then
				pressed:set(false)
			end
		end,

		[Children] = children,
	}
end
