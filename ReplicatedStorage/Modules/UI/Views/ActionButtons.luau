-- Boutons d'action déplaçables : Inventaire, Emotes, et Blocage (tactile uniquement).
-- Le bouton de blocage remplace le bouton ContextActionService : il passe par CombatBridge ->
-- CombatFramework.local (même chemin que la touche F), donc le serveur voit exactement la même requête.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local Theme = require(ReplicatedStorage.Modules.UI.Theme)
local Control = require(ReplicatedStorage.Modules.UI.Components.Control)
local Button = require(ReplicatedStorage.Modules.UI.Components.Button)
local CombatBridge = require(ReplicatedStorage.Modules.UI.CombatBridge)

local Children, OnEvent, peek = Fusion.Children, Fusion.OnEvent, Fusion.peek

local function isPointerStart(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

-- Bouton rectangulaire (inventaire / emotes)
-- Pastille de touche (PC) : « B » = emotes, « I » = inventaire
local function KeyBadge(scope, ctx, key: string)
	return scope:New "Frame" {
		Name = "KeyBadge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Theme.Colors.AccentWarm,
		ZIndex = 10,
		Visible = scope:Computed(function(use)
			return not use(ctx.IsTouch) -- sur tactile il n'y a pas de clavier
		end),
		[Children] = {
			scope:New "UICorner" { CornerRadius = UDim.new(0, 6) },
			scope:New "UIStroke" {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Colors.PanelDark,
				Thickness = 2,
			},
			scope:New "TextLabel" {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Text = key,
				Font = Theme.Font,
				TextSize = 16,
				TextColor3 = Theme.Colors.PanelDark,
				ZIndex = 11,
			},
		},
	}
end

-- touchOnly : sur PC le bouton n'est qu'un indicateur (la fenêtre s'ouvre uniquement avec la touche)
local function PanelButton(scope, ctx, id: string, text: string, panelName: string, key: string, touchOnly: boolean?)
	local size = scope:Computed(function(use)
		local side = use(ctx.ButtonSize)
		return Vector2.new(side * 1.3, side)
	end)

	return Control(scope, ctx, {
		Id = id,
		Size = size,
		Content = Button(scope, {
			Name = id .. "Button",
			Text = text,
			TextSize = scope:Computed(function(use)
				return math.max(12, math.round(14 * use(ctx.Unit)))
			end),
			Size = UDim2.fromScale(1, 1),
			Color = scope:Computed(function(use)
				return if use(ctx.Panel) == panelName then Theme.Colors.Accent:Lerp(Theme.Colors.PanelDark, 0.55) else Theme.Colors.Panel
			end),
			OnClick = function()
				if touchOnly and not peek(ctx.IsTouch) then
					return
				end
				ctx:Toggle(panelName)
			end,
			Content = KeyBadge(scope, ctx, key),
		}),
	})
end

-- Bouton de blocage tactile (maintenir = bloquer)
local function BlockButton(scope, ctx)
	local pressed = scope:Value(false)
	local hasWeapon = scope:Computed(function(use)
		return use(ctx.Tools.EquippedWeaponName) ~= nil
	end)

	local function setPressed(value: boolean)
		if peek(pressed) == value then
			return
		end
		pressed:set(value)
		CombatBridge.BlockInput:Fire(value)
	end

	-- Si l'arme est rangée ou si on passe en personnalisation pendant l'appui : on relâche proprement
	scope:Observer(hasWeapon):onChange(function()
		if not peek(hasWeapon) then
			setPressed(false)
		end
	end)
	scope:Observer(ctx.Layout.Customizing):onChange(function()
		if peek(ctx.Layout.Customizing) then
			setPressed(false)
		end
	end)

	local size = scope:Computed(function(use)
		local side = math.round(use(ctx.ButtonSize) * 1.25)
		return Vector2.new(side, side)
	end)

	return Control(scope, ctx, {
		Id = "Block",
		Size = size,
		-- Visible seulement sur appareil tactile avec une arme en main (ou pour être placé en personnalisation)
		Visible = scope:Computed(function(use)
			return use(ctx.IsTouch) and (use(hasWeapon) or use(ctx.Layout.Customizing))
		end),
		Content = scope:New "TextButton" {
			Name = "BlockButton",
			AutoButtonColor = false,
			Text = "BLOQUER",
			Font = Theme.Font,
			TextSize = scope:Computed(function(use)
				return math.max(12, math.round(13 * use(ctx.Unit)))
			end),
			TextColor3 = Theme.Colors.Text,
			TextWrapped = true,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = scope:Computed(function(use)
				return if use(pressed) then Theme.Colors.Accent:Lerp(Theme.Colors.PanelDark, 0.35) else Theme.Colors.Panel
			end),
			[OnEvent "InputBegan"] = function(input: InputObject)
				if isPointerStart(input) and not peek(ctx.Layout.Customizing) then
					setPressed(true)
				end
			end,
			[OnEvent "InputEnded"] = function(input: InputObject)
				if isPointerStart(input) then
					setPressed(false)
				end
			end,
			[Children] = {
				scope:New "UICorner" { CornerRadius = UDim.new(0.5, 0) },
				scope:New "UIStroke" {
					ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					Color = Theme.Colors.Accent,
					Thickness = 2.5,
				},
			},
		},
	})
end

return function(scope, ctx)
	return {
		PanelButton(scope, ctx, "Inventory", "Armes", "Inventory", "I", false),
		PanelButton(scope, ctx, "Emotes", "Emotes", "Emotes", "B", true),
		BlockButton(scope, ctx),
	}
end
