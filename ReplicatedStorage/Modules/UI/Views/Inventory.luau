-- Inventaire des armes : grille de cartes (tap = sélection) + panneau de détails avec le bouton Équiper / Déséquiper.
-- Une seule arme peut être équipée : équiper une arme range l'actuelle (règle appliquée par EquipService côté serveur).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Panel = require(ReplicatedStorage.Modules.UI.Components.Panel)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)

local Children, OnEvent, peek = Fusion.Children, Fusion.OnEvent, Fusion.peek

local function Label(scope, props)
	return scope:New "TextLabel" {
		Name = props.Name or "Label",
		BackgroundTransparency = 1,
		Text = props.Text,
		Font = props.Font or Theme.Font,
		TextSize = props.TextSize,
		TextColor3 = props.Color or Theme.Colors.Text,
		TextXAlignment = props.XAlignment or Enum.TextXAlignment.Left,
		TextYAlignment = props.YAlignment or Enum.TextYAlignment.Center,
		TextWrapped = true,
		TextTruncate = props.Truncate or Enum.TextTruncate.None,
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		Position = props.Position or UDim2.new(),
		Size = props.Size or UDim2.new(1, 0, 0, 20),
		LayoutOrder = props.LayoutOrder or 0,
		Visible = if props.Visible == nil then true else props.Visible,
		ZIndex = props.ZIndex or 1,
	}
end

