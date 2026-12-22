-- Hotbar compacte : 1 slot d'arme (une seule arme équipée) + les objets déjà gérés par le projet
-- (outils de construction, coffre...). Slots tactiles >= 44 px, défilement horizontal si trop d'objets.
-- Touches 1..9 sur PC : 1 = arme, 2..9 = objets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Control = require(ReplicatedStorage.Modules.UI.Components.Control)

local Children, OnEvent, peek = Fusion.Children, Fusion.OnEvent, Fusion.peek

local GAP = 6
local PADDING = 6

local NUMBER_KEYS = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
}

-- props : Name, Hint, Image (tous UsedAs<string>), Equipped (UsedAs<boolean>), Dim (UsedAs<boolean>),
--         Size (UsedAs<number>), LayoutOrder, OnClick
local function Slot(scope, props)
	local pressed = scope:Value(false)
	local equipped = props.Equipped
	local dim = props.Dim or false

	local scale = scope:Spring(
		scope:Computed(function(use)
			return if use(pressed) then 0.92 else 1
		end),
		40,
		0.8
	)

	return scope:New "TextButton" {
		Name = "Slot",
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = props.LayoutOrder or 0,
		Size = scope:Computed(function(use)
			local side = use(props.Size)
			return UDim2.fromOffset(side, side)
		end),
		BackgroundColor3 = scope:Computed(function(use)
			if use(equipped) then
				return Theme.Colors.PanelLight:Lerp(Theme.Colors.AccentWarm, 0.22)
			end
			return Theme.Colors.PanelLight
		end),
		[OnEvent "Activated"] = props.OnClick,
		[OnEvent "InputBegan"] = function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				pressed:set(true)
			end
		end,
		[OnEvent "InputEnded"] = function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				pressed:set(false)
			end
		end,
		[Children] = {
			scope:New "UICorner" { CornerRadius = UDim.new(0, 8) },
			scope:New "UIScale" { Scale = scale },
			scope:New "UIStroke" {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = scope:Computed(function(use)
					return if use(equipped) then Theme.Colors.AccentWarm else Theme.Colors.Stroke
				end),
				Thickness = scope:Computed(function(use)
					return if use(equipped) then 3 else Theme.StrokeThickness
				end),
			},
			-- Image de l'objet si le Tool en possède une (TextureId du projet)
			scope:New "ImageLabel" {
				Name = "Icon",
				BackgroundTransparency = 1,
				Image = props.Image or "",
				ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.08),
				Size = UDim2.fromScale(0.62, 0.55),
			},
			scope:New "TextLabel" {
				Name = "Hint",
				BackgroundTransparency = 1,
				Text = props.Hint or "",
				Font = Theme.Font,
				TextSize = 11,
				TextColor3 = Theme.Colors.TextDim,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(5, 2),
				Size = UDim2.fromOffset(18, 14),
			},
			scope:New "TextLabel" {
				Name = "Name",
				BackgroundTransparency = 1,
				Text = props.Name,
				Font = Theme.Font,
				TextSize = 11,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = scope:Computed(function(use)
					return if use(dim) then Theme.Colors.TextDim else Theme.Colors.Text
				end),
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 2, 1, -2),
				Size = UDim2.new(1, -4, 0, 16),
			},
		},
	}
end

return function(scope, ctx)
	local tools = ctx.Tools

	local slotCount = scope:Computed(function(use)
		return 1 + #use(tools.OtherTools)
	end)

	local size = scope:Computed(function(use)
		local side = use(ctx.SlotSize)
		local count = use(slotCount)
		local content = count * side + (count - 1) * GAP
		local maxWidth = math.max(side, use(ctx.ScreenSize).X * 0.5) -- au-delà : défilement horizontal
		return Vector2.new(math.min(content, maxWidth) + PADDING * 2, side + PADDING * 2)
	end)

	local function activateWeaponSlot()
		local weapon = peek(tools.CurrentWeapon)
		if weapon then
			ctx.Equip:ToggleWeapon(weapon.Name)
		else
			ctx:Open("Inventory") -- pas d'arme : on ouvre l'inventaire
		end
	end

	local weaponSlot = Slot(scope, {
		LayoutOrder = 0,
		Size = ctx.SlotSize,
		Hint = "1",
		Name = scope:Computed(function(use)
			local weapon = use(tools.CurrentWeapon)
			return if weapon then weapon.Name else "Aucune arme"
		end),
		Image = scope:Computed(function(use)
			local weapon = use(tools.CurrentWeapon)
			return if weapon then weapon.TextureId else ""
		end),
		Equipped = scope:Computed(function(use)
			return use(tools.EquippedWeaponName) ~= nil
		end),
		Dim = scope:Computed(function(use)
			return use(tools.CurrentWeapon) == nil
		end),
		OnClick = activateWeaponSlot,
	})

	local toolSlots = scope:ForValues(tools.OtherTools, function(use, innerScope, tool: Tool)
		local index = innerScope:Computed(function(use2)
			return table.find(use2(tools.OtherTools), tool) or 99
		end)
		return Slot(innerScope, {
			LayoutOrder = index,
			Size = ctx.SlotSize,
			Hint = innerScope:Computed(function(use2)
				return tostring(use2(index) + 1)
			end),
			Name = tool.Name,
			Image = tool.TextureId,
			Equipped = innerScope:Computed(function(use2)
				return use2(tools.EquippedTool) == tool
			end),
			OnClick = function()
				ctx.Equip:ToggleTool(tool)
			end,
		})
	end)

	-- Touches 1..9 (PC)
	table.insert(scope, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or peek(ctx.Layout.Customizing) then
			return
		end
		local number = NUMBER_KEYS[input.KeyCode]
		if not number then
			return
		end
		if number == 1 then
			activateWeaponSlot()
		else
			local tool = peek(tools.OtherTools)[number - 1]
			if tool then
				ctx.Equip:ToggleTool(tool)
			end
		end
	end))

	return Control(scope, ctx, {
		Id = "Hotbar",
		Size = size,
		Content = scope:New "Frame" {
			Name = "Bar",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Colors.Panel,
			BackgroundTransparency = 0.15,
			[Children] = {
				scope:New "UICorner" { CornerRadius = UDim.new(0, 12) },
				scope:New "UIStroke" {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = Theme.Colors.Stroke,
					Thickness = 1.5,
				},
				scope:New "ScrollingFrame" {
					Name = "Slots",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(PADDING, PADDING),
					Size = UDim2.new(1, -PADDING * 2, 1, -PADDING * 2),
					CanvasSize = UDim2.new(),
					AutomaticCanvasSize = Enum.AutomaticSize.X,
					ScrollingDirection = Enum.ScrollingDirection.X,
					ScrollBarThickness = 0,
					[Children] = {
						scope:New "UIListLayout" {
							FillDirection = Enum.FillDirection.Horizontal,
							SortOrder = Enum.SortOrder.LayoutOrder,
							Padding = UDim.new(0, GAP),
							VerticalAlignment = Enum.VerticalAlignment.Center,
						},
						weaponSlot,
						toolSlots,
					},
				},
			},
		},
	})
end
