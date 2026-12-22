-- État réactif (Fusion) des Tools du joueur, reflet du Backpack + Character.
-- Source de vérité des armes : DataManager (serveur) ; le serveur synchronise les Tools correspondants
-- (BuildSystemServer.syncWeaponInventoryTools). Ici on ne fait que LIRE ce qui est répliqué.
--
-- Une « arme » = un Tool dont le nom est dans Lists/WeaponInfo. Les autres Tools (outils de construction,
-- coffre...) sont des « objets » affichés dans la hotbar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponInfo = require(ReplicatedStorage.Lists.WeaponInfo)

local function isWeapon(tool: Tool): boolean
	return WeaponInfo[tool.Name] ~= nil
end

-- player = nil : état sans synchronisation (utilisé par les stories UI Labs, qui le remplissent à la main)
return function(scope, player: Player?)
	local state = {}

	state.Tools = scope:Value({}) -- tableau de Tool (Backpack puis Character)
	state.EquippedTool = scope:Value(nil) -- Tool actuellement dans le Character
	state.SelectedWeapon = scope:Value(nil) -- nom de l'arme choisie dans l'inventaire (pas forcément équipée)

	-- Armes groupées par nom : { {Name, Count, Tools, Info, TextureId, Equipped} } triées par nom
	state.Weapons = scope:Computed(function(use)
		local equipped: Tool? = use(state.EquippedTool)
		local byName = {}
		local list = {}
		for _, tool in ipairs(use(state.Tools)) do
			if isWeapon(tool) then
				local entry = byName[tool.Name]
				if not entry then
					entry = {
						Name = tool.Name,
						Count = 0,
						Tools = {},
						Info = WeaponInfo[tool.Name],
						TextureId = "",
						Equipped = false,
					}
					byName[tool.Name] = entry
					table.insert(list, entry)
				end
				entry.Count += 1
				table.insert(entry.Tools, tool)
				if entry.TextureId == "" and tool.TextureId ~= "" then
					entry.TextureId = tool.TextureId
				end
				if tool == equipped then
					entry.Equipped = true
				end
			end
		end
		table.sort(list, function(a, b)
			return a.Name < b.Name
		end)
		return list
	end)

	-- Noms des armes (valeurs stables : permet à ForValues de réutiliser les cartes d'inventaire)
	state.WeaponNames = scope:Computed(function(use)
		local names = {}
		for _, entry in ipairs(use(state.Weapons)) do
			table.insert(names, entry.Name)
		end
		return names
	end)

	-- Entrée d'arme par nom : { [name] = entry }
	state.WeaponByName = scope:Computed(function(use)
		local map = {}
		for _, entry in ipairs(use(state.Weapons)) do
			map[entry.Name] = entry
		end
		return map
	end)

	-- Objets non-armes (outils de construction, coffre...) triés par nom : ordre stable dans la hotbar
	state.OtherTools = scope:Computed(function(use)
		local list = {}
		for _, tool in ipairs(use(state.Tools)) do
			if not isWeapon(tool) then
				table.insert(list, tool)
			end
		end
		table.sort(list, function(a, b)
			if a.Name ~= b.Name then
				return a.Name < b.Name
			end
			return (a:GetAttribute("ItemId") or "") < (b:GetAttribute("ItemId") or "")
		end)
		return list
	end)

	-- Nom de l'arme équipée (nil si aucune arme en main)
	state.EquippedWeaponName = scope:Computed(function(use)
		local equipped: Tool? = use(state.EquippedTool)
		if equipped and isWeapon(equipped) then
			return equipped.Name
		end
		return nil
	end)

	-- Arme affichée dans le slot d'arme : équipée > choisie dans l'inventaire > première possédée
	state.CurrentWeapon = scope:Computed(function(use)
		local weapons = use(state.Weapons)
		local wanted = use(state.EquippedWeaponName) or use(state.SelectedWeapon)
		for _, entry in ipairs(weapons) do
			if entry.Name == wanted then
				return entry
			end
		end
		return weapons[1]
	end)

	if player then
		--// Synchronisation avec Backpack / Character ----------------------------------------------

		local pending = false
		local function refresh()
			if pending then
				return
			end
			pending = true
			task.defer(function() -- regroupe plusieurs changements dans la même frame
				pending = false
				local list = {}
				local equipped = nil
				local backpack = player:FindFirstChildOfClass("Backpack")
				if backpack then
					for _, child in ipairs(backpack:GetChildren()) do
						if child:IsA("Tool") then
							table.insert(list, child)
						end
					end
				end
				local character = player.Character
				if character then
					for _, child in ipairs(character:GetChildren()) do
						if child:IsA("Tool") then
							table.insert(list, child)
							equipped = equipped or child
						end
					end
				end
				state.Tools:set(list)
				state.EquippedTool:set(equipped)
			end)
		end

		-- Connexions propres à un Backpack / Character : remplacées à chaque respawn (pas d'accumulation)
		local containerConnections: {RBXScriptConnection} = {}
		local function watchContainers()
			for _, connection in ipairs(containerConnections) do
				connection:Disconnect()
			end
			table.clear(containerConnections)
			for _, container in ipairs({player:FindFirstChildOfClass("Backpack"), player.Character}) do
				if container then
					table.insert(containerConnections, container.ChildAdded:Connect(refresh))
					table.insert(containerConnections, container.ChildRemoved:Connect(refresh))
				end
			end
			refresh()
		end

		table.insert(scope, function() -- nettoyage à la destruction de l'UI
			for _, connection in ipairs(containerConnections) do
				connection:Disconnect()
			end
			table.clear(containerConnections)
		end)
		table.insert(scope, player.CharacterAdded:Connect(watchContainers))
		table.insert(scope, player.CharacterRemoving:Connect(refresh))
		table.insert(scope, player.ChildAdded:Connect(function(child)
			if child:IsA("Backpack") then
				watchContainers()
			end
		end))
		watchContainers()

	end

	return state
end
