-- Roue d'emotes : grands boutons ronds disposés en cercle, bouton central + tap sur le fond pour fermer.
-- Ouverture : bouton « Emotes » (déplaçable) ou touche B sur PC.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)

local Children, OnEvent, peek = Fusion.Children, Fusion.OnEvent, Fusion.peek

return function(scope, ctx)
	local emotes = ctx.Emotes

	local isOpen = scope:Computed(function(use)
		return use(ctx.Panel) == "Emotes" and not use(ctx.Layout.Customizing)
	end)

	-- Relit la liste à chaque ouverture (le personnage / les assets ont pu changer)
	scope:Observer(isOpen):onChange(function()
		if peek(isOpen) then
			emotes:Refresh()
		end
	end)

	local slotSide = scope:Computed(function(use)
		return math.max(60, math.round(76 * use(ctx.Unit)))
	end)

	-- Le cercle doit tenir entièrement dans l'écran utilisable (portrait ou paysage)
	local radius = scope:Computed(function(use)
		local screen: Vector2 = use(ctx.ScreenSize)
		local side = use(slotSide)
		return math.clamp(math.min(screen.X, screen.Y) * 0.5 - side * 0.5 - 12, 70, 230)
	end)

	local slots = scope:ForValues(emotes.List, function(use, slotScope, emote)
		local position = slotScope:Computed(function(use2)
			local list = use2(emotes.List)
			local index = table.find(list, emote) or 1
			local angle = -math.pi / 2 + (index - 1) * (2 * math.pi / math.max(#list, 1))
			local r = use2(radius)
			return UDim2.new(0.5, math.round(math.cos(angle) * r), 0.5, math.round(math.sin(angle) * r))
		end)

		return Button(slotScope, {
			Name = "Emote_" .. emote.Id,
			Text = emote.Label,
			TextSize = slotScope:Computed(function(use2)
				return math.max(12, math.round(14 * use2(ctx.Unit)))
			end),
			Circle = true,
			Color = Theme.Colors.PanelLight,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = slotScope:Computed(function(use2)
				local side = use2(slotSide)
				return UDim2.fromOffset(side, side)
			end),
			OnClick = function()
				emotes:Play(emote)
				ctx:Close()
			end,
		})
	end)

	local emptyHint = scope:New "TextLabel" {
		Name = "Empty",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromOffset(260, 40),
		Text = "Aucune emote disponible",
		Font = Theme.Font,
		TextSize = 15,
		TextColor3 = Theme.Colors.TextDim,
		Visible = scope:Computed(function(use)
			return #use(emotes.List) == 0
		end),
	}

	return scope:New "TextButton" {
		Name = "EmoteWheel",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Colors.Backdrop,
		BackgroundTransparency = 0.5,
		Size = UDim2.fromScale(1, 1),
		ZIndex = Theme.Z.Wheel,
		Visible = isOpen,
		[OnEvent "Activated"] = function()
			ctx:Close()
		end,
		[Children] = {
			slots,
			emptyHint,
			Button(scope, {
				Name = "Center",
				Text = "Fermer",
				TextSize = scope:Computed(function(use)
					return math.max(12, math.round(14 * use(ctx.Unit)))
				end),
				Circle = true,
				Color = Theme.Colors.Danger,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = scope:Computed(function(use)
					local side = math.max(52, math.round(use(slotSide) * 0.85))
					return UDim2.fromOffset(side, side)
				end),
				OnClick = function()
					ctx:Close()
				end,
			}),
		},
	}
end
