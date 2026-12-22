-- Outils communs aux stories UI Labs : fabrique un contexte d'interface branché sur de FAUSSES données
-- (aucun serveur, aucun joueur requis). Les vues réelles sont affichées telles quelles.
--
-- Contrôles reconnus par StoryKit.Controls() : WeaponCount, ToolCount, Equipped, Touch, Customizing, Open

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fusion = require(ReplicatedStorage.Modules.Fusion)
local UILabs = require(ReplicatedStorage.Modules["ui-labs"])
local WeaponInfo = require(ReplicatedStorage.Lists.WeaponInfo)
local ControlLayout = require(ReplicatedStorage.Modules.UI.ControlLayout)
local Context = require(ReplicatedStorage.Modules.UI.Context)
local ToolsState = require(ReplicatedStorage.Modules.UI.Stores.ToolsState)

local Children, peek = Fusion.Children, Fusion.peek

local StoryKit = {}

-- Contrôles UI Labs communs (modifiables en direct dans le plugin)
function StoryKit.Controls(extra: { [string]: any }?)
	local controls = {
		WeaponCount = UILabs.Number(4, 0, 12, 1),
		ToolCount = UILabs.Number(3, 0, 10, 1),
		Equipped = UILabs.Choose({ "Aucun", "Arme", "Objet" }, 2),
		Touch = UILabs.Boolean(false),
		Customizing = UILabs.Boolean(false),
		Open = UILabs.Choose({ "Aucune", "Inventory", "Emotes", "Settings" }, 1),
	}
	for key, control in pairs(extra or {}) do
		controls[key] = control
	end
	return controls
end

local function weaponNames(): { string }
	local names = {}
	for name in pairs(WeaponInfo) do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

local function newTool(name: string): Tool
	local tool = Instance.new("Tool")
	tool.Name = name
	return tool
end

-- Construit { ctx, scope } à partir des props d'une story Fusion de UI Labs
function StoryKit.Build(props)
	local scope, controls, target = props.scope, props.controls, props.target

	-- Taille de l'écran simulé = taille de la zone de preview (suit le redimensionnement)
	local screenSize = scope:Value(target.AbsoluteSize)
	table.insert(scope, target:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		screenSize:set(target.AbsoluteSize)
	end))

	local layout = ControlLayout.new(scope, {
		ScreenSize = scope:Computed(function(use)
			local size: Vector2 = use(screenSize)
			return if size.X > 0 and size.Y > 0 then size else Vector2.new(1280, 720)
		end),
		Root = target,
		PlayerGui = nil,
		OnChanged = function() end, -- pas de sauvegarde dans UI Labs
	})

	local tools = ToolsState(scope, nil)

	-- Faux Tools : vraies armes de Lists/WeaponInfo + objets génériques, nombre réglable par contrôle
	local fakeTools = scope:Computed(function(use)
		local list = {}
		local names = weaponNames()
		for index = 1, math.min(use(controls.WeaponCount), #names) do
			table.insert(list, newTool(names[index]))
		end
		for index = 1, use(controls.ToolCount) do
			table.insert(list, newTool("Objet " .. index))
		end
		return list
	end)

	local function applyFakeTools()
		local list = peek(fakeTools)
		tools.Tools:set(list)
		local wanted = peek(controls.Equipped)
		local equipped = nil
		for _, tool in ipairs(list) do
			local isWeapon = WeaponInfo[tool.Name] ~= nil
			if (wanted == "Arme" and isWeapon) or (wanted == "Objet" and not isWeapon) then
				equipped = tool
				break
			end
		end
		tools.EquippedTool:set(equipped)
	end
	applyFakeTools()
	scope:Observer(fakeTools):onChange(applyFakeTools)
	scope:Observer(controls.Equipped):onChange(applyFakeTools)

	-- Faux contrôleur d'équipement : même règle « une seule chose en main », sans serveur
	local equip = {}
	function equip:ToggleWeapon(name: string)
		local current = peek(tools.EquippedTool)
		if current and current.Name == name then
			tools.EquippedTool:set(nil)
			return
		end
		for _, tool in ipairs(peek(tools.Tools)) do
			if tool.Name == name then
				tools.EquippedTool:set(tool)
				return
			end
		end
	end
	function equip:ToggleTool(tool: Tool)
		tools.EquippedTool:set(if peek(tools.EquippedTool) == tool then nil else tool)
	end

	-- Fausses emotes (les vraies viennent du projet ou de Roblox en jeu)
	local emotes = {
		List = scope:Value({
			{ Id = "wave", Label = "Salut" },
			{ Id = "point", Label = "Pointer" },
			{ Id = "cheer", Label = "Hourra" },
			{ Id = "laugh", Label = "Rire" },
			{ Id = "dance", Label = "Danse 1" },
			{ Id = "dance2", Label = "Danse 2" },
		}),
		Refresh = function() end,
		Play = function()
			return true
		end,
	}

	local isTouch = scope:Value(peek(controls.Touch))
	scope:Observer(controls.Touch):onChange(function()
		isTouch:set(peek(controls.Touch))
	end)

	local ctx = Context.new(scope, {
		Player = nil,
		ScreenSize = layout.ScreenSize,
		IsTouch = isTouch,
		Layout = layout,
		Tools = tools,
		Equip = equip,
		Emotes = emotes,
	})

	-- Contrôles -> état de l'UI
	local function syncControls()
		layout:SetCustomizing(peek(controls.Customizing))
		local open = peek(controls.Open)
		ctx.Panel:set(if open == "Aucune" or peek(controls.Customizing) then nil else open)
	end
	syncControls()
	scope:Observer(controls.Customizing):onChange(syncControls)
	scope:Observer(controls.Open):onChange(syncControls)

	return ctx
end

-- Conteneur plein écran pour les vues d'une story
function StoryKit.Screen(scope, children)
	return scope:New "Frame" {
		Name = "StoryScreen",
		BackgroundColor3 = Color3.fromRGB(38, 44, 60),
		Size = UDim2.fromScale(1, 1),
		[Children] = children,
	}
end

-- Story qui affiche TOUTES les vues de l'interface (comme en jeu) avec des contrôles par défaut différents.
-- info : { name, summary, controls = { surcharges des contrôles par défaut } }
function StoryKit.ViewStory(info)
	local Views = ReplicatedStorage.Modules.UI.Views
	local Hotbar = require(Views.Hotbar)
	local ActionButtons = require(Views.ActionButtons)
	local Inventory = require(Views.Inventory)
	local EmoteWheel = require(Views.EmoteWheel)
	local Settings = require(Views.Settings)

	return {
		name = info.name,
		summary = info.summary,
		use = "fusion",
		fusion = Fusion,
		controls = StoryKit.Controls(info.controls),
		story = function(props)
			local scope = props.scope
			local ctx = StoryKit.Build(props)
			local settings = Settings(scope, ctx)
			return StoryKit.Screen(scope, {
				settings.Overlay,
				Hotbar(scope, ctx),
				ActionButtons(scope, ctx),
				Inventory(scope, ctx),
				EmoteWheel(scope, ctx),
				settings.Panel,
			})
		end,
	}
end

return StoryKit