return function(scope, ctx)
	local tools = ctx.Tools

	local selectedEntry = scope:Computed(function(use)
		local map = use(tools.WeaponByName)
		local selected = use(tools.SelectedWeapon)
		if selected and map[selected] then
			return map[selected]
		end
		return use(tools.CurrentWeapon)
	end)

	local isOpen = scope:Computed(function(use)
		return use(ctx.Panel) == "Inventory" and not use(ctx.Layout.Customizing)
	end)

	local cardSide = scope:Computed(function(use)
		return math.max(84, math.round(92 * use(ctx.Unit)))
	end)

	local hasWeapons = scope:Computed(function(use)
		return #use(tools.WeaponNames) > 0
	end)

	--// Carte d'arme --------------------------------------------------------------------------
	local cards = scope:ForValues(tools.WeaponNames, function(use, cardScope, name: string)
		local entry = cardScope:Computed(function(use2)
			return use2(tools.WeaponByName)[name]
		end)
		local equipped = cardScope:Computed(function(use2)
			local e = use2(entry)
			return e ~= nil and e.Equipped
		end)
		local selected = cardScope:Computed(function(use2)
			local e = use2(selectedEntry)
			return e ~= nil and e.Name == name
		end)

		return cardScope:New "TextButton" {
			Name = "Card_" .. name,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = cardScope:Computed(function(use2)
				if use2(equipped) then
					return Theme.Colors.PanelLight:Lerp(Theme.Colors.AccentWarm, 0.22)
				end
				return Theme.Colors.PanelLight
			end),
			[OnEvent "Activated"] = function()
				tools.SelectedWeapon:set(name)
			end,
			[Children] = {
				cardScope:New "UICorner" { CornerRadius = UDim.new(0, 10) },
				cardScope:New "UIStroke" {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = cardScope:Computed(function(use2)
						if use2(equipped) then
							return Theme.Colors.AccentWarm
						elseif use2(selected) then
							return Theme.Colors.Accent
						end
						return Theme.Colors.Stroke
					end),
					Thickness = cardScope:Computed(function(use2)
						return if use2(equipped) or use2(selected) then 3 else Theme.StrokeThickness
					end),
				},
				cardScope:New "ImageLabel" {
					Name = "Icon",
					BackgroundTransparency = 1,
					Image = cardScope:Computed(function(use2)
						local e = use2(entry)
						return if e then e.TextureId else ""
					end),
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromScale(0.5, 0.1),
					Size = UDim2.fromScale(0.6, 0.5),
				},
				Label(cardScope, {
					Name = "Name",
					Text = name,
					TextSize = 13,
					XAlignment = Enum.TextXAlignment.Center,
					Truncate = Enum.TextTruncate.AtEnd,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -4),
					Size = UDim2.new(1, -8, 0, 18),
				}),
				Label(cardScope, {
					Name = "Count",
					Text = cardScope:Computed(function(use2)
						local e = use2(entry)
						return if e and e.Count > 1 then "x" .. e.Count else ""
					end),
					TextSize = 13,
					Color = Theme.Colors.Accent,
					XAlignment = Enum.TextXAlignment.Right,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -6, 0, 4),
					Size = UDim2.fromOffset(34, 16),
				}),
				Label(cardScope, {
					Name = "EquippedBadge",
					Text = "ÉQUIPÉE",
					TextSize = 10,
					Color = Theme.Colors.AccentWarm,
					Visible = equipped,
					Position = UDim2.fromOffset(6, 4),
					Size = UDim2.new(1, -40, 0, 14),
				}),
			},
		}
	end)

	--// Colonne de gauche : grille --------------------------------------------------------------
	local grid = scope:New "ScrollingFrame" {
		Name = "Grid",
		BackgroundColor3 = Theme.Colors.PanelDark,
		BackgroundTransparency = 0.2,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(0.58, -15, 1, -20),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.Colors.Accent,
		[Children] = {
			scope:New "UICorner" { CornerRadius = UDim.new(0, 10) },
			scope:New "UIPadding" {
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
			},
			scope:New "UIGridLayout" {
				SortOrder = Enum.SortOrder.Name,
				CellPadding = UDim2.fromOffset(8, 8),
				CellSize = scope:Computed(function(use)
					local side = use(cardSide)
					return UDim2.fromOffset(side, math.round(side * 1.08))
				end),
			},
			cards,
		},
	}

	local emptyLabel = Label(scope, {
		Name = "Empty",
		Text = "Aucune arme possédée.\nOuvre un coffre pour en obtenir une !",
		TextSize = 15,
		Color = Theme.Colors.TextDim,
		XAlignment = Enum.TextXAlignment.Center,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.29, 0, 0.5, 0),
		Size = UDim2.new(0.5, 0, 0, 60),
		Visible = scope:Computed(function(use)
			return not use(hasWeapons)
		end),
	})

	--// Colonne de droite : détails -------------------------------------------------------------
	local textSize = scope:Computed(function(use)
		return math.max(13, math.round(15 * use(ctx.Unit)))
	end)

	local details = scope:New "Frame" {
		Name = "Details",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.new(0.42, -10, 1, -20),
		[Children] = {
			scope:New "UIListLayout" {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			},
			Label(scope, {
				Name = "WeaponName",
				LayoutOrder = 1,
				TextSize = scope:Computed(function(use)
					return math.max(18, math.round(22 * use(ctx.Unit)))
				end),
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e then e.Name else "Aucune arme"
				end),
				Size = UDim2.new(1, 0, 0, 28),
			}),
			Label(scope, {
				Name = "Status",
				LayoutOrder = 2,
				TextSize = textSize,
				Color = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e and e.Equipped then Theme.Colors.AccentWarm else Theme.Colors.TextDim
				end),
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					if not e then
						return "Sélectionne une arme"
					end
					return if e.Equipped then "ÉQUIPÉE" else "Dans l'inventaire"
				end),
			}),
			Label(scope, {
				Name = "Damage",
				LayoutOrder = 3,
				TextSize = textSize,
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e and e.Info then "Dégâts : " .. tostring(e.Info.Dammages) else ""
				end),
			}),
			Label(scope, {
				Name = "Type",
				LayoutOrder = 4,
				TextSize = textSize,
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e and e.Info and e.Info.Type then "Type : " .. table.concat(e.Info.Type, " / ") else ""
				end),
			}),
			Label(scope, {
				Name = "Quantity",
				LayoutOrder = 5,
				TextSize = textSize,
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e then "Quantité : " .. e.Count else ""
				end),
			}),
			Label(scope, {
				Name = "Rule",
				LayoutOrder = 6,
				TextSize = 12,
				Color = Theme.Colors.TextDim,
				Font = Theme.FontMedium,
				Text = "Une seule arme équipée à la fois : en équiper une range l'actuelle.",
				YAlignment = Enum.TextYAlignment.Top,
				Size = UDim2.new(1, 0, 0, 44),
			}),
			Button(scope, {
				Name = "EquipButton",
				LayoutOrder = 7,
				Size = scope:Computed(function(use)
					return UDim2.new(1, 0, 0, math.max(48, math.round(52 * use(ctx.Unit))))
				end),
				TextSize = scope:Computed(function(use)
					return math.max(15, math.round(17 * use(ctx.Unit)))
				end),
				Color = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e and e.Equipped then Theme.Colors.PanelLight else Theme.Colors.Accent:Lerp(Theme.Colors.PanelDark, 0.35)
				end),
				Disabled = scope:Computed(function(use)
					return use(selectedEntry) == nil
				end),
				Text = scope:Computed(function(use)
					local e = use(selectedEntry)
					return if e and e.Equipped then "Déséquiper" else "Équiper"
				end),
				OnClick = function()
					local e = peek(selectedEntry)
					if e then
						ctx.Equip:ToggleWeapon(e.Name)
					end
				end,
			}),
		},
	}

	return Panel(scope, {
		Name = "InventoryPanel",
		Title = "Inventaire - Armes",
		Visible = isOpen,
		Unit = ctx.Unit,
		Size = scope:Computed(function(use)
			local screen: Vector2 = use(ctx.ScreenSize)
			return UDim2.fromOffset(math.min(screen.X * 0.92, 780), math.min(screen.Y * 0.88, 470))
		end),
		OnClose = function()
			ctx:Close()
		end,
		Content = { grid, emptyLabel, details },
	})
end
