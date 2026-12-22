--// Interface de jeu (Fusion 0.3) : hotbar, inventaire d'armes, roue d'emotes, réglages et personnalisation
--// des contrôles tactiles. Les données viennent des systèmes existants (Backpack/Character synchronisés
--// par le serveur depuis DataManager) ; ce script ne crée aucune seconde source de vérité.

--// Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

--// Modules
local Modules = ReplicatedStorage:WaitForChild("Modules")
local Fusion = require(Modules:WaitForChild("Fusion"))
local Icon = require(Modules:WaitForChild("Icon")) -- TopbarPlus v3.5.0 (déjà dans le projet)
local UIControls = require(ReplicatedStorage:WaitForChild("Lists"):WaitForChild("UIControls"))

local UI = Modules:WaitForChild("UI")
local ControlLayout = require(UI:WaitForChild("ControlLayout"))
local ToolsState = require(UI:WaitForChild("Stores"):WaitForChild("ToolsState"))
local EquipController = require(UI:WaitForChild("Controllers"):WaitForChild("EquipController"))
local EmoteController = require(UI:WaitForChild("Controllers"):WaitForChild("EmoteController"))
local HotbarView = require(UI:WaitForChild("Views"):WaitForChild("Hotbar"))
local ActionButtonsView = require(UI:WaitForChild("Views"):WaitForChild("ActionButtons"))
local InventoryView = require(UI:WaitForChild("Views"):WaitForChild("Inventory"))
local EmoteWheelView = require(UI:WaitForChild("Views"):WaitForChild("EmoteWheel"))
local SettingsView = require(UI:WaitForChild("Views"):WaitForChild("Settings"))

local Children, Out, peek = Fusion.Children, Fusion.Out, Fusion.peek

--// Joueur
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--// Remotes (créés par les services serveur de l'UI : EquipService / UISettingsService)
local remoteEvents = ReplicatedStorage:WaitForChild("Events"):WaitForChild("RemoteEvents")
local equipRemote = remoteEvents:WaitForChild(UIControls.Remotes.EquipWeapon, 30)
local loadRemote = remoteEvents:WaitForChild(UIControls.Remotes.SettingsLoad, 30)
local saveRemote = remoteEvents:WaitForChild(UIControls.Remotes.SettingsSave, 30)
if not (equipRemote and loadRemote and saveRemote) then
	warn("[UI] Remotes du serveur introuvables : vérifie que ServerScriptService/Misc/UIServices est bien lancé")
end

--// Scope Fusion : tout ce qui est créé ici (instances, connexions) est nettoyé ensemble
local scope = Fusion.scoped(Fusion)

local rawScreenSize = scope:Value(Vector2.new(1280, 720))
local screenSize = scope:Computed(function(use)
	local size: Vector2 = use(rawScreenSize)
	if size.X <= 0 or size.Y <= 0 then
		return Vector2.new(1280, 720)
	end
	return size
end)

-- Racine : ScreenGui dans la zone sûre (sous la topbar, hors encoche). Les enfants sont ajoutés plus bas.
local root = scope:New "ScreenGui" {
	Name = "GameUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	[Out "AbsoluteSize"] = rawScreenSize,
	Parent = playerGui,
}

--// Sauvegarde des positions (debounce ; le serveur valide puis stocke dans le profil)
local saveToken = 0
local localChanged = false -- l'utilisateur a bougé quelque chose avant la fin du chargement
local layout

local function sendPositions()
	if saveRemote and layout then
		saveRemote:FireServer(peek(layout.Saved))
	end
end

local function queueSave()
	localChanged = true
	saveToken += 1
	local token = saveToken
	task.delay(0.5, function()
		if token == saveToken then
			sendPositions()
		end
	end)
end

local function flushSave()
	if not localChanged then
		return
	end
	saveToken += 1 -- annule l'envoi différé
	sendPositions()
	task.delay(0.35, sendPositions) -- renvoi idempotent si le serveur a limité le premier envoi
end

--// Contexte partagé par les vues
layout = ControlLayout.new(scope, {
	ScreenSize = screenSize,
	Root = root,
	PlayerGui = playerGui,
	OnChanged = queueSave,
})

local tools = ToolsState(scope, player)

local ctx = {
	Player = player,
	ScreenSize = screenSize,
	IsTouch = scope:Value(UserInputService.TouchEnabled),
	Panel = scope:Value(nil), -- "Inventory" | "Emotes" | "Settings" | nil : une seule fenêtre à la fois
	Layout = layout,
	Tools = tools,
	Equip = EquipController.new(player, tools, equipRemote),
	Emotes = EmoteController.new(scope, player),
}

-- Facteur d'échelle selon la plus petite dimension de l'écran (téléphone -> PC)
ctx.Unit = scope:Computed(function(use)
	local size: Vector2 = use(screenSize)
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

-- Entrer en personnalisation ferme les fenêtres ; en sortir envoie les positions au serveur
scope:Observer(layout.Customizing):onChange(function()
	if peek(layout.Customizing) then
		ctx:Close()
	else
		flushSave()
	end
end)

--// Construction des vues
local settings = SettingsView(scope, ctx)

scope:Hydrate(root) {
	[Children] = {
		settings.Overlay,
		HotbarView(scope, ctx),
		ActionButtonsView(scope, ctx),
		InventoryView(scope, ctx),
		EmoteWheelView(scope, ctx),
		settings.Panel,
	},
}

--// Raccourcis clavier (PC) : I = inventaire, B = emotes (les touches 1-9 sont gérées par la hotbar)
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

--// Icône TopbarPlus : sert uniquement à ouvrir les réglages de l'interface et des contrôles
local settingsIcon = Icon.new()
	:setName("UISettings")
	:setLabel("Interface")
	:oneClick() -- se désélectionne seul : la fenêtre de réglages gère sa propre fermeture
	:bindEvent("selected", function()
		ctx:Open("Settings")
	end)
table.insert(scope, function()
	settingsIcon:destroy()
end)

--// Le Backpack natif est remplacé par notre hotbar
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false)
		if ok then
			return
		end
		task.wait(0.5)
	end
end)

--// Zones interdites : on attend le TouchGui natif (appareils tactiles) puis on lit sa vraie géométrie
layout:RefreshForbidden()
if UserInputService.TouchEnabled then
	task.spawn(function()
		if playerGui:WaitForChild("TouchGui", 10) then
			task.wait(1)
			layout:RefreshForbidden()
		end
	end)
end

--// Chargement des positions sauvegardées (le profil peut mettre quelques secondes à charger)
task.spawn(function()
	if not loadRemote then
		return
	end
	for _ = 1, 3 do
		local ok, positions = pcall(function()
			return (loadRemote :: RemoteFunction):InvokeServer()
		end)
		if ok and type(positions) == "table" then
			if not localChanged then -- ne pas écraser un déplacement déjà fait par le joueur
				layout:ApplyServerPositions(positions)
			end
			return
		end
		task.wait(2)
	end
end)

script.Destroying:Connect(function()
	Fusion.doCleanup(scope)
end)
