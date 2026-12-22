-- Réglages de l'interface (ouverts depuis l'icône TopbarPlus) + bandeau du mode personnalisation.
--  * Mode normal : fenêtre « Interface & contrôles » avec Personnaliser / Réinitialiser.
--  * Mode personnalisation : voile sombre, contrôles entourés (cyan), zones interdites en rouge
--    (joystick / saut natifs) et bandeau en haut avec Réinitialiser / Terminer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Panel = require(ReplicatedStorage.Modules.UI.Components.Panel)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)

local Children = Fusion.Children

local function Text(scope, props)
	return scope:New "TextLabel" {
		Name = props.Name,
		BackgroundTransparency = 1,
		Text = props.Text,
		Font = props.Font or Theme.FontMedium,
		TextSize = props.TextSize,
		TextColor3 = props.Color or Theme.Colors.TextDim,
		TextWrapped = true,
		TextXAlignment = props.XAlignment or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = props.LayoutOrder or 0,
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
	}
end

-- Retourne { Panel, Overlay } : fenêtre de réglages + couches du mode personnalisation
return function(scope, ctx)
	local layout = ctx.Layout

	local isOpen = scope:Computed(function(use)
		return use(ctx.Panel) == "Settings" and not use(layout.Customizing)
	end)

	local buttonHeight = scope:Computed(function(use)
		return math.max(48, math.round(52 * use(ctx.Unit)))
	end)
	local textSize = scope:Computed(function(use)
		return math.max(14, math.round(16 * use(ctx.Unit)))
	end)

	local settingsPanel = Panel(scope, {
		Name = "SettingsPanel",
		Title = "Interface & contrôles",
		Visible = isOpen,
		Unit = ctx.Unit,
		Size = scope:Computed(function(use)
			local screen: Vector2 = use(ctx.ScreenSize)
			return UDim2.fromOffset(math.min(screen.X * 0.92, 460), math.min(screen.Y * 0.88, 380))
		end),
		OnClose = function()
			ctx:Close()
		end,
		Content = scope:New "Frame" {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			[Children] = {
				scope:New "UIPadding" {
					PaddingTop = UDim.new(0, 12),
					PaddingBottom = UDim.new(0, 12),
					PaddingLeft = UDim.new(0, 14),
					PaddingRight = UDim.new(0, 14),
				},
				scope:New "UIListLayout" {
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 10),
				},
				Text(scope, {
					Name = "Info",
					LayoutOrder = 1,
					TextSize = textSize,
					Text = "Déplace la hotbar et les boutons où tu veux. Les positions sont sauvegardées pour tes prochaines parties.",
					Size = UDim2.new(1, 0, 0, 60),
				}),
				Button(scope, {
					Name = "Customize",
					LayoutOrder = 2,
					Text = "Personnaliser les contrôles",
					TextSize = textSize,
					Color = Theme.Colors.Accent:Lerp(Theme.Colors.PanelDark, 0.35),
					Size = scope:Computed(function(use)
						return UDim2.new(1, 0, 0, use(buttonHeight))
					end),
					OnClick = function()
						ctx:Close()
						layout:SetCustomizing(true)
					end,
				}),
				Button(scope, {
					Name = "Reset",
					LayoutOrder = 3,
					Text = "Réinitialiser les positions",
					TextSize = textSize,
					Color = Theme.Colors.PanelLight,
					Size = scope:Computed(function(use)
						return UDim2.new(1, 0, 0, use(buttonHeight))
					end),
					OnClick = function()
						layout:ResetAll()
					end,
				}),
				Text(scope, {
					Name = "Shortcuts",
					LayoutOrder = 4,
					TextSize = 12,
					Text = "PC : touches 1-9 = hotbar, I = inventaire, B = emotes.",
					Size = UDim2.new(1, 0, 0, 20),
				}),
			},
		},
	})

	--// Couches du mode personnalisation -------------------------------------------------------
	local dim = scope:New "Frame" {
		Name = "CustomizeDim",
		BackgroundColor3 = Theme.Colors.Backdrop,
		BackgroundTransparency = 0.6,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Theme.Z.Dim,
		Visible = layout.Customizing,
		Active = true, -- le toucher ne traverse pas vers le gameplay (pas d'attaque involontaire)
	}

	-- Zones interdites : commandes natives Roblox (joystick, saut)
	local zones = scope:ForValues(layout.Forbidden, function(use, zoneScope, zone)
		return zoneScope:New "Frame" {
			Name = "ForbiddenZone",
			BackgroundColor3 = Theme.Colors.Danger,
			BackgroundTransparency = 0.78,
			Position = UDim2.fromOffset(zone.X, zone.Y),
			Size = UDim2.fromOffset(zone.W, zone.H),
			[Children] = {
				zoneScope:New "UICorner" { CornerRadius = UDim.new(0, 12) },
				zoneScope:New "UIStroke" {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = Theme.Colors.Danger,
					Thickness = 2,
					Transparency = 0.3,
				},
			},
		}
	end)
	local zonesHolder = scope:New "Frame" {
		Name = "ForbiddenZones",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Theme.Z.Zones,
		Visible = layout.Customizing,
		[Children] = zones,
	}

	local banner = scope:New "Frame" {
		Name = "CustomizeBanner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = scope:Computed(function(use)
			local screen: Vector2 = use(ctx.ScreenSize)
			return UDim2.fromOffset(math.min(screen.X * 0.9, 600), use(buttonHeight) + 80)
		end),
		BackgroundColor3 = Theme.Colors.Panel,
		ZIndex = Theme.Z.Banner,
		Visible = layout.Customizing,
		Active = true,
		[Children] = {
			scope:New "UICorner" { CornerRadius = UDim.new(0, 12) },
			scope:New "UIStroke" {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Colors.AccentWarm,
				Thickness = 3,
			},
			scope:New "TextLabel" {
				Name = "Title",
				BackgroundTransparency = 1,
				Text = "MODE PERSONNALISATION",
				Font = Theme.Font,
				TextSize = 16,
				TextColor3 = Theme.Colors.AccentWarm,
				Position = UDim2.fromOffset(12, 6),
				Size = UDim2.new(1, -24, 0, 20),
				TextXAlignment = Enum.TextXAlignment.Left,
			},
			scope:New "TextLabel" {
				Name = "Hint",
				BackgroundTransparency = 1,
				Text = "Glisse les contrôles pour les déplacer. Les zones rouges (joystick, saut) sont interdites.",
				Font = Theme.FontMedium,
				TextSize = 12,
				TextColor3 = Theme.Colors.TextDim,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Position = UDim2.fromOffset(12, 28),
				Size = UDim2.new(1, -24, 0, 30),
			},
			Button(scope, {
				Name = "Reset",
				Text = "Réinitialiser",
				TextSize = 15,
				Color = Theme.Colors.PanelLight,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 12, 1, -8),
				Size = scope:Computed(function(use)
					return UDim2.new(0.5, -18, 0, use(buttonHeight) - 4)
				end),
				OnClick = function()
					layout:ResetAll()
				end,
			}),
			Button(scope, {
				Name = "Done",
				Text = "Terminer",
				TextSize = 15,
				Color = Theme.Colors.Success:Lerp(Theme.Colors.PanelDark, 0.45),
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, -12, 1, -8),
				Size = scope:Computed(function(use)
					return UDim2.new(0.5, -18, 0, use(buttonHeight) - 4)
				end),
				OnClick = function()
					layout:SetCustomizing(false)
				end,
			}),
		},
	}

	return {
		Panel = settingsPanel,
		Overlay = { dim, zonesHolder, banner },
	}
end
