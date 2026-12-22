-- Contexte partagé par toutes les vues (jeu réel ET stories UI Labs) : échelle, tailles, fenêtre ouverte.
-- Les vues ne lisent que ce contexte : on peut donc les brancher sur de fausses données dans UI Labs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local peek = Fusion.peek

local Context = {}

-- props : Player?, ScreenSize (UsedAs<Vector2>), IsTouch (Value<boolean>), Layout, Tools, Equip, Emotes
function Context.new(scope, props)
	local ctx = {
		Player = props.Player,
		ScreenSize = props.ScreenSize,
		IsTouch = props.IsTouch,
		Layout = props.Layout,
		Tools = props.Tools,
		Equip = props.Equip,
		Emotes = props.Emotes,
		Panel = scope:Value(nil), -- "Inventory" | "Emotes" | "Settings" | nil : une seule fenêtre à la fois
	}

	-- Facteur d'échelle selon la plus petite dimension de l'écran (téléphone -> PC)
	ctx.Unit = scope:Computed(function(use)
		local size: Vector2 = use(ctx.ScreenSize)
		return math.clamp(math.min(size.X, size.Y) / 720, 0.62, 1.15)
	end)
	ctx.SlotSize = scope:Computed(function(use)
		return math.max(44, math.round(62 * use(ctx.Unit)))
	end)
	ctx.ButtonSize = scope:Computed(function(use)
		return math.max(48, math.round(56 * use(ctx.Unit)))
	end)

	function ctx:Open(name: string)
		if peek(self.Layout.Customizing) then
			return
		end
		self.Panel:set(name)
	end

	function ctx:Close()
		self.Panel:set(nil)
	end

	function ctx:Toggle(name: string)
		if peek(self.Panel) == name then
			self:Close()
		else
			self:Open(name)
		end
	end

	-- Entrer en personnalisation ferme les fenêtres
	scope:Observer(ctx.Layout.Customizing):onChange(function()
		if peek(ctx.Layout.Customizing) then
			ctx:Close()
		end
	end)

	-- Raccourcis clavier (PC) : I = inventaire, B = roue d'emotes (touches 1-9 gérées par la hotbar).
	-- La roue d'emotes ne s'ouvre qu'avec B (ou son bouton sur appareil tactile) ; B la referme.
	table.insert(scope, UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.I then
			ctx:Toggle("Inventory")
		elseif input.KeyCode == Enum.KeyCode.B then
			ctx:Toggle("Emotes")
		end
	end))

	return ctx
end

return Context
